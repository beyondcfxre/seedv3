--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

local worldEditorMod = Modules.Get('world-editor')

local vehicleMod = Modules.Get('vehicle')

local PublicGarage = Class.Define('PublicGarage', { extends = worldEditorMod.WorldNode, manual = true })

local PREVIEW_MODELS <const> = {
    [m.GARAGES_TYPES.CAR] = 'infernus',
    [m.GARAGES_TYPES.BOAT] = 'dinghy',
    [m.GARAGES_TYPES.AIRCRAFT] = 'luxor',
}

local function previewModel(values)
    if values.type == m.GARAGES_TYPES.AIRCRAFT and values.onlyHelicopter then
        return 'frogger'
    end

    return PREVIEW_MODELS[values.type] or PREVIEW_MODELS[m.GARAGES_TYPES.CAR]
end

function PublicGarage.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'npcs',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = 'type',
            label = 'editor_label_vehicle_type',
            type = 'number',
            optional = true,
            default = m.GARAGES_TYPES.CAR,
            options = {
                { label = 'editor_label_car', value = m.GARAGES_TYPES.CAR },
                { label = 'boat', value = m.GARAGES_TYPES.BOAT },
                { label = 'editor_label_aerial', value = m.GARAGES_TYPES.AIRCRAFT },
            },
        },
        {
            name = 'onlyHelicopter',
            label = 'editor_label_helicopters_only',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'isCayo',
            label = 'editor_label_cayo_perico_garage',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'vehiclePreviewCoords',
            label = 'editor_label_vehicle_preview',
            type = 'vector4',
            previewModel = previewModel,
        },
        {
            name = 'parkingZone',
            label = 'editor_label_parking_zone',
            help = 'editor_help_the_outline_of_the_parking_lot_one_point_per_corner_3',
            type = 'vector3',
            isArray = true,
            minItems = 3,
            optional = true,
        },
        {
            name = 'outCoords',
            label = 'editor_label_vehicle_exit_points',
            type = 'vector4',
            isArray = true,
            previewModel = previewModel,
        },
        { name = 'putCoords', label = 'editor_label_old_drop_zone_position', type = 'vector3', optional = true, hidden = true },
        { name = 'putRadius', label = 'editor_label_old_drop_zone_radius', type = 'number', optional = true, hidden = true },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
    }
end

function PublicGarage:IsInPutZone(coords)
    return vehicleMod.IsInParkingZone(self.parkingZone, coords)
end

function PublicGarage.GetEditorMarkers(values)
    return {
        { type = 'polygon', points = values.parkingZone },
    }
end

function PublicGarage.GetEditorProperties()
    return {
        label = i18n('garage'),
        icon = 'garage',
        description = i18n('node_type_garages_description')
    }
end

m.PublicGarage = PublicGarage
worldEditorMod.RegisterNodeType('garages', PublicGarage)
