--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local AutoEventType = AutoEventType
local AutoEventTarget = AutoEventTarget

EventsDisabled = IS_PROJECT_ATTRIBUTE('wl') or CHECK_SERVER(eServerType.HURRICANE)

InvitationTimeout = 1000 * 30

IntervalMaxAndMin = { 40 * 60 * 1000, 60 * 60 * 1000 }

StolenVehiclePayPercent = 20

StealVehicleContainerDecorModels = {
    "baller",
    "cavalcade",
    "dubsta",
    "granger",
    "huntley",
    "rocoto",
    "schafter2",
    "oracle",
    "tailgater",
    "felon",
}

ThreatsGuardModels = { "s_m_m_highsec_01", "s_m_m_highsec_02", "s_m_m_chemsec_01" }

ThreatsGuardWeapon = "WEAPON_PISTOL"

if CHECK_SERVER_ID("unity_legacy") then
    Events = {
        {
            type = AutoEventType.THREATS,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 30,
            label = i18n("threats_intimidation"),
            price = 5000,
            duration = 15 * 60 * 1000,
            extra = {
                missions = {
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(1735.41, 6423.11, 33.34, 335.57) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(839.38, 4226.61, 50.41, 9.89) },
                        participatingDistance = 2500.0,
                        reward = 15000
                    },
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(-48.94, 1894.65, 194.36, 97.65) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(1663.16, 45.42, 171.24, 242.41) },
                        participatingDistance = 2500.0,
                        reward = 25000
                    },
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(-1826.93, 803.57, 137.42, 47.86) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(-1117.44, 4375.27, 11.93, 339.56) },
                        participatingDistance = 2500.0,
                        reward = 50000
                    }
                },
            }
        },
        {
            type = AutoEventType.GO_FAST,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 20,
            label = "Go Fast",
            price = 5000,
            duration = 15 * 60 * 1000,
            extra = {
                missions = {
                    {
                        from = vec4(-3054.77, 109.7, 10.61, 318.04),
                        to = vec4(1342.43, 4319.05, 36.99, 176.1),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "sultanrs",
                        participatingDistance = 2500.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    },
                    {
                        from = vec4(-651.36, -1146.84, 8.15, 166.42),
                        to = vec4(2675.69, 1369.53, 23.53, 85.91),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "oracle2",
                        participatingDistance = 1350.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    },
                    {
                        from = vec4(1718.41, 3885.89, 33.9, 101.19),
                        to = vec4(-383.98, 1215.02, 324.64, 176.1),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "comet3",
                        participatingDistance = 1500.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    }
                }
            }
        },
        {
            type = AutoEventType.KOTH,
            target = AutoEventTarget.ORGANIZATION,
            maxOrgs = 6,
            label = "King Of The Hill",
            duration = 15 * 60 * 1000,
            extra = {
                targetFaction = "gang",
                missions = {
                    {
                        label = i18n("illegal_events_loc_chiliad"),
                        center = vec3(431.734, 6466.559, 27.748),
                        radius = 75.0,
                        participatingDistance = 9000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = "Paleto bay",
                        center = vec3(-106.177, 6202.892, 30.016),
                        radius = 75.0,
                        participatingDistance = 12000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = "El burro height",
                        center = vec3(1516.945, -1751.744, 80.835),
                        radius = 75.0,
                        participatingDistance = 6500.0,
                        rewards = {
                            influenceForWinner = 30,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = "Sandy short",
                        center = vec3(1795.885, 3902.701, 35.273),
                        radius = 75.0,
                        participatingDistance = 9000.0,
                        rewards = {
                            influenceForWinner = 40,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = "Harmony",
                        center = vec3(242.046, 2586.806, 44.208),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = i18n("illegal_events_loc_san_chianski"),
                        center = vec3(3813.229, 4460.167, 3.017),
                        radius = 75.0,
                        participatingDistance = 9000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = "Grapseed",
                        center = vec3(1330.937, 4316.283, 37.075),
                        radius = 75.0,
                        participatingDistance = 9000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = i18n("illegal_events_loc_palmer_taylor"),
                        center = vec3(2747.054, 1543.753, 23.494),
                        radius = 75.0,
                        participatingDistance = 5000.0,
                        rewards = {
                            influenceForWinner = 40,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    }
                }
            }
        },
        {
            type = AutoEventType.PACKAGE,
            target = AutoEventTarget.ORGANIZATION,
            maxOrgs = 4,
            label = i18n("package"),
            duration = 15 * 60 * 1000,
            extra = {
                transportVehicle = "burrito3",
                missions = {
                    {
                        coords = vec3(976.580, -1823.629, 30.153),
                        distanceToParticipateFromSpawnLocation = 6000.0,
                        itemsInVehicleInventory = {
                            { name = "smg_clip", amount = 10 }
                        }
                    },
                    {
                        coords = vec3(-587.232, -1637.402, 18.852),
                        distanceToParticipateFromSpawnLocation = 6000.0,
                        itemsInVehicleInventory = {
                            { name = "smg_clip", amount = 10 }
                        }
                    },
                    {
                        coords = vec3(-177.586, 6442.545, 30.504),
                        distanceToParticipateFromSpawnLocation = 9000.0,
                        itemsInVehicleInventory = {
                            { name = "smg_clip", amount = 10 }
                        }
                    },
                    {
                        coords = vec3(209.600, 2751.152, 42.426),
                        distanceToParticipateFromSpawnLocation = 6000.0,
                        itemsInVehicleInventory = {
                            { name = "smg_clip", amount = 10 }
                        }
                    }
                },
                rewards = {
                    influenceForWinner = 50,
                    crewXpForParticipant = 11500,
                    crewXpForWinner = 5000
                }
            }
        },
        {
            type = AutoEventType.STEAL_VEHICLE,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 30,
            label = i18n("illegal_events_steal_vehicle"),
            price = 5000,
            duration = 20 * 60 * 1000,
            invitationDetails = i18n("illegal_events_lockpick_required"),
            extra = {
                requiredItem = "lockpick",
                missions = {
                    {
                        vehicleModel = "sultan3",
                        coords = vec4(-2027.419, -481.156, 10.570, 335.57),
                        searchRadius = 75.0,
                        buyerCoords = vec4(-2005.093, -493.173, 10.353, 181.014)
                    }
                },
            }
        }
    }
else
    Events = {
        {
            type = AutoEventType.THREATS,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 30,
            label = i18n("threats_intimidation"),
            price = 5000,
            duration = 15 * 60 * 1000,
            extra = {
                missions = {
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(1735.41, 6423.11, 33.34, 335.57) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(839.38, 4226.61, 50.41, 9.89) },
                        participatingDistance = 2500.0,
                        reward = 15000
                    },
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(-48.94, 1894.65, 194.36, 97.65) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(1663.16, 45.42, 171.24, 242.41) },
                        participatingDistance = 2500.0,
                        reward = 25000
                    },
                    {
                        criminal = { models = { "mp_m_bogdangoon", "g_m_m_armboss_01", "g_m_m_chiboss_01", "g_m_y_mexgoon_03", "g_m_m_korboss_01" }, position = vec4(-1826.93, 803.57, 137.42, 47.86) },
                        victim = { models = { "a_m_y_busicas_01", "a_m_m_business_01", "a_f_y_business_02", "a_m_y_business_03", "a_f_m_bevhills_01", "a_m_m_prolhost_01" }, position = vec4(-1117.44, 4375.27, 11.93, 339.56) },
                        participatingDistance = 2500.0,
                        reward = 50000
                    }
                },
            }
        },
        {
            type = AutoEventType.GO_FAST,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 20,
            label = "Go Fast",
            price = 5000,
            duration = 15 * 60 * 1000,
            extra = {
                missions = {
                    {
                        from = vec4(-3054.77, 109.7, 10.61, 318.04),
                        to = vec4(1342.43, 4319.05, 36.99, 176.1),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "sultanrs",
                        participatingDistance = 2500.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    },
                    {
                        from = vec4(-651.36, -1146.84, 8.15, 166.42),
                        to = vec4(2675.69, 1369.53, 23.53, 85.91),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "oracle2",
                        participatingDistance = 1350.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    },
                    {
                        from = vec4(1718.099, 3885.664, 34.429, 357.764),
                        to = vec4(-383.98, 1215.02, 324.64, 176.1),
                        criminalNpcModel = "mp_m_bogdangoon",
                        model = "comet3",
                        participatingDistance = 1500.0,
                        reward = 25000,
                        giveBackDistance = 17.0
                    }
                }
            }
        },
        {
            type = AutoEventType.KOTH,
            target = AutoEventTarget.ORGANIZATION,
            maxOrgs = 4,
            label = "King Of The Hill",
            duration = 15 * 60 * 1000,
            extra = {
                targetFaction = "gang",
                missions = {
                    {
                        label = i18n("illegal_events_loc_mountain_hangar"),
                        center = vec3(-857.118, 7630.271, 40.743),
                        radius = 75.0,
                        participatingDistance = 6000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = i18n("illegal_events_loc_roxwood_lighthouse"),
                        center = vec3(-191.933, 6955.378, 2.829),
                        radius = 75.0,
                        participatingDistance = 6000.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = i18n("illegal_events_loc_abandoned_hangar"),
                        center = vec3(1537.23, -2125.22, 75.92),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 30,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = "Camp Lost",
                        center = vec3(66.170, 3699.707, 38.755),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = i18n("illegal_events_loc_armenian_scrapyard"),
                        center = vec3(-473.631, -1727.426, 18.249),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        },
                    },
                    {
                        label = i18n("illegal_events_loc_sandy_lake"),
                        center = vec3(1328.823, 4335.556, 36.854),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = i18n("illegal_events_loc_palmer_taylor"),
                        center = vec3(2747.054, 1543.753, 23.494),
                        radius = 75.0,
                        participatingDistance = 5000.0,
                        rewards = {
                            influenceForWinner = 40,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = "Kortz center",
                        center = vec3(-2249.348, 281.696, 174.084),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 20,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = i18n("illegal_events_loc_drift_parking"),
                        center = vec3(849.297, -2282.565, 29.335),
                        radius = 75.0,
                        participatingDistance = 4500.0,
                        rewards = {
                            influenceForWinner = 30,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = i18n("illegal_events_loc_abandoned_camp"),
                        center = vec3(1434.677, 6330.047, 22.987),
                        radius = 75.0,
                        participatingDistance = 6000.0,
                        rewards = {
                            influenceForWinner = 30,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    },
                    {
                        label = i18n("illegal_events_loc_pig_farm"),
                        center = vec3(-93.532, 1909.166, 196.006),
                        radius = 75.0,
                        participatingDistance = 6000.0,
                        rewards = {
                            influenceForWinner = 40,
                            crewXpForParticipant = 12750,
                            crewXpForWinner = 5000,
                        }
                    }
                }
            }
        },
        {
            type = AutoEventType.PACKAGE,
            target = AutoEventTarget.ORGANIZATION,
            maxOrgs = 3,
            label = i18n("package"),
            duration = 15 * 60 * 1000,
            extra = {
                transportVehicle = "burrito3",
                missions = {
                    {
                        coords = vec4(-968.159, -2070.179, 8.406, 134.891),
                        distanceToParticipateFromSpawnLocation = 6000.0
                    },
                    {
                        coords = vec4(708.512, 4176.005, 39.767, 165.115),
                        distanceToParticipateFromSpawnLocation = 6000.0
                    },
                    {
                        coords = vec4(710.515, 1205.572, 324.794, 183.992),
                        distanceToParticipateFromSpawnLocation = 6000.0
                    },
                    {
                        coords = vec4(-2177.781, 4269.921, 48.039, 142.900),
                        distanceToParticipateFromSpawnLocation = 6000.0
                    }
                },
                rewards = {
                    influenceForWinner = 20,
                    crewXpForParticipant = 11500,
                    crewXpForWinner = 5000
                }
            }
        },
        {
            type = AutoEventType.STEAL_VEHICLE,
            target = AutoEventTarget.PLAYER,
            maxPlayers = 30,
            label = i18n("illegal_events_steal_vehicle"),
            price = 5000,
            duration = 20 * 60 * 1000,
            invitationDetails = i18n("illegal_events_lockpick_required"),
            extra = {
                requiredItem = "lockpick",
                missions = {
                    {
                        vehicleModel = "sultan3",
                        coords = vec4(-2027.419, -481.156, 10.570, 335.57),
                        searchRadius = 75.0,
                        buyerCoords = vec4(-2005.093, -493.173, 10.353, 181.014)
                    }
                },
            }
        }
    }
end
