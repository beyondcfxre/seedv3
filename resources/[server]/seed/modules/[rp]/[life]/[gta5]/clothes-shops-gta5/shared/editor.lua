--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local shopBrandsInfo = {}
local settingsReady = false

local function normalizeBrandInfo(brandInfo)
    local info = table.clone(brandInfo)

    if not info.blip or info.blip.sprite == nil then
        info.blip = nil
    end

    if not info.blipInfo or info.blipInfo.dict == nil then
        info.blipInfo = nil
    end

    return info
end

local function indexSettings()
    table.wipe(shopBrandsInfo)

    CFG = m:CFG() or CFG
    for key, brandInfo in pairs(CFG.ShopBrandsInfo or {}) do
        if type(brandInfo) == 'table' then
            local brand = brandInfo.brand

            if brand == nil then
                brand = key
            end

            brand = tonumber(brand) or brand

            if brand ~= nil then
                shopBrandsInfo[brand] = normalizeBrandInfo(brandInfo)
            end
        end
    end

    settingsReady = true
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'ShopBrandsInfo') then
        indexSettings()
    end
end)

indexSettings()

function m.AreSettingsReady()
    return settingsReady
end

function m.GetShopBrandInfo(brand)
    if not next(shopBrandsInfo) then
        indexSettings()
    end

    local info = shopBrandsInfo[tonumber(brand) or brand]

    if not info then
        local keys = {}
        for key in pairs(CFG.ShopBrandsInfo or {}) do
            keys[#keys + 1] = ('%s(%s)'):format(tostring(key), type(key))
        end
        IO.Debug(('clothes-shops-gta5: brand %s unknown, config brands: %s'):format(tostring(brand), table.concat(keys, ', ')))
    end

    return info
end

function m.GetShopBrandsInfo()
    return shopBrandsInfo
end
