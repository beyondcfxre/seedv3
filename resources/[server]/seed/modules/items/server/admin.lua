--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CUSTOM_COLLECTION <const> = 'items_custom'
local OVERRIDES_COLLECTION <const> = 'items_overrides'
local PERMISSION <const> = 'create_items'
local MAX_NAME_LENGTH <const> = 50

local ERRORS <const> = {
    GENERIC = 0x1,
    NAME_TAKEN = 0x2,
    INVALID_NAME = 0x3,
    INVALID_LABEL = 0x4,
    INVALID_WEIGHT = 0x5,
    INVALID_CATEGORY = 0x6,
    NOT_FOUND = 0x7,
}

local ALLOWED_CATEGORIES <const> = {
    documents = true,
    consumable = true,
    tool = true,
    other = true,
    weapon = true,
    weapon_clip = true,
    weapon_component = true,
    clothes = true,
    keys = true,
    case = true,
    device = true,
    medic = true,
    material = true,
    valuable = true,
    drug = true,
    liquidity = true,
}

local function canManage(player)
    return player:IsOwner() or player:HasPermission(PERMISSION)
end

local function sanitizeName(name)
    if type(name) ~= 'string' then
        return nil
    end

    name = name:lower():gsub('%s+', '_')

    if #name == 0 or #name > MAX_NAME_LENGTH or not name:match('^[%w_%-]+$') then
        return nil
    end

    return name
end

local function buildOptions(data)
    local label = Utils.ValidateInputString(data.label, { minLength = 1, maxLength = 80 })

    if not label then
        return nil, ERRORS.INVALID_LABEL
    end

    local weight = tonumber(data.weight)

    if not weight or weight <= 0 or weight > 10000 then
        return nil, ERRORS.INVALID_WEIGHT
    end

    local category = data.category

    if not ALLOWED_CATEGORIES[category] then
        return nil, ERRORS.INVALID_CATEGORY
    end

    local options = {
        label = label,
        category = category,
        icon = type(data.icon) == 'string' and data.icon:sub(1, 100) or nil,
        description = type(data.description) == 'string' and data.description:sub(1, 500) or nil,
        weight = weight,
        isUnique = data.isUnique == true,
        limit = math.tointeger(tonumber(data.limit) or 0) or nil,
        canRemove = data.canRemove ~= false,
        isIllegal = data.isIllegal == true,
        preset = math.tointeger(tonumber(data.preset) or 0) or 0,
        isCustomItem = true,
    }

    if options.limit and options.limit <= 0 then
        options.limit = nil
    end

    if data.statuses and type(data.statuses) == 'table' then
        options.statuses = {}

        for statusType, amount in pairs(data.statuses) do
            if type(statusType) == 'string' and type(amount) == 'number' then
                options.statuses[statusType] = amount
            end
        end
    end

    if type(data.healthCooldown) == 'number' and data.healthCooldown > 0 then
        options.healthCooldown = math.floor(data.healthCooldown)
    end

    if type(data.consumableAnimPreset) == 'number' then
        options.consumableAnimPreset = data.consumableAnimPreset
    end

    if type(data.consumableAnim) == 'table' then
        options.consumableAnim = data.consumableAnim
    end

    if type(data.weaponRepair) == 'number' and data.weaponRepair >= 1 and data.weaponRepair <= 100 then
        options.weaponRepair = math.floor(data.weaponRepair)
    end

    if type(data.objectModelKey) == 'string' and data.objectModelKey ~= '' then
        options.objectModelKey = data.objectModelKey
        options.objectModel = GetHashKey(data.objectModelKey)
    end

    if type(data.handPlacement) == 'table' then
        options.handPlacement = data.handPlacement
    end

    return options
end

local function syncItems(player)
    local items = {}

    for _, item in pairs(SEED.Items) do
        items[#items + 1] = item:GetClientData()
    end

    m:EmitClient('admin:sendItems', player.source, items)
end

local function broadcastItem(item)
    for playerId in pairs(SEED.GetPlayers()) do
        SEED.EmitClient('data:items', playerId, item:GetClientData(), item.name)
    end
end

m:OnNet('admin:getItems', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and canManage(player) then
        syncItems(player)
    end
end)

m:OnNetCb('admin:createItem', function(playerId, reply, data)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) or type(data) ~= 'table' then
        return reply(ERRORS.GENERIC)
    end

    local name = sanitizeName(data.name)

    if not name then
        return reply(ERRORS.INVALID_NAME)
    end

    if SEED.GetItem(name) then
        return reply(ERRORS.NAME_TAKEN)
    end

    local options, errorCode = buildOptions(data)

    if not options then
        return reply(errorCode)
    end

    local item = SEED.RegisterItem(name, options.label, options)

    DB.Set(CUSTOM_COLLECTION, name, {
        name = name,
        options = options,
        createdBy = player:GetCharacterId(),
        createdAt = os.time(),
    })

    broadcastItem(item)
    S.Log(player, 'items.admin.created', '${actor} a créé l’objet ${name}', { name = name })
    m:EmitClient('admin:invalidateItemsCache', playerId)

    reply(nil)
end)

m:OnNetCb('admin:editItem', function(playerId, reply, data)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) or type(data) ~= 'table' then
        return reply(ERRORS.GENERIC)
    end

    local name = sanitizeName(data.originalName or data.name)

    if not name then
        return reply(ERRORS.INVALID_NAME)
    end

    local item = SEED.GetItem(name)

    if not item then
        return reply(ERRORS.NOT_FOUND)
    end

    local options, errorCode = buildOptions(data)

    if not options then
        return reply(errorCode)
    end

    options.label = options.label or item.label

    if not item.isCustomItem then
        SEED.BackupItem(item)

        DB.Set(OVERRIDES_COLLECTION, name, {
            name = name,
            options = options,
            updatedAt = os.time(),
        })
    end

    item:Update(options)
    broadcastItem(item)
    S.Log(player, 'items.admin.updated', '${actor} a modifié l’objet ${name}', { name = name })
    m:EmitClient('admin:invalidateItemsCache', playerId)

    reply(nil)
end)

m:OnNetCb('admin:deleteAdditionalItem', function(playerId, reply, name)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(ERRORS.GENERIC)
    end

    name = sanitizeName(name)

    if not name then
        return reply(ERRORS.INVALID_NAME)
    end

    local item = SEED.GetItem(name)

    if not item then
        return reply(ERRORS.NOT_FOUND)
    end

    if DB.Get(CUSTOM_COLLECTION, name) then
        SEED.RemoveItem(name)
        DB.Delete(CUSTOM_COLLECTION, name)

        for playerId2 in pairs(SEED.GetPlayers()) do
            m:EmitClient('admin:invalidateItemsCache', playerId2)
        end

        S.Log(player, 'items.admin.deleted', '${actor} a supprimé l’objet ${name}', { name = name })
        return reply(nil)
    end

    local restored = SEED.RestoreItem(name)

    DB.Delete(OVERRIDES_COLLECTION, name)

    m:EmitClient('admin:invalidateItemsCache', playerId)

    if not restored then
        return reply(ERRORS.GENERIC)
    end

    broadcastItem(item)
    reply(nil, item:GetClientData())
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    local customItems = DB.All(CUSTOM_COLLECTION)

    for name, document in pairs(customItems) do
        if not SEED.GetItem(name) and type(document.options) == 'table' then
            SEED.RegisterItem(name, document.options.label or name, document.options)
        end
    end

    local overrides = DB.All(OVERRIDES_COLLECTION)

    for name, document in pairs(overrides) do
        local item = SEED.GetItem(name)

        if item and type(document.options) == 'table' then
            item:Update(document.options)
        end
    end

    IO.Debug(('items admin: %d custom items restored'):format(Utils.Table.Length(customItems)))
end)
