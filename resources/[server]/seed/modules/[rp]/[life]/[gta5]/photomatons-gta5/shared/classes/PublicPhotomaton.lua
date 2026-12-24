--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('photomatons-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPhotomaton = Class.Define('PublicPhotomaton', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPhotomaton.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_booth_position',
            type = 'vector4',
            spawnPosition = true,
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

function PublicPhotomaton.GetEditorProperties()
    return {
        label = i18n('node_type_photomatons_label'),
        icon = 'photo_camera',
        description = i18n('node_type_photomatons_description')
    }
end

m.PublicPhotomaton = PublicPhotomaton
worldEditorMod.RegisterNodeType('photomatons', PublicPhotomaton)