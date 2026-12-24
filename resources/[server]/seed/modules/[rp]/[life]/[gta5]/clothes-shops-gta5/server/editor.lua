--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('clothes-shops-gta5')

if not m then
    return
end

local CFG = m:CFG()

local NODE_TYPE <const> = 'clothes-shops'
local FOLDER_LABEL <const> = 'Magasins de vêtements'
local FLAG_COLLECTION <const> = 'clothes_catalog'
local FLAG_ID <const> = 'defaultShopsSeeded'
local SAME_SPOT_DISTANCE <const> = 3.0

local SELLER_MODELS <const> = {
    [m.ShopBrands.BINCO] = 's_f_y_shop_mid',
    [m.ShopBrands.SUBURBAN] = 'a_f_y_hipster_02',
    [m.ShopBrands.PONSONBYS] = 's_f_m_shop_high',
    [m.ShopBrands.DISCOUNT] = 's_f_y_shop_low',
    [m.ShopBrands.MASK] = 's_m_y_shop_mask',
    [m.ShopBrands.CAYO_PERICO] = 'a_f_m_ktown_01',
    [m.ShopBrands.JEWELRY] = 's_f_m_shop_high',
}

local function xyz(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
end

local function xyzw(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = (v.w or 0.0) + 0.0 }
end

local function ensureFolder(store)
    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local record = {
        id = DB.GenerateId(),
        name = FOLDER_LABEL,
        parentId = nil,
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
    }

    store.SaveFolderRecord(record)
    return record.id
end

local function existingSpots(store)
    local spots = {}

    for _, record in ipairs(store.GetNodesOfType(NODE_TYPE) or {}) do
        local coords = record.values and record.values.coords

        if type(coords) == 'table' and coords.x then
            spots[#spots + 1] = vector3(coords.x, coords.y, coords.z)
        end
    end

    return spots
end

local function isTaken(spots, coords)
    for i = 1, #spots do
        if #(spots[i] - coords) < SAME_SPOT_DISTANCE then
            return true
        end
    end

    return false
end

local function npcValues(spot, name)
    local brandInfo = CFG.ShopBrandsInfo and CFG.ShopBrandsInfo[spot.brand] or {}
    local model = brandInfo.sellerNpcModels and brandInfo.sellerNpcModels[1]
        or GetHashKey(SELLER_MODELS[spot.brand] or 's_f_y_shop_mid')

    return {
        model = model & 0xFFFFFFFF,
        coords = xyzw(spot.npcCoords),
        name = name,
    }
end

local function shopValues(spot)
    local brandInfo = CFG.ShopBrandsInfo and CFG.ShopBrandsInfo[spot.brand] or {}
    local name = brandInfo.name or 'Vêtements'

    local values = {
        brand = spot.brand,
        coords = xyz(spot.coords),
        radius = spot.radius or 3.0,
        npc = npcValues(spot, name),
    }

    if brandInfo.blip then
        values.blip = {
            coords = xyz(spot.coords),
            sprite = brandInfo.blip.sprite or 73,
            label = brandInfo.blip.name or name,
            scale = 0.7,
            colour = 0,
            alpha = 255,
            display = 4,
            shortRange = true,
        }
    end

    return values, name
end

local function serialize(store, values)
    if not store.SerializeValues then
        return values
    end

    local ok, serialized = store.SerializeValues(NODE_TYPE, values, true)

    if not ok or type(serialized) ~= 'table' then
        return values
    end

    serialized.npc = serialized.npc or values.npc
    return serialized
end

local function spotAt(coords)
    for _, spot in ipairs(CFG.ShopSpots or {}) do
        if spot.coords and spot.npcCoords and #(spot.coords - coords) < SAME_SPOT_DISTANCE then
            return spot
        end
    end

    return nil
end

local function repair(store)
    local repaired = 0

    for _, record in ipairs(store.GetNodesOfType(NODE_TYPE) or {}) do
        local values = record.values
        local coords = type(values) == 'table' and values.coords

        if type(values) == 'table' and values.npc == nil and type(coords) == 'table' and coords.x then
            local spot = spotAt(vector3(coords.x, coords.y, coords.z))

            if spot then
                values.npc = serialize(store, { brand = spot.brand, coords = coords, npc = npcValues(spot, record.label) }).npc
                record.version = (record.version or 1) + 1
                record.updatedAt = os.time()
                store.SaveNode(record)
                repaired = repaired + 1
            end
        end
    end

    return repaired
end

local function seed()
    local editor = Modules.Get('world-editor')
    local store = editor and editor.Store

    if not store or not store.ready or not DB or not DB.IsReady() then
        return false
    end

    local repaired = repair(store)

    if repaired > 0 then
        if editor.Init and editor.Init.Invalidate then
            editor.Init.Invalidate(NODE_TYPE)
        end

        IO.Info(('clothes-shops-gta5: %d clothes shop(s) got their seller back'):format(repaired))
    end

    if DB.Get(FLAG_COLLECTION, FLAG_ID) then
        return true
    end

    local spots = existingSpots(store)
    local folderId = nil
    local added = 0

    for _, spot in ipairs(CFG.ShopSpots or {}) do
        if spot.coords and spot.npcCoords and spot.brand and not isTaken(spots, spot.coords) then
            local values, name = shopValues(spot)
            values = serialize(store, values)

            folderId = folderId or ensureFolder(store)

            store.SaveNode({
                id = DB.GenerateId(),
                nodeType = NODE_TYPE,
                folderId = folderId,
                label = name,
                disabled = false,
                version = 1,
                values = values,
                createdAt = os.time(),
                updatedAt = os.time(),
                createdBy = 'system',
                lastActor = 'system',
            })

            spots[#spots + 1] = spot.coords
            added = added + 1
        end
    end

    DB.Set(FLAG_COLLECTION, FLAG_ID, { id = FLAG_ID, at = os.time(), added = added })

    if added > 0 then
        if editor.Init and editor.Init.Invalidate then
            editor.Init.Invalidate(NODE_TYPE)
        end

        IO.Info(('clothes-shops-gta5: %d default clothes shop(s) added to the world editor'):format(added))
    end

    return true
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local ok, done = pcall(seed)

        if not ok then
            IO.Warn(('clothes-shops-gta5: default shops not added: %s'):format(tostring(done)))
            return
        end

        if done then
            return
        end

        Wait(500)
    end
end)
