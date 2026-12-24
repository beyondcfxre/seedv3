--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.RoadVehicles = {
    { model = "enduro", price = 1200 },
    { model = "club", price = 1800 },
    { model = "impaler5", price = 2400 },
}

if MAP == 'gta5' then
    if CHECK_SERVER_ID("hurricane") or CHECK_SERVER_ID("hurricane") then
        CFG.Zones = {}
    else
        CFG.Zones = {
            {
                coords = vec3(-766.043, -89.980, 36.580),
                heading = 116.244,
                out = { coords = vec3(-763.179, -81.537, 36.372), heading = 115.083 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-247.055, -352.630, 28.981),
                heading = 104.336,
                out = { coords = vec3(-254.054, -353.454, 28.936), heading = 14.850 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(100.849, -217.708, 53.636),
                heading = 73.695,
                out = { coords = vec3(97.512, -216.059, 53.491), heading = 69.203 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-820.895, -1097.830, 10.151),
                heading = 300.700,
                out = { coords = vec3(-817.101, -1094.575, 9.915), heading = 299.878 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-468.275, -630.385, 30.319),
                heading = 356.354,
                out = { coords = vec3(-467.559, -625.064, 30.174), heading = 359.473 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(156.017, -1495.075, 28.250),
                heading = 133.177,
                out = { coords = vec3(152.250, -1499.109, 28.142), heading = 136.041 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-903.002, -2338.898, 5.709),
                heading = 339.222,
                out = { coords = vec3(-895.550, -2335.355, 5.709), heading = 62.905 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(537.191, 2671.430, 41.102),
                heading = 2.792,
                out = { coords = vec3(532.524, 2674.905, 41.364), heading = 2.792 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(2554.091, 2612.951, 36.960),
                heading = 20.638,
                out = { coords = vec3(2550.096, 2614.510, 36.945), heading = 18.652 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(1682.388, 4855.064, 41.066),
                heading = 94.610,
                out = { coords = vec3(1673.921, 4855.359, 41.034), heading = 7.331 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-773.102, 5597.994, 32.605),
                heading = 168.888,
                out = { coords = vec3(-769.620, 5591.064, 32.486), heading = 172.065 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-3307.5742, 974.4978, 1.0165),
                heading = 359.3533,
                out = { coords = vec3(-3339.2986, 987.1952, -0.3470), heading = 63.5131 },
                vehicles = { {model = "dinghy", price = 750} }
            },
            {
                coords = vec3(-282.57, 7168.43, 5.41),
                heading = 85.6,
                out = { coords = vec3(-285.51, 7172.04, 5.41), heading = 88.0 },
                vehicles = CFG.RoadVehicles
            },
            {
                coords = vec3(-1352.5332, 124.7659, 55.2387),
                heading = 8.8877,
                out = { coords = vec3(-1356.9755, 130.0841, 55.6380), heading = 275.6005 },
                vehicles = { {model = "caddy", price = 250} }
            }
        }
    end
elseif MAP == 'london' then
    CFG.Zones = {
        {
            coords = vec3(837.695, 1018.810, 4.309),
            heading = 144.90,
            out = {
                coords = vec3(842.444, 1010.236, 4.373),
                heading = -134.68
            },
            vehicles = CFG.RoadVehicles
        },
        {
            coords = vec3(-555.251, 365.405, 5.306),
            heading = -116.59,
            out = {
                coords = vec3(-548.877, 369.644, 5.291),
                heading = -33.18
            },
            vehicles = CFG.RoadVehicles
        }
    }
end

if CHECK_SERVER(eServerType.UNITY) then
    CFG.Zones = {}
end



Modules.Get("car-rental-gta5"):CFG(CFG)