--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.MaxAlivePetsPerCharacter = 1
CFG.MaxDistanceToFeedPet = 2.0
CFG.VeterinaryDuration = 3600
CFG.VeterinaryPriceMultiplier = 0.05

CFG.Statuses = {
    ["hunger"] = {
        maximum = 100,
        update = {
            interval = 12 * 60,
            decreaseBy = 1,
        }
    },
    ["thirst"] = {
        maximum = 100,
        update = {
            interval = 7 * 60,
            decreaseBy = 1,
        }
    },
    ["happiness"] = {
        maximum = 100,
        update = {
            interval = 5 * 60,
            decreaseBy = 1,
        }
    },
}

CFG.Ball = {
    name = "pet_ball",
    icon = "pet_ball",
    label = i18nU('pet_ball'),
    weight = 0.2,
    description = "Une balle pour votre compagnon. Vous la lancez, il la rapporte, personne ne se lasse.",
    model = `prop_tennis_ball`,

    minHappiness = 60,
    happinessGain = 10,

    throwDistance = 10.0,
    returnDistance = 1.5,

    handOffset = vec3(0.02, 0.03, 0.0),
    throwReleaseDelay = 450,
    flightDuration = 700,
    flightHeight = 3.5,
    fetchTimeout = 20 * 1000,
    minFetchDuration = 3 * 1000,

    fetchReachDistance = 2.0,
    pickupDistance = 2.0,
    droppedTtl = 60 * 1000,

    mouthBone = 'BONETAG_HEAD',
    mouthForwardRatio = 0.05,
    mouthDrop = -0.04,

    mouthOffsets = {}
}

CFG.Combat = {
    attackDuration = 20 * 1000,
    attackerReportCooldown = 2 * 1000,
}

CFG.Items = {
    {
        name = "pet_croquettes",
        icon = "pet_croquettes",
        label = "Croquettes",
        weight = 0.05,
        description = "Des croquettes pour animaux. Médor adore, vos narines un peu moins.",
        status = {
            {"hunger", 2},
            {"happiness", 1}
        },
    },
    {
        name = "pet_pate",
        icon = "pet_pate",
        label = "Pâté",
        weight = 0.05,
        description = "De la pâtée pour animaux. Odeur redoutable, enthousiasme garanti côté museau.",
        status = {
            {"hunger", 12},
            {"thirst", 2},
            {"happiness", 5}
        }
    }
}

Modules.Get("pets-gta5"):CFG(CFG)