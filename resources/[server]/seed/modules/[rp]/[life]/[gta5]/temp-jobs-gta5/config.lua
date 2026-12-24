--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

if MAP == 'london' then
    CFG.Center = {
        blip = { sprite = 407, name = i18n('jobs_center') },
        ped = { model = `a_f_y_business_02`, coords = nil, name = i18n('jobs_center_chief'), scenario = 'WORLD_HUMAN_STAND_IMPATIENT' }
    }

    CFG.TempJobs = {}
elseif PROJECT == 'rp:ninja' then
    CFG.TempJobs = {
        ['mine'] = {
            label = i18n('mine'),
            description = i18n('mine_desc'),
            dutyPed = {
                coords = vec4(-2291.257, 695.152, 530.195, 63.943),
                model = `mp_m_freemode_01`,
                npcOutfitId = "outfit_tkj_suna",
                name = i18n('mine_chief')
            },
        },

        ['lumberjack'] = {
            label = i18n('lumberjack'),
            description = i18n('lumberjack_desc'),
            dutyPed = {
                coords = vec4(1496.862, 259.123, 584.262, 21.479),
                model = `mp_m_freemode_01`,
                npcOutfitId = "outfit_konoha_light_armor",
                name = i18n('duty_chief')
            },
            blockMovementClipsetChange = true,
        }
    }
elseif CHECK_SERVER_ID("hurricane") then
    CFG.Center = {
        blip = { sprite = 407, name = i18n('jobs_center') },
        ped = { model = `a_f_y_business_02`, coords = vector4(-268.348, -958.088, 30.223, 207.391), name = i18n('jobs_center_chief'), scenario = 'WORLD_HUMAN_STAND_IMPATIENT' }
    }

    CFG.TempJobs = {
        ['garbage_farm'] = {
            label = 'Recycleur',
            description = "Devenez recycleur(euse) et contribuez à la ville en recyclant les déchets.",
            blip = { sprite = 467, name = 'Recycleur' },
            dutyPed = { coords = vec4(-320.323, -1532.342, 26.576, 319.844), model = `s_m_m_gardener_01`, name = 'Recycleur' },
            vehicle = {
                model = 'rumpo',
                platePrefix = 'GARB',
                outCoords = vec4(-327.452, -1522.913, 26.536, 264.637),
                putCoords = vec3(-320.037, -1525.849, 26.551),
                trunk = true,
                livery = 1
            },
        },
        ['mine_farm'] = {
            label = 'Mineur',
            description = "Récoltez des minerais bruts dans la carrière Davis Quartz. Équipement de sécurité fourni sur place.",
            blip = { sprite = 618, name = 'Mine' },
            dutyPed = { coords = vec4(2527.926, 2616.924, 36.957, 272.779), model = `s_m_y_construct_02`, name = 'Mine' },
            vehicle = {
                model = 'rumpo',
                platePrefix = 'MINE',
                outCoords = vec4(2529.057, 2629.320, 36.945, 278.668),
                putCoords = vec3(2528.530, 2633.222, 36.945),
                trunk = true,
                livery = 1
            },
        },
    }
else
    CFG.Center = {
        blip = { sprite = 407, name = i18n('jobs_center') },
        ped = { model = `a_f_y_business_02`, coords = vector4(-268.348, -958.088, 30.223, 207.391), name = i18n('jobs_center_chief'), scenario = 'WORLD_HUMAN_STAND_IMPATIENT' }
    }

    CFG.TempJobs = {
        ['electrician'] = {
            label = i18n('electrician'),
            description = i18n('electrician_desc'),
            blip = { sprite = 769, name = i18n('power_plant') },
            dutyPed = { coords = vector4(678.122, 74.145, 82.133, 264.716), model = `s_m_m_janitor`, name = i18n('electrician') },
            vehicle = {
                model = 'boxville',
                platePrefix = 'ELEC',
                outCoords = vector4(687.894, 54.583, 82.505, 242.235),
                putCoords = vector3(689.274, 71.982, 82.774)
            },
            outfit = {
                male = {
                    torso = 1,
                    torso2 = 'Male_Heist:12',
                    torso2Texture = 1,
                    undershirt = 15,
                    legs = 'Male_Heist:5',
                    legsTexture = 1,
                    shoes = 'Male_freemode_Pilot:0',
                    shoesTexture = 0,
                    head = 'mp_m_heist3:8',
                    headTexture = 2
                },
                female = {
                    torso = 3,
                    torso2 = 'Female_Heist:13',
                    torso2Texture = 1,
                    undershirt = 15,
                    legs = 'Female_Heist:6',
                    legsTexture = 1,
                    shoes = 'Female_freemode_Pilot:0',
                    shoesTexture = 0,
                    head = 'mp_f_heist3:8',
                    headTexture = 2
                }
            }
        },

        ['mine'] = {
            label = i18n('mine'),
            description = i18n('mine_desc'),
            blip = { sprite = 618, name = i18n('mine') },
            dutyPed = { coords = vector4(2946.226, 2746.730, 42.385, 284.023), model = `s_m_y_construct_02`, name = i18n('mine_chief') },
            outfit = {
                male = {
                    torso = 0,
                    torso2 = 0,
                    torso2Texture = 0,
                    undershirt = 'Male_Heist:4',
                    legs = 'Male_Heist:3',
                    legsTexture = 0,
                    shoes = 'Male_Heist:2',
                    shoesTexture = 0,
                    head = 'mp_m_heist3:8',
                    headTexture = 0
                },
                female = {
                    torso = 0,
                    torso2 = 0,
                    torso2Texture = 0,
                    undershirt = 'Female_Heist:4',
                    legs = 'Female_Heist:3',
                    legsTexture = 0,
                    shoes = 'Female_Heist:1',
                    shoesTexture = 0,
                    head = 'mp_f_heist3:8',
                    headTexture = 0
                }
            }
        },
    }

    if CHECK_SERVER(eServerType.HURRICANE) then
        CFG.TempJobs['deliveryman'] = {
            label = i18n("deliveryman"),
            description = i18n("deliveryman_desc"),
            blip = { sprite = 501, name = i18n("deliveryman") },
            dutyPed = { coords = vector4(54.079, 109.891, 78.170, 164.726), model = `s_m_m_postal_01`, name = 'Livreur de colis' },
            vehicle = {
                model = 'boxville2',
                platePrefix = 'GOPO',
                outCoords = vector4(57.592, 103.151, 77.994, 161.184),
                putCoords = vector3(66.305, 120.297, 78.102)
            },
            outfit = {
                male = {
                    torso = 11,
                    torso2 = 'mp_m_heist3:4',
                    torso2Texture = 6,
                    undershirt = 15,
                    legs = 13,
                    legsTexture = 1,
                    shoes = 'mp_m_bikerdlc_01:6',
                    shoesTexture = 0,
                    head = 'mp_m_heist3:5',
                    headTexture = 1
                },
                female = {
                    torso = 9,
                    torso2 = 9,
                    torso2Texture = 0,
                    undershirt = 15,
                    legs = 'Female_Heist:2',
                    legsTexture = 0,
                    shoes = 'mp_f_bikerdlc_01:8',
                    shoesTexture = 0,
                    head = 6,
                    headTexture = 0
                }
            }
        }

        CFG.TempJobs['garbage'] = {
            label = i18n('garbage'),
            description = i18n('garbage_desc'),
            blip = { sprite = 467, name = i18n('garbage') },
            dutyPed = { coords = vector4(-321.079, -1532.891, 26.600, 300.726), model = `s_m_y_garbage`, name = 'Eboueur' },
            vehicle = {
                model = 'trash',
                platePrefix = 'TRASH',
                outCoords = vector4(-326.592, -1524.151, 26.994, -101.184),
                putCoords = vector3(-312.592, -1526.151, 26.594)
            },
            outfit = {
                male = {
                    torso = 'Male_Heist:49',
                    torso2 = 'Male_Heist:4',
                    torso2Texture = 0,
                    undershirt = 'Male_Heist:4',
                    undershirtTexture = 0,
                    legs = 'Male_Heist:3',
                    legsTexture = 0,
                    shoes = 'Male_freemode_Pilot:0',
                    shoesTexture = 0
                },
                female = {
                    torso = 'Female_Heist:55',
                    torso2 = 'Female_Heist:4',
                    torso2Texture = 0,
                    undershirt = 'Female_Heist:4',
                    undershirtTexture = 0,
                    legs = 'Female_Heist:3',
                    legsTexture = 0,
                    shoes = 'Female_Heist:1',
                    shoesTexture = 0
                }
            }
        }
    else
        CFG.TempJobs['poolcleaner'] = {
            label = i18n('pool_cleaning'),
            description = i18n('pool_cleaning_desc'),
            blip = { sprite = 768, name = i18n('pool_cleaning') },
            dutyPed = { coords = vector4(719.484, -909.267, 23.116, 101.119), model = `s_m_y_dwservice_02`, name = i18n('pool_cleaner') },
            vehicle = {
                model = 'utillitruck3',
                platePrefix = 'POOL',
                outCoords = vector4(755.032, -877.252, 24.072, 271.784),
                putCoords = vector3(739.532, -877.418, 24.042)
            },
            outfit = {
                male = {
                    torso = 1,
                    torso2 = 'Male_Heist:12',
                    torso2Texture = 2,
                    undershirt = 15,
                    legs = 'Male_Heist:5',
                    legsTexture = 2,
                    shoes = 'Male_freemode_Pilot:0',
                    shoesTexture = 0
                },
                female = {
                    torso = 3,
                    torso2 = 'Female_Heist:13',
                    torso2Texture = 2,
                    undershirt = 15,
                    legs = 'Female_Heist:6',
                    legsTexture = 2,
                    shoes = 'Female_freemode_Pilot:0',
                    shoesTexture = 0
                }
            }
        }

        CFG.TempJobs['lumberjack'] = {
            label = i18n('lumberjack'),
            description = i18n('lumberjack_desc'),
            blip = { sprite = 478, colour = 56, name = i18n('lumbering') },
            dutyPed = { coords = vector4(-471.273, 5352.800, 79.718, 47.742), model = `s_m_m_cntrybar_01`, name = i18n('duty_chief') },
            blockMovementClipsetChange = true,
            outfit = {
                male = {
                    torso = 1,
                    torso2 = 'Male_freemode_hipster:8',
                    torso2Texture = 0,
                    undershirt = 15,
                    legs = 'mp_m_lowrider_01:1',
                    legsTexture = 0,
                    shoes = 12,
                    shoesTexture = 0
                },
                female = {
                    torso = 1,
                    torso2 = 'mp_f_xmas_03:1',
                    torso2Texture = 0,
                    undershirt = 15,
                    legs = 'mp_f_sum:3',
                    legsTexture = 0,
                    shoes = 'mp_f_smuggler_01:0',
                    shoesTexture = 0
                }
            }
        }
    end
end

Modules.Get('temp-jobs-gta5'):CFG(CFG)
