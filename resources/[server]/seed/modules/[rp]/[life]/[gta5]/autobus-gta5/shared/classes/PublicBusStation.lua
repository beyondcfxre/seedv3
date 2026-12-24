--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('autobus-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicBusStation = Class.Define('PublicBusStation', { extends = worldEditorMod.WorldNode, manual = true })

function PublicBusStation.GetEditorFields()
    return {
        {
            name = 'stationName',
            label = 'editor_label_station_name',
            type = 'string',
        },
        {
            name = 'coords',
            label = 'editor_label_position',
            type = 'vector3',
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

function PublicBusStation.GetEditorProperties()
    return {
        label = i18n('node_type_bus_stations_label'),
        icon = 'directions_bus',
        description = i18n('node_type_bus_stations_description')
    }
end

m.PublicBusStation = PublicBusStation
worldEditorMod.RegisterNodeType('bus-stations', PublicBusStation)
