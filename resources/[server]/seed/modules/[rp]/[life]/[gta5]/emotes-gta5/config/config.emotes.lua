--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

CFG.Emotes = {
    ["drink"] = {
        "mp_player_inteat@pnq",
        "loop",
        "Boire",
        options = {
            moving = true,
            duration = 2500
        }
    },
    ["chill"] = {
        "switch@trevor@scares_tramp",
        "trev_scares_tramp_idle_tramp",
        "Chill",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["cloudgaze"] = {
        "switch@trevor@annoys_sunbathers",
        "trev_annoys_sunbathers_loop_girl",
        "Regard des nuages",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["cloudgaze2"] = {
        "switch@trevor@annoys_sunbathers",
        "trev_annoys_sunbathers_loop_guy",
        "Regard des nuages 2",
        options = {
            loop = true
        }
    },
    ["prone"] = {
        "missfbi3_sniping",
        "prone_dave",
        "Sujet",
        options = {
            loop = true
        }
    },
    ["pullover"] = {
        "misscarsteal3pullover",
        "pull_over_right",
        "Arrêtez-vous",
        options = {
            moving = true,
            duration = 1300
        }
    },
    ["idle"] = {
        "anim@heists@heist_corona@team_idles@male_a",
        "idle",
        "Inactif",
        options = {
            loop = true
        }
    },
    ["idle8"] = {"amb@world_human_hang_out_street@male_b@idle_a", "idle_b", "Inactif 8"},
    ["idle9"] = {
        "friends@fra@ig_1",
        "base_idle",
        "Idle 9",
        options = {
            loop = true
        }
    },
    ["idle10"] = {
        "mp_move@prostitute@m@french",
        "idle",
        "Inactif 10",
        options = {
            loop = true,
            moving = true
        }
    },
    ["idle11"] = {
        "random@countrysiderobbery",
        "idle_a",
        "Inactif 11",
        options = {
            loop = true
        }
    },
    ["idle2"] = {
        "anim@heists@heist_corona@team_idles@female_a",
        "idle",
        "Inactif 2",
        options = {
            loop = true
        }
    },
    ["idle3"] = {
        "anim@heists@humane_labs@finale@strip_club",
        "ped_b_celebrate_loop",
        "Inactif 3",
        options = {
            loop = true
        }
    },
    ["idle4"] = {
        "anim@mp_celebration@idles@female",
        "celebration_idle_f_a",
        "Inactif 4",
        options = {
            loop = true
        }
    },
    ["idle5"] = {
        "anim@mp_corona_idles@female_b@idle_a",
        "idle_a",
        "Inactif 5",
        options = {
            loop = true
        }
    },
    ["idle6"] = {
        "anim@mp_corona_idles@male_c@idle_a",
        "idle_a",
        "Inactif 6",
        options = {
            loop = true
        }
    },
    ["idle7"] = {
        "anim@mp_corona_idles@male_d@idle_a",
        "idle_a",
        "Inactif 7",
        options = {
            loop = true
        }
    },
    ["wait3"] = {
        "amb@world_human_hang_out_street@female_hold_arm@idle_a",
        "idle_a",
        "Attendez 3",
        options = {
            loop = true
        }
    },
    ["idledrunk"] = {
        "random@drunk_driver_1",
        "drunk_driver_stand_loop_dd1",
        "Idle Drunk",
        options = {
            loop = true
        }
    },
    ["idledrunk2"] = {
        "random@drunk_driver_1",
        "drunk_driver_stand_loop_dd2",
        "Idle Drunk 2",
        options = {
            loop = true
        }
    },
    ["idledrunk3"] = {
        "missarmenian2",
        "standing_idle_loop_drunk",
        "Idle Drunk 3",
        options = {
            loop = true
        }
    },
    ["airguitar"] = {"anim@mp_player_intcelebrationfemale@air_guitar", "air_guitar", "Guitare imaginaire"},
    ["airsynth"] = {"anim@mp_player_intcelebrationfemale@air_synth", "air_synth", "Air Synth"},
    ["argue"] = {
        "misscarsteal4@actor",
        "actor_berating_loop",
        "Argue",
        options = {
            loop = true,
            moving = true
        }
    },
    ["argue2"] = {
        "oddjobs@assassinate@vice@hooker",
        "argue_a",
        "Argumenter 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["bartender"] = {
        "anim@amb@clubhouse@bar@drink@idle_a",
        "idle_a_bartender",
        "Barman",
        options = {
            loop = true,
            moving = true
        }
    },
    ["blowkiss"] = {"anim@mp_player_intcelebrationfemale@blow_kiss", "blow_kiss", "Souffler un bisous", options = { group = "couple" }},
    ["blowkiss2"] = {
        "anim@mp_player_intselfieblow_kiss",
        "exit",
        "Souffler un bisous 2",
        options = {
            group = "couple",
            moving = true,
            duration = 2000,
            selfiePose = true
        }
    },
    ["curtsy"] = {"anim@mp_player_intcelebrationpaired@f_f_sarcastic", "sarcastic_left", "Révérence"},
    ["bringiton"] = {
        "misscommon@response",
        "bring_it_on",
        "Apportez-le",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["comeatmebro"] = {
        "mini@triathlon",
        "want_some_of_this",
        "Viens par là, mon pote",
        options = {
            moving = true,
            duration = 2000
        }
    },
    ["cop2"] = {
        "anim@amb@nightclub@peds@",
        "rcmme_amanda1_stand_loop_cop",
        "Flic 2",
        options = {
            group = "police",
            loop = true
        }
    },
    ["cop3"] = {
        "amb@code_human_police_investigate@idle_a",
        "idle_b",
        "Flic 3",
        options = {
            group = "police",
            loop = true
        }
    },
    ["crossarms"] = {
        "amb@world_human_hang_out_street@female_arms_crossed@idle_a",
        "idle_a",
        "Bras croisés",
        options = {
            loop = true,
            moving = true
        }
    },
    ["crossarms2"] = {
        "amb@world_human_hang_out_street@male_c@idle_a",
        "idle_b",
        "Bras croisés 2",
        options = {
            moving = true
        }
    },
    ["crossarms3"] = {
        "anim@heists@heist_corona@single_team",
        "single_team_loop_boss",
        "Bras croisés 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["crossarms4"] = {
        "random@street_race",
        "_car_b_lookout",
        "Bras croisés 4",
        options = {
            loop = true,
            moving = true
        }
    },
    ["crossarms6"] = {
        "random@shop_gunstore",
        "_idle",
        "Bras croisés 6",
        options = {
            loop = true,
            moving = true
        }
    },
    ["foldarms"] = {
        "anim@amb@business@bgen@bgen_no_work@",
        "stand_phone_phoneputdown_idle_nowork",
        "Croisez les bras",
        options = {
            loop = true,
            moving = true
        }
    },
    ["crossarmsside"] = {
        "rcmnigel1a_band_groupies",
        "base_m2",
        "Bras croisés de côté",
        options = {
            loop = true,
            moving = true
        }
    },
    ["damn"] = {
        "gestures@m@standing@casual",
        "gesture_damn",
        "Damn",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["damn2"] = {
        "anim@am_hold_up@male",
        "shoplift_mid",
        "Damn 2",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["pointdown"] = {
        "gestures@f@standing@casual",
        "gesture_hand_down",
        "Pointer vers le bas",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["surrender"] = {
        "random@arrests@busted",
        "idle_a",
        "Se rendre",
        options = {
            group = "police",
            loop = true
        }
    },
    ["facepalm2"] = {
        "anim@mp_player_intcelebrationfemale@face_palm",
        "face_palm",
        "Paume faciale 2",
        options = {
            moving = true,
            duration = 8000
        }
    },
    ["facepalm"] = {
        "random@car_thief@agitated@idle_a",
        "agitated_idle_a",
        "Paume faciale",
        options = {
            moving = true,
            duration = 8000
        }
    },
    ["facepalm3"] = {
        "missminuteman_1ig_2",
        "tasered_2",
        "Paume faciale 3",
        options = {
            moving = true,
            duration = 8000
        }
    },
    ["facepalm4"] = {
        "anim@mp_player_intupperface_palm",
        "idle_a",
        "Paume faciale 4",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fallover"] = {"random@drunk_driver_1", "drunk_fall_over", "Tomber sur"},
    ["fallover2"] = {"mp_suicide", "pistol", "Tomber sur 2"},
    ["fallover3"] = {"mp_suicide", "pill", "Tomber sur 3"},
    ["fallover4"] = {"friends@frf@ig_2", "knockout_plyr", "Tomber sur 4"},
    ["fallover5"] = {"anim@gangops@hostage@", "victim_fail", "Tomber sur 5"},
    ["fallasleep"] = {
        "mp_sleep",
        "sleep_loop",
        "S'endormir",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fightme"] = {"anim@deathmatch_intros@unarmed", "intro_male_unarmed_c", "Combat moi"},
    ["fightme2"] = {"anim@deathmatch_intros@unarmed", "intro_male_unarmed_e", "Combat moi 2"},
    ["finger"] = {
        "anim@mp_player_intselfiethe_bird",
        "idle_a",
        "Finger",
        options = {
            loop = true,
            moving = true,
            selfiePose = true
        }
    },
    ["finger2"] = {
        "anim@mp_player_intupperfinger",
        "idle_a_fp",
        "Doigt 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["handshake"] = {
        "mp_ped_interaction",
        "handshake_guy_a",
        "Poignée de main",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["handshake2"] = {
        "mp_ped_interaction",
        "handshake_guy_b",
        "Poignée de main 2",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["wait4"] = {
        "amb@world_human_hang_out_street@Female_arm_side@idle_a",
        "idle_a",
        "Attendez 4",
        options = {
            loop = true
        }
    },
    ["wait5"] = {
        "missclothing",
        "idle_storeclerk",
        "Attendez 5",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait6"] = {
        "timetable@amanda@ig_2",
        "ig_2_base_amanda",
        "Attendez 6",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait7"] = {
        "rcmnigel1cnmt_1c",
        "base",
        "Attendez 7",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait8"] = {
        "rcmjosh1",
        "idle",
        "Attendez 8",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait9"] = {
        "rcmjosh2",
        "josh_2_intp1_base",
        "Attendez 9",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait10"] = {
        "timetable@amanda@ig_3",
        "ig_3_base_tracy",
        "Attendez 10",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait11"] = {
        "misshair_shop@hair_dressers",
        "keeper_base",
        "Attendez 11",
        options = {
            loop = true,
            moving = true
        }
    },
    ["hiking"] = {
        "move_m@hiking",
        "idle",
        "Randonnée",
        options = {
            loop = true,
            moving = true
        }
    },
    ["hug"] = {"mp_ped_interaction", "kisses_guy_a", "Câlin", options = { group = "couple" }},
    ["hug2"] = {"mp_ped_interaction", "kisses_guy_b", "Câlin 2", options = { group = "couple" }},
    ["hug3"] = {"mp_ped_interaction", "hugs_guy_a", "Câlin 3", options = { group = "couple" }},
    ["inspect"] = {"random@train_tracks", "idle_e", "Inspecter"},
    ["jazzhands"] = {
        "anim@mp_player_intcelebrationfemale@jazz_hands",
        "jazz_hands",
        "Jazzhands",
        options = {
            moving = true,
            duration = 6000
        }
    },
    ["jog2"] = {
        "amb@world_human_jog_standing@male@idle_a",
        "idle_a",
        "Faire du jogging 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["jog3"] = {
        "amb@world_human_jog_standing@female@idle_a",
        "idle_a",
        "Faire du jogging 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["jog4"] = {
        "amb@world_human_power_walker@female@idle_a",
        "idle_a",
        "Faire du jogging 4",
        options = {
            loop = true,
            moving = true
        }
    },
    ["jog5"] = {
        "move_m@joy@a",
        "walk",
        "Faire du jogging 5",
        options = {
            loop = true,
            moving = true
        }
    },
    ["jumpingjacks"] = {
        "timetable@reunited@ig_2",
        "jimmy_getknocked",
        "Sauts étoiles",
        options = {
            loop = true
        }
    },
    ["kneel2"] = {
        "rcmextreme3",
        "idle",
        "S'agenouiller 2",
        options = {
            loop = true
        }
    },
    ["kneel3"] = {
        "amb@world_human_bum_wash@male@low@idle_a",
        "idle_a",
        "S'agenouiller 3",
        options = {
            loop = true
        }
    },
    ["knock"] = {
        "timetable@jimmy@doorknock@",
        "knockdoor_idle",
        "Frappe",
        options = {
            moving = true,
            loop = true
        }
    },
    ["knock2"] = {
        "missheistfbi3b_ig7",
        "lift_fibagent_loop",
        "Frappe 2",
        options = {
            loop = true
        }
    },
    ["knucklecrunch"] = {
        "anim@mp_player_intcelebrationfemale@knuckle_crunch",
        "knuckle_crunch",
        "Crunch aux articulations",
        options = {
            loop = true,
            moving = true
        }
    },
    ["lean2"] = {
        "amb@world_human_leaning@female@wall@back@hand_up@idle_a",
        "idle_a",
        "Maigre 2",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["lean3"] = {
        "amb@world_human_leaning@female@wall@back@holding_elbow@idle_a",
        "idle_a",
        "Maigre 3",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["lean4"] = {
        "amb@world_human_leaning@male@wall@back@foot_up@idle_a",
        "idle_a",
        "Maigre 4",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["lean5"] = {
        "amb@world_human_leaning@male@wall@back@hands_together@idle_b",
        "idle_d",
        "Maigre 5",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["leanflirt"] = {
        "random@street_race",
        "_car_a_flirt_girl",
        "Flirt maigre",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["leanbar2"] = {
        "amb@prop_human_bum_shopping_cart@male@idle_a",
        "idle_c",
        "Barre maigre 2",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["leanbar3"] = {
        "anim@amb@nightclub@lazlow@ig1_vip@",
        "clubvip_base_laz",
        "Barre maigre 3",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["leanbar4"] = {
        "anim@heists@prison_heist",
        "ped_b_loop_a",
        "Barre maigre 4",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["leanhigh"] = {
        "anim@mp_ferris_wheel",
        "idle_a_player_one",
        "Maigre haut",
        options = {
            placeable = true,
            loop = true,
            moving = true
        }
    },
    ["leanhigh2"] = {
        "anim@mp_ferris_wheel",
        "idle_a_player_two",
        "Maigre haut 2",
        options = {
            placeable = true,
            loop = true,
            moving = true
        }
    },
    ["leanside"] = {
        "timetable@mime@01_gc",
        "idle_a",
        "Côté penché",
        options = {
            placeable = true,
            loop = true,
            moving = true
        }
    },
    ["leanside2"] = {
        "misscarstealfinale",
        "packer_idle_1_trevor",
        "Côté penché 2",
        options = {
            placeable = true,
            loop = true,
            moving = true
        }
    },
    ["leanside3"] = {
        "misscarstealfinalecar_5_ig_1",
        "waitloop_lamar",
        "Côté penché 3",
        options = {
            placeable = true,
            loop = true,
            moving = true
        }
    },
    ["me"] = {
        "gestures@f@standing@casual",
        "gesture_me_hard",
        "Moi",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["mechanic"] = {
        "mini@repair",
        "fixing_a_ped",
        "Mécanicien",
        options = {
            loop = true,
            moving = true
        }
    },
    ["mechanic2"] = {
        "amb@world_human_vehicle_mechanic@male@idle_a",
        "idle_a",
        "Mécanicien 2",
        options = {
            loop = true
        }
    },
    ["mechanic3"] = {
        "anim@amb@clubhouse@tutorial@bkr_tut_ig3@",
        "machinic_loop_mechandplayer",
        "Mécanicien 3",
        options = {
            loop = true
        }
    },
    ["medic2"] = {
        "amb@medic@standing@tendtodead@base",
        "base",
        "Médical 2",
        options = {
            loop = true
        }
    },
    ["meditate"] = {
        "rcmcollect_paperleadinout@",
        "meditiate_idle",
        "Méditer",
        options = {
            loop = true
        }
    },
    ["meditate2"] = {
        "rcmepsilonism3",
        "ep_3_rcm_marnie_meditating",
        "Méditer 2",
        options = {
            loop = true
        }
    },
    ["meditate3"] = {
        "rcmepsilonism3",
        "base_loop",
        "Méditer 3",
        options = {
            loop = true
        }
    },
    ["metal"] = {
        "anim@mp_player_intincarrockstd@ps@",
        "idle_a",
        "Métal",
        options = {
            loop = true,
            moving = true
        }
    },
    ["no"] = {
        "anim@heists@ornate_bank@chat_manager",
        "fail",
        "Non",
        options = {
            loop = true,
            moving = true
        }
    },
    ["no2"] = {
        "mp_player_int_upper_nod",
        "mp_player_int_nod_no",
        "Non 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["nosepick"] = {
        "anim@mp_player_intcelebrationfemale@nose_pick",
        "nose_pick",
        "Pique nez",
        options = {
            loop = true,
            moving = true
        }
    },
    ["noway"] = {
        "gestures@m@standing@casual",
        "gesture_no_way",
        "Certainement pas",
        options = {
            duration = 1500,
            moving = true
        }
    },
    ["ok"] = {
        "anim@mp_player_intselfiedock",
        "idle_a",
        "OK",
        options = {
            loop = true,
            moving = true,
            selfiePose = true
        }
    },
    ["outofbreath"] = {
        "re@construction",
        "out_of_breath",
        "Hors d'haleine",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pickup"] = {"random@domestic", "pickup_low", "Ramasser", options = { group = "carry" }},
    ["push"] = {
        "missfinale_c2ig_11",
        "pushcar_offcliff_f",
        "Pousser",
        options = {
            loop = true
        }
    },
    ["push2"] = {
        "missfinale_c2ig_11",
        "pushcar_offcliff_m",
        "Pousser 2",
        options = {
            loop = true
        }
    },
    ["point"] = {
        "gestures@f@standing@casual",
        "gesture_point",
        "Indiquer",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pushup"] = {
        "amb@world_human_push_ups@male@idle_a",
        "idle_d",
        "Pompes",
        options = {
            loop = true
        }
    },
    ["countdown"] = {
        "random@street_race",
        "grid_girl_race_start",
        "Compte à rebours",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pointright"] = {
        "mp_gun_shop_tut",
        "indicate_right",
        "Pointer à droite",
        options = {
            loop = true,
            moving = true
        }
    },
    ["salute"] = {
        "anim@mp_player_intincarsalutestd@ds@",
        "idle_a",
        "Saluer",
        options = {
            loop = true,
            moving = true
        },
        isSalute = true
    },
    ["salute2"] = {
        "anim@mp_player_intincarsalutestd@ps@",
        "idle_a",
        "Saluer 2",
        options = {
            loop = true,
            moving = true
        },
        isSalute = true
    },
    ["salute3"] = {
        "anim@mp_player_intuppersalute",
        "idle_a",
        "Saluer 3",
        options = {
            loop = true,
            moving = true
        },
        isSalute = true
    },
    ["scared"] = {
        "random@domestic",
        "f_distressed_loop",
        "Effrayé",
        options = {
            loop = true,
            moving = true
        }
    },
    ["scared2"] = {
        "random@homelandsecurity",
        "knees_loop_girl",
        "Effrayé 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["screwyou"] = {
        "misscommon@response",
        "screw_you",
        "Va te faire voir",
        options = {
            loop = true,
            moving = true
        }
    },
    ["shakeoff"] = {
        "move_m@_idles@shake_off",
        "shakeoff_1",
        "Se débarrasser de",
        options = {
            moving = true,
            duration = 3500
        }
    },
    ["shot"] = {
        "random@dealgonewrong",
        "idle_a",
        "Tir",
        options = {
            loop = true
        }
    },
    ["sleep"] = {
        "timetable@tracy@sleep@",
        "idle_c",
        "Dormir",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["shrug"] = {
        "gestures@f@standing@casual",
        "gesture_shrug_hard",
        "Hausser les épaules",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["shrug2"] = {
        "gestures@m@standing@casual",
        "gesture_shrug_hard",
        "Hausser les épaules 2",
        options = {
            moving = true,
            duration = 1000
        }
    },
    ["sit"] = {
        "anim@amb@business@bgen@bgen_no_work@",
        "sit_phone_phoneputdown_idle_nowork",
        "S'asseoir",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.517,
            preset = "sit",
            sitOffset = vec3(0.0, -0.115, 0.89)
        }
    },
    ["sit2"] = {
        "rcm_barry3",
        "barry_3_sit_loop",
        "S'asseoir 2",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.738,
            preset = "sit",
            sitOffset = vec3(0.0, -0.28, 0.89)
        }
    },
    ["sit3"] = {
        "amb@world_human_picnic@male@idle_a",
        "idle_a",
        "S'asseoir 3",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["sit4"] = {
        "amb@world_human_picnic@female@idle_a",
        "idle_a",
        "S'asseoir 4",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 1.628,
            preset = "sit",
            sitOffset = vec3(0.0, -0.195, 0.89)
        }
    },
    ["sit5"] = {
        "anim@heists@fleeca_bank@ig_7_jetski_owner",
        "owner_idle",
        "S'asseoir 5",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.663,
            preset = "sit",
            sitOffset = vec3(0.0, -0.095, 0.89)
        }
    },
    ["sit6"] = {
        "timetable@jimmy@mics3_ig_15@",
        "idle_a_jimmy",
        "S'asseoir 6",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.752,
            preset = "sit",
            sitOffset = vec3(0.0, -0.255, 0.89)
        }
    },
    ["sit7"] = {
        "anim@amb@nightclub@lazlow@lo_alone@",
        "lowalone_base_laz",
        "S'asseoir 7",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.531,
            preset = "sit",
            sitOffset = vec3(0.0, -0.145, 0.89)
        }
    },
    ["sit8"] = {
        "timetable@jimmy@mics3_ig_15@",
        "mics3_15_base_jimmy",
        "S'asseoir 8",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.928,
            preset = "sit",
            sitOffset = vec3(0.0, -0.29, 0.89)
        }
    },
    ["sit9"] = {
        "amb@world_human_stupor@male@idle_a",
        "idle_a",
        "S'asseoir 9",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.714,
            preset = "sit",
            sitOffset = vec3(0.0, -0.22, 0.89)
        }
    },
    ["sitlean"] = {
        "timetable@tracy@ig_14@",
        "ig_14_base_tracy",
        "Asseyez-vous, penchez-vous",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["sitsad"] = {
        "anim@amb@business@bgen@bgen_no_work@",
        "sit_phone_phoneputdown_sleeping-noworkfemale",
        "Asseyez-vous (triste)",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.634,
            preset = "sit",
            sitOffset = vec3(0.0, -0.085, 0.915)
        }
    },
    ["sitscared"] = {
        "anim@heists@ornate_bank@hostages@hit",
        "hit_loop_ped_b",
        "Asseyez-vous (effrayé)",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.643,
            preset = "sit",
            sitOffset = vec3(0.0, -0.085, 0.915)
        }
    },
    ["sitscared2"] = {
        "anim@heists@ornate_bank@hostages@ped_c@",
        "flinch_loop",
        "Asseyez-vous (effrayé) 2",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.990,
            preset = "sit",
            sitOffset = vec3(0.0, -0.375, 0.92)
        }
    },
    ["sitscared3"] = {
        "anim@heists@ornate_bank@hostages@ped_e@",
        "flinch_loop",
        "Asseyez-vous (effrayé) 3",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 1.193,
            preset = "sit",
            sitOffset = vec3(0.0, 0.0, 0.845)
        }
    },
    ["sitdrunk"] = {
        "timetable@amanda@drunk@base",
        "base",
        "Asseyez-vous (ivre)",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["sitchair2"] = {
        "timetable@ron@ig_5_p3",
        "ig_5_p3_base",
        "Asseyez-vous sur la chaise 2",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.797,
            preset = "sit",
            sitOffset = vec3(0.0, -0.71, 0.45)
        }
    },
    ["sitchair3"] = {
        "timetable@reunited@ig_10",
        "base_amanda",
        "Asseyez-vous sur la chaise 3",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.691,
            preset = "sit",
            sitOffset = vec3(0.0, -0.88, 0.45)
        }
    },
    ["sitchair4"] = {
        "timetable@ron@ig_3_couch",
        "base",
        "Asseyez-vous sur la chaise 4",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.638,
            preset = "sit",
            sitOffset = vec3(0.0, -0.585, 0.52)
        }
    },
    ["sitchair5"] = {
        "timetable@jimmy@mics3_ig_15@",
        "mics3_15_base_tracy",
        "Asseyez-vous sur la chaise 5",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 0.687,
            preset = "sit",
            sitOffset = vec3(0.0, -0.945, 0.45)
        }
    },
    ["sitchair6"] = {
        "timetable@maid@couch@",
        "base",
        "Asseyez-vous sur la chaise 6",
        options = {
            placeable = true,
            loop = true,
            sitWidth = 1.074,
            preset = "sit",
            sitOffset = vec3(0.0, -0.95, 0.525)
        }
    },
    ["sitchairside"] = {
        "timetable@ron@ron_ig_2_alt1",
        "ig_2_alt1_base",
        "Asseyez-vous sur le côté de la chaise",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["situp"] = {
        "amb@world_human_sit_ups@male@idle_a",
        "idle_a",
        "Asseyez-vous",
        options = {
            placeable = true,
            loop = true
        }
    },
    ["clapangry"] = {
        "anim@arena@celeb@flat@solo@no_props@",
        "angry_clap_a_player_a",
        "Applaudissements (en colère)",
        options = {
            loop = true
        }
    },
    ["slowclap3"] = {
        "anim@mp_player_intupperslow_clap",
        "idle_a",
        "Applaudissement (lent) 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["clap"] = {
        "amb@world_human_cheering@male_a",
        "base",
        "Applaudissement",
        options = {
            loop = true,
            moving = true
        }
    },
    ["slowclap"] = {
        "anim@mp_player_intcelebrationfemale@slow_clap",
        "slow_clap",
        "Applaudissement (lent)",
        options = {
            loop = true,
            moving = true
        }
    },
    ["slowclap2"] = {
        "anim@mp_player_intcelebrationmale@slow_clap",
        "slow_clap",
        "Applaudissement (lent) 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["smell"] = {
        "move_p_m_two_idles@generic",
        "fidget_sniff_fingers",
        "Odeur",
        options = {
            loop = true,
            moving = true
        }
    },
    ["stickup"] = {
        "random@countryside_gang_fight",
        "biker_02_stickup_loop",
        "Tenez-vous debout",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["stumble"] = {
        "misscarsteal4@actor",
        "stumble",
        "Trébucher",
        options = {
            loop = true
        }
    },
    ["stunned"] = {
        "stungun@standing",
        "damage",
        "Étourdi",
        options = {
            loop = true
        }
    },
    ["sunbathe"] = {
        "amb@world_human_sunbathe@male@back@base",
        "base",
        "Bronzer",
        options = {
            loop = true
        }
    },
    ["sunbathe2"] = {
        "amb@world_human_sunbathe@female@back@base",
        "base",
        "Bronzer 2",
        options = {
            loop = true
        }
    },
    ["t"] = {
        "missfam5_yoga",
        "a2_pose",
        "T",
        options = {
            loop = true,
            moving = true
        }
    },
    ["t2"] = {
        "mp_sleep",
        "bind_pose_180",
        "T 2",
        options = {
            loop = true
        }
    },
    ["think5"] = {
        "mp_cp_welcome_tutthink",
        "b_think",
        "Pense 5",
        options = {
            moving = true,
            duration = 2000
        }
    },
    ["think"] = {
        "misscarsteal4@aliens",
        "rehearsal_base_idle_director",
        "Pense",
        options = {
            loop = true,
            moving = true
        }
    },
    ["think3"] = {
        "timetable@tracy@ig_8@base",
        "base",
        "Pense 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["think2"] = {
        "missheist_jewelleadinout",
        "jh_int_outro_loop_a",
        "Pense 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["thumbsup3"] = {
        "anim@mp_player_intincarthumbs_uplow@ds@",
        "enter",
        "Pouces vers le haut 3",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["thumbsup2"] = {
        "anim@mp_player_intselfiethumbs_up",
        "idle_a",
        "Pouces vers le haut 2",
        options = {
            loop = true,
            moving = true,
            selfiePose = true
        }
    },
    ["thumbsup"] = {
        "anim@mp_player_intupperthumbs_up",
        "idle_a",
        "Pouces vers le haut",
        options = {
            loop = true,
            moving = true
        }
    },
    ["type"] = {
        "anim@heists@prison_heiststation@cop_reactions",
        "cop_b_idle",
        "Ecrire sur un clavier",
        options = {
            loop = true,
            moving = true
        }
    },
    ["type2"] = {
        "anim@heists@prison_heistig1_p1_guard_checks_bus",
        "loop",
        "Ecrire sur un clavier 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["type3"] = {
        "mp_prison_break",
        "hack_loop",
        "Ecrire sur un clavier 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["type4"] = {
        "mp_fbi_heist",
        "loop",
        "Ecrire sur un clavier 4",
        options = {
            loop = true
        }
    },
    ["warmth"] = {
        "amb@world_human_stand_fire@male@idle_a",
        "idle_a",
        "Chaleur",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave4"] = {
        "random@mugging5",
        "001445_01_gangintimidation_1_female_idle_b",
        "Vague 4",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["wave2"] = {
        "anim@mp_player_intcelebrationfemale@wave",
        "wave",
        "Vague 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave3"] = {
        "friends@fra@ig_1",
        "over_here_idle_a",
        "Vague 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave"] = {
        "friends@frj@ig_1",
        "wave_a",
        "Vague",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave5"] = {
        "friends@frj@ig_1",
        "wave_b",
        "Vague 5",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave6"] = {
        "friends@frj@ig_1",
        "wave_c",
        "Vague 6",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave7"] = {
        "friends@frj@ig_1",
        "wave_d",
        "Vague 7",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave8"] = {
        "friends@frj@ig_1",
        "wave_e",
        "Vague 8",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wave9"] = {
        "gestures@m@standing@casual",
        "gesture_hello",
        "Vague 9",
        options = {
            loop = true,
            moving = true
        }
    },
    ["whistle"] = {
        "taxi_hail",
        "hail_taxi",
        "Siffler",
        options = {
            moving = true,
            duration = 1300
        }
    },
    ["whistle2"] = {
        "rcmnigel1c",
        "hailing_whistle_waive_a",
        "Siffler 2",
        options = {
            moving = true,
            duration = 2000
        }
    },
    ["yeah"] = {
        "anim@mp_player_intupperair_shagging",
        "idle_a",
        "Yeah",
        options = {
            loop = true,
            moving = true
        }
    },
    ["lift"] = {
        "random@hitch_lift",
        "idle_f",
        "Ascenseur",
        options = {
            loop = true,
            moving = true
        }
    },
    ["lol"] = {
        "anim@arena@celeb@flat@paired@no_props@",
        "laugh_a_player_b",
        "LOL",
        options = {
            loop = true
        }
    },
    ["lol2"] = {
        "anim@arena@celeb@flat@solo@no_props@",
        "giggle_a_player_b",
        "LOL 2",
        options = {
            loop = true
        }
    },
    ["statue2"] = {
        "fra_0_int-1",
        "cs_lamardavis_dual-1",
        "Statue 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["statue3"] = {
        "club_intro2-0",
        "csb_englishdave_dual-0",
        "Statue 3",
        options = {
            loop = true
        }
    },
    ["passout"] = {
        "missarmenian2",
        "drunk_loop",
        "Passage",
        options = {
            loop = true
        }
    },
    ["passout2"] = {
        "missarmenian2",
        "corpse_search_exit_ped",
        "Passage 2",
        options = {
            loop = true
        }
    },
    ["passout3"] = {
        "anim@gangops@morgue@table@",
        "body_search",
        "Passage 3",
        options = {
            loop = true
        }
    },
    ["passout4"] = {
        "mini@cpr@char_b@cpr_def",
        "cpr_pumpchest_idle",
        "Passage 4",
        options = {
            loop = true
        }
    },
    ["passout5"] = {
        "random@mugging4",
        "flee_backward_loop_shopkeeper",
        "Passage 5",
        options = {
            loop = true
        }
    },
    ["petting"] = {
        "creatures@rottweiler@tricks@",
        "petting_franklin",
        "Caresse",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["crawl"] = {
        "move_injured_ground",
        "front_loop",
        "Ramper",
        options = {
            loop = true
        }
    },
    ["flip2"] = {"anim@arena@celeb@flat@solo@no_props@", "cap_a_player_a", "Retourner 2"},
    ["flip"] = {"anim@arena@celeb@flat@solo@no_props@", "flip_a_player_a", "Retourner"},
    ["slide"] = {"anim@arena@celeb@flat@solo@no_props@", "slide_a_player_a", "Glisser"},
    ["slide2"] = {"anim@arena@celeb@flat@solo@no_props@", "slide_b_player_a", "Glisser 2"},
    ["slide3"] = {"anim@arena@celeb@flat@solo@no_props@", "slide_c_player_a", "Glisser 3"},
    ["slugger"] = {"anim@arena@celeb@flat@solo@no_props@", "slugger_a_player_a", "Cogneur"},
    ["flipoff"] = {
        "anim@arena@celeb@podium@no_prop@",
        "flip_off_a_1st",
        "Désactiver",
        options = {
            moving = true
        }
    },
    ["flipoff2"] = {
        "anim@arena@celeb@podium@no_prop@",
        "flip_off_c_1st",
        "Désactiver 2",
        options = {
            moving = true
        }
    },
    ["bow"] = {
        "anim@arena@celeb@podium@no_prop@",
        "regal_c_1st",
        "Arc",
        options = {
            loop = true,
            moving = true
        }
    },
    ["bow2"] = {
        "anim@arena@celeb@podium@no_prop@",
        "regal_a_1st",
        "Arc 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["keyfob"] = {
        "anim@mp_player_intmenu@key_fob@",
        "fob_click",
        "Porte-clés",
        options = {
            loop = false,
            moving = true,
            duration = 1000
        }
    },
    ["golfswing"] = {"rcmnigel1d", "swing_a_mark", "Swing de golf"},
    ["eat"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Manger",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["reaching"] = {
        "move_m@intimidation@cop@unarmed",
        "idle",
        "Atteindre",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait"] = {
        "random@shop_tattoo",
        "_idle_a",
        "Attendez",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait2"] = {
        "missbigscore2aig_3",
        "wait_for_van_c",
        "Attendez 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wait13"] = {
        "rcmnigel1a",
        "base",
        "Attendez 13",
        options = {
            loop = true,
            moving = true
        }
    },
    ["slap"] = {
        "melee@unarmed@streamed_variations",
        "plyr_takedown_front_slap",
        "Gifler",
        options = {
            loop = true,
            moving = true,
            duration = 2000
        }
    },
    ["headbutt"] = {"melee@unarmed@streamed_variations", "plyr_takedown_front_headbutt", "Coup de tête"},
    ["fishdance"] = {
        "anim@mp_player_intupperfind_the_fish",
        "idle_a",
        "Danse du poisson",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace"] = {
        "mp_player_int_upperpeace_sign",
        "mp_player_int_peace_sign",
        "Paix",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace2"] = {
        "anim@mp_player_intupperpeace",
        "idle_a",
        "Paix 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["cpr"] = {
        "mini@cpr@char_a@cpr_str",
        "cpr_pumpchest",
        "CPR",
        options = {
            loop = true
        }
    },
    ["ledge"] = {
        "missfbi1",
        "ledge_loop",
        "Rebord",
        options = {
            loop = true
        }
    },
    ["peek"] = {
        "random@paparazzi@peek",
        "left_peek_a",
        "Coup d'oeil",
        options = {
            loop = true
        }
    },
    ["cough"] = {
        "timetable@gardener@smoking_joint",
        "idle_cough",
        "Toux",
        options = {
            loop = true,
            moving = true
        }
    },
    ["stretch"] = {
        "mini@triathlon",
        "idle_e",
        "Extensible",
        options = {
            loop = true
        }
    },
    ["stretch2"] = {
        "mini@triathlon",
        "idle_f",
        "Extensible 2",
        options = {
            loop = true
        }
    },
    ["stretch3"] = {
        "mini@triathlon",
        "idle_d",
        "Extensible 3",
        options = {
            loop = true
        }
    },
    ["stretch4"] = {
        "rcmfanatic1maryann_stretchidle_b",
        "idle_e",
        "Extensible 4",
        options = {
            loop = true
        }
    },
    ["celebrate"] = {
        "rcmfanatic1celebrate",
        "celebrate",
        "Célébrer",
        options = {
            loop = true
        }
    },
    ["punching"] = {
        "rcmextreme2",
        "loop_punching",
        "Perforation",
        options = {
            loop = true,
            moving = true
        }
    },
    ["superhero"] = {
        "rcmbarry",
        "base",
        "Super-héros",
        options = {
            loop = true
        }
    },
    ["mindcontrol"] = {
        "rcmbarry",
        "mind_control_b_loop",
        "Contrôle de la pensée",
        options = {
            loop = true
        }
    },
    ["mindcontrol2"] = {
        "rcmbarry",
        "bar_1_attack_idle_aln",
        "Contrôle de la pensée 2",
        options = {
            loop = true
        }
    },
    ["clown"] = {
        "rcm_barry2",
        "clown_idle_0",
        "Clown",
        options = {
            loop = true
        }
    },
    ["clown2"] = {
        "rcm_barry2",
        "clown_idle_1",
        "Clown 2",
        options = {
            loop = true
        }
    },
    ["clown3"] = {
        "rcm_barry2",
        "clown_idle_2",
        "Clown 3",
        options = {
            loop = true
        }
    },
    ["clown4"] = {
        "rcm_barry2",
        "clown_idle_3",
        "Clown 4",
        options = {
            loop = true,
            moving = true
        }
    },
    ["clown5"] = {
        "rcm_barry2",
        "clown_idle_6",
        "Clown 5",
        options = {
            loop = true
        }
    },
    ["tryclothes"] = {
        "mp_clothing@female@trousers",
        "try_trousers_neutral_a",
        "Essayez des vêtements",
        options = {
            loop = true
        }
    },
    ["tryclothes2"] = {
        "mp_clothing@female@shirt",
        "try_shirt_positive_a",
        "Essayez des vêtements 2",
        options = {
            loop = true
        }
    },
    ["tryclothes3"] = {
        "mp_clothing@female@shoes",
        "try_shoes_positive_a",
        "Essayez des vêtements 3",
        options = {
            loop = true
        }
    },
    ["nervous2"] = {
        "mp_missheist_countrybank@nervous",
        "nervous_idle",
        "Nerveux 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["uncuff"] = {
        "mp_arresting",
        "a_uncuff",
        "Défaire les menottes",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["namaste"] = {
        "timetable@amanda@ig_4",
        "ig_4_base",
        "Namasté",
        options = {
            loop = true,
            moving = true
        }
    },
    ["dj"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_dance_cntr_open_dix",
        "DJ",
        options = {
            loop = true,
            moving = true
        }
    },
    ["threaten"] = {
        "random@atmrobberygen",
        "b_atm_mugging",
        "Menacer",
        options = {
            loop = true,
            moving = true
        }
    },
    ["radio"] = {
        "random@arrests",
        "generic_radio_chatter",
        "Radio",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pull"] = {
        "random@mugging4",
        "struggle_loop_b_thief",
        "Tirer",
        options = {
            loop = true,
            moving = true
        }
    },
    ["bird"] = {"random@peyote@bird", "wakeup", "Oiseau"},
    ["chicken"] = {
        "random@peyote@chicken",
        "wakeup",
        "Poulet",
        options = {
            loop = true,
            moving = true
        }
    },
    ["bark"] = {"random@peyote@dog", "wakeup", "Aboyer"},
    ["rabbit"] = {"random@peyote@rabbit", "wakeup", "Lapin"},
    ["spiderman"] = {
        "missexile3",
        "ex03_train_roof_idle",
        "Spider-Man",
        options = {
            loop = true
        }
    },
    ["boi"] = {
        "special_ped@jane@monologue_5@monologue_5c",
        "brotheradrianhasshown_2",
        "BOI",
        options = {
            moving = true,
            duration = 3000
        }
    },
    ["adjust"] = {
        "missmic4",
        "michael_tux_fidget",
        "Ajuster",
        options = {
            moving = true,
            duration = 4000
        }
    },
    ["handsup"] = {
        "missminuteman_1ig_2",
        "handsup_base",
        "Les mains en l'air",
        options = {
            group = "police",
            moving = true,
            loop = true
        }
    },
    ["pee"] = {
        "misscarsteal2peeing",
        "peeing_loop",
        "Pipi",
        options = {
            stuck = true,
            ptfxAsset = "scr_amb_chop",
            ptfxName = "ent_anim_dog_peeing",
            ptfxNoProp = true,
            ptfxPlacement = {vec3(-0.05, 0.3, 0.0), vec3(0.0, 90.0, 90.0), 1.0},
            ptfxInfo = "pee",
            ptfxWait = 3000
        }
    },
    ["atm"] = {"Scenario", "PROP_HUMAN_ATM", "ATM"},
    ["bbq"] = {"MaleScenario", "PROP_HUMAN_BBQ", "BBQ"},
    ["bumbin"] = {"Scenario", "PROP_HUMAN_BUM_BIN", "Bum Bin"},
    ["bumsleep2"] = {"Scenario", "WORLD_HUMAN_BUM_SLUMPED", "Bum Sleep"},
    ["cheer"] = {"Scenario", "WORLD_HUMAN_CHEERING", "Acclamation"},
    ["chinup"] = {"Scenario", "PROP_HUMAN_MUSCLE_CHIN_UPS", "Tête haute"},
    ["clipboard2"] = {"MaleScenario", "WORLD_HUMAN_CLIPBOARD", "Presse-papiers 2"},
    ["copbeacon"] = {"MaleScenario", "WORLD_HUMAN_CAR_PARK_ATTENDANT", "Balise de flic", options = { group = "police" }},
    ["filmshocking"] = {"Scenario", "WORLD_HUMAN_MOBILE_FILM_SHOCKING", "Film choquant"},
    ["flex"] = {"Scenario", "WORLD_HUMAN_MUSCLE_FLEX", "Fléchir"},
    ["guard"] = {"Scenario", "WORLD_HUMAN_GUARD_STAND", "Garde", options = { group = "police" }},
    ["hammer"] = {"Scenario", "WORLD_HUMAN_HAMMERING", "Marteau"},
    ["hangout"] = {"Scenario", "WORLD_HUMAN_HANG_OUT_STREET", "Traîner"},
    ["impatient"] = {"Scenario", "WORLD_HUMAN_STAND_IMPATIENT", "Impatient"},
    ["janitor"] = {"Scenario", "WORLD_HUMAN_JANITOR", "Concierge"},
    ["jog"] = {"Scenario", "WORLD_HUMAN_JOG_STANDING", "Faire du jogging"},
    ["kneel"] = {"Scenario", "CODE_HUMAN_MEDIC_KNEEL", "S'agenouiller"},
    ["leafblower"] = {"MaleScenario", "WORLD_HUMAN_GARDENER_LEAF_BLOWER", "Souffleur de feuilles"},
    ["lean"] = {"Scenario", "WORLD_HUMAN_LEANING", "Maigre"},
    ["leanbar"] = {"Scenario", "PROP_HUMAN_BUM_SHOPPING_CART", "Lean Bar"},
    ["lookout"] = {"Scenario", "CODE_HUMAN_CROSS_ROAD_WAIT", "Attention"},
    ["maid"] = {"Scenario", "WORLD_HUMAN_MAID_CLEAN", "Femme de ménage"},
    ["medic"] = {"Scenario", "CODE_HUMAN_MEDIC_TEND_TO_DEAD", "Médecin"},
    ["musician"] = {"MaleScenario", "WORLD_HUMAN_MUSICIAN", "Musicien"},
    ["notepad2"] = {"Scenario", "CODE_HUMAN_MEDIC_TIME_OF_DEATH", "Bloc-notes 2"},
    ["parkingmeter"] = {"Scenario", "PROP_HUMAN_PARKING_METER", "Parcmètre"},
    ["party"] = {"Scenario", "WORLD_HUMAN_PARTYING", "Faire la fête"},
    ["texting"] = {"Scenario", "WORLD_HUMAN_STAND_MOBILE", "Envoyer des SMS"},
    ["prosthigh"] = {"Scenario", "WORLD_HUMAN_PROSTITUTE_HIGH_CLASS", "Prostituée expérimentée"},
    ["prostlow"] = {"Scenario", "WORLD_HUMAN_PROSTITUTE_LOW_CLASS", "Prostituée débutante"},
    ["puddle"] = {"Scenario", "WORLD_HUMAN_BUM_WASH", "Flaque"},
    ["sitchair"] = {"ScenarioObject", "PROP_HUMAN_SEAT_CHAIR_MP_PLAYER", "S'assoir sur une chaise"},
    ["statue"] = {"Scenario", "WORLD_HUMAN_HUMAN_STATUE", "Statue 4"},
    ["sunbathe4"] = {"Scenario", "WORLD_HUMAN_SUNBATHE", "Bronzer 3"},
    ["sunbatheback"] = {"Scenario", "WORLD_HUMAN_SUNBATHE_BACK", "Sunbathe (de dos)"},
    ["weld"] = {"Scenario", "WORLD_HUMAN_WELDING", "Souder"},
    ["windowshop"] = {"Scenario", "WORLD_HUMAN_WINDOW_SHOP_BROWSE", "Vitrine"},
    ["yoga"] = {"Scenario", "WORLD_HUMAN_YOGA", "Yoga"},
    ["karate"] = {"anim@mp_player_intcelebrationfemale@karate_chops", "karate_chops", "Karate"},
    ["karate2"] = {"anim@mp_player_intcelebrationmale@karate_chops", "karate_chops", "Karate 2"},
    ["cutthroat"] = {"anim@mp_player_intcelebrationmale@cut_throat", "cut_throat", "Couper la gorge"},
    ["cutthroat2"] = {"anim@mp_player_intcelebrationfemale@cut_throat", "cut_throat", "Couper la gorge 2"},
    ["mindblown"] = {
        "anim@mp_player_intcelebrationmale@mind_blown",
        "mind_blown",
        "L'esprit soufflé",
        options = {
            moving = true,
            duration = 4000
        }
    },
    ["mindblown2"] = {
        "anim@mp_player_intcelebrationfemale@mind_blown",
        "mind_blown",
        "L'esprit soufflé 2",
        options = {
            moving = true,
            duration = 4000
        }
    },
    ["boxing"] = {
        "anim@mp_player_intcelebrationmale@shadow_boxing",
        "shadow_boxing",
        "Boxe",
        options = {
            moving = true,
            duration = 4000
        }
    },
    ["boxing2"] = {
        "anim@mp_player_intcelebrationfemale@shadow_boxing",
        "shadow_boxing",
        "Boxe 2",
        options = {
            moving = true,
            duration = 4000
        }
    },
    ["stink"] = {
        "anim@mp_player_intcelebrationfemale@stinker",
        "stinker",
        "Puer",
        options = {
            moving = true,
            loop = true
        }
    },
    ["think4"] = {
        "anim@amb@casino@hangout@ped_male@stand@02b@idles",
        "idle_a",
        "Pense 4",
        options = {
            loop = true,
            moving = true
        }
    },
    ["adjusttie"] = {
        "clothingtie",
        "try_tie_positive_a",
        "Ajuster la cravate",
        options = {
            moving = true,
            duration = 5000
        }
    },
    ["dab2"] = {
        "custom@dab",
        "dab",
        "Dab",
        options = {
            moving = true,
            loop = true
        }
    },

    ["simpleclip"] = {
        "simple@animation",
        "simple_clip",
        "Clip simple ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelanim4"] = {
        "noautopastelanim4@animation",
        "noautopastelanim4_clip",
        "PASTEL 4 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelanim10"] = {
        "noautopastelpose10@custom_anim",
        "noautopastelpose10_clip",
        "PASTEL 10 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelanim15"] = {
        "noautopastelpose15@custom_anim",
        "noautopastelpose15_clip",
        "PASTEL 15 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose4"] = {
        "noautopastelpose4@custom_anim",
        "noautopastelpose4_clip",
        "Pose PASTEL 4 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose5"] = {
        "noautopastelpose5@custom_anim",
        "noautopastelpose5_clip",
        "Pose PASTEL 5 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose6"] = {
        "noautopastelpose6@custom_anim",
        "noautopastelpose6_clip",
        "Pose PASTEL 6 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose7"] = {
        "noautopastelpose7@custom_anim",
        "noautopastelpose7_clip",
        "Pose PASTEL 7 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose8"] = {
        "noautopastelpose8@custom_anim",
        "noautopastelpose8_clip",
        "Pose PASTEL 8 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["pastelpose9"] = {
        "noautopastelpose9@custom_anim",
        "noautopastelpose9_clip",
        "Pose PASTEL 9 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["foldedarms"] = {
        "anim@stance_folded_arms",
        "folded_arms_clip",
        "Bras croisés ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["kneelingcute"] = {
        "anim@stance_kneeling_cute",
        "kneeling_cute_clip",
        "Agenouillé (Mignon)",
        options = {
            moving = true,
            loop = true
        }
    },
    ["cutewindows"] = {
        "anim@sit_cute_window",
        "cute_window_clip",
        "Jolie fenêtre",
        options = {
            moving = true,
            loop = true
        }
    },
    ["cutesit"] = {
        "anim@car_cute_sit",
        "cute_sit_clip",
        "Assis (Mignon)",
        options = {
            moving = true,
            loop = true,
            sitWidth = 0.485,
            preset = "sit",
            sitOffset = vec3(0.0, 0.0, 0.705)
        }
    },
    ["peacesigncute"] = {
        "anim@selfie_peacesign_cute",
        "peacesign_cute_clip",
        "Signe de paix (Mignon) ",
        options = {
            moving = true,
            loop = true,
            selfiePose = true
        }
    },
    ["flean01"] = {
        "anim@female_lean_01",
        "f_lean_01_clip",
        "Lean Clip ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fmodel01"] = {
        "anim@female_model_01",
        "f_model_01_clip",
        "Model Clip 1 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fmodel02"] = {
        "anim@female_model_02",
        "f_model_02_clip",
        "Model Clip 2 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fmodel03"] = {
        "anim@female_model_03",
        "f_model_03_clip",
        "Model Clip 3 ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["carfancy"] = {
        "anim@model_car_fancy",
        "car_fancy_clip",
        "Fantaisie de voiture",
        options = {
            moving = true,
            loop = true
        }
    },
    ["stretchleg"] = {
        "anim@model_stretched_leg",
        "stretched_leg_clip",
        "Jambe tendue",
        options = {
            moving = true,
            loop = true
        }
    },
    ["sitfuck"] = {
        "anim@car_sitting_fuckyou",
        "sitting_fuckyou_clip",
        "Sit Fuck",
        options = {
            placeable = true,
            moving = true,
            loop = true
        }
    },
    ["sitcut"] = {
        "anim@car_sitting_cute",
        "sitting_cute_clip",
        "Sit Cute",
        options = {
            placeable = true,
            moving = true,
            loop = true
        }
    },
    ["bileclip"] = {
        "anim@model_bike",
        "bike_clip",
        "Bike Clip 1",
        options = {
            moving = true,
            loop = true
        }
    },
    ["biketwo"] = {
        "anim@model_bike_two",
        "bike_two_clip",
        "Bike Clip 2",
        options = {
            moving = true,
            loop = true
        }
    },
    ["crower1"] = {
        "crower1@anim",
        "crower1_clip",
        "Corbeau",
        options = {
            moving = false,
            loop = true
        }
    },
    ["carpose1clip"] = {
        "carpose1@anim",
        "carpose1_clip",
        "Car Pose Clip",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose3clip"] = {
        "pose3@anim",
        "pose3_clip",
        "Pose 3 Clip",
        options = {
            moving = false,
            loop = true
        }
    },
    ["phonewohands"] = {
        "phonetwohands@anim",
        "phonetwohands_clip",
        "Phone Wohands",
        options = {
            moving = false,
            loop = true
        }
    },
    ["posepoledance1"] = {
        "frabi@femalepose@solo@firstpoledance",
        "pose_poledance_001",
        "Pose Pole dance 1",
        options = {
            moving = false,
            loop = true,
            duration = 6500
        }
    },
    ["posepoledance2"] = {
        "frabi@femalepose@solo@firstpoledance",
        "pose_poledance_002",
        "Pose Pole dance 2",
        options = {
            moving = false,
            loop = true,
            duration = 6500
        }
    },
    ["posepoledance3"] = {
        "frabi@femalepose@solo@firstpoledance",
        "pose_poledance_003",
        "Pose Pole dance 3",
        options = {
            moving = false,
            loop = true,
            duration = 6500
        }
    },
    ["posepoledance4"] = {
        "frabi@femalepose@solo@firstpoledance",
        "pose_poledance_004",
        "Pose Pole dance 4",
        options = {
            moving = false,
            loop = true,
            duration = 6500
        }
    },
    ["posepoledance5"] = {
        "frabi@femalepose@solo@firstpoledance",
        "pose_poledance_005",
        "Pose Pole dance 5",
        options = {
            moving = false,
            loop = true,
            duration = 6500
        }
    },
    ["upose1"] = {
        "pupppy@freepose01",
        "freepose01",
        "vPose 1",
        options = {
            moving = false,
            loop = true
        }
    },
    ["upose2"] = {
        "pupppy@freepose02",
        "freepose02",
        "vPose 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["upose3"] = {
        "draco@arves",
        "draco_clip",
        "vPose 3",
        options = {
            moving = false
        }
    },
    ["sportpose1"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_001",
        "Pose Sport 1",
        options = {
            moving = true
        }
    },
    ["sportpose2"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_002",
        "Pose Sport 2",
        options = {
            moving = true
        }
    },
    ["sportpose3"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_003",
        "Pose Sport 3",
        options = {
            moving = true
        }
    },
    ["sportpose4"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_004",
        "Pose Sport 4",
        options = {
            moving = false
        }
    },
    ["sportpose5"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_005",
        "Pose Sport 5",
        options = {
            moving = false
        }
    },
    ["killerpose"] = {
        "arves@killer",
        "killer_clip",
        "Killer Pose",
        options = {
            moving = false,
            loop = false
        }
    },
    ["rappose"] = {
        "randompose@animation",
        "randompose_clip",
        "Pose Rap",
        options = {
            moving = true,
            loop = true
        }
    },
    ["tattooshow"] = {
        "tattooshowinn@animation",
        "tattooshowinn_clip",
        "Montre tatouage",
        options = {
            moving = true,
            loop = true
        }
    },
    ["chillman"] = {
        "chillimannn@animation",
        "chillimannn_clip",
        "Chill Man",
        options = {
            moving = true,
            loop = true
        }
    },
    ["fmgghang1"] = {
        "mggyhang1@animation",
        "mggyhang1_clip",
        "Mgg Hang 1",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fmgghang2"] = {
        "mggyhang2@animation",
        "mggyhang2_clip",
        "Mgg Hang 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fmgghang3"] = {
        "mggyhang3@animation",
        "mggyhang3_clip",
        "Mgg Hang 3",
        options = {
            moving = false,
            loop = true
        }
    },
    ["mop1"] = {
        "mopose1@animation",
        "mopose1_clip",
        "Chill Pose 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["mop2"] = {
        "mopose2@animation",
        "mopose2_clip",
        "Chill Pose 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["mop3"] = {
        "mopose3@animation",
        "mopose3_anim",
        "Chill Pose 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["mop4"] = {
        "mopose4@animation",
        "mopose4_clip",
        "Chill Pose 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["mop5"] = {
        "mopose5@animation",
        "mopose5_clip",
        "Chill Pose 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims1"] = {
        "jxbottle2anims@animation",
        "jxbottle2anims_clip",
        "Anims 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims2"] = {
        "jxcig5anims@animation",
        "jxcig5anims_clip",
        "Anims 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims3"] = {
        "jxcig7anims@animation",
        "jxcig7anims_clip",
        "Anims 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims4"] = {
        "jxcig8anims@animation",
        "jxcig8anims_clip",
        "Anims 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims5"] = {
        "jxhand2anims@animation",
        "jxhand2anims_clip",
        "Anims 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims6"] = {
        "jxhand3anims@animation",
        "jxhand3anims_clip",
        "Anims 6",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims7"] = {
        "jxmny5anims@animation",
        "jxmny5anims_clip",
        "Anims 7",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims8"] = {
        "jxmny6anims@animation",
        "jxmny6anims_clip",
        "Anims 8",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims9"] = {
        "jxphone2anims@animation",
        "jxphone2anims_clip",
        "Anims 9",
        options = {
            loop = true,
            moving = false
        }
    },
    ["anims10"] = {
        "jxsit6anims@animation",
        "jxsit6anims_clip",
        "Anims 10",
        options = {
            loop = true,
            moving = false
        }
    },

    ["holdingside1"] = {
        "anim@holding_side_vest",
        "holding_side_vest_clip",
        "Holding Side 1",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },
    ["holdingside2"] = {
        "anim@holding_siege_vest_side",
        "holding_siege_vest_side_clip",
        "Holding Side 2",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },
    ["holdingside3"] = {
        "anim@male@holding_vest",
        "holding_vest_clip",
        "Holding Side 3",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },
    ["holdingside4"] = {
        "anim@male@holding_vest_2",
        "holding_vest_2_clip",
        "Holding Side 4",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },
    ["holdingside5"] = {
        "anim@male@holding_vest_siege",
        "holding_vest_siege_clip",
        "Holding Side 5",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },
    ["holdingside6"] = {
        "anim@male@holding_vest_siege_2",
        "holding_vest_siege_2_clip",
        "Holding Side 6",
        options = {
            group = "carry",
            loop = true,
            moving = false
        }
    },

    ["moncoeur"] = {
        "mini@hookers_spvanilla",
        "idle_a",
        "Mon Coeur",
        options = {
            group = "couple",
            loop = true,
            moving = false
        }
    },
    ["roulesol"] = {
        "missfinale_a_ig_2",
        "trevor_death_reaction_pt",
        "Roule au sol",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posegarde"] = {
        "amb@world_human_stand_guard@male@base",
        "base",
        "Pose Garde",
        options = {
            group = "police",
            loop = true,
            moving = false
        }
    },
    ["serendre01"] = {
        "random@arrests@busted",
        "enter",
        "Se rendre 1",
        options = {
            group = "police",
            loop = true,
            moving = false
        }
    },
    ["serendre02"] = {
        "random@arrests@busted",
        "exit",
        "Se rendre 2",
        options = {
            group = "police",
            loop = true,
            moving = false
        }
    },
    ["signevagos"] = {
        "amb@code_human_in_car_mp_actions@v_sign@std@rds@base",
        "idle_a",
        "Signe Vagos",
        options = {
            group = "gang",
            loop = true,
            moving = false
        }
    },
    ["tacticalkneel"] = {
        "anim@male@tactical_kneel",
        "tactical_kneel_clip",
        "Tatical Kneel",
        options = {
            group = "police",
            loop = true,
            moving = false
        }
    },
    ["runweapon"] = {
        "anim@male@run_weapon",
        "run_weapon_clip",
        "Run Weapon",
        options = {
            loop = true,
            moving = false
        }
    },
    ["holdingweapon2"] = {
        "anim@male@holding_weapon_2",
        "holding_weapon_2_clip",
        "Holding Weapon 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["holdingweapon4"] = {
        "anim@male@holding_weapon_4",
        "holding_weapon_4_clip",
        "Holding Weapon 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["holdingweaponkneel"] = {
        "anim@male@holding_weapon_kneel",
        "anim@male@holding_weapon_kneel_clip",
        "Holding Weapon Kneel",
        options = {
            loop = true,
            moving = false
        }
    },
    ["holdingweaponnvg"] = {
        "anim@male@holding_weapon_nvg",
        "holding_weapon_nvg_clip",
        "Holding Weapon Nvg",
        options = {
            loop = true,
            moving = false
        }
    },
    ["holdingweaponnvg2"] = {
        "anim@male@holding_weapon_nvg_2",
        "holding_weapon_nvg_2_clip",
        "Holding Weapon Nvg 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["hugweapon"] = {
        "anim@male@hug_weapon",
        "hug_weapon_clip",
        "Hug Weapon",
        options = {
            loop = true,
            moving = false
        }
    },
    ["hugweapon2"] = {
        "anim@male@hug_weapon_2",
        "hug_weapon_2_clip",
        "Hug Weapon 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["poseweapon"] = {
        "anim@male@pose_weapon",
        "pose_weapon_clip",
        "Pose arme",
        options = {
            loop = true,
            moving = false
        }
    },
    ["poseweapon2"] = {
        "anim@male@pose_weapon_2",
        "pose_weapon_2_clip",
        "Pose arme 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["poseweapon3"] = {
        "anim@male@pose_weapon_3",
        "pose_weapon_3_clip",
        "Pose arme 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["aimweapon"] = {
        "anim@male@aim_weapon",
        "aim_weapon_clip",
        "Viser (arme)",
        options = {
            loop = true,
            moving = false
        }
    },
    ["preaimweapon"] = {
        "anim@male@preaim_weapon",
        "preaim_weapon_clip",
        "Preaim Weapon",
        options = {
            loop = true,
            moving = false
        }
    },
    ["homme1"] = {
        "male_pos_1@sharror",
        "male_pos_1_clip",
        "Homme 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["homme2"] = {
        "male_pos_2@sharror",
        "male_pos_2_clip",
        "Homme 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["homme3"] = {
        "male_pos_3@sharror",
        "male_pos_3_clip",
        "Homme 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["homme4"] = {
        "male_pos_4@sharror",
        "male_pos_4_clip",
        "Homme 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["homme5"] = {
        "male_pos_5@sharror",
        "male_pos_5_clip",
        "Homme 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose6"] = {
        "male_pos_6@sharror",
        "male_pos_6_clip",
        "Homme 6",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose7"] = {
        "male_pos_7@sharror",
        "male_pos_7_clip",
        "Homme 7",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose8"] = {
        "male_pos_8@sharror",
        "male_pos_8_clip",
        "Homme 8",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose9"] = {
        "male_pos_9@sharror",
        "male_pos_9_clip",
        "Homme 9",
        options = {
            loop = true,
            moving = false
        }
    },
    ["2manfckuclip"] = {
        "2manfcku@animation",
        "2manfcku_clip",
        "2manfcku clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["hatsdownclip"] = {
        "hatsdown@animation",
        "hatsdown_clip",
        "hatsdown clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["offthatclip"] = {
        "offthat@animation",
        "offthat_clip",
        "offthat clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["standonclip"] = {
        "standon@animation",
        "standon_clip",
        "standon clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["westbabyclip"] = {
        "westbaby@animation",
        "westbaby_clip",
        "westbaby clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["2man2headclip"] = {
        "2man2head@animation",
        "2man2head_clip",
        "2man2head clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["apose2"] = {
        "azztek@pose2",
        "azztekpose2_clip",
        "Pose 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["apose4"] = {
        "azztek@pose4",
        "azztekpose4_clip",
        "Pose 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["apose5"] = {
        "azztek@pose5",
        "azztekpose5_clip",
        "Pose 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["apose8"] = {
        "azztek@pose8",
        "azztekpose8_clip",
        "Pose 8",
        options = {
            loop = true,
            moving = false
        }
    },
    ["apose9"] = {
        "azztek@pose9",
        "azztekpose9_clip",
        "Pose 9",
        options = {
            loop = true,
            moving = false
        }
    },
    ["wristcheckclip"] = {
        "wristcheck@animation",
        "wristcheck_clip",
        "wristcheck clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["crossfingerclip"] = {
        "crossfinger@animation",
        "crossfinger_clip",
        "crossfinger clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["seat1clip"] = {
        "seat1@animation",
        "seat1_clip",
        "seat1 clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["bagclip"] = {
        "bag@animation",
        "bag_clip",
        "bag clip",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posing1"] = {
        "pose1@nhyza",
        "pose1_clip",
        "Posant 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posing2"] = {
        "nhyza2@animation",
        "nhyza2_clip",
        "Posant 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posing3"] = {
        "nhyza@stairs",
        "stairs_clip",
        "Posant 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posing4"] = {
        "nhyza@sit",
        "sit_clip",
        "Posant 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posing5"] = {
        "nhyza@pose3",
        "pose3_clip",
        "Posant 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["weddingprop"] = {
        "EnchantedBrwny@prop",
        "prop",
        "Wedding prop",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding1"] = {
        "EnchantedBrwny@wedding1a",
        "wedding1a",
        "Mariage 1",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding2"] = {
        "EnchantedBrwny@wedding1b",
        "wedding1b",
        "Mariage 2",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding3"] = {
        "EnchantedBrwny@wedding2a",
        "wedding2a",
        "Mariage 3",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding4"] = {
        "EnchantedBrwny@wedding2b",
        "wedding2b",
        "Mariage 4",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding5"] = {
        "EnchantedBrwny@wedding3a",
        "wedding3a",
        "Mariage 5",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding6"] = {
        "EnchantedBrwny@wedding3b",
        "wedding3b",
        "Mariage 6",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding7"] = {
        "EnchantedBrwny@wedding4a",
        "wedding4a",
        "Mariage 7",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["wedding8"] = {
        "EnchantedBrwny@wedding4b",
        "wedding4b",
        "Mariage 8",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["shakaclip"] = {
        "anim@shaka_sit",
        "shaka_clip",
        "Shaka",
        options = {
            loop = true
        }
    },
    ["casualstanceclip"] = {
        "anim@male_casual_stance",
        "casual_stance_clip",
        "Position décontractée",
        options = {
            loop = true
        }
    },
    ["instaselfieclip"] = {
        "anim@male_insta_selfie",
        "insta_selfie_clip",
        "Insta Selfie",
        options = {
            loop = true
        }
    },
    ["clipcouplemale"] = {
        "mx@couplemale",
        "clipcouple_male",
        "Couple Homme",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["clipcouplefemale"] = {
        "mx@couplefemale",
        "clipcouple_female",
        "Couple Femme",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplef1clip"] = {
        "karxem@couple_f",
        "karxem_couple_f_clip",
        "Couple Femme 1",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplem1clip"] = {
        "karxem@couple_m",
        "karxem_couple_m_clip",
        "Couple Homme 1",
        options = {
            group = "couple",
            loop = false,
            moving = true
        }
    },
    ["couple2fclip"] = {
        "karxem@couple2_f",
        "karxem_coupel2_f_clip",
        "Couple Femme 2",
        options = {
            group = "couple",
            loop = true,
            moving = true
        }
    },
    ["couple2mclip"] = {
        "karxem@couple2_m",
        "karxem_couple2_m_clip",
        "Couple Homme 2",
        options = {
            group = "couple",
            loop = true,
            moving = true
        }
    },
    ["couple3fclip"] = {
        "karxem@couple3_f",
        "karxem_couple3_f_clip",
        "Couple Femme 3",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple3mclip"] = {
        "karxem@couple3_m",
        "karxem_couple3_m_clip",
        "Couple Homme 3",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple51a"] = {
        "mx_couple5_1_a",
        "mx_couple5_1_a_clip",
        "Couple",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple51b"] = {
        "mx_couple5_1_b",
        "mx_couple5_1_b_clip",
        "Couple 2",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple52a"] = {
        "mx_couple5_2_a",
        "mx_couple5_2_a_clip",
        "Couple 3",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple52b"] = {
        "mx_couple5_2_b",
        "mx_couple5_2_b_clip",
        "Couple 4",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple53a"] = {
        "mx_couple5_3_a",
        "mx_couple5_3_a_clip",
        "Couple 5",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple53b"] = {
        "mx_couple5_3_b",
        "mx_couple5_3_b_clip",
        "Couple 6",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple54a"] = {
        "mx_couple5_4_a",
        "mx_couple5_4_a_clip",
        "Couple 7",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couple54b"] = {
        "mx_couple5_4_b",
        "mx_couple5_4_b_clip",
        "Couple 8",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose1a"] = {
        "couplepose1pack1anim1@animation",
        "couplepose1pack1anim1_clip",
        "Couple",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose1b"] = {
        "couplepose1pack1anim2@animation",
        "couplepose1pack1anim2_clip",
        "Couple 2",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose2a"] = {
        "couplepose2pack1anim1@animation",
        "couplepose2pack1anim1_clip",
        "Couple 3",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose2b"] = {
        "couplepose2pack1anim2@animation",
        "couplepose2pack1anim2_clip",
        "Couple 4",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose3a"] = {
        "couplepose3pack1anim1@animation",
        "couplepose3pack1anim1_clip",
        "Couple 5",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose3b"] = {
        "couplepose3pack1anim2@animation",
        "couplepose3pack1anim2_clip",
        "Couple 6",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose4a"] = {
        "couplepose4pack1anim1@animation",
        "couplepose4pack1anim1_clip",
        "Couple 7",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose4b"] = {
        "couplepose4pack1anim2@animation",
        "couplepose4pack1anim2_clip",
        "Couple 8",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose5a"] = {
        "couplepose5pack1anim1@animation",
        "couplepose5pack1anim1_clip",
        "Couple 9",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["couplepose5b"] = {
        "couplepose5pack1anim2@animation",
        "couplepose5pack1anim2_clip",
        "Couple 10",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["clipheart"] = {
        "murda@heart",
        "heart",
        "Cœur",
        options = {
            loop = true
        }
    },
    ["clipmirrorselfiehot"] = {
        "murda@mirrorselfiehot",
        "mirrorselfiehot",
        "Miroir Selfie hot",
        options = {
            loop = true
        }
    },
    ["clipfemalelookback"] = {
        "murda@femalelookback",
        "femalelookback",
        "Femme Lookback",
        options = {
            loop = true
        }
    },
    ["clipfemalefloor"] = {
        "murda@femalefloor",
        "femalefloor",
        "Femme Floor",
        options = {
            loop = true
        }
    },
    ["clipwakandaforever"] = {
        "murda@wakandaforever",
        "wakandaforever",
        "Wakanda Forever",
        options = {
            loop = true
        }
    },
    ["clipwakandaforever2"] = {
        "murda@wakandaforever2",
        "wakandaforever2",
        "Wakanda Forever 2",
        options = {
            loop = true
        }
    },

    ["clipgirlpose23"] = {
        "eagle@girlpose23",
        "girl",
        "Girl Pose",
        options = {
            loop = true
        }
    },
    ["clipcouplepose20g"] = {
        "eagle@couplepose20",
        "girl",
        "Couple 11",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["clipcouplepose20b"] = {
        "eagle@couplepose20",
        "boy",
        "Couple 12",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["clipgirlphonepose22"] = {
        "eagle@girlphonepose22",
        "girl",
        "Femme (téléphone) Pose",
        options = {
            loop = true
        }
    },
    ["clipboypose04"] = {
        "eagle@boypose04",
        "boy",
        "Homme",
        options = {
            loop = true
        }
    },
    ["clipgirlphonepose21"] = {
        "eagle@girlphonepose21",
        "girl",
        "Femme (téléphone) 2",
        options = {
            loop = true
        }
    },
    ["jreactiona"] = {
        "random@shop_robbery_reactions@",
        "absolutely",
        "Absolument (réaction) ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactanger"] = {
        "random@shop_robbery_reactions@",
        "anger_a",
        "Colère (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactwhy"] = {
        "random@shop_robbery_reactions@",
        "is_this_it",
        "Pourquoi ? (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactscrew"] = {
        "random@shop_robbery_reactions@",
        "screw_you",
        "Va te faire voir (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactshock"] = {
        "random@shop_robbery_reactions@",
        "shock",
        "Choc (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactgoodc"] = {
        "missclothing",
        "good_choice_storeclerk",
        "Bon choix (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtrynewc"] = {
        "clothingtie",
        "try_tie_neutral_c",
        "Essayez de nouveaux vêtements",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtrynewc2"] = {
        "clothingtie",
        "try_tie_neutral_d",
        "Essayez de nouveaux vêtements 2  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreacteasy"] = {
        "gestures@m@car@std@casual@ds",
        "gesture_easy_now",
        "Facile maintenant (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactıwill"] = {
        "gestures@m@car@std@casual@ds",
        "gesture_i_will",
        "Je vais (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactnoway"] = {
        "gestures@m@car@std@casual@ds",
        "gesture_no_way",
        "Certainement pas (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactbye"] = {
        "gestures@f@standing@casual",
        "gesture_bye_hard",
        "Au revoir (dur)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreacthello"] = {
        "gestures@f@standing@casual",
        "gesture_hello",
        "Bonjour",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jlookatplayer"] = {
        "friends@frl@ig_1",
        "look_lamar",
        "Regardez le joueur",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactgreat"] = {
        "mp_cp_welcome_tutgreet",
        "greet",
        "Super",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jfakepunch"] = {
        "missarmenian2",
        "fake_punch_walk_by_lamar",
        "Faux coup de poing",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jreactdamn"] = {
        "missheist_jewel",
        "damn",
        "Damn 2",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jimtellingyou"] = {
        "missheist_jewel",
        "im_telling_you",
        "I'm telling you",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jreactno"] = {
        "missheist_jewel",
        "despair",
        "Non (réaction)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jdontkillme"] = {
        "missheist_jewel",
        "manageress_kneel_loop",
        "Dont Kill Me",
        options = {
            group = "police",
            moving = false,
            duration = 2500
        }
    },
    ["jbangbang"] = {
        "anim@mp_player_intcelebrationfemale@bang_bang",
        "bang_bang",
        "Bang Bang",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtryshirtn"] = {
        "clothingshirt",
        "try_shirt_negative_a",
        "Essayez la chemise (négative)  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtryshirtp"] = {
        "clothingshirt",
        "try_shirt_positive_a",
        "Essayez la chemise (positive)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtryshoes"] = {
        "clothingshoes",
        "try_shoes_positive_d",
        "Essayez les chaussures  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtryshoes2"] = {
        "clothingshoes",
        "try_shoes_positive_c",
        "Essayez les chaussures 2  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jwashingface"] = {
        "missmic2_washing_face",
        "michael_washing_face",
        "Se laver le visage",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jlastday"] = {
        "misstrevor1",
        "ortega_outro_loop_ort",
        "Dernier jour",
        options = {
            loop = true
        }
    },
    ["jtryg"] = {
        "mp_clothing@female@glasses",
        "try_glasses_positive_a",
        "Essayez les lunettes · Femme  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jpickup"] = {
        "pickup_object",
        "pickup_low",
        "Ramasser",
        options = {
            group = "carry",
            moving = false,
            duration = 2500
        }
    },
    ["jstretchl"] = {
        "switch@franklin@bed",
        "stretch_long",
        "Étirer (longtemps)",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jhos"] = {
        "amb@world_human_hang_out_street@male_a@idle_a",
        "idle_a",
        "Hang Out Street · Male  ",
        options = {
            loop = true
        }
    },
    ["jhos2"] = {
        "amb@world_human_hang_out_street@male_c@base",
        "base",
        "Hang Out Street 2 · Male  ",
        options = {
            loop = true
        }
    },
    ["jguardaim"] = {
        "guard_reactions",
        "1hand_aiming_cycle",
        "Garde 2",
        options = {
            group = "police",
            loop = true
        }
    },
    ["jgready"] = {
        "switch@franklin@getting_ready",
        "002334_02_fras_v2_11_getting_dressed_exit",
        "Getting Ready",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jlao"] = {
        "move_clown@p_m_two_idles@",
        "fidget_look_at_outfit",
        "Regardez les tenues",
        options = {
            moving = false,
            duration = 6000
        }
    },
    ["jtoilet"] = {
        "switch@trevor@on_toilet",
        "trev_on_toilet_loop",
        "Avoir une merde",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jtoilet2"] = {
        "timetable@trevor@on_the_toilet",
        "trevonlav_struggleloop",
        "Avoir une merde 2  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jcovermale2"] = {
        "amb@code_human_cower@male@base",
        "base",
        "Couverture · Homme",
        options = {
            loop = true
        }
    },
    ["jvalet"] = {
        "anim@amb@world_human_valet@normal@base@",
        "base_a_m_y_vinewood_01",
        "Valet",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jvalet2"] = {
        "anim@amb@world_human_valet@formal_right@base@",
        "base_a_m_y_vinewood_01",
        "Valet 2",
        options = {
            moving = true,
            loop = true
        }
    },
    ["jsunbathem"] = {
        "amb@world_human_sunbathe@male@back@idle_a",
        "idle_c",
        "Bronzer · Homme",
        options = {
            moving = false,
            loop = true
        }
    },
    ["jsunbathem2"] = {
        "amb@world_human_sunbathe@male@front@base",
        "base",
        "Bronzer 2 · Homme",
        options = {
            loop = true
        }
    },
    ["jleancar"] = {
        "anim@scripted@carmeet@tun_meet_ig2_race@",
        "base",
        "Lean Car  ",
        options = {
            loop = true,
            moving = true
        }
    },
    ["jcheckout3"] = {
        "anim@amb@carmeet@checkout_car@female_d@base",
        "base",
        "Check Out 3 · Femme  ",
        options = {
            loop = true
        }
    },
    ["jlistenmusic"] = {
        "anim@amb@carmeet@listen_music@male_a@trans",
        "a_trans_d",
        "Écouter de la musique",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jogger"] = {
        "move_f@jogger",
        "idle",
        "Joggeur · Femme  ",
        options = {
            duration = 2500,
            moving = true
        }
    },
    ["jogger2"] = {
        "move_m@jogger",
        "idle",
        "Joggeur · Homme  ",
        options = {
            duration = 2500,
            moving = true
        }
    },
    ["jwtf"] = {
        "mini@triathlon",
        "wot_the_fuck",
        "Wot The Fuck  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jucdt"] = {
        "mini@triathlon",
        "u_cant_do_that",
        "U Cant Do That  ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jwarmup"] = {
        "mini@triathlon",
        "ig_2_gen_warmup_01",
        "Réchauffer  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jwarmup2"] = {
        "mini@triathlon",
        "ig_2_gen_warmup_02",
        "Réchauffer 2  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jwarmup3"] = {
        "mini@triathlon",
        "jog_idle_f",
        "Réchauffer 3  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jwarmup4"] = {
        "mini@triathlon",
        "jog_idle_e",
        "Réchauffer 4  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jhmassage"] = {
        "missheistfbi3b_ig8_2",
        "cpr_loop_paramedic",
        "Massage cardiaque",
        options = {
            loop = true
        }
    },
    ["jpassout"] = {
        "missheistfbi3b_ig8_2",
        "cower_loop_victim",
        "Tomber dans les pommes  ",
        options = {
            loop = true
        }
    },
    ["jddealer"] = {
        "amb@world_human_drug_dealer_hard@male@base",
        "base",
        "Trafiquant de drogue · Homme",
        options = {
            loop = true
        }
    },
    ["jcheckw"] = {
        "amb@world_human_bum_wash@male@high@base",
        "base",
        "Vérifier l'eau",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jwaitt"] = {
        "oddjobs@taxi@",
        "idle_a",
        "Attendez un taxi ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jnoway"] = {
        "oddjobs@towingpleadingbase",
        "base",
        "Certainement pas 2 ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jtsomething"] = {
        "oddjobs@bailbond_hobohang_out_street_c",
        "idle_c",
        "Raconter quelque chose",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jlfh"] = {
        "oddjobs@assassinate@old_lady",
        "looking_for_help",
        "À la recherche d'aide",
        options = {
            group = "police",
            moving = false,
            duration = 5000
        }
    },
    ["jmstretch"] = {
        "oddjobs@assassinate@multi@",
        "idle_a",
        "Muscle Stretch  ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jdj"] = {
        "anim@mp_player_intcelebrationmale@dj",
        "dj",
        "DJ  ",
        options = {
            loop = true
        }
    },
    ["jdj2"] = {
        "anim@scripted@nightclub@dj@dj_moodm@",
        "moodm_cdj_left_a_12",
        "DJ 2  ",
        options = {
            loop = true
        }
    },
    ["jdj3"] = {
        "anim@amb@nightclub@djs@switch@dixn_djset_switchover@",
        "dix_end_bg_female1",
        "DJ 3  ",
        options = {
            loop = true
        }
    },
    ["jdj4"] = {
        "anim@amb@nightclub_island@dancers@crowddance_facedj_transitions@from_low_intensity",
        "trans_dance_facedj_li_to_mi_11_v1_male^3",
        "DJ 4  ",
        options = {
            loop = true
        }
    },
    ["jlmic"] = {
        "anim@veh@lowrider@std@ds@arm@music@hiphopidle_a",
        "idle",
        "Écouter de la musique en voiture ",
        options = {
            moving = true,
            duration = 2500
        }
    },
    ["jgotc"] = {
        "random@getawaydriver@thugs",
        "base_a",
        "Sors de la voiture",
        options = {
            loop = true,
            moving = false
        }
    },
    ["jbow3"] = {
        "missheistdockssetup1ig_10@base",
        "talk_pipe_base_worker1",
        "Penchez-vous, attendez",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jweeding"] = {
        "anim@amb@drug_field_workers@weeding@male_a@base",
        "base",
        "Désherbage · Homme",
        options = {
            loop = true
        }
    },
    ["jlookplan"] = {
        "missheist_agency2aig_4",
        "look_plan_c_worker2",
        "Voir le plan",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jthanks"] = {
        "random@arrests",
        "thanks_male_05",
        "Merci",
        options = {
            loop = true
        }
    },
    ["jsitchair7"] = {
        "timetable@reunited@ig_10",
        "isthisthebest_jimmy",
        "S'asseoir sur la chaise 7",
        options = {
            loop = true
        }
    },
    ["jsitchair8"] = {
        "timetable@michael@on_sofabase",
        "sit_sofa_base",
        "S'asseoir sur la chaise 8",
        options = {
            loop = true
        }
    },
    ["jsitchair9"] = {
        "timetable@trevor@smoking_meth@base",
        "base",
        "S'asseoir sur la chaise 9",
        options = {
            loop = true,
            sitWidth = 1.463,
            preset = "sit",
            sitOffset = vec3(0.0, -0.72, 0.46)
        }
    },
    ["jsitchair10"] = {
        "timetable@tracy@ig_7@base",
        "base",
        "S'asseoir sur la chaise 10",
        options = {
            loop = true
        }
    },
    ["jstandingt"] = {
        "amb@world_human_bum_standing@twitchy@base",
        "base",
        "Standing Twitchy",
        options = {
            loop = true
        }
    },
    ["jstandingfit"] = {
        "amb@world_human_jog_standing@male@fitbase",
        "base",
        "Ajustement debout",
        options = {
            loop = true
        }
    },
    ["jstandingm"] = {
        "anim@amb@casino@hangout@ped_male@stand@03b@base",
        "base",
        "Debout · Homme  ",
        options = {
            loop = true
        }
    },
    ["jstandingf"] = {
        "anim@amb@casino@hangout@ped_female@stand@02a@base",
        "base",
        "Debout · Femme  ",
        options = {
            loop = true
        }
    },
    ["sheesh"] = {
        "custom@sheeeeesh",
        "sheeeeesh",
        "Sheeeeesh",
        options = {
            moving = true,
            loop = true
        }
    },
    ["bellydance"] = {
        "custom@bellydance",
        "bellydance",
        "Belly Dance",
        options = {
            moving = false,
            loop = true
        }
    },
    ["convulsion"] = {
        "custom@convulsion",
        "convulsion",
        "Convulsion",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose1"] = {
        "custom@female_pose_1",
        "female_pose_1",
        "Pose 1",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose2"] = {
        "custom@female_pose_2",
        "female_pose_2",
        "Pose 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose3"] = {
        "custom@female_pose_3",
        "female_pose_3",
        "Pose 3",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose4"] = {
        "custom@male_pose_1",
        "male_pose_1",
        "Pose 4",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose5"] = {
        "custom@male_pose_2",
        "male_pose_2",
        "Pose 5",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pose6"] = {
        "custom@male_pose_3",
        "male_pose_3",
        "Pose 6",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pluck"] = {
        "custom@pluck_fruits",
        "pluck_fruits",
        "Cueillir des fruits",
        options = {
            moving = false,
            loop = true
        }
    },
    ["waiter"] = {
        "custom@waiter",
        "waiter",
        "Serveur",
        options = {
            moving = true,
            loop = true
        }
    },
    ["valet"] = {
        "anim@amb@casino@valet_scenario@pose_a@",
        "base_a_m_y_vinewood_01",
        "Valet",
        options = {
            loop = true,
            moving = false
        }
    },
    ["valet2"] = {
        "anim@amb@casino@valet_scenario@pose_b@",
        "base_a_m_y_vinewood_01",
        "Valet 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["valet3"] = {
        "anim@amb@casino@valet_scenario@pose_d@",
        "base_a_m_y_vinewood_01",
        "Valet 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["tighten"] = {
        "timetable@denice@ig_1",
        "idle_b",
        "Tigten (Yoga)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fspose"] = {
        "missfam5_yoga",
        "c2_pose",
        "Femme Sexe (pose)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fspose2"] = {
        "missfam5_yoga",
        "c6_pose",
        "Femme Sexe (pose)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fspose4"] = {
        "anim@amb@carmeet@checkout_car@",
        "female_c_idle_d",
        "Femme Sexe (pose) 4",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerf"] = {
        "mp_safehouseshower@female@",
        "shower_enter_into_idle",
        "Entrer Douche Femme",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerf2"] = {
        "mp_safehouseshower@female@",
        "shower_idle_a",
        "Douche Femme",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerf3"] = {
        "mp_safehouseshower@female@",
        "shower_idle_b",
        "Douche Femme 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerm"] = {
        "mp_safehouseshower@male@",
        "male_shower_idle_a",
        "Entrer Douche Homme",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerm2"] = {
        "mp_safehouseshower@male@",
        "male_shower_idle_b",
        "Douche Homme 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerm3"] = {
        "mp_safehouseshower@male@",
        "male_shower_idle_c",
        "Douche Homme 3",
        options = {
            moving = false,
            loop = true
        }
    },
    ["showerm4"] = {
        "mp_safehouseshower@male@",
        "male_shower_idle_d",
        "Douche Homme 4",
        options = {
            moving = false,
            loop = true
        }
    },
    ["picklock"] = {
        "missheistfbisetup1",
        "hassle_intro_loop_f",
        "Crochet",
        options = {
            moving = true,
            loop = true
        }
    },
    ["cleanhands"] = {
        "missheist_agency3aig_23",
        "urinal_sink_loop",
        "Nettoye les mains sales",
        options = {
            moving = true,
            loop = true
        }
    },
    ["cleanface"] = {
        "switch@michael@wash_face",
        "loop_michael",
        "Nettoyez votre visage",
        options = {
            moving = true,
            loop = true
        }
    },
    ["buzz"] = {
        "anim@apt_trans@buzzer",
        "buzz_reg",
        "Buzz Door",
        options = {
            loop = false,
            moving = false
        }
    },
    ["piss"] = {
        "missbigscore1switch_trevor_piss",
        "piss_loop",
        "Pisser (Homme)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["dig"] = {
        "custom@dig",
        "dig",
        "Creuser",
        options = {
            moving = false,
            loop = true
        }
    },
    ["whatidk"] = {
        "custom@what_idk",
        "what_idk",
        "What Idk",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pick"] = {
        "custom@pickfromground",
        "pickfromground",
        "Pick From Ground",
        options = {
            group = "carry",
            moving = false,
            loop = true
        }
    },
    ["jumpingjack"] = {
        "custom@jumpingjack",
        "jumpingjack",
        "Jumping Jack",
        options = {
            moving = false,
            loop = true
        }
    },
    ["Manga3"] = {
        "custom@narutorun",
        "narutorun",
        "Manga 3",
        options = {
            moving = true,
            loop = true
        }
    },
    ["manga2"] = {
        "custom@dragonballz",
        "dragonballz",
        "Manga 2",
        options = {
            moving = false,
            loop = false
        }
    },
    ["corkscrew"] = {
        "mikey@acrobatics@new",
        "corkscrew",
        "Corkscrew",
        options = {
            loop = false
        }
    },
    ["corkscrew2"] = {
        "mikey@acrobatics@new",
        "corkscrew2",
        "Corkscrew 2",
        options = {
            loop = false
        }
    },
    ["prop_flip"] = {
        "mikey@acrobatics@new",
        "prop_flip",
        "Prop Flip",
        options = {
            loop = false
        }
    },
    ["runwallbackflip"] = {
        "mikey@acrobatics@new",
        "runwallbackflip",
        "Run Wall Back Flip",
        options = {
            loop = false
        }
    },
    ["spin_kickflip"] = {
        "mikey@acrobatics@new",
        "spin_kick_flip",
        "Spin Kick Flip",
        options = {
            loop = false
        }
    },
    ["standingbackflip"] = {
        "mikey@acrobatics@new",
        "standingbackflip",
        "Standing Back Flip",
        options = {
            loop = false
        }
    },
    ["steeze_backflip"] = {
        "mikey@acrobatics@new",
        "steeze_backflip",
        "Steeze Back Flip",
        options = {
            loop = false
        }
    },
    ["oob2"] = {
        "rcmfanatic3leadinoutef_3_mcs_1",
        "fra_outofbreath_loop",
        "À bout de souffle 2",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["damn3"] = {
        "misscommon@response",
        "damn",
        "Damn 3",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jkhaby"] = {
        "missarmenian3@simeon_tauntsidle_b",
        "areyounotman",
        "Khaby · Special ",
        options = {
            moving = false,
            duration = 2500
        }
    },
    ["jcarsign"] = {
        "amb@code_human_in_car_mp_actions@gang_sign_a@bodhi@rds@base",
        "idle_a",
        "Signe de gang · Voiture",
        options = {
            group = "gang",
            moving = true,
            duration = 2500
        }
    },
    ["jcarsign2"] = {
        "amb@code_human_in_car_mp_actions@gang_sign_a@low@ds@base",
        "idle_a",
        "Signe de gang · Voiture",
        options = {
            group = "gang",
            moving = true,
            duration = 2500
        }
    },
    ["jcarlowrider"] = {
        "anim@veh@lowrider@low@front_ds@arm@base",
        "sit",
        "Lowrider Style · Voiture  ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["jcarlowrider2"] = {
        "anim@veh@lowrider@std@ds@arm@music@mexicanidle_a",
        "idle",
        "Lowrider Mexican Style · Voiture  ",
        options = {
            moving = true,
            loop = true
        }
    },
    ["jpbox"] = {
        "mp_am_hold_up",
        "purchase_beerbox_shopkeeper",
        "Purchase Box ",
        options = {
            group = "carry",
            moving = false,
            duration = 2500
        }
    },
    ["jch"] = {
        "amb@code_human_police_investigate@idle_b",
        "idle_f",
        "Recherche Flic ",
        options = {
            group = "police",
            moving = false,
            duration = 7000
        }
    },
    ["jgangsign5"] = {
        "anim@mp_player_intupperdock",
        "idle_a",
        "Signe de gang ",
        options = {
            group = "gang",
            moving = true,
            duration = 2500
        }
    },
    ["mgangsign_1"] = {
        "mikey@gangsigns@new",
        "mgangsign_1",
        "Signe de gang 1 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_2"] = {
        "mikey@gangsigns@new",
        "mgangsign_2",
        "Signe de gang 2 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_3"] = {
        "mikey@gangsigns@new",
        "mgangsign_3",
        "Signe de gang 3 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_4"] = {
        "mikey@gangsigns@new",
        "mgangsign_4",
        "Signe de gang 4 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_5"] = {
        "mikey@gangsigns@new",
        "mgangsign_5",
        "Signe de gang 5 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_6"] = {
        "mikey@gangsigns@new",
        "mgangsign_6",
        "Signe de gang 6 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_7"] = {
        "mikey@gangsigns@new",
        "mgangsign_7",
        "Signe de gang 7 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_8"] = {
        "mikey@gangsigns@new",
        "mgangsign_8",
        "Signe de gang 8 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_9"] = {
        "mikey@gangsigns@new",
        "mgangsign_9",
        "Signe de gang 9 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_10"] = {
        "mikey@gangsigns@new",
        "mgangsign_10",
        "Signe de gang 10 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["mgangsign_11"] = {
        "mikey@gangsigns@new",
        "mgangsign_11",
        "Signe de gang 11 ",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["jcheckwatch"] = {
        "amb@code_human_wander_idles_fat@male@idle_a",
        "idle_a_wristwatch",
        "Vérifie la montre · Homme ",
        options = {
            moving = false,
            duration = 5000
        }
    },
    ["jpicking"] = {
        "amb@prop_human_movie_bulb@idle_a",
        "idle_a",
        "Cueillette",
        options = {
            moving = true,
            duration = 2500
        }
    },
    ["jgangaim"] = {
        "combat@aim_variations@1h@gang",
        "aim_variation_b",
        "Gang Aim ",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["jshowboobs"] = {
        "mini@strip_club@backroom@",
        "stripper_b_backroom_idle_b",
        "Montrer ses seins",
        options = {
            moving = false,
            duration = 6000
        }
    },
    ["jcleanleg"] = {
        "mini@strip_club@backroom@",
        "stripper_c_leadin_backroom_idle_a",
        "Clean Legs",
        options = {
            moving = false,
            duration = 6000
        }
    },
    ["jshowboobs2"] = {
        "mini@strip_club@idles@stripper",
        "stripper_idle_05",
        "Montrer ses seins 2 ",
        options = {
            moving = false,
            duration = 6000
        }
    },
    ["sitcute"] = {
        "sitkylie@queensisters",
        "kylie_clip",
        "Assis (mignon)",
        options = {
            placeable = true,
            loop = true,
            moving = false,
            exitEmote = "offchair"
        }
    },
    ["grieve"] = {
        "anim@miss@low@fin@vagos@",
        "idle_ped05",
        "Pleurer les morts",
        options = {
            moving = true,
            loop = true
        }
    },
    ["respectf"] = {
        "anim@mp_player_intcelebrationfemale@respect",
        "respect",
        "Respecter la femme",
        options = {
            moving = true,
            loop = false
        }
    },
    ["checkcar"] = {
        "anim@amb@carmeet@checkout_car@male_a@idles",
        "idle_b",
        "Check Out · Female ",
        options = {
            loop = true
        }
    },
    ["checkcar2"] = {
        "anim@amb@carmeet@checkout_car@male_c@idles",
        "idle_a",
        "Check Out 2 · Male ",
        options = {
            loop = true
        }
    },
    ["watchstripper"] = {
        "amb@world_human_strip_watch_stand@male_c@idle_a",
        "idle_b",
        "Watch Stripper ",
        options = {
            moving = false,
            duration = 6000
        }
    },
    ["hhands"] = {
        "misssnowie@hearthands",
        "base",
        "Heart Hands",
        options = {
            group = "couple",
            loop = true,
            moving = true
        }
    },
    ["posecutef2"] = {
        "pupppy@freepose03",
        "freepose03",
        "Pose Femme 2 (mignon)",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posecutef3"] = {
        "pupppy@freepose04",
        "freepose04",
        "Pose Femme 3 (mignon)",
        options = {
            loop = true,
            moving = false
        }
    },
    ["posecutef4"] = {
        "handkylie@queensisters",
        "kylie_clip",
        "Pose Femme 4 (mignon)",
        options = {
            loop = true,
            moving = false
        }
    },
    ["checkwatch"] = {
        "watch@looking_at",
        "base",
        "Check Watch",
        options = {
            loop = true,
            moving = true
        }
    },
    ["wank"] = {
        "anim@mp_player_intselfiewank",
        "idle_a",
        "Branler",
        options = {
            moving = true,
            loop = true,
            selfiePose = true
        }
    },
    ["wank2"] = {
        "anim@mp_player_intupperwank",
        "idle_a",
        "Branler 2",
        options = {
            moving = true,
            loop = true
        }
    },
    ["wank3"] = {
        "mp_player_int_upperwank",
        "mp_player_int_wank_02",
        "Branler 3",
        options = {
            moving = true,
            loop = true
        }
    },
    ["wank4"] = {
        "mp_player_int_upperwank",
        "mp_player_int_wank_02_fp",
        "Branler 4",
        options = {
            moving = true,
            loop = true
        }
    },
    ["wank5"] = {
        "mp_player_intwank",
        "mp_player_int_wank",
        "Branler 5",
        options = {
            moving = false,
            loop = false
        }
    },
    ["block"] = {
        "missheist_agency3ashield_face",
        "idle",
        "Bloquer le visage",
        options = {
            moving = true,
            loop = true
        }
    },
    ["policecrowd"] = {
        "amb@code_human_police_crowd_control@idle_a",
        "idle_a",
        "Foule policière",
        options = {
            group = "police",
            loop = true
        }
    },
    ["policecrowd2"] = {
        "amb@code_human_police_crowd_control@idle_b",
        "idle_d",
        "Foule policière 2",
        options = {
            group = "police",
            loop = true
        }
    },
    ["k9pose"] = {
        "anim@k9_pose",
        "hug_dog",
        "Câlin chien",
        options = {
            group = "couple",
            loop = true,
            moving = false
        }
    },
    ["maleprepgears"] = {
        "anim@male@prep_gears",
        "prep_gears_clip",
        "Prep Gears",
        options = {
            loop = true,
            moving = false
        }
    },
    ["gympose3"] = {
        "frabi@femalepose@solo@firstsport",
        "fem_pose_sport_004",
        "Gym 3 - Pose de planche",
        options = {
            loop = true
        }
    },
    ["gympose4"] = {
        "frabi@femalepose@solo@firstsport",
        "fem_pose_sport_005",
        "Gym 4 - Sit Ups Pose",
        options = {
            loop = true
        }
    },
    ["relax"] = {
        "lying@on_grass",
        "base",
        "Relax",
        options = {
            loop = true
        }
    },
    ["relax2"] = {
        "lying@on_couch_legs_crossed",
        "base",
        "Relax 2",
        options = {
            loop = true
        }
    },
    ["uwu"] = {
        "uwu@egirl",
        "base",
        "UwU",
        options = {
            loop = true,
            moving = true
        }
    },
    ["sexypose"] = {
        "littlespoon@sexy003",
        "sexy003",
        "Sexy",
        options = {
            loop = true,
            moving = false
        }
    },
    ["sexypose2"] = {
        "littlespoon@sexy004",
        "sexy004",
        "Sexy 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["sexypose3"] = {
        "littlespoon@sexy005",
        "sexy005",
        "Sexy 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["sexypose4"] = {
        "littlespoon@sexy006",
        "sexy006",
        "Sexy 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["sexypose5"] = {
        "littlespoon@sexy009",
        "sexy009",
        "Sexy 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["sexypose6"] = {
        "littlespoon@sexy012",
        "sexy012",
        "Sexy 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["laydownsexy"] = {
        "anim@female_laying_sexy",
        "laying_sexy_clip",
        "Laying Down Sexy",
        options = {
            loop = true
        }
    },
    ["model"] = {
        "anim@female_model_showoff",
        "model_showoff_clip",
        "Model Pose Sexy",
        options = {
            loop = true,
            moving = false
        }
    },
    ["model2"] = {
        "sitdownonknees@queensisters",
        "sitdown_clip",
        "Model 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["model3"] = {
        "anim@female_model_photo_cute",
        "photo_cute_clip",
        "Model 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["layncry"] = {
        "anim@amb@nightclub@lazlow@lo_sofa@",
        "lowsofa_dlg_fuckedup_laz",
        "Poser et pleurer",
        options = {
            loop = true
        }
    },
    ["layncry2"] = {
        "anim@amb@nightclub@lazlow@lo_sofa@",
        "lowsofa_base_laz",
        "Poser et pleurer 2",
        options = {
            loop = true
        }
    },
    ["layncry3"] = {
        "anim@amb@nightclub@lazlow@lo_sofa@",
        "lowsofa_dlg_notagain_laz",
        "Poser et pleurer 3",
        options = {
            loop = true
        }
    },
    ["layncry5"] = {
        "anim@amb@nightclub@lazlow@lo_sofa@",
        "lowsofa_dlg_shit2strong_laz",
        "Poser et pleurer 5",
        options = {
            loop = true
        }
    },
    ["layncry6"] = {
        "misschinese2_crystalmaze",
        "2int_loop_a_taocheng",
        "Poser et pleurer 6",
        options = {
            loop = true
        }
    },
    ["airforce01"] = {
        "airforce@at_ease",
        "base",
        "Airforce - À l'aisee",
        options = {
            loop = true,
            moving = false
        }
    },
    ["airforce02"] = {
        "airforce@attention",
        "base",
        "Airforce - Attention",
        options = {
            loop = true,
            moving = false
        }
    },
    ["airforce03"] = {
        "airforce@parade_rest",
        "base",
        "Airforce - Repos défilé",
        options = {
            loop = true,
            moving = false
        }
    },
    ["airforce04"] = {
        "airforce@salute",
        "base",
        "Airforce - Saluer",
        options = {
            loop = true,
            moving = false
        },
        isSalute = true
    },
    ["zombiewalk"] = {
        "zombies_animations",
        "zombi_walk_01",
        "Marche Zombies",
        options = {
            loop = true,
            moving = false
        }
    },
    ["zombiewalk2"] = {
        "zombies_animations",
        "zombi_walk_02",
        "Marche Zombies 2",
        options = {
            loop = true
        }
    },
    ["zombieagony"] = {
        "zombies_animations",
        "agony",
        "Agonie Zombie",
        options = {
            loop = true
        }
    },
    ["zombiescream"] = {
        "zombies_animations",
        "scream",
        "Crier Zombie",
        options = {
            loop = true
        }
    },
    ["zombiecrawl"] = {
        "zombies_animations",
        "crawl_01",
        "Zombie Crawl",
        options = {
            loop = true
        }
    },
    ["laysexy"] = {
        "amnilka@photopose@female@homepack001",
        "amnilka_femalehome_photopose_004",
        "Lay Sexy",
        options = {
            loop = true
        }
    },
    ["gungirl1"] = {
        "anim@female_gunbunny_rifle_photo",
        "rifle_photo_clip",
        "Rifle Pose",
        options = {
            loop = true
        }
    },

    ["cop"] = {
        "Scenario",
        "WORLD_HUMAN_COP_IDLES",
        "Cop",
        options = { group = "police" }
    },
    ["drill"] = {
        "Scenario",
        "WORLD_HUMAN_CONST_DRILL",
        "Construction Drilling"
    },
    ["garden"] = {
        "Scenario",
        "WORLD_HUMAN_GARDENER_PLANT",
        "Gardening"
    },

    ["dispenser"] = {
        "mini@sprunk",
        "plyr_buy_drink_pt1",
        "Dispenser",
        options = {
            loop = false
        }
    },
    ["femalestandcute"] = {
        "stand_cute_6@dark",
        "stand_cute_6_clip",
        "Female Stand Cute Pose",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalestandcute1"] = {
        "stand_fem_1@darksj",
        "stand_fem_1_clip",
        "Female Stand Cute Pose 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalestandcute2"] = {
        "feet_stand_w@darksj",
        "feet_stand_w_clip",
        "Female Stand Cute Pose 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalestandcute3"] = {
        "anim@female_model_14",
        "f_model_14_clip",
        "Female Stand Cute Pose 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalestandcutefinger"] = {
        "anim@female_model_15",
        "f_model_15_clip",
        "Female Stand Cute Pose Finger",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalestandcute4"] = {
        "anim@female_model_17",
        "f_model_17_clip",
        "Female Stand Cute Pose 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malestandpose"] = {
        "anim@male_model_11",
        "m_model_11_clip",
        "Male Stand Pose",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femalesitcute"] = {
        "sit_cute_1@dark",
        "sit_cute_1_clip",
        "Female Sit Cute",
        options = {
            loop = true,
            moving = false,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            sitWidth = 0.799,
            preset = "sit",
            sitOffset = vec3(0.0, -0.075, 0.865)
        }
    },
    ["femalesitcute1"] = {
        "mrwitt@chin_support_on_floor",
        "mrwitt",
        "Female Sit Cute 1",
        options = {
            loop = true,
            moving = false,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            sitWidth = 0.501,
            preset = "sit",
            sitOffset = vec3(0.0, -0.445, 0.865)
        }
    },
    ["femalesitcute2"] = {
        "beach_1@janina234",
        "beach_1_clip",
        "Female Sit Cute 2",
        options = {
            loop = true,
            moving = false,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            sitWidth = 0.511,
            preset = "sit",
            sitOffset = vec3(0.0, -0.375, 0.865)
        }
    },
    ["femaleonknees"] = {
        "beach_4@janina234",
        "beach_4_clip",
        "Female On Knees Pose",
        options = {
            loop = true,
            moving = false,
            exitEmote = "standup",
            exitEmoteType = "Exits"
        }
    },
    ["femaleonknees1"] = {
        "on_the_knees@darksj",
        "on_the_knees_clip",
        "Female On Knees Pose 1",
        options = {
            loop = true,
            moving = false,
            exitEmote = "standup",
            exitEmoteType = "Exits"
        }
    },
    ["femaleonknees2"] = {
        "anim@female_model_21",
        "f_model_21_clip",
        "Female On Knees Pose 2",
        options = {
            loop = true,
            moving = false,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["daydream"] = {
        "girl_groupe_d@darksj",
        "girl_groupe_d_clip",
        "Daydream In The Clouds",
        options = {
            loop = true,
            moving = true
        }
    },
    ["argue3"] = {
        "missheistdockssetup1leadinoutig_1",
        "lsdh_ig_1_argue_wade",
        "Argue 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["argue4"] = {
        "car_2_mcs_1-6",
        "cs_devin_dual-6",
        "Argue 4",
        options = {
            duration = 6000,
            moving = true
        }
    },
    ["argue5"] = {
        "anim@amb@casino@brawl@fights@argue@",
        "arguement_loop_mp_m_brawler_01",
        "Argue Angry 1",
        options = {
            loop = true,
            moving = true
        }
    },
    ["argue6"] = {
        "anim@amb@casino@brawl@fights@argue@",
        "arguement_loop_mp_m_brawler_02",
        "Argue Angry 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["surrender2"] = {
        "mp_bank_heist_1",
        "f_cower_02",
        "Surrender 2",
        options = {
            group = "police",
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["surrender3"] = {
        "mp_bank_heist_1",
        "m_cower_01",
        "Surrender 3",
        options = {
            group = "police",
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["surrender4"] = {
        "mp_bank_heist_1",
        "m_cower_02",
        "Surrender 4",
        options = {
            group = "police",
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["surrender5"] = {
        "random@arrests",
        "kneeling_arrest_idle",
        "Surrender 5",
        options = {
            group = "police",
            loop = true,
            exitEmote = "surrender_exit",
            exitEmoteType = "Exits"
        }
    },
    ["surrender6"] = {
        "rcmbarry",
        "m_cower_01",
        "Surrender 6",
        options = {
            group = "police",
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["kneelthot"] = {
        "anim@model_kylie_insta",
        "kylie_insta_clip",
        "Kneel Thot Instagram",
        options = {
            loop = true,
            startDelay = 200,
            exitEmote = "standup",
            exitEmoteType = "Exits"
        }
    },
    ["kneelbored"] = {
        "chocoholic@duo17",
        "duo17_clip",
        "Kneel Bored Pose",
        options = {
            loop = true,
            startDelay = 200,
            exitEmote = "standup",
            exitEmoteType = "Exits"
        }
    },
    ["kneelpeace"] = {
        "chocoholic@duo18",
        "duo18_clip",
        "Kneel Peace Sign Pose",
        options = {
            loop = true,
            startDelay = 200,
            exitEmote = "standup",
            exitEmoteType = "Exits"
        }
    },
    ["shoepose"] = {
        "male_duo_a@darksj",
        "male_duo_a_clip",
        "Shoe Kick Pose",
        options = {
            loop = true,
            startDelay = 240
        }
    },
    ["rap"] = {
        "couple_singing_m@darks37",
        "couple_singing_m_clip",
        "Rap / Sing",
        options = {
            loop = true,
            moving = true
        }
    },
    ["squatgunpose"] = {
        "ganggirls_pose1@darks37",
        "ganggirls_pose1_clip",
        "Squat Gun Pose - Left",
        options = {
            loop = true
        }
    },
    ["squatgunpose3"] = {
        "gun_prime_2@darksj",
        "gun_prime_2_clip",
        "Squat Gun Pose 3",
        options = {
            loop = true
        }
    },
    ["leanplan"] = {
        "anim@amb@board_room@diagram_blueprints@",
        "idle_01_amy_skater_01",
        "Lean On Table",
        options = {
            placeable = true,
            loop = true,
            startDelay = 200,
            exitEmote = "offtable",
            exitEmoteType = "Exits"
        }
    },
    ["mechanic5"] = {
        "amb@prop_human_movie_bulb@idle_a",
        "idle_b",
        "Mechanic 5",
        options = {
            loop = true
        }
    },
    ["dock"] = {
        "anim@mp_player_intincardockstd@rds@",
        "idle_a",
        "Dock",
        options = {
            loop = true,
            moving = true
        }
    },
    ["bumsleep"] = {
        "amb@world_human_bum_slumped@male@laying_on_left_side@idle_a",
        "idle_b",
        "Bum Sleep",
        options = {
            loop = true,
            startDelay = 700,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["sitfu"] = {
        "chocoholic@single80",
        "single80_clip",
        "Sit Middle Finger",
        options = {
            placeable = true,
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            sitWidth = 0.465,
            preset = "sit",
            sitOffset = vec3(0.0, -0.795, 0.88)
        }
    },
    ["elbow"] = {
        "anim@veh@lowrider@std@ds@arm@base",
        "sit_low_lowdoor",
        "Window Elbow",
        options = {
            loop = true
        }
    },
    ["elbow2"] = {
        "chocoholic@single47",
        "single47_clip",
        "Window Elbow 2",
        options = {
            onlyInVehicle = true,
            loop = true
        }
    },
    ["sitsad2"] = {
        "anim@female_sit_01",
        "f_sit_01_clip",
        "Sit S 2",
        options = {
            placeable = true,
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            sitWidth = 0.448,
            preset = "sit",
            sitOffset = vec3(0.0, -0.085, 0.915)
        }
    },
    ["smokengun"] = {
        "smokingweapon@animation",
        "smokingweapon_clip",
        "Sitting Smoke & Gun",
        options = {
            Prop = "ng_proc_cigarette01a",
            PropBone = 4185,
            PropPlacement = {
                0.0300,
                0.0,
                0.0200,
                1.7096,
                -43.1362,
                -27.9428
            },
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits",
            ptfxAsset = "scr_mp_cig",
            ptfxName = "ent_anim_cig_smoke",
            ptfxNoProp = false,
            ptfxPlacement = {
                -0.07,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "smoke",
            ptfxWait = 0.8,
            ptfxCanHold = true
        }
    },
    ["smokendrink"] = {
        "drx@male_smoke",
        "male_smoke",
        "Smoke And Whiskey",
        options = {
            propModel = "prop_drink_whisky",
            propBone = 26612,
            propPlacement = {
                0.0500,
                -0.0700,
                -0.0500,
                0.0,
                0.0,
                0.0
            },
            secondPropModel = "ng_proc_cigarette01a",
            secondPropBone = 64113,
            secondPropPlacement = {
                0.0270,
                0.0080,
                0.0050,
                -11.6920,
                -78.3079,
                7.9470
            },
            loop = true,
            moving = true,
            ptfxAsset = "scr_mp_cig",
            ptfxName = "ent_anim_cig_smoke",
            ptfxNoProp = false,
            ptfxPlacement = {
                -0.07,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "smoke",
            ptfxWait = 0.8,
            ptfxCanHold = true
        }
    },
    ["sunbathe3"] = {
        "amb@world_human_sunbathe@female@front@base",
        "base",
        "Sunbathe 3 - Lay On Stomach",
        options = {
            loop = true,
            startDelay = 700,
            NotInVehicle = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["gangsign3"] = {
        "amb@code_human_in_car_mp_actions@gang_sign_b@low@ps@base",
        "idle_a",
        "Gang Sign 3",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["holster2"] = {
        "mads@police_reaching_holster",
        "idle",
        "Holster 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["puke"] = {
        "missheistpaletoscore1leadinout",
        "trv_puking_leadout",
        "Puke",
        options = {
            loop = false,
            moving = true,
            ptfxAsset = "scr_paletoscore",
            ptfxName = "scr_trev_puke",
            ptfxNoProp = true,
            ptfxBone = 31086,
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "puke",
            ptfxWait = 200,
            ptfxCanHold = true
        }
    },
    ["puke2"] = {
        "anim@scripted@ulp_missions@injured_agent@",
        "idle",
        "Puke 2",
        options = {
            loop = true,
            ptfxAsset = "scr_paletoscore",
            ptfxName = "scr_trev_puke",
            ptfxNoProp = true,
            ptfxBone = 31086,
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "puke",
            ptfxWait = 200,
            ptfxCanHold = true
        }
    },
    ["puke3"] = {
        "anim@scripted@freemode@throw_up_toilet@male@",
        "vomit",
        "Puke 3",
        options = {
            loop = true,
            ptfxAsset = "scr_paletoscore",
            ptfxName = "scr_trev_puke",
            ptfxNoProp = true,
            ptfxBone = 31086,
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "puke",
            ptfxWait = 200,
            ptfxCanHold = true
        }
    },
    ["holster3"] = {
        "anim@hlstr_7360_walk",
        "holster_walk",
        "Holster 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["holster4"] = {
        "anim@hlstr_7360_hold",
        "holster_stop",
        "Holster 4 - Stop",
        options = {
            loop = true,
            moving = true
        }
    },
    ["holster5"] = {
        "anim@holster_hold_there",
        "holster_hold",
        "Holster 5 - Stop 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace3"] = {
        "anim@mp_player_intupperpeace",
        "idle_a_fp",
        "Peace 3",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace4"] = {
        "anim@mp_player_intincarpeacestd@ds@",
        "idle_a",
        "Peace 4",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace5"] = {
        "anim@mp_player_intincarpeacestd@ds@",
        "idle_a_fp",
        "Peace 5",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace6"] = {
        "anim@mp_player_intincarpeacebodhi@ds@",
        "idle_a",
        "Peace 6",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peace7"] = {
        "anim@mp_player_intincarpeacebodhi@ds@",
        "idle_a_fp",
        "Peace 7",
        options = {
            loop = true,
            moving = true
        }
    },
    ["peacef"] = {
        "anim@mp_player_intcelebrationfemale@peace",
        "peace",
        "Peace Female",
        options = {
            loop = true,
            moving = true
        }
    },
    ["handsup2"] = {
        "anim@mp_player_intuppersurrender",
        "idle_a_fp",
        "Hands Up 2",
        options = {
            group = "police",
            moving = true,
            loop = true
        }
    },
    ["handsup3"] = {
        "anim@mp_rollarcoaster",
        "hands_up_idle_a_player_one",
        "Hands Up 3",
        options = {
            group = "police",
            moving = true,
            loop = true
        }
    },
    ["pockets"] = {
        "hoodie_hands@dad",
        "hoodie_hands_clip",
        "Hands in pockets (Hoodie)",
        options = {
            loop = true,
            moving = true
        }
    },
    ["calldog"] = {
        "switch@franklin@plays_w_dog",
        "001916_01_fras_v2_9_plays_w_dog_idle",
        "Call Dog",
        options = {
            loop = true
        }
    },
    ["calldogr"] = {
        "missfra0_chop_find",
        "call_chop_r",
        "Call Dog - Right",
        options = {
            loop = false
        }
    },
    ["calldogl"] = {
        "missfra0_chop_find",
        "call_chop_l",
        "Call Dog - Left",
        options = {
            loop = false
        }
    },
    ["snot"] = {
        "move_p_m_two_idles@generic",
        "fidget_blow_snot",
        "Blow Snot",
        options = {
            moving = true,
            duration = 4500
        }
    },
    ["scratch"] = {
        "move_p_m_two_idles@generic",
        "fidget_scratch_balls",
        "Scratch Balls",
        options = {
            moving = false,
            duration = 4000
        },
        AdultAnimation = true
    },
    ["cartaunt"] = {
        "missarmenian1driving_taunts@lamar_1",
        "cmonfrank",
        "Car Taunt",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntb"] = {
        "missarmenian1driving_taunts@lamar_1",
        "cmonmynigga",
        "Car Taunt 2",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntc"] = {
        "missarmenian1driving_taunts@lamar_1",
        "hahahakeepup",
        "Car Taunt 3",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntd"] = {
        "missarmenian1driving_taunts@lamar_1",
        "manthisismeanttobe",
        "Car Taunt 4",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartaunte"] = {
        "missarmenian1driving_taunts@lamar_1",
        "rememberthis",
        "Car Taunt 5",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 3000
        }
    },
    ["cartauntf"] = {
        "missarmenian1driving_taunts@lamar_1",
        "skoolinyoass",
        "Car Taunt 6",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 3000
        }
    },
    ["cartauntg"] = {
        "missarmenian1driving_taunts@lamar_1",
        "youaintfuckin",
        "Car Taunt 7",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartaunth"] = {
        "missarmenian1driving_taunts@franklin",
        "heyidontneedanybody",
        "Car Taunt 8",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartaunti"] = {
        "missarmenian1driving_taunts@franklin",
        "heymotherfuckayoudriveslowasfuck",
        "Car Taunt 9",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 3000
        }
    },
    ["cartauntj"] = {
        "missarmenian1driving_taunts@franklin",
        "kids_on_bicycles",
        "Car Taunt 10",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntk"] = {
        "missarmenian1driving_taunts@franklin",
        "learnhowtouseastick",
        "Car Taunt 11",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntl"] = {
        "missarmenian1driving_taunts@franklin",
        "slowassshit",
        "Car Taunt 12",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 2000
        }
    },
    ["cartauntm"] = {
        "mp_intro_seq@mcs_7_race_taunt",
        "mcs_7_taunt_female",
        "Car Taunt 13",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 5000
        }
    },
    ["cartauntn"] = {
        "mp_intro_seq@mcs_7_race_taunt",
        "mcs_7_taunt_male",
        "Car Taunt 14",
        options = {
            onlyInVehicle = true,
            moving = false,
            duration = 5000
        }
    },
    ["gym"] = {
        "mouse@air_squat",
        "air_squat_clip",
        "Gym - Squats",
        options = {
            loop = true
        }
    },
    ["gym2"] = {
        "mouse@byc_crunch",
        "byc_crunch_clip",
        "Gym - Crunches",
        options = {
            loop = true,
            startDelay = 400,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["gym3"] = {
        "mouse@jump_exc",
        "jump_exc_clip",
        "Gym - Jumping",
        options = {
            loop = true
        }
    },
    ["gym4"] = {
        "mouse@jump_jack",
        "jump_jack_clip",
        "Gym - Jumping Jacks",
        options = {
            loop = true
        }
    },
    ["gym5"] = {
        "mouse@situp",
        "situp_clip",
        "Gym - Sit Up",
        options = {
            loop = true,
            startDelay = 550,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },

    ["shaka"] = {
        "sign@hang_loose",
        "base",
        "Shaka 'Hang Loose'",
        options = {
            loop = true,
            moving = true
        }
    },
    ["shaka2"] = {
        "sign@hang_loose_casual",
        "base",
        "Shaka 'Hang Loose Casual'",
        options = {
            loop = true,
            moving = true
        }
    },
    ["dab"] = {
        "stand_dab@dark",
        "stand_dab_clip",
        "Dab",
        options = {
            loop = true,
            moving = true
        }
    },
    ["sexypose7"] = {
        "bad_girls_pose3@darks37",
        "bad_girls_pose3_clip",
        "Sexy Pose 7",
        options = {
            loop = true,
            moving = false
        }
    },
    ["crosshands"] = {
        "anim@amb@carmeet@checkout_car@",
        "male_e_base",
        "Cross hands",
        options = {
            loop = true,
            moving = true
        }
    },
    ["aslyes"] = {
        "ebrwny_sign",
        "ebrwny_yes",
        "ASL Yes 🇺🇸",
        options = {
            moving = true,
            duration = 1030
        }
    },
    ["aslno"] = {
        "ebrwny_sign",
        "ebrwny_no",
        "ASL No 🇺🇸",
        options = {
            moving = true,
            duration = 2080
        }
    },
    ["aslimgood"] = {
        "ebrwny_sign",
        "ebrwny_imgood",
        "ASL I Am Good 🇺🇸",
        options = {
            moving = true,
            duration = 3940
        }
    },
    ["aslcya"] = {
        "ebrwny_sign",
        "ebrwny_seeya",
        "ASL See Ya 🇺🇸",
        options = {
            moving = true,
            duration = 1200
        }
    },
    ["aslwhat"] = {
        "ebrwny_sign",
        "ebrwny_what",
        "ASL What 🇺🇸",
        options = {
            moving = true,
            duration = 1480
        }
    },
    ["hidegun"] = {
        "pistol_b_b@dark",
        "pistol_b_b_clip",
        "Hide a gun",
        options = {
            moving = true,
            loop = true
        }
    },
    ["femaleposea"] = {
        "mrwitt@femalepose_10",
        "mrwitt",
        "Female Pose A",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleadorable1"] = {
        "mrwitt@adorable_style",
        "mrwitt",
        "Female Adorable 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleadorable2"] = {
        "mrwitt@adorable",
        "mrwitt",
        "Female Adorable 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposeb"] = {
        "mrwitt@characterful_poses",
        "mrwitt",
        "Female Pose B",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposec"] = {
        "mrwitt@elegant_floor_hock",
        "mrwitt",
        "Female Pose C",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposed"] = {
        "mrwitt@femalepose_03",
        "mrwitt",
        "Female Pose D",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposee"] = {
        "mrwitt@femalepose_04",
        "mrwitt",
        "Female Pose E",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposef"] = {
        "mrwitt@femalepose_05",
        "mrwitt",
        "Female Pose F",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposeg"] = {
        "mrwitt@femalepose_06",
        "mrwitt",
        "Female Pose G",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposeh"] = {
        "mrwitt@femalepose_07",
        "mrwitt",
        "Female Pose H",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposei"] = {
        "mrwitt@femalepose_09",
        "mrwitt",
        "Female Pose I",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposek"] = {
        "mrwitt@femalepose_11",
        "mrwitt",
        "Female Pose K",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposel"] = {
        "mrwitt@finger_gun_pose",
        "mrwitt",
        "Female Pose L",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposem"] = {
        "mrwitt@models_in_action",
        "mrwitt",
        "Female Pose M",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposen"] = {
        "mrwitt@photo_session_posing",
        "mrwitt",
        "Female Pose N",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposeo"] = {
        "mrwitt@school_uniform_expression",
        "mrwitt",
        "Female Pose O",
        options = {
            loop = true,
            moving = false
        }
    },
    ["femaleposep"] = {
        "mrwitt@urban_posing",
        "mrwitt",
        "Female Pose P",
        options = {
            loop = true,
            moving = false
        }
    },
    ["maleposetie"] = {
        "mrwitt@tie_perfection_in_suit_male",
        "mrwitt",
        "Male Pose Tie",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malecrossarms"] = {
        "cross_arms@dark",
        "cross_arms_clip",
        "Male Cross Arms",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malemiddlefinger"] = {
        "stand_middlefinger@dark",
        "stand_middlefinger_clip",
        "Male Middle Finger",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malefistface"] = {
        "fist_face@darksj",
        "fist_face_clip",
        "Male Fist Face",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose4"] = {
        "fuckm@nxsty",
        "fuckm_clip",
        "Male Pose 4",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malegunpose1"] = {
        "gun_ink@darksj",
        "gun_ink_clip",
        "Male Gun Pose 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose5"] = {
        "koko_male@darksj",
        "koko_male_clip",
        "Male Pose 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose3"] = {
        "male_solo_1@darksj",
        "male_solo_1_clip",
        "Male Pose 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose2"] = {
        "male_solo_3@darksj",
        "male_solo_3_clip",
        "Male Pose 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malepose1"] = {
        "male_solo_4@darksj",
        "male_solo_4_clip",
        "Male Pose 1",
        options = {
            loop = true,
            moving = false
        }
    },
    ["maleshoecheck"] = {
        "side_shoe_check@darksj",
        "side_shoe_check_clip",
        "Male Shoe Check Pose",
        options = {
            loop = true,
            moving = false
        }
    },
    ["malegangpose"] = {
        "westside_cap@darksj",
        "westside_cap_clip",
        "Male Gang Pose",
        options = {
            group = "gang",
            loop = true,
            moving = false
        }
    },

    ["psnow1"] = {
        "psnow1@animations",
        "psnow1clip",
        "Snow Angels 1",
        options = {
            loop = true
        }
    },
    ["psnow2"] = {
        "psnow2@animations",
        "psnow2clip",
        "Snow Angels 2",
        options = {
            loop = true
        }
    },
    ["psnow3"] = {
        "psnow3@animations",
        "psnow3clip",
        "Snow Angels 3",
        options = {
            loop = true
        }
    },
    ["psnow4"] = {
        "psnow4@animations",
        "psnow4clip",
        "Snow Crawl 1",
        options = {
            loop = true
        }
    },
    ["psnow5"] = {
        "psnow5@animations",
        "psnow5clip",
        "Snow Crawl 2",
        options = {
            loop = true
        }
    },
    ["psnow6"] = {
        "psnow6@animations",
        "psnow6clip",
        "Snow Feel",
        options = {
            loop = true
        }
    },
    ["psnow10"] = {
        "psnow10@animations",
        "psnow10clip",
        "Snow Buried 4",
        options = {
            loop = true
        }
    },
    ["hidef"] = {
        "hidef@animations",
        "hidefclip",
        "Hide Forward",
        options = {
            loop = true,
        }
    },
    ["hideb"] = {
        "hideb@animations",
        "hidebclip",
        "Hide Backward",
        options = {
            loop = true,
        }
    },
    ["hider"] = {
        "hider@animations",
        "hiderclip",
        "Hide Right",
        options = {
            loop = true,
        }
    },
    ["hidel"] = {
        "hidel@animations",
        "hidelclip",
        "Hide Left",
        options = {
            loop = true,
        }
    },
    ["hidecarf"] = {
        "hidecarf@animations",
        "hidecarfclip",
        "Hide Car Forward",
        options = {
            loop = true,
        }
    },
    ["hidecarb"] = {
        "hidecarb@animations",
        "hidecarbclip",
        "Hide Car Backward",
        options = {
            loop = true,
        }
    },
    ["hidecarr"] = {
        "hidecarr@animations",
        "hidecarrclip",
        "Hide Car Right",
        options = {
            loop = true,
        }
    },
    ["hidecarl"] = {
        "hidecarl@animations",
        "hidecarlclip",
        "Hide Car Left",
        options = {
            loop = true,
        }
    },
    ["hidepole"] = {
        "hidepole@animations",
        "hidepoleclip",
        "Hide Pole",
        options = {
            loop = true,
        }
    },
    ["bigdawgs"] = {
        "bigdawgs@animations",
        "bigdawgsclip",
        "Big Dawgs",
        options = {
            loop = true,
        }
    },
    ["siuu"] = {
        "cr7siu@animations",
        "cr7siu_clip",
        "Siuuu",
        options = {
            loop = true,
        }
    },

    ["pavehcar1l"] = { "pavehcar1l@animations", "pavehcar1lclip", "Veh Sit-Up Left", options = {
        loop = true,
        vehicleFullBody = true,
        moving = false,
    } },
    ["pavehcar1r"] = { "pavehcar1r@animations", "pavehcar1rclip", "Veh Sit-Up Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar2r"] = { "pavehcar2r@animations", "pavehcar2rclip", "Veh Hold On Tight Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar2l"] = { "pavehcar2l@animations", "pavehcar2lclip", "Veh Hold On Tight Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar3r"] = { "pavehcar3r@animations", "pavehcar3rclip", "Veh Sit Relaxs Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar3l"] = { "pavehcar3l@animations", "pavehcar3lclip", "Veh Sit Relaxs Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar4r"] = { "pavehcar4r@animations", "pavehcar4rclip", "Veh Sit and Wave Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar4l"] = { "pavehcar4l@animations", "pavehcar4lclip", "Veh Sit Cool Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar5r"] = { "pavehcar5r@animations", "pavehcar5rclip", "Veh Rock And Roll Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar5l"] = { "pavehcar5l@animations", "pavehcar5lclip", "Veh Rock And Roll Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar6r"] = { "pavehcar6r@animations", "pavehcar6rclip", "Veh Sit Relaxs Roof Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar6l"] = { "pavehcar6l@animations", "pavehcar6lclip", "Veh Sit Relaxs Roof Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar7r"] = { "pavehcar7r@animations", "pavehcar7rclip", "Veh Sit Happy Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar7l"] = { "pavehcar7l@animations", "pavehcar7lclip", "Veh Sit Happy Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar8r"] = { "pavehcar8r@animations", "pavehcar8rclip", "Veh Sleep Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar8l"] = { "pavehcar8l@animations", "pavehcar8lclip", "Veh Sleep Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar9r"] = { "pavehcar9r@animations", "pavehcar9rclip", "Veh Take Video Right", options = {
        propModel = "prop_phone_ing",
        propBone = 28422,
        propPlacement = { vec3(0.05, 0.0100, 0.060), vec3(-174.961, 149.618, 8.649) },
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar9l"] = { "pavehcar9l@animations", "pavehcar9lclip", "Veh Take Video Left", options = {
        propModel = "prop_phone_ing",
        propBone = 58866,
        propPlacement = { vec3(0.07, -0.0500, 0.010), vec3(-105.33, -168.30, 48.97) },
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pavehcar10"] = { "pavehcar10@animations", "pavehcar10clip", "Veh Sit Enjoy Lucia", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar1"] = { "pbvehcar1@animations", "pbvehcar1clip", "Veh Sit Here I Am", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar2"] = { "pbvehcar2@animations", "pbvehcar2clip", "Veh Sit Enjoy The Wind", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar3r"] = { "pbvehcar3r@animations", "pbvehcar3rclip", "Veh Sit Enjoy The Ride Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar3l"] = { "pbvehcar3l@animations", "pbvehcar3lclip", "Veh Sit Enjoy The Ride Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar4r"] = { "pbvehcar4r@animations", "pbvehcar4rclip", "Veh Sit Enjoy The Ride 2 Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar4l"] = { "pbvehcar4l@animations", "pbvehcar4lclip", "Veh Sit Enjoy The Ride 2 Left", options = {
        loop = true,
        moving = false,
    } },
    ["pbvehcar5r"] = { "pbvehcar5r@animations", "pbvehcar5rclip", "Veh Sit Looking The View Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar5l"] = { "pbvehcar5l@animations", "pbvehcar5lclip", "Veh Sit Looking The View Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar6r"] = { "pbvehcar6r@animations", "pbvehcar6rclip", "Veh Twerk Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar6l"] = { "pbvehcar6l@animations", "pbvehcar6lclip", "Veh Twerk Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar7l"] = { "pbvehcar7l@animations", "pbvehcar7lclip", "Veh Standing At The Driver Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar8"] = { "pbvehcar8@animations", "pbvehcar8clip", "Veh Sleep On The Roof", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar9"] = { "pbvehcar9@animations", "pbvehcar9clip", "Veh Sit Relaxs On The Roof", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pbvehcar10"] = { "pbvehcar10@animations", "pbvehcar10clip", "Veh Relaxs On The Roof", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar1"] = { "pcvehcar1@animations", "pcvehcar1clip", "Veh Sit Enjoy On The Roof", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar2r"] = { "pcvehcar2r@animations", "pcvehcar2rclip", "Veh Sit Trunk Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar2l"] = { "pcvehcar2l@animations", "pcvehcar2lclip", "Veh Sit Trunk Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar3r"] = { "pcvehcar3r@animations", "pcvehcar3rclip", "Veh Sit Trunk Lower Right", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar3l"] = { "pcvehcar3l@animations", "pcvehcar3lclip", "Veh Sit Trunk Lower Left", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar7"] = { "pcvehcar7@animations", "pcvehcar7clip", "Veh Motorcycle Hold On Tight", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar8"] = { "pcvehcar8@animations", "pcvehcar8clip", "Veh Motorcycle Two Gun", options = {
        propModel = 'w_pi_pistol',
        propBone = 26611,
        propPlacement = { vec3(0.07, -.01, 0.01), vec3(-29.999, 0.0, 10.000) },
        secondPropModel = 'w_pi_pistol',
        secondpropBone = 58867,
        secondPropPlacement = { vec3(0.07, 0.01, 0.01), vec3(29.999, 0.0, -10.000) },
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },
    ["pcvehcar9"] = { "pcvehcar9@animations", "pcvehcar9clip", "Veh Motorcycle Sit Facing Back", options = {
        loop = true,
        moving = false,
        vehicleFullBody = true,
    } },

    ["psixf"] = {
        "pazeee@sixf@animations",
        "pazeee@sixf@clip",
        "Six Sit Ground 1",
        options = {
            loop = true,
            sitWidth = 0.710,
            preset = "sit",
            sitOffset = vec3(0.0, -0.28, 0.89)
        }
    },
    ["psixg"] = {
        "pazeee@sixg@animations",
        "pazeee@sixg@clip",
        "Six Sit Ground 2",
        options = {
            loop = true,
            sitWidth = 0.708,
            preset = "sit",
            sitOffset = vec3(0.0, -0.295, 0.9)
        }
    },
    ["psixj"] = {
        "pazeee@sixj@animations",
        "pazeee@sixj@clip",
        "Six Watch Phone 3 Shock",
        options = {
            loop = true
        }
    },
    ["psixy"] = {
        "pazeee@sixy@animations",
        "pazeee@sixy@clip",
        "Six Street Photo Together 1",
        options = {
            loop = true
        }
    },
    ["psixz"] = {
        "pazeee@sixz@animations",
        "pazeee@sixz@clip",
        "Six Street Photo Together 2",
        options = {
            loop = true
        }
    },
    ["psixza"] = {
        "pazeee@sixza@animations",
        "pazeee@sixza@clip",
        "Six Street Photo Together 3",
        options = {
            loop = true
        }
    },
    ["psixzb"] = {
        "pazeee@sixzb@animations",
        "pazeee@sixzb@clip",
        "Six Street Photo Together 4",
        options = {
            loop = true
        }
    },
    ["psixzr"] = {
        "pazeee@sixzr@animations",
        "pazeee@sixzr@clip",
        "Six Love You",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["psixzs"] = {
        "pazeee@sixzs@animations",
        "pazeee@sixzs@clip",
        "Six Love You So Much",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["psixzt"] = {
        "pazeee@sixzt@animations",
        "pazeee@sixzt@clip",
        "Six Stunned Watching You",
        options = {
            loop = true,
			moving = true
        }
    },
    ["psixzu"] = {
        "pazeee@sixzu@animations",
        "pazeee@sixzu@clip",
        "Six Wave Facing Left",
        options = {
            loop = true,
			moving = true
        }
    },
    ["psixzv"] = {
        "pazeee@sixzv@animations",
        "pazeee@sixzv@clip",
        "Six Wave Front",
        options = {
            loop = true,
			moving = true
        }
    },
    ["psixzw"] = {
        "pazeee@sixzw@animations",
        "pazeee@sixzw@clip",
        "Six Wave Front 2 Hand",
        options = {
            loop = true,
			moving = true
        }
    },
    ["psixzx"] = {
        "pazeee@sixzx@animations",
        "pazeee@sixzx@clip",
        "Six Wave Cute",
        options = {
            loop = true
        }
    },
    ["psixzy"] = {
        "pazeee@sixzy@animations",
        "pazeee@sixzy@clip",
        "Six Sit Edge 1 Female",
        options = {
            loop = true
        }
    },
    ["psixzy2"] = {
        "pazeee@sixzy2@animations",
        "pazeee@sixzy2@clip",
        "Six Sit Edge 1 Male",
        options = {
            loop = true
        }
    },
    ["psixzz"] = {
        "pazeee@sixzz@animations",
        "pazeee@sixzz@clip",
        "Six Sit Edge 2 Female",
        options = {
            loop = true
        }
    },
    ["psixzz2"] = {
        "pazeee@sixzz2@animations",
        "pazeee@sixzz2@clip",
        "Six Sit Edge 2 Male",
        options = {
            loop = true
        }
    },
    ["psixzza"] = {
        "pazeee@sixzza@animations",
        "pazeee@sixzza@clip",
        "Six Sit Edge 3 Female",
        options = {
            loop = true
        }
    },
    ["psixzza2"] = {
        "pazeee@sixzza2@animations",
        "pazeee@sixzza2@clip",
        "Six Sit Edge 3 Male",
        options = {
            loop = true
        }
    },
    ["psixzzb"] = {
        "pazeee@sixzzb@animations",
        "pazeee@sixzzb@clip",
        "Six Sit Edge 4 Female",
        options = {
            loop = true
        }
    },
    ["psixzzb2"] = {
        "pazeee@sixzzb2@animations",
        "pazeee@sixzzb2@clip",
        "Six Sit Edge 4 Male",
        options = {
            loop = true
        }
    },
    ["psixzzd"] = {
        "pazeee@sixzzd@animations",
        "pazeee@sixzzd@clip",
        "Six Lean 1",
        options = {
            loop = true
        }
    },
    ["psixzze"] = {
        "pazeee@sixzze@animations",
        "pazeee@sixzze@clip",
        "Six Lean 2",
        options = {
            loop = true
        }
    },
    ["psixzzf"] = {
        "pazeee@sixzzf@animations",
        "pazeee@sixzzf@clip",
        "Six Lean 3 Bar Bring The Bell",
        options = {
            loop = true
        }
    },
    ["psixzzg"] = {
        "pazeee@sixzzg@animations",
        "pazeee@sixzzg@clip",
        "Six Table Discussion 1",
        options = {
            loop = true
        }
    },
    ["psixzzh"] = {
        "pazeee@sixzzh@animations",
        "pazeee@sixzzh@clip",
        "Six Table Discussion 2",
        options = {
            loop = true
        }
    },
    ["psixzzi"] = {
        "pazeee@sixzzi@animations",
        "pazeee@sixzzi@clip",
        "Six Table Discussion 3",
        options = {
            loop = true
        }
    },
    ["psixzzl"] = {
        "pazeee@sixzzl@animations",
        "pazeee@sixzzl@clip",
        "Six Cool Pose Lucia",
        options = {
            loop = true
        }
    },
    ["psixzzp"] = {
        "pazeee@sixzzp@animations",
        "pazeee@sixzzp@clip",
        "Six Surrender Hand On The Wall",
        options = {
            group = "police",
            loop = true
        }
    },
    ["psixzzq"] = {
        "pazeee@sixzzq@animations",
        "pazeee@sixzzq@clip",
        "Six Frisk / Search",
        options = {
            group = "police",
            loop = true
        }
    },
    ["psixzzr"] = {
        "pazeee@sixzzr@animations",
        "pazeee@sixzzr@clip",
        "Six Like Brap Brap Brap",
        options = {
            loop = true
        }
    },
    ["psixzzs"] = {
        "pazeee@sixzzs@animations",
        "pazeee@sixzzs@clip",
        "Six Yes Yes Yes Please",
        options = {
            loop = true
        }
    },

    ["pgreetingsa"] = {
        "pazeee@greetings@a@animations",
        "pazeee@greetings@a@clip",
        "Greetings A",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pgreetingsb"] = {
        "pazeee@greetings@b@animations",
        "pazeee@greetings@b@clip",
        "Greetings B",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pgreetingsc"] = {
        "pazeee@greetings@c@animations",
        "pazeee@greetings@c@clip",
        "Greetings C",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pgreetingsd"] = {
        "pazeee@greetings@d@animations",
        "pazeee@greetings@d@clip",
        "Greetings D",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pgreetingse"] = {
        "pazeee@greetings@e@animations",
        "pazeee@greetings@e@clip",
        "Greetings E",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pbowinga"] = {
        "pazeee@bowing@a@animations",
        "pazeee@bowing@a@clip",
        "Bowing A",
        options = {
            loop = true,
        }
    },
    ["pbowingb"] = {
        "pazeee@bowing@b@animations",
        "pazeee@bowing@b@clip",
        "Bowing B",
        options = {
            loop = true,
        }
    },
    ["papologyd"] = {
        "pazeee@apology@d@animations",
        "pazeee@apology@d@clip",
        "Apology D",
        options = {
            loop = true,
        }
    },
    ["papologye"] = {
        "pazeee@apology@e@animations",
        "pazeee@apology@e@clip",
        "Apology E",
        options = {
            loop = true,
        }
    },
    ["papologyf"] = {
        "pazeee@apology@f@animations",
        "pazeee@apology@f@clip",
        "Apology F",
        options = {
            loop = true,
        }
    },
    ["papologyh"] = {
        "pazeee@apology@h@animations",
        "pazeee@apology@h@clip",
        "Apology H",
        options = {
            loop = true,
        }
    },
    ["pohhnooa"] = {
        "pazeee@ohhnoo@a@animations",
        "pazeee@ohhnoo@a@clip",
        "Oh Noo A",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pohhnoob"] = {
        "pazeee@ohhnoo@b@animations",
        "pazeee@ohhnoo@b@clip",
        "Oh Noo B",
        options = {
            loop = true,
            moving = true
        }
    },
    ["phehehe"] = {
        "pazeee@hehehe@a@animations",
        "pazeee@hehehe@a@clip",
        "Awkward Scracth Hehehe",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pconfused"] = {
        "pazeee@confused@a@animations",
        "pazeee@confused@a@clip",
        "Confused or I don't know",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pradiog"] = {
        "pazeee@radiog@animations",
        "pazeee@radiog@clip",
        "PRadio G Shoulder Right",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioh"] = {
        "pazeee@radioh@animations",
        "pazeee@radioh@clip",
        "PRadio H Shoulder Left",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiok"] = {
        "pazeee@radiok@animations",
        "pazeee@radiok@clip",
        "PRadio K Chest Right",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiol"] = {
        "pazeee@radiol@animations",
        "pazeee@radiol@clip",
        "PRadio L Chest Left",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiom"] = {
        "pazeee@radiom@animations",
        "pazeee@radiom@clip",
        "PRadio M Earpiece Right",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradion"] = {
        "pazeee@radion@animations",
        "pazeee@radion@clip",
        "PRadio N Earpiece Left",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioo"] = {
        "pazeee@radioo@animations",
        "pazeee@radioo@clip",
        "PRadio O Watch Left",
        options = {
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pcelebrity"] = {
        "pazeee@celebrity@animations",
        "pazeee@celebrity@clip",
        "Celebrity Emote",
        options = {
            loop = true,
            moving = true
        }
    },
    ["pbodyguard1"] = {
        "pazeee@bodyguard1@animations",
        "pazeee@bodyguard1@clip",
        "Bodyguard Hold Crowd",
        options = {
            group = "police",
            loop = true
        }
    },
    ["pbodyguard2"] = {
        "pazeee@bodyguard2@animations",
        "pazeee@bodyguard2@clip",
        "Bodyguard Move Front",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["pbodyguard3"] = {
        "pazeee@bodyguard3@animations",
        "pazeee@bodyguard3@clip",
        "Bodyguard Move Right",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["pbodyguard4"] = {
        "pazeee@bodyguard4@animations",
        "pazeee@bodyguard4@clip",
        "Bodyguard Move Left",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["pbodyguard5"] = {
        "pazeee@bodyguard5@animations",
        "pazeee@bodyguard5@clip",
        "Bodyguard Move Back",
        options = {
            group = "police",
            loop = true,
            moving = true
        }
    },
    ["pfnomoney"] = {
        "pazeee@4nite@nomoney@animations",
        "pazeee@4nite@nomoney@clip",
        "No Money",
        options = {
            loop = true
        }
    },
    ["pfthelargest"] = {
        "pazeee@4nite@thelargest@animations",
        "pazeee@4nite@thelargest@clip",
        "The Largest",
        options = {
            loop = true
        }
    },
    ["pfjtcoming"] = {
        "pazeee@4nite@jtcoming@animations",
        "pazeee@4nite@jtcoming@clip",
        "JT Coming",
        options = {
            loop = true
        }
    },
    ["pfsmeeze"] = {
        "pazeee@4nite@smeeze@animations",
        "pazeee@4nite@smeeze@clip",
        "Smeeze",
        options = {
            loop = true
        }
    },
    ["pftouch"] = {
        "pazeee@4nite@touch@animations",
        "pazeee@4nite@touch@clip",
        "Touch",
        options = {
            loop = true
        }
    },
    ["pfwhiplash"] = {
        "pazeee@4nite@whiplash@animations",
        "pazeee@4nite@whiplash@clip",
        "Whiplash",
        options = {
            loop = true
        }
    },
    ["pflikejennie"] = {
        "pazeee@4nite@likejennie@animations",
        "pazeee@4nite@likejennie@clip",
        "Like Jennie",
        options = {
            loop = true
        }
    },
    ["pftikt"] = {
        "pazeee@4nite@tiktok@animations",
        "pazeee@4nite@tiktok@clip",
        "DanceFor Tik",
        options = {
            loop = true
        }
    },
    ["pfallaboutthatbass"] = {
        "pazeee@4nite@allaboutthatbass@animations",
        "pazeee@4nite@allaboutthatbass@clip",
        "DanceFor All About That Bass",
        options = {
            loop = true
        }
    },
    ["pfdare"] = {
        "pazeee@4nite@dare@animations",
        "pazeee@4nite@dare@clip",
        "DanceFor Dare",
        options = {
            loop = true
        }
    },
    ["pfsong2"] = {
        "pazeee@4nite@song2@animations",
        "pazeee@4nite@song2@clip",
        "DanceFor Song 2",
        options = {
            loop = true
        }
    },
    ["pflookatme"] = {
        "pazeee@4nite@lookatme@animations",
        "pazeee@4nite@lookatme@clip",
        "DanceFor Look At Me",
        options = {
            loop = true
        }
    },
    ["pfthespark"] = {
        "pazeee@4nite@thespark@animations",
        "pazeee@4nite@thespark@clip",
        "DanceFor The Spark",
        options = {
            loop = true
        }
    },
    ["pfbedcherm"] = {
        "pazeee@4nite@bedcherm@animations",
        "pazeee@4nite@bedcherm@clip",
        "DanceFor Bed Cherm",
        options = {
            loop = true
        }
    },
    ["pfimage"] = {
        "pazeee@4nite@image@animations",
        "pazeee@4nite@image@clip",
        "DanceFor Image",
        options = {
            loop = true
        }
    },
    ["pfdreamykeys"] = {
        "pazeee@4nite@dreamykeys@animations",
        "pazeee@4nite@dreamykeys@clip",
        "DanceFor Dreamy Keys",
        options = {
            loop = true
        }
    },
    ["pfminglegamedance"] = {
        "pazeee@4nite@minglegamedance@animations",
        "pazeee@4nite@minglegamedance@clip",
        "DanceFor Mingle Game Dance",
        options = {
            loop = true
        }
    },
    ["pfoblivion"] = {
        "pazeee@4nite@oblivion@animations",
        "pazeee@4nite@oblivion@clip",
        "DanceFor Oblivion",
        options = {
            loop = true
        }
    },
    ["pftakeonme"] = {
        "pazeee@4nite@takeonme@animations",
        "pazeee@4nite@takeonme@clip",
        "DanceFor Take On Me",
        options = {
            loop = true
        }
    },
    ["pfwakemeup"] = {
        "pazeee@4nite@wakemeup@animations",
        "pazeee@4nite@wakemeup@clip",
        "DanceFor Wake Me Up",
        options = {
            loop = true
        }
    },
    ["pfsidestep"] = {
        "pazeee@4nite@sidestep@animations",
        "pazeee@4nite@sidestep@clip",
        "DanceFor Side Step",
        options = {
            loop = true
        }
    },
    ["pfchildlikethings"] = {
        "pazeee@4nite@childlikethings@animations",
        "pazeee@4nite@childlikethings@clip",
        "DanceFor Child Like Things",
        options = {
            loop = true
        }
    },
    ["pfswingmyway"] = {
        "pazeee@4nite@swingmyway@animations",
        "pazeee@4nite@swingmyway@clip",
        "DanceFor Swing My Way",
        options = {
            loop = true
        }
    },
    ["pftwo"] = {
        "pazeee@4nite@two@animations",
        "pazeee@4nite@two@clip",
        "DanceFor Two",
        options = {
            loop = true
        }
    },
    ["pfthetylildance"] = {
        "pazeee@4nite@thetylildance@animations",
        "pazeee@4nite@thetylildance@clip",
        "DanceFor The Tylil Dance",
        options = {
            loop = true
        }
    },

    ["pb_tpp01"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb01",
        "TrillPosePk 01",
        options = {
            loop = true
        }
    },
    ["pb_tpp02"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb02",
        "TrillPosePk 02",
        options = {
            loop = true
        }
    },
    ["pb_tpp03"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb03",
        "TrillPosePk 03",
        options = {
            loop = true
        }
    },
    ["pb_tpp04"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb04",
        "TrillPosePk 04",
        options = {
            loop = true
        }
    },
    ["pb_tpp05"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb05",
        "TrillPosePk 05",
        options = {
            loop = true
        }
    },
    ["pb_tpp06"] = {
        "pandora@pixelboutique@trillposepkv1",
        "pbxpb06",
        "TrillPosePk 06",
        options = {
            loop = true
        }
    },

    ["pb_glee01a"] = {
        "pbxpb@gleeposepk",
        "pbxpb01a",
        "Glee PosePk 1a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee01b"] = {
        "pbxpb@gleeposepk",
        "pbxpb01b",
        "Glee PosePk 1b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee02a"] = {
        "pbxpb@gleeposepk",
        "pbxpb02a",
        "Glee PosePk 2a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee02b"] = {
        "pbxpb@gleeposepk",
        "pbxpb02b",
        "Glee PosePk 2b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee03a"] = {
        "pbxpb@gleeposepk",
        "pbxpb03a",
        "Glee PosePk 3a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee03b"] = {
        "pbxpb@gleeposepk",
        "pbxpb03b",
        "Glee PosePk 3b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee04a"] = {
        "pbxpb@gleeposepk",
        "pbxpb04a",
        "Glee PosePk 4a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee04b"] = {
        "pbxpb@gleeposepk",
        "pbxpb04b",
        "Glee PosePk 4b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee05a"] = {
        "pbxpb@gleeposepk",
        "pbxpb05a",
        "Glee PosePk 5a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee05b"] = {
        "pbxpb@gleeposepk",
        "pbxpb05b",
        "Glee PosePk 5b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee06a"] = {
        "pbxpb@gleeposepk",
        "pbxpb06a",
        "Glee PosePk 6a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee06b"] = {
        "pbxpb@gleeposepk",
        "pbxpb06b",
        "Glee PosePk 6b",
        options =
        {
            loop = true
        }
    },

    ["pb_glee07a"] = {
        "pbxpb@gleeposepk",
        "pbxpb07a",
        "Glee PosePk 7a",
        options =
        {
            loop = true
        }
    },
    ["pb_glee07b"] = {
        "pbxpb@gleeposepk",
        "pbxpb07b",
        "Glee PosePk 7b",
        options =
        {
            loop = true
        }
    },

    ["pauraboat"] = {
        "pazeee@auraboat@animations",
        "pazeee@auraboat@clip",
        "Aura Farming Boat Dance",
        options = {
            loop = true
        }
    },


    ["flagzw4"] = {
        "pazeee@flagzw4@animations",
        "pazeee@flagzw4@clip",
        "Flag Kneel Salute Member",
        options = {
            loop = true
        }
    },
    ["trophycupc"] = {
        "pazeee@trophycupc@animations",
        "pazeee@trophycupc@clip",
        "Trophy Cup Team Celebration 1",
        options = {
            loop = true
        }
    },
    ["trophycupd"] = {
        "pazeee@trophycupd@animations",
        "pazeee@trophycupd@clip",
        "Trophy Cup Team Celebration 1 Move",
        options = {
            loop = true,
            moving = true
        }
    },
    ["trophycupe"] = {
        "pazeee@trophycupe@animations",
        "pazeee@trophycupe@clip",
        "Trophy Cup Team Celebration 2",
        options = {
            loop = true
        }
    },
    ["trophycupf"] = {
        "pazeee@trophycupf@animations",
        "pazeee@trophycupf@clip",
        "Trophy Cup Team Celebration 2 Move",
        options = {
            loop = true,
            moving = true
        }
    },
    ["trophycupg"] = {
        "pazeee@trophycupg@animations",
        "pazeee@trophycupg@clip",
        "Trophy Cup Team Celebration 3",
        options = {
            loop = true
        }
    },
    ["trophycuph"] = {
        "pazeee@trophycuph@animations",
        "pazeee@trophycuph@clip",
        "Trophy Cup Team Celebration 4",
        options = {
            loop = true
        }
    },
    ["trophycupn"] = {
        "pazeee@trophycupn@animations",
        "pazeee@trophycupn@clip",
        "Mexican Wave No Chair",
        options = {
            loop = true
        }
    },


    ["pfstarlit"] = {
        "pazeeefortnitestarlit@animations",
        "pazeeefortnitestarlitclip",
        "Starlit",
        options = {
            loop = true
        }
    },
    ["pfboneybounce"] = {
        "pazeeefortniteboneybounce@animations",
        "pazeeefortniteboneybounceclip",
        "Boney Bounce",
        options = {
            loop = true
        }
    },
    ["pfevilplan"] = {
        "pazeeefortniteevilplan@animations",
        "pazeeefortniteevilplanclip",
        "Evil Plan",
        options = {
            loop = true
        }
    },
    ["pfdancindomino"] = {
        "pazeeefortnitedancindomino@animations",
        "pazeeefortnitedancindominoclip",
        "Dancin' Domino",
        options = {
            loop = true
        }
    },
    ["pfpointandstrut"] = {
        "pazeeefortnitepointandstrut@animations",
        "pazeeefortnitepointandstrutclip",
        "Point And Strut",
        options = {
            loop = true
        }
    },
    ["pfthedancelaroi"] = {
        "pazeeefortnitethedancelaroi@animations",
        "pazeeefortnitethedancelaroiclip",
        "The Dance Laroi",
        options = {
            loop = true
        }
    },
    ["pfcopines"] = {
        "pazeeefortnitecopines@animations",
        "pazeeefortnitecopinesclip",
        "Copines",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pfmikubeam"] = {
        "pazeeefortnitemikubeam@animations",
        "pazeeefortnitemikubeamclip",
        "Miku Miku Beam",
        options = {
            loop = true
        }
    },
    ["pfitstrue"] = {
        "pazeeefortniteitstrue@animations",
        "pazeeefortniteitstrueclip",
        "It's True",
        options = {
            loop = true
        }
    },
    ["pfimout"] = {
        "pazeeefortniteimout@animations",
        "pazeeefortniteimoutclip",
        "I'm Out",
        options = {
            loop = true
        }
    },
    ["pfscenario"] = {
        "pazeeefortnitescenario@animations",
        "pazeeefortnitescenarioclip",
        "Scenario",
        options = {
            loop = true
        }
    },
    ["pfjabbaswitchway"] = {
        "pazeeefortnitejabbaswitchway@animations",
        "pazeeefortnitejabbaswitchwayclip",
        "Jabba Switchway",
        options = {
            loop = true
        }
    },
    ["pfgomufasa"] = {
        "pazeeefortnitegomufasa@animations",
        "pazeeefortnitegomufasaclip",
        "Go Mufasa",
        options = {
            loop = true
        }
    },
    ["pfgomufasamove"] = {
        "pazeeefortnitegomufasamove@animations",
        "pazeeefortnitegomufasamoveclip",
        "Go Mufasa Move",
        options = {
            loop = true
        }
    },
    ["pfeverybodylovesme"] = {
        "pazeeefortniteeverybodylovesme@animations",
        "pazeeefortniteeverybodylovesmeclip",
        "Everybody Loves Me",
        options = {
            loop = true
        }
    },
    ["pfgetgriddy"] = {
        "pazeeefortnitegetgriddy@animations",
        "pazeeefortnitegetgriddyclip",
        "Get Griddy",
        options = {
            loop = true
        }
    },
    ["pfgetgriddymove"] = {
        "pazeeefortnitegetgriddymove@animations",
        "pazeeefortnitegetgriddymoveclip",
        "Get Griddy Move",
        options = {
            loop = true
        }
    },
    ["pflofiheadbang"] = {
        "pazeeefortnitelofiheadbang@animations",
        "pazeeefortnitelofiheadbangclip",
        "Lo-Fi Headbang",
        options = {
            loop = true
        }
    },
    ["pfrebellious"] = {
        "pazeeefortniterebellious@animations",
        "pazeeefortniterebelliousclip",
        "Rebellious",
        options = {
            loop = true
        }
    },
    ["pfbackon74"] = {
        "pazeeefortnitebackon74@animations",
        "pazeeefortnitebackon74clip",
        "Back On 74",
        options = {
            loop = true
        }
    },
    ["pfbackon74move"] = {
        "pazeeefortnitebackon74move@animations",
        "pazeeefortnitebackon74moveclip",
        "Back On 74 Move",
        options = {
            loop = true
        }
    },
    ["pfoutwest"] = {
        "pazeee@fournite@outwest@animations",
        "pazeee@fournite@outwest@clip",
        "Outwest",
        options = {
            loop = true
        }
    },
    ["pfrollie"] = {
        "pazeee@fournite@rollie@animations",
        "pazeee@fournite@rollie@clip",
        "Rollie",
        options = {
            loop = true
        }
    },
    ["pfthesquabble"] = {
        "pazeee@fournite@thesquabble@animations",
        "pazeee@fournite@thesquabble@clip",
        "Thesquabble",
        options = {
            loop = true
        }
    },
    ["pfbillybounce"] = {
        "pazeee@fournite@billybounce@animations",
        "pazeee@fournite@billybounce@clip",
        "Billybounce",
        options = {
            loop = true
        }
    },
    ["pfmaximumbounce"] = {
        "pazeee@fournite@maximumbounce@animations",
        "pazeee@fournite@maximumbounce@clip",
        "Maximumbounce",
        options = {
            loop = true
        }
    },
    ["pfstuck"] = {
        "pazeee@fournite@stuck@animations",
        "pazeee@fournite@stuck@clip",
        "Stuck",
        options = {
            loop = true
        }
    },
    ["pfsocks"] = {
        "pazeee@fournite@socks@animations",
        "pazeee@fournite@socks@clip",
        "Socks",
        options = {
            loop = true
        }
    },
    ["pfpullup"] = {
        "pazeee@fournite@pullup@animations",
        "pazeee@fournite@pullup@clip",
        "Pullup",
        options = {
            loop = true
        }
    },
    ["pfchickenwingit"] = {
        "pazeee@fournite@chickenwingit@animations",
        "pazeee@fournite@chickenwingit@clip",
        "Chickenwingit",
        options = {
            loop = true
        }
    },
    ["pfsavage"] = {
        "pazeee@fournite@savage@animations",
        "pazeee@fournite@savage@clip",
        "Savage",
        options = {
            loop = true
        }
    },
    ["pfimdiamond"] = {
        "pazeee@fournite@imdiamond@animations",
        "pazeee@fournite@imdiamond@clip",
        "Imdiamond",
        options = {
            loop = true
        }
    },
    ["pfitsdynamite"] = {
        "pazeee@fournite@itsdynamite@animations",
        "pazeee@fournite@itsdynamite@clip",
        "Itsdynamite",
        options = {
            loop = true
        }
    },
    ["pftoosieslide"] = {
        "pazeee@fournite@toosieslide@animations",
        "pazeee@fournite@toosieslide@clip",
        "Toosieslide",
        options = {
            loop = true
        }
    },
    ["pftherenegade"] = {
        "pazeee@fournite@therenegade@animations",
        "pazeee@fournite@therenegade@clip",
        "Therenegade",
        options = {
            loop = true
        }
    },
    ["pfdontstartnow"] = {
        "pazeee@fournite@dontstartnow@animations",
        "pazeee@fournite@dontstartnow@clip",
        "Dontstartnow",
        options = {
            loop = true
        }
    },
    ["pfambitious"] = {
        "pazeee@fournite@ambitious@animations",
        "pazeee@fournite@ambitious@clip",
        "Ambitious",
        options = {
            loop = true
        }
    },
    ["pflunarparty"] = {
        "pazeee@fournite@lunarparty@animations",
        "pazeee@fournite@lunarparty@clip",
        "Lunarparty",
        options = {
            loop = true
        }
    },
    ["pfhitit"] = {
        "pazeee@fournite@hitit@animations",
        "pazeee@fournite@hitit@clip",
        "Hitit",
        options = {
            loop = true
        }
    },
    ["pfnocure"] = {
        "pazeee@fournite@nocure@animations",
        "pazeee@fournite@nocure@clip",
        "Nocure",
        options = {
            loop = true
        }
    },
    ["pfclickclickflash"] = {
        "pazeee@fournite@clickclickflash@animations",
        "pazeee@fournite@clickclickflash@clip",
        "Clickclickflash",
        options = {
            loop = true
        }
    },
    ["pfwannaseeme"] = {
        "pazeee@fournite@wannaseeme@animations",
        "pazeee@fournite@wannaseeme@clip",
        "Wannaseeme",
        options = {
            loop = true
        }
    },
    ["pfheadbanger"] = {
        "pazeee@fournite@headbanger@animations",
        "pazeee@fournite@headbanger@clip",
        "Headbanger",
        options = {
            loop = true,
            PtfxBone = 31086,
            PtfxNoProp = true,
            PtfxAsset = "core",
            PtfxName = "fire_wrecked_train",
            PtfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.25
            },
            PtfxWait = 200,
            PtfxCanHold = true
        }
    },
    ["pfrage"] = {
        "pazeee@fournite@rage@animations",
        "pazeee@fournite@rage@clip",
        "Rage",
        options = {
            loop = true,
            propModel = 'v_ilev_fos_mic',
            propBone = 28422,
            propPlacement = {
                0.1300,
                -0.1400,
                -0.24,
                -70.0,
                15.0,
                0.0
            },
            PtfxAsset = "core",
            PtfxName = "fire_petroltank_car",
            PtfxPlacement = {
                -0.65,
                0.05,
                1.0,
                -270.0,
                90.0,
                0.0,
                2.5
            },
            PtfxWait = 200,
            PtfxCanHold = true
        }
    },
    ["pfbigdawgs"] = {
        "pazeee@fournite@bigdawgs@animations",
        "pazeee@fournite@bigdawgs@clip",
        "Bigdawgs",
        options = {
            loop = true
        }
    },
    ["pfbigdawgsmove"] = {
        "pazeee@fournite@bigdawgsmove@animations",
        "pazeee@fournite@bigdawgsmove@clip",
        "Bigdawgs Move",
        options = {
            loop = true,
            Flag = 47,
            PtfxNoProp = true,
            PtfxAsset = "core",
            PtfxName = "exp_grd_train",
            PtfxPlacement = {
                0.0,
                0.2,
                -0.9,
                0.0,
                0.0,
                0.0,
                0.25
            },
            PtfxWait = 200,
            PtfxCanHold = true
        }
    },



    ["psnowd"] = {
        "pazeee@snowd@animations",
        "pazeee@snowd@clip",
        "Snow Slide Look Sky",
        options = {
            Flag = 4194337
        }
    },
    ["psnowq"] = {
        "pazeee@snowq@animations",
        "pazeee@snowq@clip",
        "Snow Slide Scared",
        options = {
            Flag = 33
        }
    },
    ["psnowr"] = {
        "pazeee@snowr@animations",
        "pazeee@snowr@clip",
        "Snow Head Stuck",
        options = {
            loop = true
        }
    },
    ["psnowu"] = {
        "pazeee@snowu@animations",
        "pazeee@snowu@clip",
        "Snow Help Pull Stuck",
        options = {
            loop = true
        }
    },
    ["psnowv"] = {
        "pazeee@snowv@animations",
        "pazeee@snowv@clip",
        "Snow Happy Splash Right",
        options = {
            loop = true
        }
    },
    ["psnoww"] = {
        "pazeee@snoww@animations",
        "pazeee@snoww@clip",
        "Snow Happy Splash Front",
        options = {
            loop = true
        }
    },
    ["psnowx"] = {
        "pazeee@snowx@animations",
        "pazeee@snowx@clip",
        "Snow Happy Splash Back",
        options = {
            loop = true
        }
    },
    ["psnowy"] = {
        "pazeee@snowy@animations",
        "pazeee@snowy@clip",
        "Snow Lay Stars 1",
        options = {
            loop = true
        }
    },
    ["psnowz"] = {
        "pazeee@snowz@animations",
        "pazeee@snowz@clip",
        "Snow Lay Stars 2",
        options = {
            loop = true
        }
    },
    ["psnowza"] = {
        "pazeee@snowza@animations",
        "pazeee@snowza@clip",
        "Snow Lay Stars 3",
        options = {
            loop = true
        }
    },
    ["psnowzb"] = {
        "pazeee@snowzb@animations",
        "pazeee@snowzb@clip",
        "Snow Lay Stars 4",
        options = {
            loop = true
        }
    },
    ["psnowzc"] = {
        "pazeee@snowzc@animations",
        "pazeee@snowzc@clip",
        "Snow Warming Campfire Stand",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowze"] = {
        "pazeee@snowze@animations",
        "pazeee@snowze@clip",
        "Snow Warming Campfire Sit 2",
        options = {
            loop = true
        }
    },
    ["psnowzf"] = {
        "pazeee@snowzf@animations",
        "pazeee@snowzf@clip",
        "Snow Warming Campfire Crouch",
        options = {
            loop = true
        }
    },
    ["psnowzg"] = {
        "pazeee@snowzg@animations",
        "pazeee@snowzg@clip",
        "Snow Warming Campfire Kneel",
        options = {
            loop = true
        }
    },
    ["psnowzi"] = {
        "pazeee@snowzi@animations",
        "pazeee@snowzi@clip",
        "Snow Warming Campfire Sit Down 2",
        options = {
            loop = true
        }
    },
    ["psnowzl"] = {
        "pazeee@snowzl@animations",
        "pazeee@snowzl@clip",
        "Snow Cover Face 1",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowzm"] = {
        "pazeee@snowzm@animations",
        "pazeee@snowzm@clip",
        "Snow Cover Face 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowzn"] = {
        "pazeee@snowzn@animations",
        "pazeee@snowzn@clip",
        "Snow Freezing Move",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowzo"] = {
        "pazeee@snowzo@animations",
        "pazeee@snowzo@clip",
        "Snow Freezing Idle",
        options = {
            loop = true
        }
    },
    ["psnowzp"] = {
        "pazeee@snowzp@animations",
        "pazeee@snowzp@clip",
        "Snow Freezing Hope",
        options = {
            Flag = 2
        }
    },
    ["psnowzq"] = {
        "pazeee@snowzq@animations",
        "pazeee@snowzq@clip",
        "Snow Freezing Cool",
        options = {
            Flag = 2
        }
    },
    ["psnowzr"] = {
        "pazeee@snowzr@animations",
        "pazeee@snowzr@clip",
        "Snow Freezing Cute",
        options = {
            Flag = 2
        }
    },
    ["psnowzs"] = {
        "pazeee@snowzs@animations",
        "pazeee@snowzs@clip",
        "Snow Freezing Handsome",
        options = {
            Flag = 2
        }
    },
    ["psnowzw"] = {
        "pazeee@snowzw@animations",
        "pazeee@snowzw@clip",
        "Snow Enjoying Snowfall 1",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowzx"] = {
        "pazeee@snowzx@animations",
        "pazeee@snowzx@clip",
        "Snow Enjoying Snowfall 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["psnowzy"] = {
        "pazeee@snowzy@animations",
        "pazeee@snowzy@clip",
        "Snow Enjoying Snowfall 3",
        options = {
            loop = true,
            moving = true
        }
    },




}
