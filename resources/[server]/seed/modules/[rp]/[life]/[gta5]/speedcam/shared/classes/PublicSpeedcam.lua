--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('speedcam')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local PublicSpeedcam = Class.Define('PublicSpeedcam', { extends = worldEditorMod.WorldNode, manual = true })

function PublicSpeedcam.GetEditorFields()
    return {
        {
            name = 'prop',
            label = 'editor_label_radar_object',
            type = 'node',
            nodeType = 'objects',
            childDefaults = { model = 'prop_cctv_pole_01a' },
        },
        { name = 'speed', label = 'editor_label_speed_limit_km_h', type = 'number', min = 0 },
        { name = 'society', label = 'society', help = 'editor_help_speedcam_society', type = 'society', optional = true },
    }
end

function PublicSpeedcam.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.prop and values.prop.coords, radius = CFG.MinDistance },
    }
end

function PublicSpeedcam.GetEditorProperties()
    return {
        label = i18n('speed_camera'),
        icon = 'speed',
        description = i18n('node_type_speedcams_description')
    }
end

m.PublicSpeedcam = PublicSpeedcam
worldEditorMod.RegisterNodeType('speedcams', PublicSpeedcam)
