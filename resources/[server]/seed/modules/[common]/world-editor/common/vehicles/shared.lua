--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldVehicle = Class.Define('WorldVehicle', { extends = m.WorldNode, manual = true })

function WorldVehicle.GetEditorFields()
    return {
        {
            name = 'model',
            label = 'vehicle_model',
            type = 'vehicleModel',
        },
        {
            name = 'coords',
            label = 'editor_label_vehicle_coordinates',
            type = 'vector4',
            spawnPosition = true,
            placement = {
                type = 'vehicle',
                modelField = 'model',
            },
        },
        {
            name = 'primaryColor',
            label = 'editor_label_primary_color',
            type = 'color',
            default = '#ffffff',
        },
        {
            name = 'secondaryColor',
            label = 'layouts.words.secondary_color',
            type = 'color',
            default = '#ffffff',
        },
        {
            name = 'livery',
            label = 'editor_label_livery',
            type = 'vehicleLivery',
            dependsOn = 'model',
            optional = true,
        },
    }
end

function WorldVehicle.GetEditorProperties()
    return {
        label = i18n('vehicle'),
        icon = 'directions_car',
        markerStyle = 'entity',
        markerLabel = 'model',
        description = i18n('node_type_vehicles_description')
    }
end

m.WorldVehicle = WorldVehicle
m.RegisterNodeType('vehicles', WorldVehicle)