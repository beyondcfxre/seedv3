--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

CrewsMode = 'organization'

local CrewInvitationPolicy = CrewInvitationPolicy

CrewBaseCreationCost = 1600000
CrewMaxLevel = 100
CrewMaxNameLength = 32
CrewChestMaxWeight = 200
CrewChestSlots = 50
CrewLevelUpXpThreshold = 1000
CrewJoinCooldown = 4 * 24 * 60 * 60
CrewMinPlayTime = 8 * 60 * 60 * 1000
PrincipalCrewMinPlayTime = 16 * 60 * 60 * 1000

OrgMaxLabelLength = 32

CrewCapacityRanksBonus = {
    ['vip+'] = 1,
    ['mvp'] = 2,
    ['elite'] = 3,
    ['prestige'] = 4
}

CrewCapacityPerLevel = {
    [1] = 4,
    [5] = 6,
    [10] = 7
}

PrincipalCrewCapacityPerLevel = {
    [1] = 10,
    [5] = 14,
    [10] = 18,
    [15] = 20,
    [20] = 22,
    [25] = 24
}

ClothesShops = {
    {
        coords = vector4(5109.614, -4684.009, 1.679, 167.133),
        npcModel = `csb_chin_goon`,
        crew = 'blackmarket_officiel'
    },
}

if CHECK_SERVER_ID("unity_legacy") then
    table.insert(ClothesShops, {
        coords = vector4(19.033, -2687.963, 11.007, 224.420),
        npcModel = `csb_chin_goon`,
        crew = 'ace_ace'
    })
end

XpThresholds = {
    600,
    1860,
    5325,
    11650,
    20230,
    32230,
    47050,
    66355,
    89105,
    115495,
    144745,
    176985,
    212345,
    250955,
    292945,
    338445,
    387585,
    440495,
    497305,
    558145,
    624045,
    696035,
    775145,
    862405
}

Factions = {
    { id = "cartel", label = "Cartel", influence = 1.5 },
    { id = "organisation", label = "Organisation", influence = 1.3 },
    { id = "gang",   label = "Gang",   influence = 1.0 }
}

IndependentCreationCost = 1600000
RecruiterNpcs = false
Lester = {
    model = 'ig_lestercrest',
    coords = vector4(1275.2, -1721.1, 54.66, 25.0),
}
LockpickAnimDuration = 20000

Positions = {
    {
        id = "recruiter",
        label = "Recruteur",
        isMandatory = false,
        blipSprite = 409,
    },
    {
        id = "stash",
        label = "Coffre",
        isMandatory = true,
        blipSprite = 568,
        hasInteraction = true,
        principalOnly = true,
        helpText = "pour ouvrir le coffre"
    }
}

CrewGrades = {
    { type = "default",   label = "Associé" },
    { type = "soldier",   label = "Soldat" },
    { type = "captain",   label = "Capitaine" },
    { type = "underboss", label = "Sous-boss" },
    { type = "coboss",    label = "Bras droit" },
    { type = "boss",      label = "Boss" }
}

DefaultCrewData = {
    xp = 0,
    invitation_policy = CrewInvitationPolicy.INVITATION_ONLY
}

VehicleBuyer = {
    Locations = {
    },
    PayRate = 0.01,
    MaxPay = 100000,
}

AntiLockpickLevels = {
    {
        maxAttempts = 3,
        baits = 2,
        baitingChance = 5,
        gap = 6
    },
    {
        maxAttempts = 2,
        baits = 3,
        baitingChance = 8,
        gap = 4,
        requiresAdvancedKit = true
    },
    {
        maxAttempts = 1,
        baits = 4,
        baitingChance = 8,
        gap = 4,
        requiresAdvancedKit = true
    }
}

StolenVehicleProtectionDays = 7
