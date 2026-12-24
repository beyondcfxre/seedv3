local m = Modules.Get('jobsbuilder')

if not m then
    return
end

local LOCKER_WEIGHT <const> = 50
local LOCKER_SLOTS <const> = 30

local GROUP_OF <const> = {
    police = 'POLICE', ambulance = 'AMBULANCE', firefighter = 'FIREFIGHTER', security = 'SECURITY', realestate = 'REALESTATE',
    label = 'LABEL', bar = 'BAR', government = 'GOVERNMENT',
}

local opened = {}

local function lockerIdOf(societyId, characterId)
    return ('locker:%s:%s'):format(societyId, characterId)
end

local function ensureLocker(societyId, characterId, ownerName)
    local inventory = Modules.Get('inventory')
    local id = lockerIdOf(societyId, characterId)

    if not inventory.GetInventory(id) then
        inventory.RegisterInventory(id, { name = ('Casier - %s'):format(ownerName or '?'), maxWeight = LOCKER_WEIGHT, slots = LOCKER_SLOTS })
    end

    return id
end

local function access(player, societyId)
    local schema = m.GetSocietySchema(societyId)
    local groupId = GROUP_OF[schema] or 'COMPANY'
    local group = E.SGPG[groupId] or E.SGPG.COMPANY

    return {
        canView = m.HasJobPermission(player, societyId, group.VIEW_LOCKERS or 0, groupId),
        canManage = m.HasJobPermission(player, societyId, group.MANAGE_LOCKERS or 0, groupId),
    }
end

local function characterName(characterId)
    local character = SEED.GetCharacter(characterId)
    return character and ('%s %s'):format(character.firstname or '', character.lastname or '') or '?'
end

m:OnNetCb('lockers:openRoom', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.GetMembership(player, societyId) then
        return reply('not_enough_perms')
    end

    reply(nil, access(player, societyId))
end)

m:OnNetCb('lockers:open', function(playerId, reply, societyId, targetCharacterId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or not m.GetMembership(player, societyId) then
        return reply('not_enough_perms')
    end

    local mode, ownerId = 'own', character.id

    if targetCharacterId ~= nil and type(targetCharacterId) ~= 'string' then
        return reply('not_enough_perms')
    end

    if targetCharacterId and targetCharacterId ~= character.id then
        local rights = access(player, societyId)

        if not rights.canView then
            return reply('not_enough_perms')
        end

        mode, ownerId = rights.canManage and 'manage' or 'view', targetCharacterId
    end

    local ownerName = characterName(ownerId)
    local id = ensureLocker(societyId, ownerId, ownerName)

    opened[playerId] = { societyId = societyId, characterId = ownerId, inventoryId = id, mode = mode }
    Modules.Get('inventory').OpenInventoryFor(playerId, id)

    reply(nil, id, mode, ownerName)
end)

m:OnNet('lockers:close', function(playerId)
    local state = opened[playerId]
    opened[playerId] = nil

    if state then
        Modules.Get('inventory').CloseInventoryFor(playerId, state.inventoryId)
    end
end)

m:OnNet('lockers:getItem', function(playerId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local state = opened[playerId]

    if not player or not state or state.mode == 'view' then
        return
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = Modules.Get('inventory').TransferToCharacter(player, state.inventoryId, name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('lockers:putItem', function(playerId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local state = opened[playerId]

    if not player or not state or state.mode == 'view' then
        return
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = Modules.Get('inventory').TransferFromCharacter(player, state.inventoryId, name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('lockers:dropItem', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify('Prends l\'objet d\'abord.')
    end
end)

m:OnNet('lockers:putLoot', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify('Ramasse l\'objet d\'abord, puis range-le.')
    end
end)

m:OnNetCb('lockers:getAgents', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not access(player, societyId).canView then
        return reply('not_enough_perms')
    end

    local society = Modules.Get('society').GetSociety(societyId)
    local gradeLabels = {}

    for _, grade in ipairs(society and society.grades or {}) do
        gradeLabels[grade.id] = grade.label
    end

    local agents = {}

    for _, member in ipairs(Modules.Get('society').GetMembers(societyId)) do
        agents[#agents + 1] = { characterId = member.characterId, name = member.fullName, grade = gradeLabels[member.gradeId] or '' }
    end

    reply(nil, agents)
end)

local function emptyLocker(societyId, characterId)
    local inventory = Modules.Get('inventory')
    local id = lockerIdOf(societyId, characterId)
    local inv = inventory.GetInventory(id)
    local destroyed = 0

    if inv and inv.items then
        local names = {}

        for _, item in pairs(inv.items) do
            if type(item) == 'table' and item.name then
                names[#names + 1] = { item.name, item.amount or 1 }
            end
        end

        for _, entry in ipairs(names) do
            if inventory.RemoveItemFromInventory(id, entry[1], entry[2]) then
                destroyed = destroyed + entry[2]
            end
        end
    end

    for otherId, state in pairs(opened) do
        if state.inventoryId == id then
            m:EmitClient('lockers:closeUi', otherId)
            opened[otherId] = nil
        end
    end

    return destroyed
end

m:OnNetCb('lockers:clear', function(playerId, reply, societyId, characterId)
    local player = SEED.GetPlayer(playerId)

    if not player or not access(player, societyId).canManage or type(characterId) ~= 'string' then
        return reply('not_enough_perms')
    end

    reply(nil, emptyLocker(societyId, characterId))
end)

m:OnNetCb('lockers:delete', function(playerId, reply, societyId, characterId)
    local player = SEED.GetPlayer(playerId)

    if not player or not access(player, societyId).canManage or type(characterId) ~= 'string' then
        return reply('not_enough_perms')
    end

    reply(nil, emptyLocker(societyId, characterId))
end)

SEED.On('player:dropped', function(player)
    if player then
        opened[player.source] = nil
    end
end)
