--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

CFG.SharedEmotes = {
    ["handshake"] = {
        "mp_ped_interaction",
        "handshake_guy_a",
        "Poignée de main",
        "handshake2",
        options = {
            moving = true,
            duration = 3000,
            syncOffsetFront = 0.8
        },
        isSalute = true
    },
    ["handshake2"] = {
        "mp_ped_interaction",
        "handshake_guy_b",
        "Poignée de main 2",
        "handshake",
        options = {
            moving = true,
            duration = 3000,
            syncOffsetFront = 0.9
        },
        isSalute = true
    },
    ["hug"] = {
        "mp_ped_interaction",
        "kisses_guy_a",
        "Câlin",
        "hug2",
        options = {
            group = "couple",
            moving = false,
            duration = 5000,
            syncOffsetFront = 1.05
        },
        isSalute = true
    },
    ["hug2"] = {
        "mp_ped_interaction",
        "kisses_guy_b",
        "Câlin 2",
        "hug",
        options = {
            group = "couple",
            moving = false,
            duration = 5000,
            syncOffsetFront = 1.13
        },
        isSalute = true
    },
    ["bro"] = {
        "mp_ped_interaction",
        "hugs_guy_a",
        "Bro",
        "bro2",
        options = {
            syncOffsetFront = 1.14
        },
        isSalute = true
    },
    ["bro2"] = {
        "mp_ped_interaction",
        "hugs_guy_b",
        "Bro 2",
        "bro",
        options = {
            syncOffsetFront = 1.14
        },
        isSalute = true
    },
    ["give"] = {
        "mp_common",
        "givetake1_a",
        "Give",
        "give2",
        options = {
            moving = true,
            duration = 2000
        }
    },
    ["give2"] = {
        "mp_common",
        "givetake1_b",
        "Give 2",
        "give",
        options = {
            moving = true,
            duration = 2000
        }
    },
    ["baseball"] = {"anim@arena@celeb@flat@paired@no_props@", "baseball_a_player_a", "Baseball", "baseballthrow"},
    ["baseballthrow"] = {
        "anim@arena@celeb@flat@paired@no_props@",
        "baseball_a_player_b",
        "Lancer de baseball",
        "baseball"
    },
    ["stickup"] = {
        "random@countryside_gang_fight",
        "biker_02_stickup_loop",
        "Tenez-vous debout",
        "stickupscared",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["stickupscared"] = {
        "missminuteman_1ig_2",
        "handsup_base",
        "Braquage effrayé",
        "stickup",
        options = {
            group = "police",
            moving = true,
            loop = true
        }
    },
    ["punch"] = {"melee@unarmed@streamed_variations", "plyr_takedown_rear_lefthook", "Coup de poing", "punched"},
    ["punched"] = {
        "melee@unarmed@streamed_variations",
        "victim_takedown_front_cross_r",
        "Coup de poing (se prendre)",
        "punch"
    },
    ["headbutt"] = {"melee@unarmed@streamed_variations", "plyr_takedown_front_headbutt", "Coup de tête", "headbutted"},
    ["headbutted"] = {
        "melee@unarmed@streamed_variations",
        "victim_takedown_front_headbutt",
        "Coup de tête (se prendre)",
        "headbutt"
    },
    ["slap2"] = {
        "melee@unarmed@streamed_variations",
        "plyr_takedown_front_backslap",
        "Gifler 2",
        "slapped2",
        options = {
            loop = true,
            moving = true,
            duration = 2000
        }
    },
    ["slap"] = {
        "melee@unarmed@streamed_variations",
        "plyr_takedown_front_slap",
        "Gifler",
        "slapped",
        options = {
            loop = true,
            moving = true,
            duration = 2000
        }
    },
    ["slapped"] = {"melee@unarmed@streamed_variations", "victim_takedown_front_slap", "Se faire giflé", "slap"},
    ["slapped2"] = {"melee@unarmed@streamed_variations", "victim_takedown_front_backslap", "Se faire giflé 2", "slap2"},
    ["carry"] = {
        "missfinale_c2mcs_1",
        "fin_c2_mcs_1_camman",
        "Porter",
        "carry2",
        options = {
            group = "carry",
            moving = true,
            loop = true
        },
        allowDead = true,
        isCarry = true
    },
    ["carry2"] = {
        "nm",
        "firemans_carry",
        "Se faire porter",
        "carry",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 40269,
            xPos = -0.14,
            yPos = 0.15,
            zPos = 0.14,
            xRot = 0.0,
            yRot = -59.0,
            zRot = -4.5
        },
        allowDead = true,
        isCarry = true
    },
    ["carry3"] = {
        "anim@heists@box_carry@",
        "idle",
        "Porter 2",
        "carry4",
        options = {
            group = "carry",
            moving = true,
            loop = true
        },
        allowDead = true,
        isCarry = true
    },
    ["carry4"] = {
        "amb@code_human_in_car_idles@generic@ps@base",
        "base",
        "Se faire porter 2",
        "carry3",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 28252,
            xPos = 0.350,
            yPos = 0.15,
            zPos = -0.15,
            xRot = -42.50,
            yRot = -22.50,
            zRot = 22.50
        },
        allowDead = true,
        isCarry = true
    },
    ["carrymecute"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_mal_002",
        "Porter (mignon)",
        "carrymecute2",
        options = {
            group = "carry",
            moving = true,
            loop = true
        },
        isCarry = true
    },
    ["carrymecute2"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_fem_002",
        "Porter (mignon) 2",
        "carrymecute",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0,
            yPos = 0.0,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0000
        },
        isCarry = true
    },
    ["carrycmg"] = {
        "couplepose1cmg@animation",
        "couplepose1cmg_clip",
        "Porter (mignon) 3",
        "carrycmg2",
        options = {
            group = "carry",
            moving = false,
            loop = true
        },
        isCarry = true
    },
    ["carrycmg2"] = {
        "couplepose2cmg@animation",
        "couplepose2cmg_clip",
        "Porter (mignon) 4",
        "carrycmg",
        options = {
            group = "carry",
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0100,
            yPos = 0.3440,
            zPos = -0.0100,
            xRot = 180.0,
            yRot = 180.0,
            zRot = -1.9999
        },
        isCarry = true
    },
    ["bff"] = {
        "anim@male_couple_03_b",
        "m_couple_03_b_clip",
        "BFF Pose",
        "bffb",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["sitwithmepose"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_mal_003",
        "Assied toi avec moi",
        "sitwithmepose2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["sitwithmepose2"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_fem_003",
        "Asseyez-vous avec moi s'il vous plaît ?",
        "sitwithmepose",
        options = {
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.3540,
            yPos = 0.5110,
            zPos = 0.8310,
            xRot = 0.0,
            yRot = 0.0,
            zRot = -2.8000
        }
    },
    ["hugpose"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_mal_001",
        "Pose de câlin",
        "hugpose2",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["hugpose2"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_fem_001",
        "Pose de câlin avec moi ?",
        "hugpose",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.1400,
            yPos = 0.2500,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0000
        }
    },
    ["hugtip"] = {
        "littlespoon@friendship007",
        "friendship007",
        "Pose de câlin 2 (pointe des pieds)",
        "hugtip2",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["hugtip2"] = {
        "littlespoon@friendship008",
        "friendship008",
        "Pose de câlin 2 (pointe des pieds)",
        "hugtip",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0100,
            yPos = 0.2700,
            zPos = 0.0,
            xRot = -180.0,
            yRot = -180.0,
            zRot = 10.0000
        }
    },
    ["cutepicpose"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_mal_004",
        "Pose photo mignonne",
        "cutepicpose2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["couplehhands"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_mal_005",
        "Coeur avec les mains en couple",
        "couplehhands2",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["couplehhands2"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_fem_005",
        "Coeur avec les mains en couple 2",
        "couplehhands",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = -0.1230,
            yPos = 0.4740,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 94.0000
        }
    },
    ["couplewed1a"] = {
        "EnchantedBrwny@wedding1a",
        "wedding1a",
        "Pose de mariage en couple 1",
        "couplewed1b",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["couplewed1b"] = {
        "EnchantedBrwny@wedding1b",
        "wedding1b",
        "Pose de mariage en couple 2",
        "couplewed1a",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0300,
            yPos = 1.0,
            zPos = 0.0200,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 130.0000
        }
    },
    ["couplewed2a"] = {
        "EnchantedBrwny@wedding2b",
        "wedding2b",
        "Pose de mariage en couple 3",
        "couplewed2b",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["couplewed2b"] = {
        "EnchantedBrwny@wedding2a",
        "wedding2a",
        "Pose de mariage en couple 4",
        "couplewed2a",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0100,
            yPos = 0.2500,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = -88.9000
        }
    },
    ["liftme"] = {
        "couplepose1pack1anim2@animation",
        "couplepose1pack1anim2_clip",
        "Soulève-moi",
        "liftme2",
        options = {
            group = "carry",
            loop = true
        }
    },
    ["liftme2"] = {
        "couplepose1pack1anim1@animation",
        "couplepose1pack1anim1_clip",
        "Soulève-moi 2",
        "liftme",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0020,
            yPos = 0.2870,
            zPos = 0.2500,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 180.0000
        }
    },
    ["liftme3"] = {
        "couplepose2pack1anim2@animation",
        "couplepose2pack1anim2_clip",
        "Soulève-moi 3",
        "liftme4",
        options = {
            group = "carry",
            moving = false,
            loop = true
        }
    },
    ["liftme4"] = {
        "couplepose2pack1anim1@animation",
        "couplepose2pack1anim1_clip",
        "Soulève-moi 4",
        "liftme3",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0100,
            yPos = 0.4800,
            zPos = 0.5300,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 180.0000
        }
    },
    ["liftme5"] = {
        "couplepose3pack1anim2@animation",
        "couplepose3pack1anim2_clip",
        "Soulève-moi 5",
        "liftme6",
        options = {
            group = "carry",
            loop = true
        }
    },
    ["liftme6"] = {
        "couplepose3pack1anim1@animation",
        "couplepose3pack1anim1_clip",
        "Soulève-moi 6",
        "liftme5",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = -0.2120,
            yPos = -0.5400,
            zPos = -0.1000,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0000
        }
    },
    ["cprs"] = {
        "mini@cpr@char_a@cpr_str",
        "cpr_pumpchest",
        "Faire un massage cardiaque",
        "cprs2",
        options = {
            loop = true,
            startDelay = 250
        }
    },
    ["cprs2"] = {
        "mini@cpr@char_b@cpr_str",
        "cpr_pumpchest",
        "Recevoir un massage cardiaque",
        "cprs",
        options = {
            loop = true,
            attachTo = true,
            xPos = 0.35,
            yPos = 0.8,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 270.0
        }
    },
    ["cprs3"] = {
        "missheistfbi3b_ig8_2",
        "cpr_loop_paramedic",
        "Faire un massage cardiaque 2",
        "cprs4",
        options = {
            loop = true,
            startDelay = 250
        }
    },
    ["cprs4"] = {
        "missheistfbi3b_ig8_2",
        "cpr_loop_victim",
        "Recevoir un massage cardiaque 2",
        "cprs3",
        options = {
            loop = true,
            attachTo = true,
            xPos = 0.35,
            yPos = 0.65,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 270.0
        }
    },
    ["hostage"] = {
        "anim@gangops@hostage@",
        "perp_idle",
        "Prendre en otage",
        "hostage2",
        options = {
            group = "police",
            moving = true,
            loop = true
        }
    },
    ["hostage2"] = {
        "anim@gangops@hostage@",
        "victim_idle",
        "Etre pris en otage",
        "hostage",
        options = {
            group = "police",
            loop = true,
            attachTo = true,
            xPos = -0.3,
            yPos = 0.1,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["search"] = {
        "custom@police",
        "police",
        "Recherche",
        "search2",
        options = {
            group = "police",
            moving = true,
            loop = false
        }
    },
    ["search2"] = {
        "missfam5_yoga",
        "a2_pose",
        "Être recherché",
        "search",
        options = {
            group = "police",
            moving = true,
            loop = false,
            attachTo = true,
            xPos = 0.0,
            yPos = 0.5,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["followa"] = {
        "dollie_mods@follow_me_001",
        "follow_me_001",
        "Suivre (Avant)",
        "followb",
        options = {
            loop = true,
            moving = false
        }
    },
    ["followb"] = {
        "dollie_mods@follow_me_002",
        "follow_me_002",
        "Suivre (Arrière)",
        "followa",
        options = {
            loop = true,
            attachTo = true,
            xPos = 0.078,
            yPos = 0.018,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.00
        }
    },
    ["kiss"] = {
        "hs3_ext-20",
        "cs_lestercrest_3_dual-20",
        "Embrasser",
        "kiss2",
        options = {
            group = "couple",
            moving = false,
            duration = 10000,
            syncOffsetFront = 0.08
        }
    },
    ["kiss2"] = {
        "hs3_ext-20",
        "csb_georginacheng_dual-20",
        "Embrasser 2",
        "kiss",
        options = {
            group = "couple",
            moving = false,
            duration = 10000,
            syncOffsetFront = 0.08
        }
    },
    ["kiss3"] = {
        "hs3_ext-19",
        "cs_lestercrest_3_dual-19",
        "Embrasser 3",
        "kiss4",
        options = {
            group = "couple",
            moving = false,
            duration = 10000,
            syncOffsetFront = 0.08
        }
    },
    ["kiss4"] = {
        "hs3_ext-19",
        "csb_georginacheng_dual-19",
        "Embrasser 4",
        "kiss3",
        options = {
            group = "couple",
            moving = false,
            duration = 10000,
            syncOffsetFront = 0.08
        }
    },
    ["kisscuteneck"] = {
        "genesismods_kissme@kissmale8",
        "kissmale8",
        "Embrasser - Cou (Homme)",
        "kisscuteneck2",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            xPos = -0.56,
            yPos = 0.0,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["kisscuteneck2"] = {
        "genesismods_kissme@kissfemale8",
        "kissfemale8",
        "Embrasser - Cou (Femme)",
        "kisscuteneck",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["kisscutecheek"] = {
        "genesismods_kissme@kissmale9",
        "kissmale9",
        "Embrasser - Joue (Homme)",
        "kisscutecheek2",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            xPos = 0.35,
            yPos = 0.0,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["kisscutecheek2"] = {
        "genesismods_kissme@kissfemale9",
        "kissfemale9",
        "Embrasser - Joue (Femme)",
        "kisscutecheek",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["kisscutefh"] = {
        "genesismods_kissme@kissmale10",
        "kissmale10",
        "Embrasser - Front (Homme)",
        "kisscutefh2",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            xPos = 0.38,
            yPos = 0.0,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["kisscutefh2"] = {
        "genesismods_kissme@kissfemale10",
        "kissfemale10",
        "Embrasser - Front (Femme)",
        "kisscutefh",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["coupleanim"] = {
        "anim@scripted@robbery@tun_prep_uni_ig1_couple@",
        "action_var_01_bank_manager",
        "Boire en couple (Vin)",
        "coupleanim2",
        options = {
            group = "couple",
            propModel = "p_wine_glass_s",
            propBone = 60309,
            propPlacement = {
                -0.0500,
                -0.0100,
                -0.1700,
                0.0,
                0.0,
                0.0
            },
            moving = false,
            loop = true
        }
    },
    ["coupleanim2"] = {
        "anim@scripted@robbery@tun_prep_uni_ig1_couple@",
        "action_var_01_female",
        "Boire en couple 2 (Vin)",
        "coupleanim",
        options = {
            group = "couple",
            propModel = "p_wine_glass_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            syncOffsetSide = -0.04125,
            syncOffsetFront = 0.11,
            moving = false,
            loop = true
        }
    },
    ["holdme"] = {
        "mx_couple5_1_a",
        "mx_couple5_1_a_clip",
        "Tenez-moi",
        "holdmeb",
        options = {
            group = "carry",
            loop = true
        }
    },
    ["holdmeb"] = {
        "mx_couple5_1_b",
        "mx_couple5_1_b_clip",
        "Être tenu",
        "holdme",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = -0.0200,
            yPos = 0.2400,
            zPos = -0.0100,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["holdmec"] = {
        "mx_couple5_2_a",
        "mx_couple5_2_a_clip",
        "Tenez-moi 2",
        "holdmed",
        options = {
            group = "carry",
            loop = true
        }
    },
    ["holdmed"] = {
        "mx_couple5_2_b",
        "mx_couple5_2_b_clip",
        "Être tenu",
        "holdmec",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = -0.1200,
            yPos = 0.3600,
            zPos = -0.0100,
            xRot = 0.0,
            yRot = 0.0,
            zRot = -180.0
        }
    },
    ["holdmee"] = {
        "mx_couple5_3_a",
        "mx_couple5_3_a_clip",
        "Tenez-moi 3",
        "holdmef",
        options = {
            group = "carry",
            loop = true
        }
    },
    ["holdmef"] = {
        "mx_couple5_3_b",
        "mx_couple5_3_b_clip",
        "Être tenu 3",
        "holdmee",
        options = {
            group = "carry",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0400,
            yPos = 0.2100,
            zPos = -0.0300,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0
        }
    },
    ["hugr"] = {
        "misscarsteal2chad_goodbye",
        "chad_armsaround_chad",
        "Câlin romantique 1",
        "hugr2",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            syncOffsetSide = -0.05,
            syncOffsetFront = 0.52
        }
    },
    ["hugr2"] = {
        "misscarsteal2chad_goodbye",
        "chad_armsaround_girl",
        "Câlin romantique 2",
        "hugr",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            syncOffsetSide = -0.05,
            syncOffsetFront = 0.52
        }
    },
    ["bestfriends"] = {
        "mrwitt@casual_composure_female01",
        "mrwitt",
        "Meilleurs amis 1",
        "bestfriends2",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },
    ["bestfriends2"] = {
        "mrwitt@casual_composure_female02",
        "mrwitt",
        "Meilleurs amiss 2",
        "bestfriends",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = -0.2500,
            yPos = 0.1400,
            zPos = 0.0200,
            xRot = 0.0,
            yRot = 0.0,
            zRot = -0.0000
        }
    },
    ["bffb"] = {
        "anim@female_couple_03_b",
        "f_couple_03_b_clip",
        "Pose BFF 2",
        "bff",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.0100,
            yPos = 0.1300,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 76.0000
        }
    },
    ["cutepicpose2"] = {
        "amnilka@photopose@couple@couplefirst",
        "amnilka_couple_fem_004",
        "Photo mignonne 2",
        "cutepicpose",
        options = {
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.2700,
            yPos = 0.1200,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 0.0000
        }
    },
    ["kisslips"] = {
        "chocoholic@couple13",
        "couple13_clip",
        "Embrasser - Levre (Femme)",
        "kisslips2",
        options = {
            group = "couple",
            moving = false,
            loop = true,
            attachTo = true,
            bone = 0,
            xPos = 0.1600,
            yPos = 0.2700,
            zPos = 0.0,
            xRot = 0.0,
            yRot = 0.0,
            zRot = 130.0
        }
    },
    ["kisslips2"] = {
        "chocoholic@couple14",
        "couple14_clip",
        "Embrasser - Levre (Homme)",
        "kisslips",
        options = {
            group = "couple",
            moving = false,
            loop = true
        }
    },

    ["pbxpb_wd1as"] = {
        "pbxpb@weddingdaypk",
        "pb1a",
        "Wedding Day (1a)",
        "pbxpb_wd1bs",
        options = {
            group = "couple",
            loop = true,
            attachTo = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd1bs"] = {
        "pbxpb@weddingdaypk",
        "pb1b",
        "Wedding Day (1b)",
        "pbxpb_wd1as",
        options = {
            group = "couple",
            loop = true,
        }
    },
    ["pbxpb_wd2as"] = {
        "pbxpb@weddingdaypk",
        "pb2a",
        "Wedding Day (2a)",
        "pbxpb_wd2bs",
        options = {
            group = "couple",
            loop = true,
            attachTo = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd2bs"] = {
        "pbxpb@weddingdaypk",
        "pb2b",
        "Wedding Day (2b)",
        "pbxpb_wd2as",
        options = {
            group = "couple",
            loop = true,
        }
    },

    ["pbxpb_wd3as"] = {
        "pbxpb@weddingdaypk",
        "pb3a",
        "Wedding Day (3a)",
        "pbxpb_wd3bs",
        options = {
            group = "couple",
            EmoteLoop = true,
            loop = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd3bs"] = {
        "pbxpb@weddingdaypk",
        "pb3b",
        "Wedding Day (3b)",
        "pbxpb_wd3as",
        options = {
            group = "couple",
            loop = true,
        }
    },
    ["pbxpb_wd4as"] = {
        "pbxpb@weddingdaypk",
        "pb4a",
        "Wedding Day (4a)",
        "pbxpb_wd4bs",
        options = {
            group = "couple",
            loop = true,
            attachTo = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd4bs"] = {
        "pbxpb@weddingdaypk",
        "pb4b",
        "Wedding Day (4b)",
        "pbxpb_wd4as",
        options = {
            group = "couple",
            loop = true,
        }
    },

    ["pbxpb_wd5as"] = {
        "pbxpb@weddingdaypk",
        "pb5a",
        "Wedding Day (5a)",
        "pbxpb_wd5bs",
        options = {
            group = "couple",
            loop = true,
            attachTo = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd5bs"] = {
        "pbxpb@weddingdaypk",
        "pb5b",
        "Wedding Day (5b)",
        "pbxpb_wd5as",
        options = {
            group = "couple",
            loop = true,
        }
    },
    ["pbxpb_wd6as"] = {
        "pbxpb@weddingdaypk",
        "pb6a",
        "Wedding Day (6a)",
        "pbxpb_wd6bs",
        options = {
            group = "couple",
            loop = true,
            attachTo = true,
            xPos = 0.00,
            yPos = 0.00,
            zPos = 0.00,
            xRot = 0.00,
            yRot = 0.00,
            zRot = 0.00,
        }
    },
    ["pbxpb_wd6bs"] = {
        "pbxpb@weddingdaypk",
        "pb6b",
        "Wedding Day (6b)",
        "pbxpb_wd6as",
        options = {
            group = "couple",
            loop = true,
        }
    }
}