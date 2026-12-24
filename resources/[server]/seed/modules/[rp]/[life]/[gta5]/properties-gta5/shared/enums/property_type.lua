--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local PropertyType = {}

if PROJECT == 'rp:life' then
    PropertyType = {
        HOUSE = 1,
        BUILDING = 2,
        APARTMENT = 3,
        FACILITY = 4,
        GARAGE = 5,
        LAB = 6,
    }

    m.PropertyTypeLabels = {
        [PropertyType.HOUSE] = i18nU('house'),
        [PropertyType.BUILDING] = i18nU('building'),
        [PropertyType.APARTMENT] = i18nU('apartment'),
        [PropertyType.FACILITY] = i18nU('facility'),
        [PropertyType.GARAGE] = i18nU('garage'),
        [PropertyType.LAB] = i18nU('laboratory')
    }

    m.PropertyTypeBlips = {
        [PropertyType.HOUSE] = 40,
        [PropertyType.BUILDING] = 475,
        [PropertyType.APARTMENT] = 475,
        [PropertyType.FACILITY] = 473,
        [PropertyType.GARAGE] = 357,
        [PropertyType.LAB] = 499
    }
else
    PropertyType = {
        HOUSE = 1,
        BUILDING = 2,
        APARTMENT = 3,
        FACILITY = 4
    }

    m.PropertyTypeLabels = {
        [PropertyType.HOUSE] = i18nU('house'),
        [PropertyType.BUILDING] = i18nU('building'),
        [PropertyType.APARTMENT] = i18nU('apartment'),
        [PropertyType.FACILITY] = i18nU('facility')
    }

    m.PropertyTypeBlips = {
        [PropertyType.HOUSE] = 40,
        [PropertyType.BUILDING] = 475,
        [PropertyType.APARTMENT] = 475,
        [PropertyType.FACILITY] = 473
    }
end

m.PropertyType = PropertyType