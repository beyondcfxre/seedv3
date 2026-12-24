--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}
SetSchemaCFG('realestate', CFG)

local PropertyType = PropertyType

if MATCH_PROJECT('rp:life') then
    CFG.PropertiesTypesPrices = {
        [PropertyType.HOUSE] = 500000,
        [PropertyType.BUILDING] = MAP == 'london' and 1000000 or 5000000,
        [PropertyType.APARTMENT] = 100000,
        [PropertyType.FACILITY] = 400000,
        [PropertyType.GARAGE] = 75000,
        [PropertyType.LAB] = 100000
    }
elseif MATCH_PROJECT('rp:ninja') then
    CFG.PropertiesTypesPrices = {
        [PropertyType.HOUSE] = 50000,
        [PropertyType.BUILDING] = 5000000,
        [PropertyType.APARTMENT] = 100000,
        [PropertyType.FACILITY] = 400000
    }
else
    CFG.PropertiesTypesPrices = {
        [PropertyType.HOUSE] = 500000,
        [PropertyType.BUILDING] = MAP == 'london' and 1000000 or 5000000,
        [PropertyType.APARTMENT] = 100000,
        [PropertyType.FACILITY] = 400000
    }
end