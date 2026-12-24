--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('barbers-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicBarber = Class.Define('PublicBarber', { extends = worldEditorMod.WorldNode, manual = true })

function PublicBarber.GetEditorFields()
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

function PublicBarber.GetEditorProperties()
    return {
        label = i18n('node_type_barbers_label'),
        icon = 'content_cut',
        description = i18n('node_type_barbers_description')
    }
end

m.PublicBarber = PublicBarber
worldEditorMod.RegisterNodeType('barbers', PublicBarber)
