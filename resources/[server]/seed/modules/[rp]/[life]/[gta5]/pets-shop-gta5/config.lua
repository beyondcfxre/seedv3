--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.MaxPetsPerCharacter = 5
CFG.MaxPetNameLength = 20
CFG.MinPetNameLength = 3
CFG.PetGiveBackPercentage = 0.15

local SmallDogsScenarios = {
    interacting = "WORLD_DOG_BARKING_SMALL",
    idling = "WORLD_DOG_SITTING_SMALL"
}

CFG.Pets = {
    {
        uniqueId = "retriever",
        model = "a_c_retriever", 
        label = "Golden Retriever", 
        category = "dog",
        price = 55000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_RETRIEVER",
            idling = "WORLD_DOG_SITTING_RETRIEVER"
        }
    },
    {
        uniqueId = "rottweiler",
        model = "a_c_rottweiler",
        label = "Rottweiler",
        category = "dog",
        price = 80000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_ROTTWEILER",
            idling = "WORLD_DOG_SITTING_ROTTWEILER"
        }
    },
    {
        uniqueId = "shepherd",
        model = "a_c_shepherd",
        label = "Berger",
        category = "dog",
        price = 70000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_SHEPHERD",
            idling = "WORLD_DOG_SITTING_SHEPHERD"
        }
    },
    {
        uniqueId = "abdog",
        model = "abdog",
        label = "American Bully",
        category = "dog",
        price = 90000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_ROTTWEILER",
            idling = "WORLD_DOG_SITTING_ROTTWEILER"
        }
    },
    {
        uniqueId = "akita_inu",
        model = "akita_inu",
        label = "Akita Inu",
        category = "dog",
        price = 115000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_ROTTWEILER",
            idling = "WORLD_DOG_SITTING_ROTTWEILER"
        }
    },
    {
        uniqueId = "westy",
        model = "a_c_westy",
        label = "Westie",
        category = "dog",
        price = 20000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "pug",
        model = "a_c_pug",
        label = "Carlin",
        category = "dog",
        price = 35000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "poodle",
        model = "a_c_poodle",
        label = "Caniche",
        category = "dog",
        price = 25000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "puppy_dalmatian",
        model = "ft-dalma",
        label = "Dalmatien",
        category = "puppy",
        price = 150000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "puppy_husky",
        model = "ft-phusky",
        label = "Bébé Husky",
        category = "puppy",
        price = 200000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "cat",
        model = "a_c_cat_01",
        label = "Chat Européen",
        category = "cat",
        price = 20000,
        scenarios = {}
    },
    {
        uniqueId = "bshorthair",
        model = "bshorthair",
        label = "British Shorthair",
        category = "cat",
        price = 35000,
        scenarios = {}
    },
    {
        uniqueId = "hen",
        model = "a_c_hen",
        label = "Poule",
        category = "poultry",
        female = true,
        price = 15000,
        scenarios = {
            interacting = "WORLD_HEN_PECKING",
            idling = "WORLD_HEN_STANDING"
        }
    },
    {
        uniqueId = "bengala_tiger",
        model = "FT_Bengala",
        label = "Tigre du Bengale",
        category = "exotic",
        price = 4000000,
        scenarios = {}
    },
    {
        uniqueId = "bernard",
        model = "bernard",
        label = "Saint-bernard",
        category = "dog",
        price = 150000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_RETRIEVER",
            idling = "WORLD_DOG_SITTING_RETRIEVER"
        }
    },
    {
        uniqueId = "boxer",
        model = "ft-boxer",
        label = "Boxer",
        category = "dog",
        price = 95000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_RETRIEVER",
            idling = "WORLD_DOG_SITTING_RETRIEVER"
        }
    },
    {
        uniqueId = "puppy_shiba",
        model = "ft-shiba",
        label = "Bébé Shiba",
        category = "puppy",
        price = 160000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "russel",
        model = "russel",
        label = "Russel",
        category = "dog",
        price = 95000,
        scenarios = SmallDogsScenarios
    },
    {
        uniqueId = "dalmatian",
        model = "dalmatian",
        label = "Dalmatian",
        category = "dog",
        price = 100000,
        scenarios = {
            interacting = "WORLD_DOG_BARKING_ROTTWEILER",
            idling = "WORLD_DOG_SITTING_ROTTWEILER"
        }
    },
    {
        uniqueId = "puppy_bulldog",
        model = "ft-pbulldog",
        label = "Bébé Bulldog",
        category = "puppy",
        price = 120000,
        scenarios = SmallDogsScenarios
    }
}


if MAP == 'london' then
    CFG.Zones = {
        {
            npcModel = `a_m_m_rurmeth_01`,
            npcCoords = vec4(796.201, 943.245, 4.168, 32.52),
            petsToSell = {
                {petUid = "retriever", coords = vec4(797.541, 941.321, 4.207, 32.52)},
                {petUid = "rottweiler", coords = vec4(798.834, 942.159, 4.209, 32.52)},
                {petUid = "shepherd", coords = vec4(799.829, 943.091, 4.211, 32.52)},
                {petUid = "abdog", coords = vec4(800.911, 943.839, 4.219, 32.52)},
                {petUid = "akita_inu", coords = vec4(802.140, 944.595, 4.222, 32.52)}
            }
        },
        {
            npcModel = `a_m_m_rurmeth_01`,
            npcCoords = vec4(-685.027, 596.839, 3.581, 137.13),
            petsToSell = {
                {petUid = "retriever", coords = vec4(-685.982, 597.748, 3.598, 174.85)},
                {petUid = "rottweiler", coords = vec4(-687.641, 598.033, 3.600, 174.85)},
                {petUid = "shepherd", coords = vec4(-684.123, 596.192, 3.594, 104.44)},
                {petUid = "abdog", coords = vec4(-683.761, 594.796, 3.595, 104.44)},
                {petUid = "akita_inu", coords = vec4(-683.539, 593.626, 3.593, 104.44)}
            }
        }
    }
elseif CHECK_SERVER_ID("hurricane") or CHECK_SERVER_ID("hurricane") then
    CFG.Zones = {
        {
            npcModel = `a_m_m_rurmeth_01`,
            npcCoords = vec4(439.808, 6454.638, 27.769, 38.522),
            petsToSell = {
                {petUid = "retriever", coords = vec4(441.480, 6455.951, 27.738, 53.887)},
                {petUid = "rottweiler", coords = vec4(442.004, 6456.943, 27.760, 53.540)},
                {petUid = "shepherd", coords = vec4(442.767, 6457.827, 27.781, 49.896)}
            }
        },
        {
            npcModel = `a_f_y_vinewood_01`,
            npcCoords = vec4(1773.816, 4592.995, 36.785, 199.694),
            petsToSell = {
                {petUid = "westy", coords = vec4(1774.838, 4593.654, 36.762, 186.186)},
                {petUid = "pug", coords = vec4(1775.943, 4593.806, 36.739, 188.351)},
                {petUid = "poodle", coords = vec4(1776.865, 4594.055, 36.720, 189.163)}
            }
        },
        {
            npcModel = `a_f_m_soucentmc_01`,
            npcCoords = vec4(1128.088, -478.723, 65.007, 168.329),
            petsToSell = {
                {petUid = "cat", coords = vec4(1126.779, -478.420, 65.006, 161.863)}
            }
        },
        {
            npcModel = `a_m_m_hillbilly_01`,
            npcCoords = vec4(346.851, 927.410, 202.272, 181.343),
            petsToSell = {
                {petUid = "hen", coords = vec4(347.840, 927.446, 202.280, 187.077)}
            }
        }
    }
else
    CFG.Zones = {
        {
            npcModel = `a_m_m_rurmeth_01`,
            npcCoords = vec4(439.808, 6454.638, 27.769, 38.522),
            petsToSell = {
                {petUid = "retriever", coords = vec4(441.480, 6455.951, 27.738, 53.887)},
                {petUid = "rottweiler", coords = vec4(442.004, 6456.943, 27.760, 53.540)},
                {petUid = "shepherd", coords = vec4(442.767, 6457.827, 27.781, 49.896)},
                {petUid = "abdog", coords = vec4(440.811, 6455.412, 27.721, 50.466)},
                {petUid = "akita_inu", coords = vec4(443.321, 6458.716, 27.802, 52.360)},
                {petUid = "bernard", coords = vec4(443.979, 6459.485, 27.807, 62.856)},
                {petUid = "boxer", coords = vec4(438.390, 6453.104, 27.792, 47.979)},
                {petUid = "russel", coords = vec4(439.069, 6453.958, 27.775, 53.738)},
                {petUid = "dalmatian", coords = vec4(437.822, 6452.241, 27.807, 51.449)}
            }
        },
        {
            npcModel = `a_f_y_vinewood_01`,
            npcCoords = vec4(1773.816, 4592.995, 36.785, 199.694),
            petsToSell = {
                {petUid = "westy", coords = vec4(1774.838, 4593.654, 36.762, 186.186)},
                {petUid = "pug", coords = vec4(1775.943, 4593.806, 36.739, 188.351)},
                {petUid = "poodle", coords = vec4(1776.865, 4594.055, 36.720, 189.163)},
                {petUid = "puppy_dalmatian", coords = vec4(1775.039, 4594.903, 36.745, 189.584)},
                {petUid = "puppy_husky", coords = vec4(1776.269, 4595.255, 36.718, 179.433)},
                {petUid = "puppy_shiba", coords = vec4(1777.385, 4595.222, 36.697, 195.591)},
                {petUid = "puppy_bulldog", coords = vec4(1777.815, 4594.341, 36.700, 196.663)}
            }
        },
        {
            npcModel = `a_f_m_soucentmc_01`,
            npcCoords = vec4(1124.286, -647.155, 55.705, 283.239),
            petsToSell = {
                {petUid = "cat", coords = vec4(1124.134, -646.492, 55.705, 284.619)},
                {petUid = "bshorthair", coords = vec4(1124.045, -645.539, 55.708, 284.865)}
            }
        },
        {
            npcModel = `a_m_m_hillbilly_01`,
            npcCoords = vec4(346.851, 927.410, 202.272, 181.343),
            petsToSell = {
                {petUid = "hen", coords = vec4(347.840, 927.446, 202.280, 187.077)}
            }
        },
        {
            npcModel = `a_m_y_hippy_01`,
            npcCoords = vec4(5130.555, -4620.150, 1.244, 166.175),
            petsToSell = {
                {petUid = "bengala_tiger", coords = vec4(5132.186, -4620.838, 1.247, 176.565)}
            }
        }
    }
end

Modules.Get("pets-shop-gta5"):CFG(CFG)