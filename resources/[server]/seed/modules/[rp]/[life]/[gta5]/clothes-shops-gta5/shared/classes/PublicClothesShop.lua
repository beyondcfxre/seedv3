--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicClothesShop = Class.Define('PublicClothesShop', { extends = worldEditorMod.WorldNode, manual = true })

function PublicClothesShop.GetEditorFields()
    return {
        {
            name = 'brand',
            label = 'editor_label_brand',
            type = 'number',
            options = m.ShopBrandsOptions,
        },
        {
            name = 'npc',
            label = 'editor_label_seller_npc',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'coords',
            label = 'editor_label_zone_center',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'radius',
            label = 'editor_label_zone_radius',
            type = 'number',
            optional = true,
            default = 3.0,
        },
        {
            name = 'forceRadius',
            label = 'editor_label_force_radius',
            help = 'editor_help_force_radius',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
    }
end

function PublicClothesShop.GetEditorMarkers(values)
    return {
        { type = 'cylinder', coords = values.coords, radius = values.radius or 3.0 },
    }
end

function PublicClothesShop.GetEditorProperties()
    return {
        label = i18n('node_type_clothes_shops_label'),
        icon = 'checkroom',
        description = i18n('node_type_clothes_shops_description')
    }
end

m.PublicClothesShop = PublicClothesShop
worldEditorMod.RegisterNodeType('clothes-shops', PublicClothesShop)
