--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tattoos-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicTattoo = Class.Define('PublicTattoo', { extends = worldEditorMod.WorldNode, manual = true })

function PublicTattoo.GetEditorFields()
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

function PublicTattoo.GetEditorProperties()
    return {
        label = i18n('tattoo_artist'),
        icon = 'gesture',
        description = i18n('node_type_tattoos_description')
    }
end

m.PublicTattoo = PublicTattoo
worldEditorMod.RegisterNodeType('tattoos', PublicTattoo)
