--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    rageE.PopulationType = {
        ["UNKNOWN"] = 0,
        ["RANDOM_PERMANENT"] = 1,
        ["RANDOM_PARKED"] = 2,
        ["RANDOM_PATROL"] = 3,
        ["RANDOM_SCENARIO"] = 4,
        ["RANDOM_AMBIENT"] = 5,
        ["PERMANENT"] = 6,
        ["MISSION"] = 7,
        ["REPLAY"] = 8,
        ["CACHE"] = 9,
        ["TOOL"] = 10
    }

    rageE.RandomPopulation = {
        [rageE.PopulationType["RANDOM_PERMANENT"]] = true,
        [rageE.PopulationType["RANDOM_PARKED"]] = true,
        [rageE.PopulationType["RANDOM_PATROL"]] = true,
        [rageE.PopulationType["RANDOM_SCENARIO"]] = true,
        [rageE.PopulationType["RANDOM_AMBIENT"]] = true
    }
elseif IS_RDR3 then
    rageE.PopulationType = {
        ["UNKNOWN"] = 0,
        ["RANDOM_IDK"] = 1,
        ["RANDOM_PERMANENT"] = 2,
        ["RANDOM_PARKED"] = 3,
        ["RANDOM_PATROL"] = 4,
        ["RANDOM_SCENARIO"] = 5,
        ["RANDOM_AMBIENT"] = 6,
        ["PERMANENT"] = 7,
        ["MISSION"] = 8,
        ["REPLAY"] = 9,
        ["CACHE"] = 10,
        ["TOOL"] = 11
    }

    rageE.RandomPopulation = {
        [rageE.PopulationType["RANDOM_IDK"]] = true,
        [rageE.PopulationType["RANDOM_PERMANENT"]] = true,
        [rageE.PopulationType["RANDOM_PARKED"]] = true,
        [rageE.PopulationType["RANDOM_PATROL"]] = true,
        [rageE.PopulationType["RANDOM_SCENARIO"]] = true,
        [rageE.PopulationType["RANDOM_AMBIENT"]] = true
    }
end