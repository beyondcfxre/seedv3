--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicGasStation = Class.Define('PublicGasStation', { extends = worldEditorMod.WorldNode, manual = true })

function PublicGasStation.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_position',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'type',
            label = 'layouts.words.type',
            type = 'string',
            default = 'default',
            options = {
                { label = 'editor_label_default', value = 'default' },
                { label = 'editor_label_boats_2', value = 'boats' },
                { label = 'editor_label_planes_2', value = 'planes' },
                { label = 'editor_label_helicopters_2', value = 'helicopters' },
            },
            optional = true,
        },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
        {
            name = 'pumps',
            label = 'editor_label_pumps_added',
            help = 'editor_help_pumps_added_on_the_map_on_top_of_the_game_s_ones',
            type = 'node',
            nodeType = 'objects',
            isArray = true,
            optional = true,
            childDefaults = { model = 'prop_gas_pump_1a' },
        },
    }
end

function PublicGasStation.GetEditorProperties()
    return {
        label = i18n('node_type_gas_stations_label'),
        icon = 'local_gas_station',
        description = i18n('node_type_gas_stations_description')
    }
end

m.PublicGasStation = PublicGasStation
worldEditorMod.RegisterNodeType('gas-stations', PublicGasStation)
