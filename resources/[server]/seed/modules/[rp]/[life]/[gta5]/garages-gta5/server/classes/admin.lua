local m = Modules.Get('garages-gta5')

if not m then
    return
end

local CFG = m:CFG()

local KINDS <const> = {
    garages = { folder = 'Garages publics', label = 'Garage' },
    impounds = { folder = 'Fourrières', label = 'Fourrière' },
}

local MAX_POSITION_GAP <const> = 15.0
local MAX_OUT_POINTS <const> = 10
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

local function xyz(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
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

    return xyz(sent), tonumber(sent.w) or (ped ~= 0 and GetEntityHeading(ped)) or 0.0
end

local function validType(kind, value)
    value = math.tointeger(tonumber(value))
    local types = kind == 'impounds' and m.IMPOUNDS_TYPES or m.GARAGES_TYPES

    for _, v in pairs(types) do
        if v == value then
            return value
        end
    end

    return nil
end

local function blipFor(kind, nodeType, onlyHelicopter, coords, label)
    local info

    if kind == 'impounds' then
        info = nodeType == 2 and CFG.BoatImpoundBlip or nodeType == 3 and CFG.AircraftImpoundBlip or CFG.ImpoundBlip
    else
        info = nodeType == 2 and CFG.BoatBlip or nodeType == 3 and (onlyHelicopter and CFG.HelicopterBlip or CFG.AircraftBlip) or CFG.Blip
    end

    return {
        coords = xyz(coords),
        sprite = info and info.sprite or (kind == 'impounds' and 67 or 50),
        label = info and info.name or label,
        scale = 0.7,
        colour = kind == 'impounds' and 17 or 3,
        alpha = 255,
        display = 4,
        shortRange = true,
    }
end

local function npcModel(kind, nodeType)
    if kind == 'impounds' then
        return GetHashKey('a_m_m_salton_01') & 0xFFFFFFFF
    end

    return GetHashKey(nodeType == 2 and 's_m_y_baywatch_01' or nodeType == 3 and 's_m_y_airworker' or 's_m_y_valet_01') & 0xFFFFFFFF
end

local function squareAround(c, half)
    return {
        { x = c.x - half, y = c.y - half, z = c.z + 0.0 },
        { x = c.x + half, y = c.y - half, z = c.z + 0.0 },
        { x = c.x + half, y = c.y + half, z = c.z + 0.0 },
        { x = c.x - half, y = c.y + half, z = c.z + 0.0 },
    }
end

local function entryOf(record)
    local values = record.values or {}
    local npc = values.npc or {}
    local outs = {}

    for i, out in ipairs(values.outCoords or {}) do
        outs[i] = { x = out.x, y = out.y, z = out.z, w = out.w }
    end

    return {
        id = record.id,
        kind = record.nodeType,
        label = record.label or KINDS[record.nodeType].label,
        type = values.type or 1,
        onlyHelicopter = values.onlyHelicopter == true,
        isCayo = values.isCayo == true,
        npcCoords = npc.coords and { x = npc.coords.x, y = npc.coords.y, z = npc.coords.z, w = npc.coords.w } or nil,
        npcModel = npc.model,
        outCoords = outs,
        parkingPoints = #(values.parkingZone or {}),
        hasBlip = values.blip ~= nil,
        disabled = record.disabled == true,
    }
end

local function folderId(kind)
    local we = editor()
    local store = we.Store

    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == KINDS[kind].folder then
            return folder.id or id
        end
    end

    local id = DB.GenerateId()
    store.SaveFolderRecord({
        id = id, name = KINDS[kind].folder, parentId = nil, permissions = {}, version = 1,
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
end

local function refreshBlip(record)
    local values = record.values

    if values.blip then
        local center = values.npc and values.npc.coords or (values.outCoords and values.outCoords[1])

        if center then
            values.blip = blipFor(record.nodeType, values.type, values.onlyHelicopter, center, record.label)
        end
    end
end

m:OnNetCb('admin:list', function(playerId, reply)
    if not allowed(playerId) then
        return reply(DENIED)
    end

    local list = {}

    for kind in pairs(KINDS) do
        for _, record in ipairs(editor().Store.GetNodesOfType(kind) or {}) do
            list[#list + 1] = entryOf(record)
        end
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
    type = function(record, value)
        local nodeType = validType(record.nodeType, value)

        if not nodeType then
            return 'Type invalide'
        end

        record.values.type = nodeType

        if record.values.npc then
            record.values.npc.model = npcModel(record.nodeType, nodeType)
        end

        refreshBlip(record)
    end,
    onlyHelicopter = function(record, value)
        if record.nodeType ~= 'garages' then
            return 'Réservé aux garages'
        end

        record.values.onlyHelicopter = value == true or nil
        refreshBlip(record)
    end,
    isCayo = function(record, value)
        record.values.isCayo = value == true or nil
    end,
    npcCoords = function(record, value, player)
        local coords, heading = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        local npc = record.values.npc or { model = npcModel(record.nodeType, record.values.type), name = KINDS[record.nodeType].label, props = {} }
        npc.coords = { x = coords.x, y = coords.y, z = coords.z - 1.0, w = heading + 0.0 }
        record.values.npc = npc
        refreshBlip(record)
    end,
    npcModel = function(record, value)
        if type(value) ~= 'string' or value == '' then
            return 'Modèle invalide'
        end

        local hash = math.tointeger(tonumber(value)) or GetHashKey(value)

        if not hash or hash == 0 then
            return 'Modèle invalide'
        end

        if not record.values.npc then
            return 'Place d\'abord le PNJ'
        end

        record.values.npc.model = hash & 0xFFFFFFFF
    end,
    addOut = function(record, value, player)
        local coords, heading = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        record.values.outCoords = record.values.outCoords or {}

        if #record.values.outCoords >= MAX_OUT_POINTS then
            return ('%d points de sortie au maximum'):format(MAX_OUT_POINTS)
        end

        local out = { x = coords.x, y = coords.y, z = coords.z, w = heading + 0.0 }
        record.values.outCoords[#record.values.outCoords + 1] = out

        if record.nodeType == 'garages' and not record.values.vehiclePreviewCoords then
            record.values.vehiclePreviewCoords = out
        end
    end,
    clearOuts = function(record)
        record.values.outCoords = {}
    end,
    previewCoords = function(record, value, player)
        if record.nodeType ~= 'garages' then
            return 'Réservé aux garages'
        end

        local coords, heading = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        record.values.vehiclePreviewCoords = { x = coords.x, y = coords.y, z = coords.z, w = heading + 0.0 }
    end,
    parking = function(record, value, player)
        if record.nodeType ~= 'garages' then
            return 'Réservé aux garages'
        end

        local half = tonumber(type(value) == 'table' and value.size)
        local coords = positionOf(player, value)

        if not coords or not half or half < 2 or half > 50 then
            return 'Taille entre 2 et 50 m'
        end

        record.values.parkingZone = squareAround(coords, half + 0.0)
    end,
    blip = function(record, value)
        if value == true then
            local center = record.values.npc and record.values.npc.coords or (record.values.outCoords and record.values.outCoords[1])

            if not center then
                return 'Place d\'abord le PNJ'
            end

            record.values.blip = blipFor(record.nodeType, record.values.type, record.values.onlyHelicopter, center, record.label)
        else
            record.values.blip = nil
        end
    end,
    disabled = function(record, value)
        record.disabled = value == true
    end,
}

m:OnNetCb('admin:update', function(playerId, reply, nodeId, field, value)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]
    local change = type(field) == 'string' and CHANGES[field]

    if not record or not KINDS[record.nodeType] then
        return reply('Introuvable')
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

m:OnNetCb('admin:create', function(playerId, reply, kind, nodeType, position)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    if not KINDS[kind] then
        return reply('Type invalide')
    end

    nodeType = validType(kind, nodeType)

    if not nodeType then
        return reply('Type de véhicule invalide')
    end

    local coords, heading = positionOf(player, position)

    if not coords then
        return reply('Position invalide')
    end

    local rad = math.rad(heading)
    local out = { x = coords.x - math.sin(rad) * 6.0, y = coords.y + math.cos(rad) * 6.0, z = coords.z, w = heading + 0.0 }
    local label = ('%s %s'):format(KINDS[kind].label, ({ 'voiture', 'bateau', 'aérien' })[nodeType] or '')

    local values = {
        npc = {
            model = npcModel(kind, nodeType),
            name = KINDS[kind].label,
            props = {},
            coords = { x = coords.x, y = coords.y, z = coords.z - 1.0, w = heading + 0.0 },
        },
        type = nodeType,
        outCoords = { out },
        blip = blipFor(kind, nodeType, false, coords, label),
    }

    if kind == 'garages' then
        values.vehiclePreviewCoords = out
        values.parkingZone = squareAround(out, nodeType == 1 and 8.0 or 12.0)
    end

    local record = {
        id = DB.GenerateId(),
        nodeType = kind,
        folderId = folderId(kind),
        label = label,
        disabled = false,
        version = 0,
        values = values,
        createdAt = os.time(),
        createdBy = tostring(player:GetAccountId() or player.source),
    }

    publish(record, player)
    reply(nil, entryOf(record))
end)

m:OnNetCb('admin:delete', function(playerId, reply, nodeId)
    local player = allowed(playerId)

    if not player then
        return reply(DENIED)
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]

    if not record or not KINDS[record.nodeType] then
        return reply('Introuvable')
    end

    local ok, err = editor().Nodes.Delete(nodeId, player)

    if not ok then
        return reply(('Suppression refusée (%s)'):format(tostring(err)))
    end

    reply(nil)
end)
