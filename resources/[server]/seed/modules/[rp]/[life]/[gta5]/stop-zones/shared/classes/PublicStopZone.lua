--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('stop-zones')

local worldEditorMod = Modules.Get('world-editor')

local PublicStopZone = Class.Define('PublicStopZone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicStopZone.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string' },
        { name = 'coords', label = 'editor_label_position', type = 'vector3', spawnPosition = true },
        { name = 'radius', label = 'radius', type = 'number', min = 0, default = 10.0 },
    }
end

function PublicStopZone.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.radius },
    }
end

function PublicStopZone.GetEditorProperties()
    return {
        label = i18n('node_type_stop_zones_label'),
        icon = 'traffic',
        description = i18n('node_type_stop_zones_description')
    }
end

m.PublicStopZone = PublicStopZone
worldEditorMod.RegisterNodeType('stop-zones', PublicStopZone)
