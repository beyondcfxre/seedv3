--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('makeup-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicMakeup = Class.Define('PublicMakeup', { extends = worldEditorMod.WorldNode, manual = true })

function PublicMakeup.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_salon_position',
            type = 'vector3',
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

function PublicMakeup.GetEditorProperties()
    return {
        label = i18n('makeup_artist'),
        icon = 'brush',
        description = i18n('node_type_makeup_description')
    }
end

m.PublicMakeup = PublicMakeup
worldEditorMod.RegisterNodeType('makeup', PublicMakeup)
