--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    rageE.NetEntityType = {
        Automobile = 0,
        Bike = 1,
        Boat = 2,
        Door = 3,
        Heli = 4,
        Object = 5,
        Ped = 6,
        Pickup = 7,
        PickupPlacement = 8,
        Plane = 9,
        Submarine = 10,
        Player = 11,
        Trailer = 12,
        Train = 13
    }
elseif IS_RDR3 then
    rageE.NetEntityType = {
        Animal = 0,
        Automobile = 1,
        Bike = 2,
        Boat = 3,
        Door = 4,
        Heli = 5,
        Object = 6,
        Ped = 7,
        Pickup = 8,
        PickupPlacement = 9,
        Plane = 10,
        Submarine = 11,
        Player = 12,
        Trailer = 13,
        Train = 14,
        DraftVeh = 15,
        StatsTracker = 16,
        PropSet = 17,
        AnimScene = 18,
        GroupScenario = 19,
        Herd = 20,
        Horse = 21,
        WorldState = 22,
        WorldProjectile = 23,
        Incident = 24,
        Guardzone = 25,
        PedGroup = 26,
        CombatDirector = 27,
        PedSharedTargeting = 28,
        Persistent = 29
    }
end