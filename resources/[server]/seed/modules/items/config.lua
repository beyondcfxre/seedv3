--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    PortableBmxColor = 64
else
    PortableBmxColor = 28
end

GpsTracker = {
    ItemName = "gps_tracker",
    ItemLabel = i18n("gps_tracker"),

    InstallScenario = "WORLD_HUMAN_VEHICLE_MECHANIC",

    Game = { Rounds = { 3, 4, 5 }, Lives = 3, InputTimeout = 5000 },
    MinInstallTime = 8 * 1000,

    MaxInstallDistance = 5.0,

    Duration = 6 * 60 * 60,

    MaxActivePerCharacter = 3,

    Blip = { sprite = 225, colour = 1, scale = 0.9 }
}

SlimJim = {
    ItemName = 'slim_jim',
    ItemLabel = i18n('items_slim_jim'),

    Duration = 20 * 1000,
    Scenario = 'WORLD_HUMAN_VEHICLE_MECHANIC',

    MaxDistance = 5.0,
    MaxVehicleDrift = 1.0
}

CuffsLockpick = { maxAttempts = 3, baitingChance = 5, gap = 8 }

CuffsEscape = { Enabled = true, Rounds = 5, ZoneSize = 14, RiseSpeed = 60, Mistakes = 1, TimeLimit = 60 }

ArmorPlate = {
    ItemName = 'armor_plate',
    ItemLabel = i18n("armor_plate"),

    UseDuration = 5 * 1000,

    PlatesToFull = 3,
    MaxArmour = 100,

    MaxRecharges = 6,

    Anim = { dict = 'clothingtie', name = 'try_tie_neutral_a', flag = 49 }
}

WeaponRepair = {
    UseDuration = 8 * 1000,

    Anim = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', name = 'machinic_loop_mechandplayer', flag = 17 }
}

Jammer = {
    ItemName = 'signal_jammer',
    Model = `ch_prop_ch_mobile_jammer_01x`,

    Radius = 80.0,
    Duration = 5 * 60 * 1000,

    MaxPlacementDistance = 3.0,
    MaxSurfaceSlope = 0.4,
    SurfaceOffset = -0.1,
    HeadingOffset = -90,
    ApproachSpeed = 1.0,
    ApproachTimeout = 6000,
    ApproachReachedDistance = 0.15,

    DestroyDuration = 5000,
    MaxDestroyDistance = 3.0,
    MaxShotDistance = 250.0,
    ShotsToBreak = 3,
    BrokenDurationSeconds = 2 * 60,

    Sound = {
        soundSet = 'DLC_HEIST_HACKING_SNAKE_SOUNDS',
        name = 'Beep_Red',
        interval = 1200,
        range = 25.0
    }
}

BodycamProp = {
    Model = 'gn_pd_prop_bodycam',
    Offset = vector3(-0.082, 0.002, 0.126),
    Rotation = vector3(-85.662, 145.085, 55.143),
    BoneTag = 0xFC8E
}
