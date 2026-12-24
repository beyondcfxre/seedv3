local m = Modules.Get('clothes-shops-gta5')

if not m then
    return
end

local CFG = m:CFG()

local NODE_TYPE <const> = 'clothes-shops'
local FOLDER_LABEL <const> = 'Magasins de vêtements'
local MAX_POSITION_GAP <const> = 15.0
local MIN_RADIUS <const> = 0.5
local MAX_RADIUS <const> = 100.0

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

local function brandInfo(brand)
    return (CFG.ShopBrandsInfo or {})[brand] or {}
end

local function brandLabel(brand)
    for _, option in ipairs(m.ShopBrandsOptions or {}) do
        if option.value == brand then
            return option.label
        end
    end

    return brandInfo(brand).name or tostring(brand)
end

local function isBrand(brand)
    for _, option in ipairs(m.ShopBrandsOptions or {}) do
        if option.value == brand then
            return true
        end
    end

    return false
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

local function blipFor(brand, coords, label)
    local info = brandInfo(brand)

    return {
        coords = xyz(coords),
        sprite = info.blip and info.blip.sprite or 73,
        label = info.blip and info.blip.name or label or 'Magasin de vêtements',
        scale = 0.7,
        colour = 0,
        alpha = 255,
        display = 4,
        shortRange = true,
    }
end

local function sellerModel(brand)
    local models = brandInfo(brand).sellerNpcModels
    local model = models and models[1] or GetHashKey('s_f_y_shop_mid')

    return model & 0xFFFFFFFF
end

local function entryOf(record)
    local values = record.values or {}
    local coords = values.coords or {}
    local npc = values.npc or {}

    return {
        id = record.id,
        label = record.label or brandLabel(values.brand),
        brand = values.brand,
        brandLabel = brandLabel(values.brand),
        coords = coords.x and { x = coords.x, y = coords.y, z = coords.z } or nil,
        npcCoords = npc.coords and { x = npc.coords.x, y = npc.coords.y, z = npc.coords.z, w = npc.coords.w } or nil,
        npcModel = npc.model,
        radius = values.radius or 3.0,
        forceRadius = values.forceRadius == true,
        hasBlip = values.blip ~= nil,
        disabled = record.disabled == true,
    }
end

local function publish(record, player)
    local we = editor()

    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = tostring(player.source)

    we.Store.SaveNode(record)
    we.Sync.Nodes({ record }, nil, player)
end

local function folderId()
    local store = editor().Store

    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    return nil
end

m:OnNetCb('admin:list', function(playerId, reply)
    if not allowed(playerId) then
        return reply('Accès refusé (droits du Studio requis)')
    end

    local list = {}

    for _, record in ipairs(editor().Store.GetNodesOfType(NODE_TYPE) or {}) do
        list[#list + 1] = entryOf(record)
    end

    table.sort(list, function(a, b)
        return tostring(a.label) < tostring(b.label)
    end)

    local brands = {}

    for _, option in ipairs(m.ShopBrandsOptions or {}) do
        brands[#brands + 1] = { value = option.value, label = option.label }
    end

    reply(nil, list, brands)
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
    brand = function(record, value)
        if not isBrand(value) then
            return 'Marque invalide'
        end

        record.values.brand = value

        if record.values.blip then
            record.values.blip = blipFor(value, record.values.blip.coords or record.values.coords, record.label)
        end
    end,
    coords = function(record, value, player)
        local coords = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        record.values.coords = coords

        if record.values.blip then
            record.values.blip.coords = xyz(coords)
        end
    end,
    radius = function(record, value)
        value = tonumber(value)

        if not value or value < MIN_RADIUS or value > MAX_RADIUS then
            return ('Rayon entre %.1f et %d m'):format(MIN_RADIUS, MAX_RADIUS)
        end

        record.values.radius = value + 0.0
    end,
    forceRadius = function(record, value)
        record.values.forceRadius = value == true or nil
    end,
    npcCoords = function(record, value, player)
        local coords, heading = positionOf(player, value)

        if not coords then
            return 'Position invalide'
        end

        local npc = record.values.npc or { model = sellerModel(record.values.brand), name = record.label, props = {} }
        npc.coords = { x = coords.x, y = coords.y, z = coords.z, w = heading + 0.0 }
        record.values.npc = npc
    end,
    npcModel = function(record, value)
        if type(value) ~= 'string' or value == '' then
            return 'Modèle invalide'
        end

        local hash = math.tointeger(tonumber(value)) or GetHashKey(value)

        if not hash or hash == 0 then
            return 'Modèle invalide'
        end

        local npc = record.values.npc

        if not npc then
            return 'Place d\'abord le vendeur'
        end

        npc.model = hash & 0xFFFFFFFF
    end,
    blip = function(record, value)
        if value == true then
            record.values.blip = blipFor(record.values.brand, record.values.coords, record.label)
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
        return reply('Accès refusé (droits du Studio requis)')
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]
    local change = type(field) == 'string' and CHANGES[field]

    if not record or record.nodeType ~= NODE_TYPE then
        return reply('Magasin introuvable')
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

m:OnNetCb('admin:create', function(playerId, reply, brand, position)
    local player = allowed(playerId)

    if not player then
        return reply('Accès refusé (droits du Studio requis)')
    end

    if not isBrand(brand) then
        return reply('Marque invalide')
    end

    local coords, heading = positionOf(player, position)

    if not coords then
        return reply('Position invalide')
    end

    local label = brandInfo(brand).name or brandLabel(brand)
    local record = {
        id = DB.GenerateId(),
        nodeType = NODE_TYPE,
        folderId = folderId() or 'root',
        label = label,
        disabled = false,
        version = 0,
        values = {
            brand = brand,
            coords = coords,
            radius = 8.0,
            npc = {
                model = sellerModel(brand),
                name = label,
                props = {},
                coords = { x = coords.x, y = coords.y, z = coords.z, w = heading + 0.0 },
            },
            blip = blipFor(brand, coords, label),
        },
        createdAt = os.time(),
        createdBy = tostring(player:GetAccountId() or player.source),
    }

    publish(record, player)
    reply(nil, entryOf(record))
end)

m:OnNetCb('admin:delete', function(playerId, reply, nodeId)
    local player = allowed(playerId)

    if not player then
        return reply('Accès refusé (droits du Studio requis)')
    end

    local record = type(nodeId) == 'string' and editor().Store.nodes[nodeId]

    if not record or record.nodeType ~= NODE_TYPE then
        return reply('Magasin introuvable')
    end

    local ok, err = editor().Nodes.Delete(nodeId, player)

    if not ok then
        return reply(('Suppression refusée (%s)'):format(tostring(err)))
    end

    reply(nil)
end)
