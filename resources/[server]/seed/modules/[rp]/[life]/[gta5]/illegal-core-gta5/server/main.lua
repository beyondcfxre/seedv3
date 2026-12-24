local m = Modules.Get('illegal-core-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()
local SGP <const> = E.SGPermissions

local ERR <const> = {
    GENERIC = 0x0,
    LABEL_EMPTY = 0x1,
    LABEL_INVALID = 0x3,
    LABEL_TOO_LONG = 0x4,
    NO_PERMISSION = 0x7,
    NAME_TAKEN = 0x8,
    ALREADY_IN_CREW = 0xB,
    NOT_ENOUGH_MONEY = 0xC,
    ORG_FULL = 0xD,
    NOT_IN_CREW = 0xE,
    CREW_FULL = 0xF,
    MUST_BE_CUFFED = 0x10,
    CREW_NAME_INVALID = 0x11,
    TRUNK_OCCUPIED = 0x12,
    BOSS_MUST_TRANSFER = 0x13,
}

local RECRUITER_PREFIX <const> = 'illegal_recruiter:'
local STASH_DISTANCE <const> = 4.0
local INTERACTION_DISTANCE <const> = 4.0
local LOCKPICK_KITS <const> = { lockpick = true, advanced_lockpick = true }

local function societyMod() return Modules.Get('society') end
local function inventoryMod() return Modules.Get('inventory') end
local function worldEditor() return Modules.Get('world-editor') end
local function npcsMod() return Modules.Get('npcs') end
local function pedsMod() return Modules.Get('peds') end

local function toVec4(value)
    if type(value) == 'vector4' then
        return value
    end

    if type(value) == 'table' and value.x and value.y and value.z then
        return vector4(value.x + 0.0, value.y + 0.0, value.z + 0.0, (value.w or value.heading or 0.0) + 0.0)
    end

    if type(value) == 'vector3' then
        return vector4(value.x, value.y, value.z, 0.0)
    end

    return nil
end

local function isNear(player, coords, maxDistance)
    return coords ~= nil and #(player:GetCoords() - vector3(coords.x, coords.y, coords.z)) <= maxDistance
end

local function isCuffed(playerId)
    local state = Player(playerId).state
    return state.cuffs ~= nil and state.cuffs ~= false
end

local function entityOf(netId)
    netId = tonumber(netId)
    if not netId then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)
    return entity ~= 0 and DoesEntityExist(entity) and entity or nil
end

local function organizationNodes()
    local editor = worldEditor()
    local list = {}

    for _, node in ipairs(editor and editor.GetNodesOfType('organizations') or {}) do
        if not node.nodeDisabled then
            list[#list + 1] = node
        end
    end

    return list
end

local function organizationNode(orgId)
    local editor = worldEditor()
    local node = editor and type(orgId) == 'string' and editor.GetNode(orgId)

    if not node or node.nodeType ~= 'organizations' or node.nodeDisabled then
        return nil
    end

    return node
end

local function factionOf(factionId)
    if factionId == 'mafia' then
        factionId = 'organisation'
    end

    for _, faction in ipairs(CFG.Factions or {}) do
        if faction.id == factionId then
            return faction
        end
    end

    return (CFG.Factions or {})[1] or { id = 'gang', label = 'Gang', influence = 1.0 }
end

local function crewCapacity(level, isPrincipal)
    local table_ = isPrincipal and CFG.PrincipalCrewCapacityPerLevel or CFG.CrewCapacityPerLevel
    local capacity = 4

    for threshold, value in pairs(table_ or {}) do
        if level >= threshold and value > capacity then
            capacity = value
        end
    end

    return capacity
end

local function levelOf(xp)
    local level = 1

    for i, threshold in ipairs(CFG.XpThresholds or {}) do
        if xp >= threshold then
            level = i + 1
        end
    end

    return math.min(level, CFG.CrewMaxLevel or 100)
end

local function crewsOf(orgId)
    local societies = societyMod()
    local crews = {}

    for _, society in pairs(societies and societies.GetAllSocieties() or {}) do
        if society.type == 'crew' and type(society.extra) == 'table' and society.extra.orgId == orgId then
            crews[#crews + 1] = society
        end
    end

    table.sort(crews, function(a, b)
        return (a.createdAt or 0) < (b.createdAt or 0)
    end)

    return crews
end

local function membersCount(crew)
    local count = tonumber(crew.extra and crew.extra.membersCount)
    if count then
        return count
    end

    local societies = societyMod()
    count = societies and #societies.GetMembers(crew.id) or 0
    crew.extra.membersCount = count

    return count
end

local function crewPublicData(crew)
    local extra = crew.extra or {}
    local level = crew.level or levelOf(crew.xp or 0)

    return {
        id = crew.id,
        name = crew.name,
        level = level,
        xp = crew.xp or 0,
        membersCount = membersCount(crew),
        capacity = crewCapacity(level, extra.isPrincipal == true),
        invitationPolicy = extra.invitationPolicy or m.CrewInvitationPolicy.INVITATION_ONLY,
    }
end

local function organizationClientData(node, withCrews)
    local positions = {}

    for _, position in ipairs(CFG.Positions or {}) do
        positions[position.id] = toVec4(node[position.id])
    end

    local data = {
        id = node.nodeId,
        label = node.orgLabel or 'Organisation',
        capacity = math.floor(tonumber(node.capacity) or 0),
        colourIndex = node.colourIndex,
        crest = node.crest,
        crewTag = node.crewTag,
        parentId = factionOf(node.faction).id,
        positions = positions,
        crews = {},
        principalCrewId = nil,
    }

    if withCrews then
        for _, crew in ipairs(crewsOf(node.nodeId)) do
            data.crews[#data.crews + 1] = crewPublicData(crew)

            if crew.extra.isPrincipal then
                data.principalCrewId = crew.id
            end
        end
    end

    return data
end

local function chestIdOf(crewId)
    return ('crew_chest_%s'):format(crewId)
end

local function ensureChest(crewId)
    local inventory = inventoryMod()
    if not inventory then
        return nil
    end

    return inventory.RegisterInventory(chestIdOf(crewId), {
        name = 'Coffre du crew',
        maxWeight = CFG.CrewChestMaxWeight or 200,
        slots = CFG.CrewChestSlots or 50,
        ownerType = 'crew',
        ownerId = crewId,
    })
end

CreateThread(function()
    local societies = societyMod()
    if not societies or not societies.AddMembershipDecorator then
        return
    end

    societies.AddMembershipDecorator(function(society, membership)
        if society.type ~= 'crew' or type(society.extra) ~= 'table' then
            return
        end

        local node = organizationNode(society.extra.orgId)
        local publicData = crewPublicData(society)

        membership.parent = node and organizationClientData(node, false) or nil
        membership.inventoryId = chestIdOf(society.id)
        membership.isPrincipal = society.extra.isPrincipal == true
        membership.invitationPolicy = publicData.invitationPolicy
        membership.membersCount = publicData.membersCount
        membership.capacity = publicData.capacity
        membership.level = publicData.level
        membership.xp = publicData.xp
    end)
end)

local function currentCrew(player)
    local character = player and player:GetCharacter()
    local societies = societyMod()

    if not character or not societies then
        return nil
    end

    for _, entry in ipairs(character.societies or {}) do
        if type(entry.type) == 'string' and entry.type:find('crew') then
            local society = societies.GetSociety(entry.id)
            if society then
                return society, entry
            end
        end
    end

    return nil
end

local function crewGrades()
    local grades = {}
    local list = CFG.CrewGrades or { { type = 'default', label = 'Membre' }, { type = 'boss', label = 'Boss' } }

    for i, grade in ipairs(list) do
        local permissions = SGP.DEFAULT

        if grade.type == 'boss' then
            permissions = SGP.ALL
        elseif grade.type == 'coboss' or grade.type == 'underboss' then
            permissions = SGP.DEFAULT | (SGP.MANAGE_MEMBERS or 0)
        end

        grades[#grades + 1] = {
            id = DB.GenerateId(),
            position = i - 1,
            label = grade.label,
            type = grade.type,
            salary = 0,
            permissions = permissions,
            permissionsGroups = {},
            flags = E.SGFlags and E.SGFlags.DEFAULT or 3,
        }
    end

    return grades
end

local function gradeOfType(crew, gradeType)
    for _, grade in ipairs(crew.grades or {}) do
        if grade.type == gradeType then
            return grade
        end
    end

    return nil
end

local function changeMembersCount(crew, delta)
    crew.extra.membersCount = math.max(0, membersCount(crew) + delta)
    societyMod().SaveSociety(crew)

    for _, member in ipairs(societyMod().GetOnlineMembers(crew.id)) do
        m:EmitClient('updateAttribute', member.source, crew.id, 'membersCount', crew.extra.membersCount)
    end
end

local function syncChest(player)
    local crew = currentCrew(player)
    local inventory = inventoryMod()

    if crew and inventory then
        ensureChest(crew.id)
        inventory.OpenInventoryFor(player.source, chestIdOf(crew.id))
    end
end

m:OnNetCb('createCrew', function(playerId, reply, paymentMethod, orgId, name)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()

    if not player or not player:GetCharacter() or not societies then
        return reply(ERR.GENERIC)
    end

    if currentCrew(player) then
        return reply(ERR.ALREADY_IN_CREW)
    end

    local node = organizationNode(orgId)
    if not node or not isNear(player, toVec4(node.recruiter), 10.0) then
        return reply(ERR.GENERIC)
    end

    if type(name) ~= 'string' or name == '' then
        return reply(ERR.LABEL_EMPTY)
    end

    if #name > (CFG.CrewMaxNameLength or 32) then
        return reply(ERR.LABEL_TOO_LONG)
    end

    if not m.IsLabelValid(name) then
        return reply(ERR.CREW_NAME_INVALID)
    end

    local crews = crewsOf(node.nodeId)
    if #crews >= math.floor(tonumber(node.capacity) or 0) then
        return reply(ERR.ORG_FULL)
    end

    for _, society in pairs(societies.GetAllSocieties()) do
        if society.type == 'crew' and type(society.name) == 'string' and society.name:lower() == name:lower() then
            return reply(ERR.NAME_TAKEN)
        end
    end

    local price = m.GetCrewCreationCost(factionOf(node.faction).influence or 1.0)
    local payment = Modules.Get('payment-gateway-gta5')
    local paid

    if payment and payment.Charge then
        if payment.CanPay and not payment.CanPay(player, price, paymentMethod) then
            return reply(ERR.NOT_ENOUGH_MONEY)
        end

        paid = payment.Charge(player, price, paymentMethod, { reason = 'crew_creation' })
    else
        paid = player:RemoveCurrency('cash', price, 'crew_creation')
    end

    if not paid then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    local crew, err = societies.CreateSociety(name, 'crew', {
        grades = crewGrades(),
        capacity = crewCapacity(1, #crews == 0),
        extra = {
            orgId = node.nodeId,
            isPrincipal = #crews == 0,
            invitationPolicy = (CFG.DefaultCrewData and CFG.DefaultCrewData.invitation_policy) or m.CrewInvitationPolicy.INVITATION_ONLY,
            membersCount = 0,
        },
    })

    if not crew then
        IO.Warn(('illegal-core: crew creation failed (%s)'):format(tostring(err)))
        player:AddCurrency('cash', price, 'crew_creation_refund')
        return reply(ERR.GENERIC)
    end

    crew.level = 1
    crew.xp = 0
    societies.SaveSociety(crew)
    ensureChest(crew.id)

    local boss = gradeOfType(crew, 'boss')
    local added = societies.AddMember(player:GetCharacter(), crew.id, boss and boss.id)

    if not added then
        societies.DeleteSociety(crew.id)
        player:AddCurrency('cash', price, 'crew_creation_refund')
        return reply(ERR.GENERIC)
    end

    changeMembersCount(crew, 1)
    syncChest(player)

    IO.Info(('illegal-core: %s created the crew "%s" (%s)'):format(player:GetName(), name, node.orgLabel or node.nodeId))
    reply(nil)
end)

m:OnNetCb('joinPublicCrew', function(playerId, reply, crewId)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()
    local crew = societies and societies.GetSociety(crewId)

    if not player or not player:GetCharacter() or not crew or crew.type ~= 'crew' then
        return reply(ERR.GENERIC)
    end

    if currentCrew(player) then
        return reply(ERR.ALREADY_IN_CREW)
    end

    local publicData = crewPublicData(crew)

    if publicData.invitationPolicy ~= m.CrewInvitationPolicy.PUBLIC then
        return reply(ERR.NO_PERMISSION)
    end

    if publicData.membersCount >= publicData.capacity then
        return reply(ERR.CREW_FULL)
    end

    local default = gradeOfType(crew, 'default')
    if not societies.AddMember(player:GetCharacter(), crew.id, default and default.id) then
        return reply(ERR.GENERIC)
    end

    changeMembersCount(crew, 1)
    syncChest(player)
    reply(nil)
end)

m:OnNetCb('leaveCurrentCrew', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()
    local crew, entry = currentCrew(player)

    if not crew or not societies then
        return reply(ERR.NOT_IN_CREW)
    end

    local boss = gradeOfType(crew, 'boss')
    local count = membersCount(crew)

    if boss and entry.gradeId == boss.id and count > 1 then
        return reply(ERR.BOSS_MUST_TRANSFER)
    end

    societies.RemoveMember(player:GetCharacter(), crew.id)

    local inventory = inventoryMod()
    if inventory then
        inventory.CloseInventoryFor(playerId, chestIdOf(crew.id))
    end

    if count <= 1 then
        societies.DeleteSociety(crew.id)
        IO.Info(('illegal-core: crew "%s" dissolved'):format(crew.name))
    else
        changeMembersCount(crew, -1)
    end

    reply(nil)
end)

m:OnNetCb('changeCrewInvitationPolicy', function(playerId, reply, crewId)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()
    local crew = currentCrew(player)

    if not crew or crew.id ~= crewId then
        return reply(ERR.NOT_IN_CREW)
    end

    if not societies.Can(player, crew.id, SGP.MANAGE_MEMBERS or SGP.ALL) then
        return reply(ERR.NO_PERMISSION)
    end

    local policy = crew.extra.invitationPolicy == m.CrewInvitationPolicy.PUBLIC
        and m.CrewInvitationPolicy.INVITATION_ONLY or m.CrewInvitationPolicy.PUBLIC

    crew.extra.invitationPolicy = policy
    societies.SaveSociety(crew)

    for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
        m:EmitClient('updateAttribute', member.source, crew.id, 'invitationPolicy', policy)
    end

    reply(nil)
end)

m:OnNetCb('getInfluence', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local crew = currentCrew(player)

    if not crew or crew.id ~= societyId then
        return reply({ err = ERR.NOT_IN_CREW })
    end

    local node = organizationNode(crew.extra.orgId)
    local influence = 0

    if node then
        local factor = factionOf(node.faction).influence or 1.0

        for _, other in ipairs(crewsOf(node.nodeId)) do
            influence = influence + math.floor((other.xp or 0) * factor)
        end
    end

    reply({ influence = influence })
end)

function m.AddCrewXp(crewId, amount)
    local societies = societyMod()
    local crew = societies and societies.GetSociety(crewId)

    if not crew or crew.type ~= 'crew' or not tonumber(amount) then
        return
    end

    crew.xp = math.max(0, (crew.xp or 0) + math.floor(amount))
    local level = levelOf(crew.xp)
    local levelChanged = level ~= crew.level
    crew.level = level
    crew.capacity = crewCapacity(level, crew.extra.isPrincipal == true)
    societies.SaveSociety(crew)

    for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
        m:EmitClient('updateAttribute', member.source, crew.id, 'xp', crew.xp)

        if levelChanged then
            m:EmitClient('updateAttribute', member.source, crew.id, 'level', crew.level)
            m:EmitClient('updateAttribute', member.source, crew.id, 'capacity', crew.capacity)
        end
    end
end

local function chestAccess(player, crewId)
    local crew = currentCrew(player)

    if not crew or crew.id ~= crewId or not crew.extra.isPrincipal then
        return nil
    end

    local node = organizationNode(crew.extra.orgId)
    if not node or not isNear(player, toVec4(node.stash), STASH_DISTANCE) then
        return nil
    end

    return crew
end

m:OnNet('getCrewChestItem', function(playerId, _, crewId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local inventory = inventoryMod()

    if not player or not inventory or not chestAccess(player, crewId) then
        return
    end

    local ok, reason = inventory.TransferToCharacter(player, chestIdOf(crewId), name, math.floor(tonumber(amount) or 0), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('putCrewChestItem', function(playerId, _, crewId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local inventory = inventoryMod()

    if not player or not inventory or not chestAccess(player, crewId) then
        return
    end

    ensureChest(crewId)

    local ok, reason = inventory.TransferFromCharacter(player, chestIdOf(crewId), name, math.floor(tonumber(amount) or 0), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('dropCrewChestItem', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:Notify('Prenez l\'objet dans votre inventaire avant de le jeter.')
    end
end)

m:OnNet('putCrewChestLoot', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:Notify('Ramassez l\'objet avant de le ranger dans le coffre.')
    end
end)

local spawnedRecruiters = {}

local function refreshRecruiters()
    local npcs = npcsMod()
    if not npcs then
        return
    end

    local seen = {}

    for _, node in ipairs(organizationNodes()) do
        local coords = toVec4(node.recruiter)
        local model = node.recruiterModel

        if CFG.RecruiterNpcs and coords and model then
            local uid = RECRUITER_PREFIX .. node.nodeId
            local signature = ('%.2f:%.2f:%.2f:%.1f:%s:%s'):format(coords.x, coords.y, coords.z, coords.w, tostring(model), tostring(node.orgLabel))

            if spawnedRecruiters[uid] ~= signature then
                npcs.AddNpc(uid, {
                    model = type(model) == 'string' and GetHashKey(model) or tonumber(model),
                    coords = coords.xyz,
                    heading = coords.w,
                    name = ('Recruteur - %s'):format(node.orgLabel or 'Organisation'),
                    hasInteraction = true,
                })
                spawnedRecruiters[uid] = signature
            end

            seen[uid] = true
        end
    end

    for uid in pairs(spawnedRecruiters) do
        if not seen[uid] then
            npcs.RemoveNpc(uid)
            spawnedRecruiters[uid] = nil
        end
    end
end

CreateThread(function()
    local npcs = npcsMod()
    if not npcs or not npcs.OnInteract then
        return
    end

    npcs.OnInteract(function(player, npc)
        local uid = tostring(npc.uid)
        if uid:sub(1, #RECRUITER_PREFIX) ~= RECRUITER_PREFIX then
            return
        end

        local node = organizationNode(uid:sub(#RECRUITER_PREFIX + 1))
        if not node then
            return
        end

        m:EmitClient('openCrewCreationMenu', player.source, organizationClientData(node, true))
    end)
end)

local function isStaff(player)
    if not player then
        return false
    end

    if player:IsOwner() then
        return true
    end

    local admin = Modules.Get('admin')
    return admin ~= nil and admin.HasPermission ~= nil and admin.HasPermission(player, 'manage_illegal') == true
end

m:OnNetCb('getAllHQCoords', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not isStaff(player) then
        return reply(ERR.NO_PERMISSION)
    end

    local colours = Modules.Get('colours')
    local list = {}

    for _, node in ipairs(organizationNodes()) do
        local coords = toVec4(node.recruiter) or toVec4(node.stash)

        if coords then
            local colour = colours and colours.GetColour(node.colourIndex)
            list[#list + 1] = {
                label = node.orgLabel or 'Organisation',
                colour = colour and colour.blipColour or 1,
                coords = coords.xyz,
            }
        end
    end

    reply(nil, list)
end)

m:OnNetCb('confirmOrgDelete', function(_, reply)
    reply(nil)
end)

m:OnNet('failedLockpick', function(playerId, kitName)
    local player = SEED.GetPlayer(playerId)

    if player and LOCKPICK_KITS[kitName] and player:GetItemCount(kitName) > 0 then
        player:RemoveItem(kitName, 1)
    end
end)

m:OnNet('startLockpick', function(playerId, netId)
    local player = SEED.GetPlayer(playerId)
    local entity = entityOf(netId)

    if not player or not entity or #(player:GetCoords() - GetEntityCoords(entity)) > 8.0 then
        return
    end

    if math.random() < 0.5 then
        Entity(entity).state:set('lockpickAlarm', { at = os.time(), duration = 30 }, true)
    end
end)

m:OnNetCb('unlockVehicleDoor', function(playerId, reply, netId, door, kitName)
    local player = SEED.GetPlayer(playerId)
    local entity = entityOf(netId)
    door = math.floor(tonumber(door) or -1)

    if not player or not entity or door < 0 or door > 3 then
        return reply(false)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > 6.0 then
        return reply(false)
    end

    if not LOCKPICK_KITS[kitName] or player:GetItemCount(kitName) < 1 then
        return reply(false)
    end

    local state = Entity(entity).state
    local level = m.GetAntiLockpickLevel(state.antiLockpickLevel, state.lockpickProofUntil, os.time())
    local params = m.GetLockpickParams(level)

    if not params or (params.requiresAdvancedKit and kitName ~= m.ADVANCED_LOCKPICK_KIT) then
        return reply(false)
    end

    local unlocked = state.unlockedDoors or {}
    local list = {}

    for i = 1, #unlocked do
        list[#list + 1] = unlocked[i]
    end

    list[#list + 1] = door

    state:set('unlockedDoors', list, true)
    state:set('locked', false, true)
    SetVehicleDoorsLocked(entity, 1)

    local vehicleMod = Modules.Get('vehicle')
    if vehicleMod and vehicleMod.GetOwnedFromNetId then
        local ok, owned = pcall(vehicleMod.GetOwnedFromNetId, tonumber(netId))
        if ok and owned then
            owned.locked = false
            if vehicleMod.Repository and vehicleMod.Repository.Save then
                pcall(vehicleMod.Repository.Save, owned)
            end
        end
    end

    reply(true)
end)

local function crewPair(playerId, targetId, maxDistance)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not player or not target or target.source == playerId then
        return nil, nil, ERR.GENERIC
    end

    if not currentCrew(player) then
        return nil, nil, ERR.NOT_IN_CREW
    end

    if #(player:GetCoords() - target:GetCoords()) > (maxDistance or INTERACTION_DISTANCE) then
        return nil, nil, ERR.GENERIC
    end

    return player, target
end

local escorted = {}

m:OnNetCb('escort', function(playerId, reply, targetId, isEscorting)
    local peds = pedsMod()
    local player, target, err = crewPair(playerId, targetId, 5.0)

    if not player then
        return reply(err)
    end

    if isEscorting then
        if not isCuffed(target.source) then
            return reply(ERR.MUST_BE_CUFFED)
        end

        escorted[target.source] = playerId
        peds:EmitClient('getDragged', target.source, playerId)
    else
        escorted[target.source] = nil
        peds:EmitClient('getDragged', target.source, nil)
    end

    reply(nil)
end)

m:OnNetCb('putInVehicle', function(playerId, reply, targetId, vehicleNetId, intoTrunk, seatIndex)
    local peds = pedsMod()
    local player, target, err = crewPair(playerId, targetId, 12.0)

    if not player then
        return reply(err)
    end

    if not isCuffed(target.source) then
        return reply(ERR.MUST_BE_CUFFED)
    end

    local entity = entityOf(vehicleNetId)
    if not entity or #(player:GetCoords() - GetEntityCoords(entity)) > 12.0 then
        return reply(ERR.GENERIC)
    end

    if intoTrunk and Entity(entity).state.playerInTrunk then
        return reply(ERR.TRUNK_OCCUPIED)
    end

    escorted[target.source] = nil
    peds:EmitClient('getDragged', target.source, nil)
    peds:EmitClient('getPutInVehicle', target.source, playerId, tonumber(vehicleNetId), intoTrunk == true, tonumber(seatIndex))

    reply(nil)
end)

m:OnNetCb('takeOutVehicle', function(playerId, reply, vehicleNetId, occupants)
    local peds = pedsMod()
    local player = SEED.GetPlayer(playerId)
    local entity = entityOf(vehicleNetId)

    if not player or not currentCrew(player) then
        return reply(ERR.NOT_IN_CREW)
    end

    if not entity or #(player:GetCoords() - GetEntityCoords(entity)) > 8.0 then
        return reply(ERR.GENERIC)
    end

    local count = 0

    for _, targetId in ipairs(type(occupants) == 'table' and occupants or {}) do
        targetId = tonumber(targetId)

        if targetId and targetId ~= playerId and SEED.GetPlayer(targetId) and isCuffed(targetId) then
            peds:EmitClient('getTakenOutVehicle', targetId)
            count = count + 1
        end
    end

    if count == 0 then
        return reply(ERR.MUST_BE_CUFFED)
    end

    reply(nil)
end)

m:OnNetCb('attachToProp', function(playerId, reply, targetId, prop, seat)
    local sitprops = Modules.Get('sitprops')
    local player, target, err = crewPair(playerId, targetId, 3.0)

    if not player then
        return reply(err)
    end

    if not sitprops or type(prop) ~= 'table' or type(prop.key) ~= 'string' then
        return reply(ERR.GENERIC)
    end

    seat = type(seat) == 'table' and seat or {}

    local reserved, benchX, seatIndex = true, seat.benchX, seat.seatIndex
    if sitprops.ReserveSeatFor then
        reserved, benchX, seatIndex = sitprops.ReserveSeatFor(target.source, prop.key, seat)
        benchX = benchX or seat.benchX
        seatIndex = seatIndex or seat.seatIndex
    end

    if not reserved or not sitprops.SeatEscorted(target, prop, benchX, seatIndex) then
        if sitprops.ReleaseSeat then
            sitprops.ReleaseSeat(target.source)
        end
        return reply(ERR.GENERIC)
    end

    escorted[target.source] = nil
    reply(nil)
end)

m:OnNetCb('detachFromProp', function(playerId, reply, targetId)
    local sitprops = Modules.Get('sitprops')
    local player, target, err = crewPair(playerId, targetId, 3.0)

    if not player then
        return reply(err)
    end

    if not sitprops then
        return reply(ERR.GENERIC)
    end

    if sitprops.ReleaseSeat then
        sitprops.ReleaseSeat(target.source)
    end

    sitprops.ReleaseEscorted(target)
    reply(nil)
end)

local pendingSales = {}

m:OnNetCb('sellStolenVehicle', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local entity = entityOf(netId)

    if not player or not entity or GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(playerId) then
        return reply(false)
    end

    local nearBuyer = false
    for _, location in ipairs((CFG.VehicleBuyer and CFG.VehicleBuyer.Locations) or {}) do
        if isNear(player, location.coords, 25.0) then
            nearBuyer = true
            break
        end
    end

    if not nearBuyer then
        return reply(false)
    end

    local state = Entity(entity).state
    if state.identifier and state.ownerCharacterId == player:GetCharacterId() then
        return reply(false)
    end

    local ok, price = pcall(m.GetStolenVehicleSalePrice, GetEntityModel(entity))
    price = ok and tonumber(price) or 0

    if price <= 0 then
        price = math.floor((CFG.VehicleBuyer and CFG.VehicleBuyer.MaxPay or 100000) * 0.05)
    end

    pendingSales[playerId] = { netId = tonumber(netId), price = price }
    reply(true)
end)

m:OnNet('finishVehicleSale', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local sale = pendingSales[playerId]
    pendingSales[playerId] = nil

    if not player or not sale then
        return
    end

    local entity = entityOf(sale.netId)
    if not entity or #(player:GetCoords() - GetEntityCoords(entity)) > 15.0 then
        return
    end

    DeleteEntity(entity)
    player:AddCurrency('black_cash', sale.price, 'stolen_vehicle_sale')
end)

m.GetPlayerCrew = currentCrew
m.GetOrganizationNodes = organizationNodes
m.GetOrganizationNode = organizationNode
m.GetOrganizationCrews = crewsOf
m.GetFaction = factionOf
m.IsStaff = isStaff

function m.GetPlayerOrgId(player)
    local crew = currentCrew(player)
    return crew and type(crew.extra) == 'table' and crew.extra.orgId or nil
end

function m.GetPrincipalCrew(orgId)
    local crews = crewsOf(orgId)

    for _, crew in ipairs(crews) do
        if crew.extra.isPrincipal then
            return crew
        end
    end

    return crews[1]
end

function m.GetOrganizationOnlinePlayers(orgId)
    local players = {}
    local societies = societyMod()

    for _, crew in ipairs(crewsOf(orgId)) do
        for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
            players[#players + 1] = member
        end
    end

    return players
end

SEED.On('player:characterSelected', function(player)
    SetTimeout(3000, function()
        if SEED.GetPlayer(player.source) then
            syncChest(player)
        end
    end)
end)

SEED.On('player:dropped', function(player)
    pendingSales[player.source] = nil

    for target, escorter in pairs(escorted) do
        if target == player.source or escorter == player.source then
            escorted[target] = nil
        end
    end
end)

m:OnStart(function()
    SetTimeout(5000, refreshRecruiters)

    CreateThread(function()
        while true do
            Wait(60 * 1000)
            refreshRecruiters()
        end
    end)

    IO.Debug('illegal-core-gta5: server ready')
end)

local LESTER_UID <const> = 'illegal_lester'
local LESTER_FLAG <const> = 'lester'

local function lesterCoords()
    local saved = DB.Get('illegal_core', LESTER_FLAG)

    if saved and saved.x then
        return vector4(saved.x + 0.0, saved.y + 0.0, saved.z + 0.0, (saved.w or 0.0) + 0.0)
    end

    return toVec4(CFG.Lester and CFG.Lester.coords)
end

local function spawnLester()
    local npcs = npcsMod()
    local coords = lesterCoords()

    if not npcs or not coords then
        return
    end

    npcs.RemoveNpc(LESTER_UID)
    npcs.AddNpc(LESTER_UID, {
        model = GetHashKey(CFG.Lester and CFG.Lester.model or 'ig_lestercrest'),
        coords = coords.xyz,
        heading = coords.w,
        name = 'Lester',
        hasInteraction = true,
    })

    GlobalState.IllegalLesterCoords = { x = coords.x, y = coords.y, z = coords.z }
end

CreateThread(function()
    local npcs = npcsMod()
    if not npcs or not npcs.OnInteract then
        return
    end

    npcs.OnInteract(function(player, npc)
        if tostring(npc.uid) ~= LESTER_UID then
            return
        end

        local crew = currentCrew(player)

        m:EmitClient('openLesterMenu', player.source, {
            price = m.GetIndependentCreationCost(),
            crewName = crew and crew.name or nil,
            overview = m.GetGroupsOverview(),
        })
    end)
end)

m:OnNetCb('createIndependentCrew', function(playerId, reply, paymentMethod, name)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()

    if not player or not player:GetCharacter() or not societies then
        return reply(ERR.GENERIC)
    end

    if currentCrew(player) then
        return reply(ERR.ALREADY_IN_CREW)
    end

    local coords = lesterCoords()
    if not coords or not isNear(player, coords, 10.0) then
        return reply(ERR.GENERIC)
    end

    if type(name) ~= 'string' or name == '' then
        return reply(ERR.LABEL_EMPTY)
    end

    if #name > (CFG.CrewMaxNameLength or 32) then
        return reply(ERR.LABEL_TOO_LONG)
    end

    if not m.IsLabelValid(name) then
        return reply(ERR.CREW_NAME_INVALID)
    end

    for _, society in pairs(societies.GetAllSocieties()) do
        if society.type == 'crew' and type(society.name) == 'string' and society.name:lower() == name:lower() then
            return reply(ERR.NAME_TAKEN)
        end
    end

    local price = m.GetIndependentCreationCost()

    if not player:RemoveCurrency('black_cash', price, 'independent_crew_creation') then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end
    local crew, err = societies.CreateSociety(name, 'crew', {
        grades = crewGrades(),
        capacity = crewCapacity(1, false),
        extra = {
            independent = true,
            isPrincipal = false,
            invitationPolicy = m.CrewInvitationPolicy.INVITATION_ONLY,
            membersCount = 0,
        },
    })

    if not crew then
        IO.Warn(('illegal-core: independent group creation failed (%s)'):format(tostring(err)))
        player:AddCurrency('black_cash', price, 'independent_crew_creation_refund')
        return reply(ERR.GENERIC)
    end

    crew.level = 1
    crew.xp = 0
    societies.SaveSociety(crew)

    local boss = gradeOfType(crew, 'boss')

    if not societies.AddMember(player:GetCharacter(), crew.id, boss and boss.id) then
        societies.DeleteSociety(crew.id)
        player:AddCurrency('black_cash', price, 'independent_crew_creation_refund')
        return reply(ERR.GENERIC)
    end

    changeMembersCount(crew, 1)

    IO.Info(('illegal-core: %s created the independent group "%s"'):format(player:GetName(), name))
    reply(nil)
end)

local function recountMembers(society)
    if type(society) ~= 'table' or society.type ~= 'crew' or type(society.extra) ~= 'table' then
        return
    end

    SetTimeout(500, function()
        local societies = societyMod()
        local crew = societies and societies.GetSociety(society.id)

        if crew then
            crew.extra.membersCount = nil
            changeMembersCount(crew, 0)
        end
    end)
end

SEED.On('society:memberAdded', recountMembers)
SEED.On('society:memberRemoved', recountMembers)

m:OnStart(function()
    SetTimeout(6000, spawnLester)
end)

RegisterCommand('setlester', function(source)
    local player = SEED.GetPlayer(source)

    if not player or not isStaff(player) then
        return
    end

    local ped = GetPlayerPed(source)
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    DB.Set('illegal_core', LESTER_FLAG, { id = LESTER_FLAG, x = coords.x, y = coords.y, z = coords.z - 1.0, w = heading })
    spawnLester()
    player:Notify(('Lester placé ici (%.2f, %.2f, %.2f).'):format(coords.x, coords.y, coords.z - 1.0))
end, false)

local CREW_TABLET_SLOT <const> = 'netAttachedEntity:1'
local CREW_TABLET_ID_BASE <const> = 0x5F000000
local CREW_TABLET_GROUP <const> = GetHashKey('crewTablet')

m:OnNet('setCrewTablet', function(playerId, visible)
    if not GetPlayerName(playerId) then
        return
    end

    local state = Player(playerId).state

    if not visible then
        if state.crewTablet then
            state:set(CREW_TABLET_SLOT, nil, true)
        end

        state:set('crewTablet', nil, true)
        return
    end

    state:set('crewTablet', true, true)
    state:set(CREW_TABLET_SLOT, SEED.PackNetAttachedEntity({
        id = CREW_TABLET_ID_BASE + playerId,
        type = 3,
        group = CREW_TABLET_GROUP,
        model = GetHashKey('prop_cs_tablet'),
        state = 0,
        attach = {
            boneTag = 28422,
            offset = vec3(0.0, -0.03, 0.0),
            rotation = vec3(20.0, -90.0, 0.0),
            rotOrder = 2,
            detachWhenDead = true,
        },
    }), true)
end)

function m.GetGroupsOverview()
    local societies = societyMod()
    local overview = { total = 0, byFaction = {}, independents = {}, organizations = {} }

    for _, faction in ipairs(CFG.Factions or {}) do
        overview.byFaction[#overview.byFaction + 1] = { id = faction.id, label = faction.label, groups = 0, members = 0 }
    end

    local function factionEntry(factionId)
        for _, entry in ipairs(overview.byFaction) do
            if entry.id == factionId then
                return entry
            end
        end
    end

    local nodes = {}
    for _, node in ipairs(organizationNodes()) do
        nodes[node.nodeId] = node
        overview.organizations[#overview.organizations + 1] = {
            label = node.orgLabel or 'Organisation',
            faction = factionOf(node.faction).label,
            crews = 0,
            members = 0,
        }
        nodes[node.nodeId]._overview = overview.organizations[#overview.organizations]
    end

    for _, society in pairs(societies and societies.GetAllSocieties() or {}) do
        if society.type == 'crew' and type(society.extra) == 'table' then
            local count = membersCount(society)

            if society.extra.independent then
                overview.total = overview.total + 1
                overview.independents[#overview.independents + 1] = { name = society.name, members = count, level = society.level or 1 }
            else
                local node = nodes[society.extra.orgId]

                if node then
                    overview.total = overview.total + 1
                    node._overview.crews = node._overview.crews + 1
                    node._overview.members = node._overview.members + count

                    local entry = factionEntry(factionOf(node.faction).id)
                    if entry then
                        entry.groups = entry.groups + 1
                        entry.members = entry.members + count
                    end
                end
            end
        end
    end

    for _, node in pairs(nodes) do
        node._overview = nil
    end

    table.sort(overview.independents, function(a, b)
        return a.members > b.members
    end)

    return overview
end

m:OnNetCb('staffListOrganizations', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not isStaff(player) then
        return reply(ERR.NO_PERMISSION)
    end

    local list = {}

    for _, node in ipairs(organizationNodes()) do
        list[#list + 1] = {
            id = node.nodeId,
            label = node.orgLabel or 'Organisation',
            faction = factionOf(node.faction).label,
            crews = #crewsOf(node.nodeId),
            capacity = math.floor(tonumber(node.capacity) or 0),
        }
    end

    table.sort(list, function(a, b)
        return a.label < b.label
    end)

    reply(nil, list)
end)

m:OnNetCb('staffCreateCrew', function(playerId, reply, kind, name, bossId)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()

    if not isStaff(player) or not societies then
        return reply(ERR.NO_PERMISSION)
    end

    local boss = SEED.GetPlayer(tonumber(bossId) or -1)
    if not boss or not boss:GetCharacter() then
        return reply(ERR.GENERIC, 'Joueur introuvable.')
    end

    if currentCrew(boss) then
        return reply(ERR.ALREADY_IN_CREW)
    end

    if type(name) ~= 'string' or name == '' then
        return reply(ERR.LABEL_EMPTY)
    end

    if #name > (CFG.CrewMaxNameLength or 32) then
        return reply(ERR.LABEL_TOO_LONG)
    end

    if not m.IsLabelValid(name) then
        return reply(ERR.CREW_NAME_INVALID)
    end

    for _, society in pairs(societies.GetAllSocieties()) do
        if society.type == 'crew' and type(society.name) == 'string' and society.name:lower() == name:lower() then
            return reply(ERR.NAME_TAKEN)
        end
    end

    local independent = kind == 'independent'
    local faction = nil

    if not independent then
        for _, entry in ipairs(CFG.Factions or {}) do
            if entry.id == kind then
                faction = entry.id
            end
        end

        if not faction then
            return reply(ERR.GENERIC, 'Type de groupe invalide.')
        end
    end

    local node = nil
    local isPrincipal = false

    local crew, err = societies.CreateSociety(name, 'crew', {
        grades = crewGrades(),
        capacity = crewCapacity(1, isPrincipal),
        extra = {
            faction = faction,
            independent = independent or nil,
            isPrincipal = isPrincipal,
            invitationPolicy = m.CrewInvitationPolicy.INVITATION_ONLY,
            membersCount = 0,
        },
    })

    if not crew then
        return reply(ERR.GENERIC, tostring(err))
    end

    crew.level = 1
    crew.xp = 0
    societies.SaveSociety(crew)

    if node then
        ensureChest(crew.id)
    end

    local bossGrade = gradeOfType(crew, 'boss')

    if not societies.AddMember(boss:GetCharacter(), crew.id, bossGrade and bossGrade.id) then
        societies.DeleteSociety(crew.id)
        return reply(ERR.GENERIC)
    end

    changeMembersCount(crew, 1)

    if node then
        syncChest(boss)
    end

    boss:Notify(('Vous êtes le Boss du groupe ~g~%s~s~. Gérez-le avec F7.'):format(name))
    IO.Info(('illegal-core: staff %s created the group "%s" (%s), boss %s'):format(player:GetName(), name, faction or 'independent', boss:GetName()))
    reply(nil)
end)

local function characterById(characterId)
    local online = SEED.GetPlayerByCharacterId(characterId)

    if online then
        return online:GetCharacter(), online
    end

    return DB.Get('characters', characterId), nil
end

local function staffCrewSummary(crew)
    local node = crew.extra.orgId and organizationNode(crew.extra.orgId) or nil
    local level = crew.level or levelOf(crew.xp or 0)

    return {
        id = crew.id,
        name = crew.name,
        independent = crew.extra.independent == true or (not crew.extra.orgId and not crew.extra.faction),
        orgLabel = node and (node.orgLabel or 'Organisation') or nil,
        faction = node and factionOf(node.faction).label or (crew.extra.faction and factionOf(crew.extra.faction).label) or 'Indépendant',
        level = level,
        xp = crew.xp or 0,
        members = membersCount(crew),
        capacity = crewCapacity(level, crew.extra.isPrincipal == true),
        isPrincipal = crew.extra.isPrincipal == true,
        hasStash = node ~= nil and node.stash ~= nil,
        createdAt = crew.createdAt,
    }
end

m:OnNetCb('staffListCrews', function(playerId, reply)
    local societies = societyMod()

    if not isStaff(SEED.GetPlayer(playerId)) or not societies then
        return reply(ERR.NO_PERMISSION)
    end

    local list = {}

    for _, society in pairs(societies.GetAllSocieties()) do
        if society.type == 'crew' and type(society.extra) == 'table' then
            list[#list + 1] = staffCrewSummary(society)
        end
    end

    table.sort(list, function(a, b)
        return tostring(a.name):lower() < tostring(b.name):lower()
    end)

    reply(nil, list)
end)

m:OnNetCb('staffGetCrew', function(playerId, reply, crewId)
    local societies = societyMod()
    local crew = societies and societies.GetSociety(crewId)

    if not isStaff(SEED.GetPlayer(playerId)) then
        return reply(ERR.NO_PERMISSION)
    end

    if not crew or crew.type ~= 'crew' then
        return reply(ERR.GENERIC)
    end

    local grades = {}
    for _, grade in ipairs(crew.grades or {}) do
        grades[grade.id] = grade
    end

    local members = {}

    for _, member in ipairs(societies.GetMembers(crew.id)) do
        local online = SEED.GetPlayerByCharacterId(member.characterId)
        local grade = grades[member.gradeId]

        members[#members + 1] = {
            characterId = member.characterId,
            name = member.fullName,
            grade = grade and grade.label or '?',
            gradeType = grade and grade.type or nil,
            gradePosition = grade and grade.position or 0,
            serverId = online and online.source or nil,
        }
    end

    table.sort(members, function(a, b)
        return a.gradePosition > b.gradePosition
    end)

    local gradeList = {}
    for _, grade in ipairs(crew.grades or {}) do
        gradeList[#gradeList + 1] = { id = grade.id, label = grade.label, position = grade.position or 0 }
    end

    table.sort(gradeList, function(a, b)
        return a.position > b.position
    end)

    reply(nil, staffCrewSummary(crew), members, gradeList)
end)

m:OnNetCb('staffCrewAction', function(playerId, reply, crewId, action, value, extra)
    local staff = SEED.GetPlayer(playerId)
    local societies = societyMod()
    local crew = societies and societies.GetSociety(crewId)

    if not isStaff(staff) then
        return reply(ERR.NO_PERMISSION)
    end

    if not crew or crew.type ~= 'crew' or type(crew.extra) ~= 'table' then
        return reply(ERR.GENERIC, 'Groupe introuvable.')
    end

    local function log(text)
        IO.Info(('illegal-core: staff %s on "%s": %s'):format(staff:GetName(), crew.name, text))
    end

    if action == 'addXp' then
        local amount = math.floor(tonumber(value) or 0)
        m.AddCrewXp(crew.id, amount)
        log(('xp %+d'):format(amount))
        return reply(nil)
    end

    if action == 'setLevel' then
        local level = math.floor(tonumber(value) or 0)
        local maxLevel = math.min(CFG.CrewMaxLevel or 100, #(CFG.XpThresholds or {}) + 1)

        if level < 1 or level > maxLevel then
            return reply(ERR.GENERIC, ('Niveau entre 1 et %d.'):format(maxLevel))
        end

        local targetXp = level > 1 and CFG.XpThresholds[level - 1] or 0
        m.AddCrewXp(crew.id, targetXp - (crew.xp or 0))
        log(('level %d'):format(level))
        return reply(nil)
    end

    if action == 'rename' then
        if type(value) ~= 'string' or value == '' or #value > (CFG.CrewMaxNameLength or 32) or not m.IsLabelValid(value) then
            return reply(ERR.CREW_NAME_INVALID)
        end

        for _, society in pairs(societies.GetAllSocieties()) do
            if society.id ~= crew.id and society.type == 'crew' and type(society.name) == 'string' and society.name:lower() == value:lower() then
                return reply(ERR.NAME_TAKEN)
            end
        end

        log(('renamed to "%s"'):format(value))
        crew.name = value
        societies.SaveSociety(crew)
        return reply(nil)
    end

    if action == 'togglePrincipal' then
        if not crew.extra.orgId then
            return reply(ERR.GENERIC, 'Un groupe indépendant ne peut pas être principal.')
        end

        local becomes = not crew.extra.isPrincipal

        if becomes then
            for _, other in ipairs(crewsOf(crew.extra.orgId)) do
                if other.id ~= crew.id and other.extra.isPrincipal then
                    other.extra.isPrincipal = false
                    societies.SaveSociety(other)

                    for _, member in ipairs(societies.GetOnlineMembers(other.id)) do
                        m:EmitClient('updateAttribute', member.source, other.id, 'isPrincipal', false)
                    end
                end
            end
        end

        crew.extra.isPrincipal = becomes
        societies.SaveSociety(crew)

        for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
            m:EmitClient('updateAttribute', member.source, crew.id, 'isPrincipal', becomes)
        end

        log(becomes and 'principal' or 'not principal')
        return reply(nil)
    end

    if action == 'togglePolicy' then
        local policy = crew.extra.invitationPolicy == m.CrewInvitationPolicy.PUBLIC
            and m.CrewInvitationPolicy.INVITATION_ONLY or m.CrewInvitationPolicy.PUBLIC

        crew.extra.invitationPolicy = policy
        societies.SaveSociety(crew)

        for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
            m:EmitClient('updateAttribute', member.source, crew.id, 'invitationPolicy', policy)
        end

        return reply(nil)
    end

    if action == 'addMember' then
        local target = SEED.GetPlayer(tonumber(value) or -1)

        if not target or not target:GetCharacter() then
            return reply(ERR.GENERIC, 'Joueur introuvable.')
        end

        if currentCrew(target) then
            return reply(ERR.ALREADY_IN_CREW)
        end

        local default = gradeOfType(crew, 'default')

        if not societies.AddMember(target:GetCharacter(), crew.id, default and default.id) then
            return reply(ERR.GENERIC)
        end

        changeMembersCount(crew, 1)

        if crew.extra.isPrincipal then
            syncChest(target)
        end

        target:Notify(('Vous avez rejoint le groupe ~g~%s~s~.'):format(crew.name))
        log(('added %s'):format(target:GetName()))
        return reply(nil)
    end

    if action == 'kick' or action == 'setGrade' or action == 'setBoss' then
        local character, online = characterById(value)

        if not character or not societies.GetCharacterEntry(character, crew.id) then
            return reply(ERR.GENERIC, 'Membre introuvable.')
        end

        local name = ('%s %s'):format(character.firstname or '', character.lastname or '')

        if action == 'kick' then
            societies.RemoveMember(character, crew.id)

            local inventory = inventoryMod()
            if online and inventory then
                inventory.CloseInventoryFor(online.source, chestIdOf(crew.id))
            end

            if online then
                online:Notify(('Vous avez été retiré du groupe ~r~%s~s~.'):format(crew.name))
            end

            log(('kicked %s'):format(name))
            return reply(nil)
        end

        if action == 'setGrade' then
            if not societies.SetMemberGrade(character, crew.id, extra) then
                return reply(ERR.GENERIC)
            end

            log(('grade of %s changed'):format(name))
            return reply(nil)
        end

        local boss = gradeOfType(crew, 'boss')
        local coboss = gradeOfType(crew, 'coboss') or gradeOfType(crew, 'default')

        if not boss then
            return reply(ERR.GENERIC)
        end

        for _, member in ipairs(societies.GetMembers(crew.id)) do
            if member.gradeId == boss.id and member.characterId ~= character.id then
                local former = characterById(member.characterId)
                if former and coboss then
                    societies.SetMemberGrade(former, crew.id, coboss.id)
                end
            end
        end

        societies.SetMemberGrade(character, crew.id, boss.id)

        if online then
            online:Notify(('Vous êtes maintenant le Boss de ~g~%s~s~.'):format(crew.name))
        end

        log(('boss = %s'):format(name))
        return reply(nil)
    end

    if action == 'delete' then
        local inventory = inventoryMod()

        for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
            if inventory then
                inventory.CloseInventoryFor(member.source, chestIdOf(crew.id))
            end

            member:Notify(('Le groupe ~r~%s~s~ a été dissous par le staff.'):format(crew.name))
            societies.RemoveMember(member:GetCharacter(), crew.id)
        end

        societies.DeleteSociety(crew.id)
        log('deleted')
        return reply(nil)
    end

    if action == 'stashCoords' then
        local node = crew.extra.orgId and organizationNode(crew.extra.orgId)
        local coords = node and toVec4(node.stash)

        if not coords then
            return reply(ERR.GENERIC, 'Ce groupe n\'a pas de coffre.')
        end

        return reply(nil, { x = coords.x, y = coords.y, z = coords.z })
    end

    if action == 'bringMembers' then
        local count = 0
        local coords = staff:GetCoords()

        for _, member in ipairs(societies.GetOnlineMembers(crew.id)) do
            if member.source ~= staff.source then
                SetEntityCoords(GetPlayerPed(member.source), coords.x + count * 0.8, coords.y, coords.z, false, false, false, false)
                count = count + 1
            end
        end

        log(('brought %d member(s)'):format(count))
        return reply(nil, count)
    end

    reply(ERR.GENERIC)
end)

m:OnNetCb('staffLester', function(playerId, reply, action)
    local staff = SEED.GetPlayer(playerId)

    if not isStaff(staff) then
        return reply(ERR.NO_PERMISSION)
    end

    if action == 'here' then
        local ped = GetPlayerPed(playerId)
        local coords = GetEntityCoords(ped)

        DB.Set('illegal_core', LESTER_FLAG, { id = LESTER_FLAG, x = coords.x, y = coords.y, z = coords.z - 1.0, w = GetEntityHeading(ped) })
        spawnLester()
        return reply(nil)
    end

    local coords = lesterCoords()
    reply(nil, coords and { x = coords.x, y = coords.y, z = coords.z } or nil)
end)