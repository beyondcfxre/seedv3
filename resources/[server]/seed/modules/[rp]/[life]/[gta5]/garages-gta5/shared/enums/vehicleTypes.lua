--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

m.VEHICLE_TYPES = {
    CAR = 1,
    BIKE = 2,
    TRUCK = 3,
    BOAT = 4,
    PLANE = 5,
    HELICOPTER = 6
}

m.VEHICLE_TRUCK_CLASSES = {
    [10] = true,
    [11] = true,
    [20] = true
}

m.VEHICLE_MODELS_TYPES = {
    [`airtug`] = m.VEHICLE_TYPES.CAR,
    [`caddy`] = m.VEHICLE_TYPES.CAR,
    [`caddy2`] = m.VEHICLE_TYPES.CAR,
    [`caddy3`] = m.VEHICLE_TYPES.CAR,
    [`mower`] = m.VEHICLE_TYPES.CAR,
    [`forklift`] = m.VEHICLE_TYPES.CAR,
    [`docktug`] = m.VEHICLE_TYPES.CAR,
    [`sadler`] = m.VEHICLE_TYPES.CAR,
    [`sadler2`] = m.VEHICLE_TYPES.CAR,
    [`tractor`] = m.VEHICLE_TYPES.CAR,
    [`tractor2`] = m.VEHICLE_TYPES.CAR,
    [`tractor3`] = m.VEHICLE_TYPES.CAR,
    [`towtruck`] = m.VEHICLE_TYPES.CAR,
    [`towtruck2`] = m.VEHICLE_TYPES.CAR,
    [`stockade`] = m.VEHICLE_TYPES.CAR,
    [`stockade3`] = m.VEHICLE_TYPES.CAR,

    [`riot2`] = m.VEHICLE_TYPES.TRUCK,
    [`barracks`] = m.VEHICLE_TYPES.TRUCK,
    [`barracks2`] = m.VEHICLE_TYPES.TRUCK,
    [`barracks3`] = m.VEHICLE_TYPES.TRUCK,
    [`chernobog`] = m.VEHICLE_TYPES.TRUCK,
    [`firetruk`] = m.VEHICLE_TYPES.TRUCK,
    [`airbus`] = m.VEHICLE_TYPES.TRUCK,
    [`brickade`] = m.VEHICLE_TYPES.TRUCK,
    [`brickade2`] = m.VEHICLE_TYPES.TRUCK,
    [`bus`] = m.VEHICLE_TYPES.TRUCK,
    [`coach`] = m.VEHICLE_TYPES.TRUCK,
    [`pbus2`] = m.VEHICLE_TYPES.TRUCK,
    [`rallytruck`] = m.VEHICLE_TYPES.TRUCK,
    [`trash`] = m.VEHICLE_TYPES.TRUCK,
    [`trash2`] = m.VEHICLE_TYPES.TRUCK,
    [`wastelander`] = m.VEHICLE_TYPES.TRUCK,
    [`vetir`] = m.VEHICLE_TYPES.TRUCK
}

m.VEHICLE_TYPES_LABELS = {
    'Voiture',
    'Moto',
    'Camion',
    'Bâteau',
    'Avion',
    'Hélicoptère'
}

m.VEHICLE_CLASS_OVERRIDE = {
    [0] = "Compact"
}