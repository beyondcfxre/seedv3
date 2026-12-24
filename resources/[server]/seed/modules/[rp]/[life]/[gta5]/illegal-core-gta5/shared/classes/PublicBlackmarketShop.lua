--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-core-gta5')

local worldEditorMod = Modules.Get('world-editor')

local clothesShopsMod = Modules.Get('clothes-shops-gta5')

local PublicBlackmarketShop = Class.Define('PublicBlackmarketShop', { extends = clothesShopsMod.PublicClothesShop, manual = true })

function PublicBlackmarketShop.GetEditorFields()
    local fields = {}

    for _, field in ipairs(clothesShopsMod.PublicClothesShop.GetEditorFields()) do
        if field.name ~= 'brand' then
            fields[#fields + 1] = field
        end
    end

    fields[#fields + 1] = {
        name = 'crew',
        label = 'editor_label_allowed_crew',
        type = 'crew',
        optional = true,
    }

    return fields
end

function PublicBlackmarketShop.GetEditorProperties()
    return {
        label = i18n('black_market'),
        icon = 'storefront',
        description = i18n('node_type_blackmarket_shops_description')
    }
end

m.PublicBlackmarketShop = PublicBlackmarketShop
worldEditorMod.RegisterNodeType('blackmarket-shops', PublicBlackmarketShop)
