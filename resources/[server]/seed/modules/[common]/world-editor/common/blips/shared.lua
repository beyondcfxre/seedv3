--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldBlip = Class.Define('WorldBlip', { extends = m.WorldNode, manual = true })

function WorldBlip.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_blip_position',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'sprite',
            label = 'editor_label_sprite_icon',
            type = 'blipSprite',
            default = 1
        },
        {
            name = 'label',
            label = 'editor_label_blip_name',
            type = 'string',
            optional = true
        },
        {
            name = 'scale',
            label = 'layouts.words.size',
            type = 'number',
            optional = true,
            default = 0.8
        },
        {
            name = 'colour',
            label = 'layouts.words.color',
            type = 'number',
            optional = true,
            default = 0
        },
        {
            name = 'alpha',
            label = 'editor_label_opacity_0_255',
            type = 'number',
            optional = true,
            default = 255,
            min = 0,
            max = 255
        },
        {
            name = 'display',
            label = 'editor_label_display_mode',
            type = 'number',
            optional = true,
            default = 4,
            options = {
                { label = 'editor_label_hidden_not_displayed', value = 0 },
                { label = 'editor_label_map_plus_radar_selectable', value = 2 },
                { label = 'editor_label_map_only_not_selectable', value = 3 },
                { label = 'editor_label_map_only', value = 4 },
                { label = 'editor_label_radar_only', value = 8 }
            }
        },
        {
            name = 'category',
            label = 'category',
            type = 'blipCategory',
            optional = true,
            default = ''
        },
        {
            name = 'shortRange',
            label = 'editor_label_short_range',
            type = 'boolean',
            default = true,
            optional = true
        },
        {
            name = 'flashes',
            label = 'editor_label_blinking',
            type = 'boolean',
            optional = true
        },
        {
            name = 'pulse',
            label = 'editor_label_pulse',
            type = 'boolean',
            optional = true
        },
        {
            name = 'isRadius',
            label = 'editor_label_zone_blip_radius',
            type = 'boolean',
            optional = true
        },
        {
            name = 'radius',
            label = 'editor_label_radius_if_zone_blip',
            type = 'number',
            optional = true,
        },
        {
            name = 'route',
            label = 'editor_label_gps_route',
            type = 'boolean',
            optional = true
        },
        {
            name = 'routeColour',
            label = 'editor_label_route_color',
            type = 'number',
            optional = true
        }
    }
end

function WorldBlip.GetEditorProperties()
    return {
        label = i18n('blip'),
        icon = 'location_on',
        description = i18n('node_type_blips_description')
    }
end

m.WorldBlip = WorldBlip
m.RegisterNodeType('blips', WorldBlip)
