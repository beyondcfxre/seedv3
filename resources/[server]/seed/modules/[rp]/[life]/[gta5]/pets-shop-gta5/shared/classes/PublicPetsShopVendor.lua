--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-shop-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPetsShopVendor = Class.Define('PublicPetsShopVendor', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPetsShopVendor.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'breeder',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'petsToSell',
            label = 'editor_label_animals_for_sale',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                {
                    name = 'pet',
                    label = 'editor_label_animal',
                    type = 'petsShopPet',
                },
                {
                    name = 'coords',
                    label = 'editor_label_display_position',
                    type = 'vector4',
                },
            },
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

function PublicPetsShopVendor.GetEditorProperties()
    return {
        label = i18n('breeder'),
        icon = 'storefront',
        description = i18n('node_type_pets_shop_vendors_description')
    }
end

m.PublicPetsShopVendor = PublicPetsShopVendor
worldEditorMod.RegisterNodeType('pets-shop-vendors', PublicPetsShopVendor)
