--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('hunting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicHuntingZone = Class.Define('PublicHuntingZone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicHuntingZone.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_zone_center',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'radius',
            label = 'radius',
            type = 'number',
            min = 0,
            default = 300.0,
        },
        {
            name = 'spawnCoords',
            label = 'editor_label_animal_spawn_points',
            type = 'vector3',
            isArray = true,
        },
        {
            name = 'authorizedModels',
            label = 'editor_label_allowed_models',
            type = 'pedModel',
            isArray = true,
        },
        {
            name = 'spawnLimit',
            label = 'editor_label_simultaneous_animal_limit',
            type = 'number',
            min = 0,
            default = 10,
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

function PublicHuntingZone.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.radius },
    }
end

function PublicHuntingZone.GetEditorProperties()
    return {
        label = i18n('node_type_hunting_zones_label'),
        icon = 'pets',
        description = i18n('node_type_hunting_zones_description')
    }
end

m.PublicHuntingZone = PublicHuntingZone
worldEditorMod.RegisterNodeType('hunting-zones', PublicHuntingZone)
