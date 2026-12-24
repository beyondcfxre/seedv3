local m = Modules.Get('doors-gta5')

if not m then
    return
end

local NODE_TYPE <const> = 'doors-groups'
local FOLDER_LABEL <const> = 'Portes'
local MAX_POSITION_GAP <const> = 20.0
local MAX_DOORS <const> = 60
local MAX_SOCIETIES <const> = 10
local DENIED <const> = 'Accès refusé (droits du Studio requis)'

local function editor()
    return Modules.Get('world-editor')
end

local function allowed(playerId)
    local player = SEED.GetPlayer(playerId)
    local we = editor()

    if not player or not we or not we.HasEditorAccess or not we.HasEditorAccess(player) then
        return nil
    end

    return player
end

local function nearPlayer(player, sent)
    if type(sent) ~= 'table' or type(sent.x) ~= 'number' or type(sent.y) ~= 'number' or type(sent.z) ~= 'number' then
        return false
    end

    local ped = GetPlayerPed(player.source)
    return ped == 0 or #(GetEntityCoords(ped) - vector3(sent.x, sent.y, sent.z)) <= MAX_POSITION_GAP
end

local function positionOf(player, sent, withHeading)
    if not nearPlayer(player, sent) then
        return nil
    end

    local out = { x = sent.x + 0.0, y = sent.y + 0.0, z = sent.z + 0.0 }

    if withHeading then
        out.w = (tonumber(sent.w) or 0.0) + 0.0
    end

    return out
end

local function propOf(player, sent)
    if type(sent) ~= 'table' or type(sent.model) ~= 'number' or sent.model == 0 then
        return nil
    end

    local coords = positionOf(player, sent.coords)
    return coords and { model = math.floor(sent.model), coords = coords } or nil
end

local function societiesIndex()
    local index = {}
    local society = Modules.Get('society')
    local ok, all = pcall(function()
        return society and society.GetAllSocieties and society.GetAllSocieties() or {}
    end)

    for key, entry in pairs(ok and all or {}) do
        if type(entry) == 'table' then
            local id = entry.id or key
            index[id] = entry.name or entry.label or id
        end
    end

    return index
end

local function entryOf(record, names)
    local values = record.values or {}
    local doors = {}
    names = names or societiesIndex()

    for i, door in ipairs(values.doors or {}) do
        local state = m.GetDoorState(record.id, i)
        local coords = door.object and door.object.coords

        doors[i] = {
            idx = i,
            type = door.type or 0,
            defaultLocked = door.defaultLocked == true,
            autoLock = door.autoLock == true,
            keypad = type(door.keypad) == 'string' and door.keypad ~= '' and door.keypad or nil,
            hasKeypadPosition = door.keypadPosition ~= nil,
            unbreakable = door.unbreakable == true,
            hasSecondary = door.secondaryObject ~= nil and door.secondaryObject.model ~= nil,
            coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil,
            locked = state and state.locked or false,
            broken = state and state.broken ~= nil or false,
        }
    end

    local societies = {}

    for i, id in ipairs(values.societies or {}) do
        societies[i] = { id = id, name = names[id] or id }
    end

    return {
        id = record.id,
        label = record.label or values.name or 'Portes',
        coords = values.coords and { x = values.coords.x, y = values.coords.y, z = values.coords.z } or nil,
        societies = societies,
        doors = doors,
        disabled = record.disabled == true,
    }
end

local function folderId()
    local store = editor().Store

    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local id = DB.GenerateId()
    store.SaveFolderRecord({
        id = id, name = FOLDER_LABEL, parentId = nil, permissions = {}, version = 1,
        createdAt = os.time(), updatedAt = os.time(), createdBy = 'system',
    })

    return id
end

local function publish(record, player)
    local we = editor()

    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = tostring(player.source)

    we.Store.SaveNode(record)

    if we.Init and we.Init.Invalidate then
        pcall(we.Init.Invalidate, NODE_TYPE)
    end

    we.Sync.Nodes({ record }, nil, player)
    m.RepublishGroup(record.id)
end

local function recenter(record)
    local doors = record.values.doors or {}

    if #doors == 0 then
        return
    end

    local x, y, z = 0.0, 0.0, 0.0

    for _, door in ipairs(doors) do
        x, y, z = x + door.object.coords.x, y + door.object.coords.y, z + door.object.coords.z
    end

    record.values.coords = { x = x / #doors, y = y / #doors, z = z / #doors }
end

local function getRecord(nodeId)
    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]
    return record and record.nodeType == NODE_TYPE and record or nil
end

m:OnNetCb('doors:admin:list', function(playerId, reply)
    if not allowed(playerId) then
        return reply(DENIED)
    end

    local names = societiesIndex()
    local list = {}

    for _, record in pairs(editor().Store.nodes) do
        if record.nodeType == NODE_TYPE then
            list[#list + 1] = entryOf(record, names)
        end
    end

    reply(nil, list)
end)

m:OnNetCb('doors:admin:societies', function(playerId, reply)
    if not allowed(playerId) then
        return reply(DENIED)
    end

    local list = {}

    for id, name in pairs(societiesIndex()) do
        list[#list + 1] = { id = id, name = name }
    end

    table.sort(list, function(a, b)
        return tostring(a.name):lower() < tostring(b.name):lower()
    end)

    reply(nil, list)
end)

m:OnNetCb('doors:admin:create', function(playerId, reply, position, label)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local coords = positionOf(player, position)

    if not coords then
        return reply('Position invalide')
    end

    label = type(label) == 'string' and label:gsub('^%s+', ''):gsub('%s+$', '') or ''
    label = (label ~= '' and #label <= 64) and label or 'Portes'

    local record = {
        id = DB.GenerateId(),
        nodeType = NODE_TYPE,
        folderId = folderId(),
        label = label,
        disabled = false,
        version = 0,
        values = { name = label, coords = coords, societies = {}, doors = {} },
        createdAt = os.time(),
        createdBy = tostring(player:GetAccountId() or player.source),
    }

    publish(record, player)
    reply(nil, entryOf(record))
end)

local CHANGES = {
    label = function(record, value)
        if type(value) ~= 'string' then
            return 'Nom invalide'
        end

        value = value:gsub('^%s+', ''):gsub('%s+$', '')

        if value == '' or #value > 64 then
            return 'Nom invalide'
        end

        record.label = value
        record.values.name = value
    end,
    coords = function(record, value, player)
        local coords = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        record.values.coords = coords
    end,
    addSociety = function(record, value)
        if type(value) ~= 'string' or value == '' then
            return 'Société invalide'
        end

        local societies = record.values.societies or {}

        for _, id in ipairs(societies) do
            if id == value then
                return 'Déjà ajoutée'
            end
        end

        if #societies >= MAX_SOCIETIES then
            return ('%d sociétés au plus'):format(MAX_SOCIETIES)
        end

        societies[#societies + 1] = value
        record.values.societies = societies
    end,
    removeSociety = function(record, value)
        local societies = record.values.societies or {}

        for i = #societies, 1, -1 do
            if societies[i] == value then
                table.remove(societies, i)
            end
        end

        record.values.societies = societies
    end,
    addDoor = function(record, value, player)
        local object = propOf(player, value)
        local doors = record.values.doors or {}

        if not object then
            return 'Porte invalide (regarde-la de plus près)'
        end

        if #doors >= MAX_DOORS then
            return ('%d portes au plus'):format(MAX_DOORS)
        end

        for _, door in ipairs(doors) do
            local c = door.object.coords
            if door.object.model == object.model and #(vector3(c.x, c.y, c.z) - vector3(object.coords.x, object.coords.y, object.coords.z)) < 0.5 then
                return 'Cette porte est déjà dans le groupe'
            end
        end

        doors[#doors + 1] = {
            type = tonumber(value.type) or m.DoorTypes.DOOR,
            defaultLocked = true,
            autoLock = false,
            object = object,
        }

        record.values.doors = doors

        if #doors == 1 or not record.values.coords then
            recenter(record)
        end
    end,
}

local DOOR_CHANGES = {
    secondary = function(door, value, player)
        if value == false then
            door.secondaryObject = nil
            return nil, true
        end

        local object = propOf(player, value)

        if not object then
            return 'Battant invalide (regarde-le de plus près)'
        end

        door.secondaryObject = object
        return nil, true
    end,
    type = function(door, value)
        value = tonumber(value)

        if not value or not m:CFG().DoorTypesInfo[value] then
            return 'Type invalide'
        end

        door.type = value
    end,
    defaultLocked = function(door, value)
        door.defaultLocked = value == true
        return nil, 'reset'
    end,
    autoLock = function(door, value)
        door.autoLock = value == true
    end,
    keypad = function(door, value)
        value = value ~= nil and tostring(value) or ''

        if value ~= '' and not value:match('^%d%d?%d?%d?%d?%d?$') then
            return 'Code : 1 à 6 chiffres'
        end

        door.keypad = value ~= '' and value or nil

        if not door.keypad then
            door.keypadPosition = nil
        end
    end,
    keypadPosition = function(door, value, player)
        if value == false then
            door.keypadPosition = nil
            return
        end

        local position = positionOf(player, value, true)

        if not position then
            return 'Position invalide'
        end

        door.keypadPosition = position
    end,
    unbreakable = function(door, value)
        door.unbreakable = value == true or nil
    end,
    repairDelay = function(door, value)
        value = tonumber(value)
        door.breachRepairDelay = value and value >= 1 and math.floor(value) or nil
    end,
}

m:OnNetCb('doors:admin:update', function(playerId, reply, nodeId, field, value)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = getRecord(nodeId)
    local change = type(field) == 'string' and CHANGES[field]

    if not record then
        return reply('Groupe introuvable')
    end

    if not change then
        return reply('Modification inconnue')
    end

    record.values = record.values or {}

    local err = change(record, value, player)

    if err then
        return reply(err)
    end

    publish(record, player)
    m.RefreshDoorStates()
    reply(nil, entryOf(record))
end)

m:OnNetCb('doors:admin:updateDoor', function(playerId, reply, nodeId, doorIdx, field, value)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = getRecord(nodeId)
    local doors = record and record.values and record.values.doors
    local door = doors and doors[tonumber(doorIdx) or -1]

    if not door then
        return reply('Porte introuvable')
    end

    doorIdx = tonumber(doorIdx)

    if field == 'remove' then
        table.remove(doors, doorIdx)
        publish(record, player)
        m.ForgetGroupStates(record.id)
        return reply(nil, entryOf(record))
    end

    if field == 'toggle' then
        local state = m.GetDoorState(record.id, doorIdx)

        if state and state.broken then
            m.RepairDoor(record.id, doorIdx)
        elseif state then
            m.SetDoorLocked(record.id, doorIdx, not state.locked)
        end

        return reply(nil, entryOf(record))
    end

    local change = type(field) == 'string' and DOOR_CHANGES[field]

    if not change then
        return reply('Modification inconnue')
    end

    local err, after = change(door, value, player, record)

    if err then
        return reply(err)
    end

    publish(record, player)

    if after == 'reset' then
        m.ResetDoorState(record.id, doorIdx)
    elseif after then
        m.ForgetGroupStates(record.id)
    end

    reply(nil, entryOf(record))
end)

m:OnNetCb('doors:admin:delete', function(playerId, reply, nodeId)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    if not getRecord(nodeId) then
        return reply('Groupe introuvable')
    end

    local ok, err = editor().Nodes.Delete(nodeId, player)

    if not ok then
        return reply(('Suppression refusée (%s)'):format(tostring(err)))
    end

    m.RefreshDoorStates()
    reply(nil)
end)
