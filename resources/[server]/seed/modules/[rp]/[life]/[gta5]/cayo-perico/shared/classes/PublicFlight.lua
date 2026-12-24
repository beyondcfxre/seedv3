--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cayo-perico')

local worldEditorMod = Modules.Get('world-editor')

local PublicFlight = Class.Define('PublicFlight', { extends = worldEditorMod.WorldNode, manual = true })

function PublicFlight.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'editor_label_travel_agent',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'to',
            label = 'editor_label_destination',
            type = 'flightPoint',
            optional = true,
        },
        {
            name = 'label',
            label = 'editor_label_place_name',
            type = 'string',
        },
        {
            name = 'spawnCoords',
            label = 'editor_label_player_arrival_point',
            type = 'vector3',
        },
        {
            name = 'takeoff',
            label = 'editor_label_plane_takeoff',
            type = 'vector4',
        },
        {
            name = 'flight',
            label = 'editor_label_plane_flight',
            type = 'vector4',
        },
        {
            name = 'landing',
            label = 'editor_label_plane_landing',
            type = 'vector4',
        },
        {
            name = 'landingCamCoords',
            label = 'editor_label_landing_camera',
            type = 'vector3',
        },
        {
            name = 'planeModel',
            label = 'editor_label_plane_model_2',
            type = 'vehicleModel',
        },
        {
            name = 'passengerModel',
            label = 'editor_label_passenger_model',
            type = 'pedModel',
        },
        {
            name = 'takeoffTime',
            label = 'editor_label_takeoff_duration_ms',
            type = 'number',
            min = 0,
        },
        {
            name = 'flightTime',
            label = 'editor_label_flight_duration_ms_2',
            type = 'number',
            min = 0,
        },
        {
            name = 'landingTime',
            label = 'editor_label_landing_duration_ms',
            type = 'number',
            min = 0,
        },
        {
            name = 'price',
            label = 'layouts.words.price',
            type = 'number',
            min = 0,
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

function PublicFlight.GetEditorProperties()
    return {
        label = i18n('node_type_flights_label'),
        icon = 'flight',
        description = i18n('node_type_flights_description')
    }
end

m.PublicFlight = PublicFlight
worldEditorMod.RegisterNodeType('flights', PublicFlight)
