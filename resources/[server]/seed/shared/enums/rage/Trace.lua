--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

rageE.TraceFlags = {
    None = 0,
    IntersectWorld = 1,
    IntersectVehicles = 2,
    IntersectPeds = 4,
    IntersectRagdolls = 8,
    IntersectObjects = 16,
    IntersectPickup = 32,
    IntersectGlass = 64,
    IntersectRiver = 128,
    IntersectFoliage = 256,

    IntersectEverything = 511
}

rageE.TraceOptionFlags = {
    None = 0,
    OptionIgnoreGlass = 1,
    OptionIgnoreSeeThrough = 2,
    OptionIgnoreNoCollision = 4,

    OptionDefault = 7
}

rageE.ShapeTestStatus = {
    Nonexistent = 0,
    ResultsNotready = 1,
    ResultsReady = 2
}