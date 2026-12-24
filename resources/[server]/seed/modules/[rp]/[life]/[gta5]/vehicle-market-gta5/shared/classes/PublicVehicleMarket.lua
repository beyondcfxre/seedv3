--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')

local worldEditorMod = Modules.Get('world-editor')

local vehicleMod = Modules.Get('vehicle')

local PublicVehicleMarket = Class.Define('PublicVehicleMarket', { extends = worldEditorMod.WorldNode, manual = true })

local PREVIEW_MODELS <const> = {
    [m.MARKET_TYPES.CAR] = 'infernus',
    [m.MARKET_TYPES.BOAT] = 'dinghy',
}

local function previewModel(values)
    return PREVIEW_MODELS[values.type] or PREVIEW_MODELS[m.MARKET_TYPES.CAR]
end

function PublicVehicleMarket.GetEditorFields()
    return {
        {
            name = 'type',
            label = 'editor_label_vehicle_type',
            type = 'number',
            optional = true,
            default = m.MARKET_TYPES.CAR,
            options = {
                { label = 'editor_label_car', value = m.MARKET_TYPES.CAR },
                { label = 'boat', value = m.MARKET_TYPES.BOAT },
            },
        },
        { name = 'coords', label = 'editor_label_park_center', type = 'vector3', spawnPosition = true },
        {
            name = 'parkingZone',
            label = 'editor_label_drop_off_zone',
            help = 'editor_help_the_outline_of_the_area_where_the_player_brings_their',
            type = 'vector3',
            isArray = true,
            minItems = 3,
            optional = true,
        },
        { name = 'slots', label = 'editor_label_slots', type = 'vector4', isArray = true, previewModel = previewModel },
        { name = 'loadRadius', label = 'loading_distance_m', type = 'number', min = 0, default = 120.0 },
        { name = 'pricePerDay', label = 'layouts.words.price_per_day', type = 'number', min = 0, default = 500 },
        { name = 'maxDays', label = 'editor_label_max_sale_duration_days', type = 'number', min = 1, default = 7 },
        { name = 'maxPrice', label = 'editor_label_maximum_sale_price', type = 'number', min = 0, default = 5000000 },
    }
end

function PublicVehicleMarket.GetEditorMarkers(values)
    return {
        { type = 'polygon', points = values.parkingZone },
    }
end

function PublicVehicleMarket:IsInPutZone(coords)
    return vehicleMod.IsInParkingZone(self.parkingZone, coords)
end

function PublicVehicleMarket.GetEditorProperties()
    return {
        label = i18n('node_type_vehicle_markets_label'),
        icon = 'directions_car',
        description = i18n('node_type_vehicle_markets_description')
    }
end

local function toVector3(value)
    if type(value) == 'vector3' then
        return value
    end

    if type(value) == 'vector4' then
        return value.xyz
    end

    if rawtype(value) == 'table' and type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number' then
        return vector3(value.x, value.y, value.z)
    end

    return nil
end

function PublicVehicleMarket.OnValidate(fieldValues)
    local slots = fieldValues.slots
    if rawtype(slots) ~= 'table' or #slots == 0 then
        return 'Le parc doit avoir au moins un emplacement !'
    end

    local coords = toVector3(fieldValues.coords)
    local loadRadius = fieldValues.loadRadius
    if not coords or type(loadRadius) ~= 'number' or loadRadius <= 0.0 then
        return 'Le centre du parc et la distance de chargement sont obligatoires !'
    end

    local zone = vehicleMod.GetParkingPoints(fieldValues.parkingZone)
    if #zone < 3 then
        return 'La zone de dépôt doit avoir au moins 3 points !'
    end

    for i = 1, #zone do
        local point = toVector3(zone[i])
        if not point or #(point - coords) > loadRadius then
            return ('Le point %d de la zone de dépôt est hors de la distance de chargement !'):format(i)
        end
    end

    for i = 1, #slots do
        local slotCoords = toVector3(slots[i])
        if not slotCoords then
            return ('Emplacement %d invalide !'):format(i)
        end

        if #(slotCoords - coords) > loadRadius then
            return ('L\'emplacement %d est hors de la distance de chargement !'):format(i)
        end
    end

    return nil
end

m.PublicVehicleMarket = PublicVehicleMarket
worldEditorMod.RegisterNodeType('vehicle-markets', PublicVehicleMarket, { serverOnly = true })