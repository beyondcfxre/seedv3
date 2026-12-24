--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.TeleportationsRestricted = false

CFG.TravelTimePerKiloMeters = 20000
CFG.TicketPrice = 200

if MAP == 'ninja' then
    CFG.BusStations = {}
elseif MAP == 'london' then
    CFG.BusStations = {
        brixton = { "Brixton", vec3(629.42, -720.745, 4.468), { 'cemetery' } },
        cemetery = { "Cimetière", vec3(1198.023, -154.903, 4.374), { 'cemetery' } },
        london_eye = { "London Eye", vec3(853.319, 965.255, 4.306), { 'cemetery' } },
        kennington_park = { "Kennington Park", vec3(1562.074, 1679.994, 4.353), { 'cemetery' } },
        lambeth_towers = { "Lambeth Towers", vec3(982.889, 1727.442, 4.395), { 'cemetery' } },
        city_hall = { "Mairie", vec3(498.348, 2352.613, 4.643), { 'cemetery' } },
        industries_park = { "Industries Park", vec3(1154.548, 2343.920, 4.377), { 'cemetery' } },
        barbican = { "Barbican", vec3(-1302.822, 1745.984, 7.928), { 'cemetery' } },
        picadilly_circus = { "Piccadilly Circus", vec3(-1149.133, 1207.163, 6.366), { 'cemetery' } },
        buckingham_palace = { "Buckingham Palace", vec3(-1387.265, 255.058, 8.330), { 'cemetery' } },
        big_ben = { "Big Ben", vec3(-476.605, 482.377, 5.194), { 'cemetery' } },
        westminster = { "Westminster", vec3(-597.188, -228.857, 5.230), { 'cemetery' } },
        london_school_city = { "City of London School", vec3(125.167, -809.935, 4.453), { 'cemetery' } },
        isle_of_dogs = { "Isle of Dogs", vec3(-869.395, 2676.003, 8.341), { 'cemetery' } },
    }
else
    CFG.BusStations = {}
end

Modules.Get('autobus-gta5'):CFG(CFG)