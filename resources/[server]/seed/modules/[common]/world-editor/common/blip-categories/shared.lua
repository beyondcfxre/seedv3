--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldBlipCategory = Class.Define('WorldBlipCategory', { extends = m.WorldNode, manual = true })

function WorldBlipCategory.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'editor_label_category_name',
            type = 'string'
        },
        {
            name = 'icon',
            label = 'icon',
            type = 'lucideIcon',
            default = 'MapPin'
        }
    }
end

function WorldBlipCategory.GetEditorProperties()
    return {
        label = i18n('blip_category'),
        icon = 'category',
        description = i18n('node_type_blip_categories_description')
    }
end

m.WorldBlipCategory = WorldBlipCategory
m.RegisterNodeType('blip-categories', WorldBlipCategory)
