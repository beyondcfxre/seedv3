--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicGrocery = Class.Define('PublicGrocery', { extends = worldEditorMod.WorldNode, manual = true })

function PublicGrocery.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'npcs',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'till',
            label = 'editor_label_till_object',
            help = 'editor_help_groceries_till',
            type = 'node',
            nodeType = 'objects',
            optional = true,
            childDefaults = { model = 'prop_till_01' },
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

function PublicGrocery.GetEditorProperties()
    return {
        label = i18n('node_type_groceries_label'),
        icon = 'storefront',
        description = i18n('node_type_groceries_description')
    }
end

m.PublicGrocery = PublicGrocery
worldEditorMod.RegisterNodeType('groceries', PublicGrocery)
