--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local DeliveryCatalog = Class.Define('DeliveryCatalog', { extends = worldEditorMod.WorldNode, manual = true })

function DeliveryCatalog.GetEditorFields()
    return {
        {
            name = 'category',
            label = 'editor_label_delivery_category',
            help = 'editor_help_delivery_category',
            type = 'string',
            optional = true,
        },
        {
            name = 'societies',
            label = 'editor_label_delivery_catalog_companies',
            help = 'editor_help_delivery_catalog_companies',
            type = 'society',
            isArray = true,
            optional = true,
        },
        {
            name = 'items',
            label = 'editor_label_delivery_catalog_items',
            type = 'group',
            isArray = true,
            fields = {
                {
                    name = 'name',
                    label = 'editor_label_item_name',
                    type = 'item',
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

function DeliveryCatalog.GetEditorProperties()
    return {
        label = i18n('node_type_delivery_catalog_label'),
        icon = 'category',
        description = i18n('node_type_delivery_catalog_description'),
        settingsLink = false
    }
end

m.DeliveryCatalog = DeliveryCatalog
worldEditorMod.RegisterNodeType('deliveryCatalog', DeliveryCatalog)