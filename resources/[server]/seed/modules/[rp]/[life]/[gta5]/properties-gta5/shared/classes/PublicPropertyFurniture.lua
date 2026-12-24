--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('properties-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPropertyFurniture = Class.Define('PublicPropertyFurniture', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPropertyFurniture.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'editor_label_category_name',
            type = 'string',
        },
        {
            name = 'items',
            label = 'furniture',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'object',
                    label = 'object',
                    type = 'objectModel',
                },
                {
                    name = 'label',
                    label = 'editor_label_display_name',
                    type = 'string',
                },
                {
                    name = 'price',
                    label = 'layouts.words.price',
                    type = 'number',
                    min = 0,
                },
            },
        },
    }
end

function PublicPropertyFurniture.GetEditorProperties()
    return {
        label = i18n('node_type_property_furnitures_label'),
        icon = 'chair',
        description = i18n('node_type_property_furnitures_description')
    }
end

m.PublicPropertyFurniture = PublicPropertyFurniture
worldEditorMod.RegisterNodeType('property-furnitures', PublicPropertyFurniture)