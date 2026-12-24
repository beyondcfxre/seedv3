--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

rageE.ModTypeNUM = 50
rageE.ModType = {
    SPOILER = 0,
    BUMPER_F = 1,
    BUMPER_R = 2,
    SKIRT = 3,
    EXHAUST = 4,
    CHASSIS = 5,
    GRILL = 6,
    BONNET = 7,
    WING_L = 8,
    WING_R = 9,
    ROOF = 10,

    ENGINE = 11,
    BRAKES = 12,
    GEARBOX = 13,
    HORN = 14,
    SUSPENSION = 15,
    ARMOUR = 16,

    TOGGLE_NITROUS = 17,
    TOGGLE_TURBO = 18,
    TOGGLE_SUBWOOFER = 19,
    TOGGLE_TYRE_SMOKE = 20,
    TOGGLE_HYDRAULICS = 21,
    TOGGLE_XENON_LIGHTS = 22,

    WHEELS = 23,
    REAR_WHEELS = 24,

    PLTHOLDER = 25,
    PLTVANITY = 26,

    INTERIOR1 = 27,
    INTERIOR2 = 28,
    INTERIOR3 = 29,
    INTERIOR4 = 30,
    INTERIOR5 = 31,
    SEATS = 32,
    STEERING = 33,
    KNOB = 34,
    PLAQUE = 35,
    ICE = 36,

    TRUNK = 37,
    HYDRO = 38,

    ENGINEBAY1 = 39,
    ENGINEBAY2 = 40,
    ENGINEBAY3 = 41,

    CHASSIS2 = 42,
    CHASSIS3 = 43,
    CHASSIS4 = 44,
    CHASSIS5 = 45,

    DOOR_L = 46,
    DOOR_R = 47,

    LIVERY = 48,
    LIGHTBAR = 49
}

rageE.VehicleClass = {
    COMPACT = 0,
    SEDAN = 1,
    SUV = 2,
    COUPE = 3,
    MUSCLE = 4,
    SPORT_CLASSIC = 5,
    SPORT = 6,
    SUPER = 7,
    MOTORCYCLE = 8,
    OFF_ROAD = 9,
    INDUSTRIAL = 10,
    UTILITY = 11,
    VAN = 12,
    CYCLE = 13,
    BOAT = 14,
    HELICOPTER = 15,
    PLANE = 16,
    SERVICE = 17,
    EMERGENCY = 18,
    MILITARY = 19,
    COMMERCIAL = 20,
    RAIL = 21,
    OPEN_WHEEL = 22
}

rageE.VehicleNodeFlags = {
    NONE = 0,
    IS_DISABLED = 1,
    UNKNOWN_2 = 2,
    SLOW_NORMAL_ROAD = 4,
    MINOR_ROAD = 8,
    TUNNEL_OR_UNDERGROUND_PARKING = 16,
    UNKNOWN_32 = 32,
    FREEWAY = 64,
    JUNCTION = 128,
    STOP_NODE = 256,
    SPECIAL_STOP_NODE = 512
}

rageE.DriveBehaviorFlags = {
    StopForCars = 1 << 0,
    StopForPeds = 1 << 1,
    SwerveAroundAllCars = 1 << 2,
    SteerAroundStationaryCars = 1 << 3,
    SteerAroundPeds = 1 << 4,
    SteerAroundObjects = 1 << 5,
    DontSteerAroundPlayerPed = 1 << 6,
    StopAtLights = 1 << 7,
    GoOffRoadWhenAvoiding = 1 << 8,
    DriveIntoOncomingTraffic = 1 << 9,
    DriveInReverse = 1 << 10,
    UseWanderFallbackInsteadOfStraightLine = 1 << 11,
    AvoidRestrictedAreas = 1 << 12,
    PreventBackgroundPathfinding = 1 << 13,
    AdjustCruiseSpeedBasedOnRoadSpeed = 1 << 14,
    UseShortCutLinks = 1 << 18,
    ChangeLanesAroundObstructions = 1 << 19,
    UseSwitchedOffNodes = 1 << 21,
    PreferNavmeshRoute = 1 << 22,
    PlaneTaxiMode = 1 << 23,
    ForceStraightLine = 1 << 24,
    UseStringPullingAtJunctions = 1 << 25,
    AvoidHighways = 1 << 29,
    ForceJoinInRoadDirection = 1 << 30
}

rageE.DF = rageE.DriveBehaviorFlags

rageE.VehicleSeat = {
    ANY_PASSENGER = -2,
    DRIVER = -1,
    FRONT_RIGHT = 0,
    BACK_LEFT = 1,
    BACK_RIGHT = 2,
    EXTRA_LEFT_1 = 3,
    EXTRA_RIGHT_1 = 4,
    EXTRA_LEFT_2 = 5,
    EXTRA_RIGHT_2 = 6,
    EXTRA_LEFT_3 = 7,
    EXTRA_RIGHT_3 = 8
}

rageE.VehicleLockState = {
    NONE = 0,
    UNLOCKED = 1,
    LOCKED = 2,
    LOCKOUT_PLAYER_ONLY = 3,
    LOCKED_PLAYER_INSIDE = 4,
    LOCKED_INITIALLY = 5,
    FORCE_SHUT_DOORS = 6,
    LOCKED_BUT_CAN_BE_DAMAGED = 7,
    LOCKED_BUT_BOOT_UNLOCKED = 8,
    LOCKED_NO_PASSENGERS = 9,
    CANNOT_ENTER = 10
}

rageE.DrivingMode = {
    STOP_FOR_CARS = 786603,
    STOP_FOR_CARS_STRICT = 262275,
    AVOID_CARS = 786469,
    AVOID_CARS_RECKLESS = 786468,
    PLOUGH_THROUGH = 262144,
    STOP_FOR_CARS_IGNORE_LIGHTS = 786475,
    AVOID_CARS_OBEY_LIGHTS = 786597,
    AVOID_CARS_STOP_FOR_PEDS_OBEY_LIGHTS = 786599
}
