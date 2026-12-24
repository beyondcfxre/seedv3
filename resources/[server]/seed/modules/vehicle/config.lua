--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

EngineSmokePercent = 0.25
TyreDamageVelocityLossMultiplier = 1.2

local eVC = rageE.VehicleClass

Push = {
    MaxDistance = 6.0,

    Speed = 1.1,

    SteeringAngle = 30.0,

    BumperMargin = 0.8,

    MaxSpeed = 4.0,

    MaxDuration = 10 * 60 * 1000,

    RequestCooldown = 2,

    ForbiddenClasses = {
        [eVC.BOAT] = true,
        [eVC.HELICOPTER] = true,
        [eVC.PLANE] = true,
        [eVC.RAIL] = true
    },

    AllowedTypes = {
        ['automobile'] = true,
        ['bike'] = true,
        ['bicycle'] = true,
        ['quadbike'] = true,
        ['amphibious_automobile'] = true,
        ['amphibious_quadbike'] = true,
        ['trailer'] = true
    }
}

ReconnectInVehicle = {
    Enabled = true,

    Delay = 5 * 60 * 1000,

    LoadingGrace = 2 * 60 * 1000,

    SeatTimeout = 15 * 1000
}

TrunkAccess = {
    OpenDoorDelay = 200,

    TurnDuration = 200,

    OpenAnimStopAt = 0.045,

    CloseAnimStartAt = 0.5,

    CloseAnimSpeed = 1.6,

    CloseDoorAt = 0.75,

    CloseDoorLead = 200,

    CloseAnimStopAt = 1.0
}

Flip = {
    Duration = 15000,

    PromptDistance = 3.5,

    HintDistance = 8.0,

    MaxDistance = 6.0,

    MinTilt = 60.0,

    RequestCooldown = 5,

    LiftHeight = 0.5

}

VehicleClassMaxWeights = {
    [eVC.COMPACT] = 30.0,
    [eVC.SEDAN] = 60.0,
    [eVC.SUV] = 120.0,
    [eVC.COUPE] = 50.0,
    [eVC.MUSCLE] = 80.0,
    [eVC.SPORT_CLASSIC] = 50.0,
    [eVC.SPORT] = 40.0,
    [eVC.SUPER] = 30.0,
    [eVC.MOTORCYCLE] = 10.0,
    [eVC.OFF_ROAD] = 150.0,
    [eVC.INDUSTRIAL] = 120.0,
    [eVC.UTILITY] = 150.0,
    [eVC.VAN] = 150.0,
    [eVC.CYCLE] = 0.0,
    [eVC.BOAT] = 50.0,
    [eVC.HELICOPTER] = 20.0,
    [eVC.PLANE] = 60.0,
    [eVC.SERVICE] = 50.0,
    [eVC.EMERGENCY] = 80.0,
    [eVC.MILITARY] = 80.0,
    [eVC.COMMERCIAL] = 400.0,
    [eVC.RAIL] = 0.0,
    [eVC.OPEN_WHEEL] = 0.0
}

VehicleMaxWeights = {
    ['ambulance'] = 150.0,
    ['streiter'] = 120.0,
    ['boxville'] = 50.0,
    ['taxi'] = 30.0,
    ['policeb'] = 10.0,
    ['riot'] = 500.0,
    ['riot2'] = 1500.0,
    ['vagrant'] = 20.0,
    ['policet'] = 250.0,
    ['barracks'] = 500.0,
    ['barracks3'] = 500.0,
    ['vetir'] = 500.0,
    ['stockade'] = 500.0,
    ['stockade3'] = 500.0,
    ['g6stockade2'] = 500.0,
    ['pounder'] = 1000.0,
    ['pounder2'] = 1000.0,
    ['tug'] = 600.0,
    ['terbyte'] = 800.0,
    ['rubble'] = 300.0,
    ['biff'] = 300.0,
    ['tiptruck'] = 200.0,
    ['tiptruck2'] = 300.0,
    ['cargobob'] = 200.0,
    ['squalo'] = 100.0,
    ['speeder'] = 100.0,
    ['speeder2'] = 100.0,
    ['marquis'] = 125.0,
    ['seashark'] = 5.0,
    ['seashark2'] = 5.0,
    ['packer'] = 200.0,
    ['tractor2'] = 50.0,
    ['scrap'] = 300.0,
    ['swatstoc'] = CHECK_SERVER_ID("unity_legacy") and 500.0 or 200.0,
    ['freightcont2'] = 400.0,
    ['toroslbwk'] = 120.0,
    ['phantom'] = 200.0,
    ['brickadeb'] = 1000.0,
    ['gbvoyagerb'] = 1000.0,
    ['gbvoyagerb2'] = 500.0,
    ['winky'] = 50.0
}

VehicleClassSlots = {
    [eVC.COMPACT] = 20,
    [eVC.SEDAN] = 20,
    [eVC.SUV] = 35,
    [eVC.COUPE] = 20,
    [eVC.MUSCLE] = 25,
    [eVC.SPORT_CLASSIC] = 15,
    [eVC.SPORT] = 15,
    [eVC.SUPER] = 10,
    [eVC.MOTORCYCLE] = 5,
    [eVC.OFF_ROAD] = 40,
    [eVC.INDUSTRIAL] = 40,
    [eVC.UTILITY] = 45,
    [eVC.VAN] = 50,
    [eVC.CYCLE] = 0,
    [eVC.BOAT] = 20,
    [eVC.HELICOPTER] = 10,
    [eVC.PLANE] = 20,
    [eVC.SERVICE] = 20,
    [eVC.EMERGENCY] = 30,
    [eVC.MILITARY] = 30,
    [eVC.COMMERCIAL] = 60,
    [eVC.RAIL] = 0,
    [eVC.OPEN_WHEEL] = 0
}

VehicleModelSlots = {
}

TrunkIllegalSlots = 3

DefaultVehicleMaxParcels = {
    ['benson'] = 24,
    ['pounder'] = 30,
    ['pounder2'] = 30,
    ['mule'] = 16,
    ['mule2'] = 16,
    ['mule3'] = 16,
    ['mule4'] = 16,
    ['boxville'] = 12,
    ['boxville2'] = 12,
    ['boxville3'] = 12,
    ['boxville4'] = 12,
    ['boxville5'] = 12,
    ['speedo'] = 8,
    ['speedo2'] = 8,
    ['speedo4'] = 8,
    ['burrito'] = 8,
    ['burrito2'] = 8,
    ['burrito3'] = 8,
    ['burrito4'] = 8,
    ['burrito5'] = 8,
    ['rumpo'] = 6,
    ['rumpo2'] = 6,
    ['rumpo3'] = 6,
    ['youga'] = 6,
    ['youga2'] = 6,
    ['youga3'] = 6
}

DefaultHelicamVehicles = {
    ["polmav"] = true,
    ["polmav_killer"] = true,
    ["mavericksasp"] = true,
    ["newsmav"] = false
}

NonPhysicalTrunkVehicles = {
    ['ambulance'] = true,
    ['bison'] = true,
    ['bison2'] = true,
    ['bison3'] = true,
    ['toros'] = true,
    ['bobcatxl'] = true,
    ['boxville'] = true,
    ['boxville2'] = true,
    ['boxville3'] = true,
    ['boxville4'] = true,
    ['boxville5'] = true,
    ['burrito'] = true,
    ['burrito2'] = true,
    ['burrito3'] = true,
    ['burrito4'] = true,
    ['burrito5'] = true,
    ['mule'] = true,
    ['mule2'] = true,
    ['mule3'] = true,
    ['pounder'] = true,
    ['pounder2'] = true,
    ['tug'] = true,
    ['gburrito'] = true,
    ['gbemerussb1'] = true,
    ['gburrito2'] = true,
    ['journey'] = true,
    ['paradise'] = true,
    ['pony'] = true,
    ['pony2'] = true,
    ['rumpo'] = true,
    ['rumpo2'] = true,
    ['rumpo3'] = true,
    ['speedo'] = true,
    ['speedo2'] = true,
    ['surfer'] = true,
    ['surfer2'] = true,
    ['taco'] = true,
    ['youga'] = true,
    ['youga2'] = true,
    ['stockade'] = true,
    ['stockade3'] = true,
    ['g6stockade2'] = true,
    ['terbyte'] = true,
    ['tiptruck'] = true,
    ['tiptruck2'] = true,
    ['rubble'] = true,
    ['biff'] = true,
    ['swatstoc'] = true,
    ['freightcont2'] = true,
    ['toroslbwk'] = true,

    ['jetmax'] = true,
    ['marquis'] = true,
    ['speeder'] = true,
    ['squalo'] = true,
    ['lwscir'] = true,
    ['suntrap'] = true,
    ['tropic'] = true,
    ['bagger'] = true,
    ['faggio'] = true,
    ['faggio2'] = true,
    ['faggio3'] = true,
    ['sovereign'] = true,
    ['policeb'] = true,
    ['policet'] = true,
    ['riot'] = true,
    ['riot2'] = true,
    ['packer'] = true,
    ['tractor2'] = true,
    ['scrap'] = true,
    ['phantom'] = true,
    ['brickadeb'] = true,
    ['gbvoyagerb'] = true,
    ['gbvoyagerb2'] = true,
    ['winky'] = true
}

VehicleRespawnRateLimit = 30 * 1000

MileageWearTiers = {
    { km = 1000.0, topSpeedLoss = 3, powerLoss = 5 },
    { km = 2500.0, topSpeedLoss = 8, powerLoss = 12 },
    { km = 5000.0, topSpeedLoss = 15, powerLoss = 25 }
}

RanksFuelConsumptionMultipliers = {
    ['vip'] = 1.0,
    ['vip+'] = 0.9,
    ['mvp'] = 0.7,
    ['elite'] = 0.5,
    ['prestige'] = 0.5
}

RanksVehicleMaxWeightMultipliers = {
    ['vip'] = 1.5,
    ['vip+'] = 2.0,
    ['mvp'] = 2.0,
    ['elite'] = 2.0,
    ['prestige'] = 2.0
}

TrunkAnimations = {
    {
        entry = { dict = 'pazeee@trunka@animations', name = 'pazeee@trunka@clip' },
        exit = { dict = 'pazeee@trunkb@animations', name = 'pazeee@trunkb@clip' }
    },
    {
        entry = { dict = 'pazeee@trunkc@animations', name = 'pazeee@trunkc@clip' },
        exit = { dict = 'pazeee@trunkd@animations', name = 'pazeee@trunkd@clip' }
    },
    {
        entry = { dict = 'pazeee@trunke@animations', name = 'pazeee@trunke@clip' },
        exit = { dict = 'pazeee@trunkf@animations', name = 'pazeee@trunkf@clip' }
    },
    {
        entry = { dict = 'pazeee@trunkg@animations', name = 'pazeee@trunkg@clip' },
        exit = { dict = 'pazeee@trunkh@animations', name = 'pazeee@trunkh@clip' }
    },
    {
        entry = { dict = 'pazeee@trunki@animations', name = 'pazeee@trunki@clip' },
        exit = { dict = 'pazeee@trunkj@animations', name = 'pazeee@trunkj@clip' }
    },
    {
        entry = { dict = 'pazeee@trunkk@animations', name = 'pazeee@trunkk@clip' },
        exit = { dict = 'pazeee@trunkl@animations', name = 'pazeee@trunkl@clip' }
    },
    {
        entry = { dict = 'pazeee@trunkm@animations', name = 'pazeee@trunkm@clip' },
        exit = { dict = 'pazeee@trunkn@animations', name = 'pazeee@trunkn@clip' }
    },
    {
        entry = { dict = 'pazeee@trunko@animations', name = 'pazeee@trunko@clip' },
        exit = { dict = 'pazeee@trunkp@animations', name = 'pazeee@trunkp@clip' }
    }
}

DefaultTrunkPlace = {
    anim = 1,
    offset = vec3(0.0, -2.2, 0.5),
    rotation = vec3(0.0, 0.0, 0.0),
    hideWhenClosed = true,
    keepTrunkOpen = false
}


UnconfiguredTrunkBehavior = 'legacy'

LegacyTrunkPlace = {
    anim = { dict = 'timetable@floyd@cryingonbed@base', name = 'base' },
    offset = vec3(0.0, -2.2, 0.5),
    rotation = vec3(0.0, 0.0, 0.0),
    hideWhenClosed = true,
    keepTrunkOpen = false
}

MaxTrunkPlaces = 2

TrunkAnimDuration = 3000
TrunkMovingSpeed = 1.5
TrunkEntryMaxDrift = 1.0
