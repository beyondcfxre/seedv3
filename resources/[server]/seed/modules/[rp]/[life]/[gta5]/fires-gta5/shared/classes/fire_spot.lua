--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local worldEditorMod = Modules.Get('world-editor')

local FireSpot = Class.Define('FireSpot', { extends = worldEditorMod.WorldNode, manual = true })

function FireSpot.GetEditorFields()
    return {
        {
            name = 'fireType',
            label = 'editor_label_fire_type',
            type = 'number',
            default = m.FireEventType.EXTERIOR,
            options = {
                { label = 'vehicle', value = m.FireEventType.CAR },
                { label = 'editor_label_exterior', value = m.FireEventType.EXTERIOR },
            },
        },
        {
            name = 'coords',
            label = 'editor_label_position',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'radius',
            label = 'editor_label_dispersion_radius_m',
            help = 'editor_help_radius_within_which_the_fire_sources_are_spread',
            type = 'number',
            optional = true,
            default = 6.0,
            min = 0,
        },
    }
end

function FireSpot.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.radius or 6.0 },
    }
end

function FireSpot.GetEditorProperties()
    return {
        label = i18n('node_type_fire_spots_label'),
        icon = 'local_fire_department',
        description = i18n('node_type_fire_spots_description')
    }
end

m.FireSpot = FireSpot
worldEditorMod.RegisterNodeType('fire-spots', FireSpot, { serverOnly = true })