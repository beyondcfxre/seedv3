local m = Modules.Get('environment')

if not m then
    return
end

local NODE_TYPE <const> = 'safezones'
local FOLDER_LABEL <const> = 'Zones safe'
local MAX_POSITION_GAP <const> = 15.0
local MIN_RANGE <const> = 2.0
local MAX_RANGE <const> = 500.0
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

local function positionOf(player, sent)
    if type(sent) ~= 'table' or type(sent.x) ~= 'number' or type(sent.y) ~= 'number' or type(sent.z) ~= 'number' then
        return nil
    end

    local ped = GetPlayerPed(player.source)
    local real = ped ~= 0 and GetEntityCoords(ped) or nil

    if real and #(real - vector3(sent.x, sent.y, sent.z)) > MAX_POSITION_GAP then
        return nil
    end

    return { x = sent.x + 0.0, y = sent.y + 0.0, z = sent.z + 0.0 }
end

local function entryOf(record)
    local values = record.values or {}
    local coords = values.coords or {}

    return {
        id = record.id,
        label = record.label or 'Zone safe',
        coords = coords.x and { x = coords.x, y = coords.y, z = coords.z } or nil,
        range = tonumber(values.range) or 50.0,
        active = values.active ~= false,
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
    we.Sync.Nodes({ record }, nil, player)

    if record.disabled or record.values.active == false then
        m.UnregisterSafezone('editor:' .. record.id)
    elseif record.values.coords then
        m.RegisterSafezone('editor:' .. record.id, record.values.coords, (tonumber(record.values.range) or 50.0) + 0.0, record.label)
    end
end

m:OnNetCb('safezones:admin:list', function(playerId, reply)
    if not allowed(playerId) then
        return reply(DENIED)
    end

    local list = {}

    for _, record in ipairs(editor().Store.GetNodesOfType(NODE_TYPE) or {}) do
        list[#list + 1] = entryOf(record)
    end

    reply(nil, list)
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
    end,
    coords = function(record, value, player)
        local coords = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        record.values.coords = coords
    end,
    range = function(record, value)
        value = tonumber(value)

        if not value or value < MIN_RANGE or value > MAX_RANGE then
            return ('Rayon entre %d et %d m'):format(MIN_RANGE, MAX_RANGE)
        end

        record.values.range = value + 0.0
    end,
    active = function(record, value)
        record.values.active = value == true
    end,
}

m:OnNetCb('safezones:admin:update', function(playerId, reply, nodeId, field, value)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]
    local change = type(field) == 'string' and CHANGES[field]

    if not record or record.nodeType ~= NODE_TYPE then
        return reply('Zone introuvable')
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
    reply(nil, entryOf(record))
end)

m:OnNetCb('safezones:admin:create', function(playerId, reply, position, range, label)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local coords = positionOf(player, position)
    range = tonumber(range) or 30.0

    if not coords then
        return reply('Position invalide')
    end

    if range < MIN_RANGE or range > MAX_RANGE then
        return reply(('Rayon entre %d et %d m'):format(MIN_RANGE, MAX_RANGE))
    end

    label = type(label) == 'string' and label:gsub('^%s+', ''):gsub('%s+$', '') or ''

    local record = {
        id = DB.GenerateId(),
        nodeType = NODE_TYPE,
        folderId = folderId(),
        label = (label ~= '' and #label <= 64) and label or 'Zone safe',
        disabled = false,
        version = 0,
        values = { coords = coords, range = range + 0.0, active = true },
        createdAt = os.time(),
        createdBy = tostring(player:GetAccountId() or player.source),
    }

    publish(record, player)
    reply(nil, entryOf(record))
end)

m:OnNetCb('safezones:admin:delete', function(playerId, reply, nodeId)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]

    if not record or record.nodeType ~= NODE_TYPE then
        return reply('Zone introuvable')
    end

    local ok, err = editor().Nodes.Delete(nodeId, player)

    if not ok then
        return reply(('Suppression refusée (%s)'):format(tostring(err)))
    end

    m.UnregisterSafezone('editor:' .. nodeId)
    reply(nil)
end)
