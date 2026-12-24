--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('diving-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDivingZone = Class.Define('PublicDivingZone', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDivingZone.GetEditorFields()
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
            default = 350.0,
        },
        {
            name = 'spawnCoords',
            label = 'editor_label_loot_spawn_points',
            type = 'vector3',
            isArray = true,
        },
        {
            name = 'loot',
            label = 'editor_label_loot_table',
            type = 'group',
            isArray = true,
            fields = {
                { name = 'item', label = 'editor_label_item', type = 'item' },
                { name = 'chance', label = 'editor_label_diving_loot_chance', help = 'editor_help_diving_loot_chance', type = 'number', min = 0, max = 100 },
                {
                    name = 'amount',
                    label = 'layouts.words.quantity',
                    type = 'group',
                    fields = {
                        { name = 'min', label = 'editor_label_minimum', type = 'number', min = 1, default = 1 },
                        { name = 'max', label = 'editor_label_maximum', type = 'number', min = 1, default = 1 },
                    },
                },
            },
        },
        {
            name = 'spawnLimit',
            label = 'editor_label_simultaneous_object_limit',
            type = 'number',
            min = 0,
            default = 10,
        },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
    }
end

function PublicDivingZone.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.radius },
    }
end

function PublicDivingZone.GetEditorProperties()
    return {
        label = i18n('node_type_diving_zones_label'),
        icon = 'scuba_diving',
        description = i18n('node_type_diving_zones_description')
    }
end

m.PublicDivingZone = PublicDivingZone
worldEditorMod.RegisterNodeType('diving-zones', PublicDivingZone)
