--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-market-gta5')

local worldEditorMod = Modules.Get('world-editor')

local presetOptions = {}
for name, value in pairs(m.Presets) do
    presetOptions[#presetOptions + 1] = { label = m.PresetsLabels[value] or name, value = value }
end

local CHEMIST_OUTFIT_LABELS <const> = { 'Blanche', 'Noire', 'Jaune', 'Bleue' }
local chemistIndexOptions = {}
for i = 1, #CHEMIST_OUTFIT_LABELS do
    chemistIndexOptions[i] = { label = CHEMIST_OUTFIT_LABELS[i], value = i }
end

local PublicMarketProduct = Class.Define('PublicMarketProduct', { extends = worldEditorMod.WorldNode, manual = true })

function PublicMarketProduct.GetEditorFields()
    return {
        { name = 'itemId', label = 'editor_label_item', type = 'item' },
        { name = 'price', label = 'editor_label_price_usd', type = 'number', min = 1 },
        { name = 'description', label = 'description', type = 'string' },
        { name = 'preset', label = 'preset', type = 'number', options = presetOptions },
        { name = 'chemistIndex', label = 'editor_label_color_chemist_outfit', type = 'number', optional = true, options = chemistIndexOptions },
    }
end

function PublicMarketProduct.GetEditorProperties()
    return {
        label = i18n('node_type_illegal_market_products_label'),
        icon = 'inventory_2',
        description = i18n('node_type_illegal_market_products_description')
    }
end

m.PublicMarketProduct = PublicMarketProduct
worldEditorMod.RegisterNodeType('illegal-market-products', PublicMarketProduct)
