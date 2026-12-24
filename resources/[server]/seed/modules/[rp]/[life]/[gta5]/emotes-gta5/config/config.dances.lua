--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

CFG.Dances = {
    ["dansef"] = {
        "anim@amb@nightclub@dancers@solomun_entourage@",
        "mi_dance_facedj_17_v1_female^1",
        "Danse Femme",
        options = {
            loop = true
        }
    },
    ["dansef2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "high_center",
        "Danse Femme 2",
        options = {
            loop = true
        }
    },
    ["dansef3"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "high_center_up",
        "Danse Femme 3",
        options = {
            loop = true
        }
    },
    ["dansef4"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@hi_intensity",
        "hi_dance_facedj_09_v2_female^1",
        "Danse Femme 4",
        options = {
            loop = true
        }
    },
    ["dansef5"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@hi_intensity",
        "hi_dance_facedj_09_v2_female^3",
        "Danse Femme 5",
        options = {
            loop = true
        }
    },
    ["danseslow2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "low_center",
        "Danse Lente 2",
        options = {
            loop = true
        }
    },
    ["danseslow3"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "low_center_down",
        "Danse Lente 3",
        options = {
            loop = true
        }
    },
    ["danseslow4"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_b@",
        "low_center",
        "Danse Lente 4",
        options = {
            loop = true
        }
    },
    ["danse"] = {
        "anim@amb@nightclub@dancers@podium_dancers@",
        "hi_dance_facedj_17_v2_male^5",
        "Danse",
        options = {
            loop = true
        }
    },
    ["danse2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@male@var_b@",
        "high_center_down",
        "Danse 2",
        options = {
            loop = true
        }
    },
    ["danse3"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@male@var_a@",
        "high_center",
        "Danse 3",
        options = {
            loop = true
        }
    },
    ["danse4"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@male@var_b@",
        "high_center_up",
        "Danse 4",
        options = {
            loop = true
        }
    },
    ["danseupper"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_b@",
        "high_center",
        "Danse supérieure",
        options = {
            loop = true,
            moving = true
        }
    },
    ["danseupper2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_b@",
        "high_center_up",
        "Danse supérieure 2",
        options = {
            loop = true,
            moving = true
        }
    },
    ["danseshy"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@male@var_a@",
        "low_center",
        "Danse timide ",
        options = {
            loop = true
        }
    },
    ["danseshy2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_b@",
        "low_center_down",
        "Danse timide 2",
        options = {
            loop = true
        }
    },
    ["danseslow"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@male@var_b@",
        "low_center",
        "Danse lente",
        options = {
            loop = true
        }
    },
    ["dansesilly9"] = {
        "rcmnigel1bnmt_1b",
        "dance_loop_tyler",
        "Danse idiote 9",
        options = {
            loop = true
        }
    },
    ["danse6"] = {
        "misschinese2_crystalmazemcs1_cs",
        "dance_loop_tao",
        "Danse 6",
        options = {
            loop = true
        }
    },
    ["danse7"] = {
        "misschinese2_crystalmazemcs1_ig",
        "dance_loop_tao",
        "Danse 7",
        options = {
            loop = true
        }
    },
    ["danse8"] = {
        "missfbi3_sniping",
        "dance_m_default",
        "Danse 8",
        options = {
            loop = true
        }
    },
    ["dansesilly"] = {
        "special_ped@mountain_dancer@monologue_3@monologue_3a",
        "mnt_dnc_buttwag",
        "Danse idiote",
        options = {
            loop = true
        }
    },
    ["dansesilly2"] = {
        "move_clown@p_m_zero_idles@",
        "fidget_short_dance",
        "Danse idiote 2",
        options = {
            loop = true
        }
    },
    ["dansesilly3"] = {
        "move_clown@p_m_two_idles@",
        "fidget_short_dance",
        "Danse idiote 3",
        options = {
            loop = true
        }
    },
    ["dansesilly4"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_11_buttwiggle_b_laz",
        "Danse idiote 4",
        options = {
            loop = true
        }
    },
    ["dansesilly5"] = {
        "timetable@tracy@ig_5@idle_a",
        "idle_a",
        "Danse idiote 5",
        options = {
            loop = true
        }
    },
    ["dansesilly6"] = {
        "timetable@tracy@ig_8@idle_b",
        "idle_d",
        "Danse idiote 6",
        options = {
            loop = true
        }
    },
    ["danse9"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "med_center_up",
        "Danse 9",
        options = {
            loop = true
        }
    },
    ["dansesilly8"] = {
        "anim@mp_player_intcelebrationfemale@the_woogie",
        "the_woogie",
        "Danse idiote 8",
        options = {
            loop = true
        }
    },
    ["dansesilly7"] = {
        "anim@amb@casino@mini@dance@dance_solo@female@var_b@",
        "high_center",
        "Danse idiote 7",
        options = {
            loop = true
        }
    },
    ["danse5"] = {
        "anim@amb@casino@mini@dance@dance_solo@female@var_a@",
        "med_center",
        "Danse 5",
        options = {
            loop = true
        }
    },
    ["danseglowstick"] = {
        "anim@amb@nightclub@lazlow@hi_railing@",
        "ambclub_13_mi_hi_sexualgriding_laz",
        "Danse Bâtons lumineux",
        options = {
            propModel = "ba_prop_battle_glowstick_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.07, 0.14, 0.0), vec3(-80.0, 20.0, 0.0)},
            secondPropModel = "ba_prop_battle_glowstick_01",
            secondPropBone = 0xEB95,
            secondPropPlacement = {vec3(0.07, 0.09, 0.0), vec3(-120.0, -20.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["danseglowstick2"] = {
        "anim@amb@nightclub@lazlow@hi_railing@",
        "ambclub_12_mi_hi_bootyshake_laz",
        "Danse Bâtons lumineux 2",
        options = {
            propModel = "ba_prop_battle_glowstick_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.07, 0.14, 0.0), vec3(-80.0, 20.0, 0.0)},
            secondPropModel = "ba_prop_battle_glowstick_01",
            secondPropBone = 0xEB95,
            secondPropPlacement = {vec3(0.07, 0.09, 0.0), vec3(-120.0, -20.0, 0.0)},
            loop = true
        }
    },
    ["danseglowstick3"] = {
        "anim@amb@nightclub@lazlow@hi_railing@",
        "ambclub_09_mi_hi_bellydancer_laz",
        "Danse Bâtons lumineux 3",
        options = {
            propModel = "ba_prop_battle_glowstick_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.07, 0.14, 0.0), vec3(-80.0, 20.0, 0.0)},
            secondPropModel = "ba_prop_battle_glowstick_01",
            secondPropBone = 0xEB95,
            secondPropPlacement = {vec3(0.07, 0.09, 0.0), vec3(-120.0, -20.0, 0.0)},
            loop = true
        }
    },
    ["dansehorse"] = {
        "anim@amb@nightclub@lazlow@hi_dancefloor@",
        "dancecrowd_li_15_handup_laz",
        "Danse Cheval",
        options = {
            propModel = "ba_prop_battle_hobby_horse",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["dansehorse2"] = {
        "anim@amb@nightclub@lazlow@hi_dancefloor@",
        "crowddance_hi_11_handup_laz",
        "Danse Cheval 2",
        options = {
            propModel = "ba_prop_battle_hobby_horse",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true
        }
    },
    ["dansehorse3"] = {
        "anim@amb@nightclub@lazlow@hi_dancefloor@",
        "dancecrowd_li_11_hu_shimmy_laz",
        "Danse Cheval 3",
        options = {
            propModel = "ba_prop_battle_hobby_horse",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true
        }
    },
    ["dansedisco2"] = {
        "custom@downward_fortnite",
        "Downward_fortnite",
        "Danse Disco 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["pullup"] = {
        "custom@pullup",
        "pullup",
        "Danse PullUP",
        options = {
            moving = false,
            loop = true
        }
    },
    ["rollie"] = {
        "custom@rollie",
        "rollie",
        "Danse Rollie",
        options = {
            moving = false,
            loop = true
        }
    },
    ["wannaseeme"] = {
        "custom@wanna_see_me",
        "wanna_see_me",
        "Danse Wanna see me",
        options = {
            moving = false,
            loop = true
        }
    },
    ["billybounce"] = {
        "custom@billybounce",
        "billybounce",
        "Danse Billy bounce",
        options = {
            moving = false,
            loop = true
        }
    },
    ["dansesalsa"] = {
        "anim@mp_player_intcelebrationmale@salsa_roll",
        "salsa_roll",
        "Danse Salsa Roll",
        options = {
            loop = true
        }
    },
    ["dansesoiree1"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@",
        "hi_dance_facedj_09_v1_male^4",
        "Danse de soirée 1",
        options = {
            loop = true
        }
    },
    ["dansesoiree2"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@",
        "hi_dance_facedj_09_v2_female^1",
        "Danse de soirée 2",
        options = {
            loop = true
        }
    },
    ["dansesoiree3"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@",
        "hi_dance_facedj_09_v2_female^2",
        "Danse de soirée 3",
        options = {
            loop = true
        }
    },
    ["dansesoiree4"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@",
        "hi_dance_facedj_09_v2_male^2",
        "Danse de soirée 4",
        options = {
            loop = true
        }
    },
    ["dansesoiree5"] = {
        "anim@amb@nightclub@dancers@crowddance_facedj@",
        "hi_dance_facedj_11_v2_male^2",
        "Danse de soirée 5",
        options = {
            loop = true
        }
    },
    ["dansesoiree6"] = {
        "anim@amb@nightclub@dancers@crowddance_groups@",
        "hi_dance_crowd_09_v1_female^1",
        "Danse de soirée 6",
        options = {
            loop = true
        }
    },
    ["dansesoiree7"] = {
        "anim@amb@nightclub@dancers@crowddance_groups@",
        "hi_dance_crowd_09_v1_female^3",
        "Danse de soirée 7",
        options = {
            loop = true
        }
    },
    ["dansesoiree8"] = {
        "anim@amb@nightclub@djs@black_madonna@",
        "dance_b_idle_a_blamadon",
        "Danse de soirée 8",
        options = {
            loop = true
        }
    },
    ["dansesoiree9"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@female@var_a@",
        "med_center",
        "Danse de soirée 9",
        options = {
            loop = true
        }
    },
    ["dansesoiree10"] = {
        "anim@mp_player_intcelebrationmale@uncle_disco",
        "uncle_disco",
        "Danse de soirée 10",
        options = {
            loop = true
        }
    },
    ["dansepoint"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_mi_11_pointthrust_laz",
        "Danse point",
        options = {
            loop = true
        }
    },
    ["dansemiturn"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_mi_13_turnaround_laz",
        "Danse miturn",
        options = {
            loop = true
        }
    },
    ["dansegrind"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_li_15_sexygrind_laz",
        "Danse Grind",
        options = {
            loop = true
        }
    },
    ["dansehipswivel"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_li_13_hipswivel_laz",
        "Danse Hipswivel",
        options = {
            loop = true
        }
    },
    ["dansespider"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_17_spiderman_laz",
        "Danse Araignée",
        options = {
            loop = true
        }
    },
    ["dansesmack"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_17_smackthat_laz",
        "Danse Claque",
        options = {
            loop = true
        }
    },
    ["dansecrazyrobot"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_15_crazyrobot_laz",
        "Danse Robot",
        options = {
            loop = true
        }
    },
    ["danseshimmy"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_mi_15_shimmy_laz",
        "Danse Shimmy",
        options = {
            loop = true
        }
    },
    ["danserobot"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_mi_15_robot_laz",
        "Danse Robot",
        options = {
            loop = true
        }
    },
    ["danseflying"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_13_flyingv_laz",
        "Danse Flying",
        options = {
            loop = true
        }
    },
    ["dansecrotchgrab"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_13_crotchgrab_laz",
        "Danse Entrejambe",
        options = {
            loop = true
        }
    },
    ["danseturnaround"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_11_turnaround_laz",
        "Danse Demi-tour",
        options = {
            loop = true
        }
    },
    ["dansebasique"] = {
        "anim@amb@nightclub@lazlow@hi_podium@",
        "danceidle_hi_06_base_laz",
        "Danse Basique",
        options = {
            loop = true
        }
    },
    ["dansespecial01"] = {
        "timetable@tracy@ig_5@idle_a",
        "idle_b",
        "Danse Spéciale 01",
        options = {
            loop = true
        }
    },
    ["dansespecial02"] = {
        "timetable@tracy@ig_5@idle_b",
        "idle_e",
        "Danse Spéciale 02",
        options = {
            loop = true
        }
    },
    ["dansespecial03"] = {
        "timetable@tracy@ig_5@idle_b",
        "idle_d",
        "Danse Spéciale 03",
        options = {
            loop = true
        }
    },
    ["danseclub"] = {
        "anim@amb@nightclub_island@dancers@beachdance@",
        "hi_idle_a_m03",
        "Danse Club",
        options = {
            loop = true
        }
    },
    ["danseclubb"] = {
        "anim@amb@nightclub_island@dancers@beachdance@",
        "hi_idle_a_m05",
        "Danse Club 2",
        options = {
            loop = true
        }
    },
    ["danseclubc"] = {
        "anim@amb@nightclub_island@dancers@beachdance@",
        "hi_idle_a_m02",
        "Danse Club 3",
        options = {
            loop = true
        }
    },
    ["danseclubd"] = {
        "anim@amb@nightclub_island@dancers@beachdance@",
        "hi_idle_b_f01",
        "Danse Club 4",
        options = {
            loop = true
        }
    },
    ["danseclube"] = {
        "anim@amb@nightclub_island@dancers@club@",
        "hi_idle_a_f02",
        "Danse Club 5",
        options = {
            loop = true
        }
    },
    ["danseclubf"] = {
        "anim@amb@nightclub_island@dancers@club@",
        "hi_idle_b_m03",
        "Danse Club 6",
        options = {
            loop = true
        }
    },
    ["danseclubg"] = {
        "anim@amb@nightclub_island@dancers@club@",
        "hi_idle_d_f01",
        "Danse Club 7",
        options = {
            loop = true
        }
    },
    ["danseclubh"] = {
        "anim@amb@nightclub_island@dancers@crowddance_facedj@",
        "mi_dance_facedj_17_v2_male^4",
        "Danse Club 8 ",
        options = {
            loop = true
        }
    },
    ["danseclubi"] = {
        "anim@amb@nightclub_island@dancers@crowddance_single_props@",
        "mi_dance_prop_13_v1_male^3",
        "Danse Club 9 ",
        options = {
            loop = true
        }
    },
    ["danseclubj"] = {
        "anim@amb@nightclub_island@dancers@crowddance_groups@groupd@",
        "mi_dance_crowd_13_v2_male^1",
        "Danse Club 10 ",
        options = {
            loop = true
        }
    },
    ["danseclubk"] = {
        "anim@amb@nightclub_island@dancers@crowddance_facedj@",
        "mi_dance_facedj_15_v2_male^4",
        "Danse Club 11 ",
        options = {
            loop = true
        }
    },
    ["danseclubm"] = {
        "anim@amb@nightclub_island@dancers@crowddance_facedj@",
        "hi_dance_facedj_hu_15_v2_male^5",
        "Danse Club 13 ",
        options = {
            loop = true
        }
    },
    ["danseclubn"] = {
        "anim@amb@nightclub_island@dancers@crowddance_facedj@",
        "hi_dance_facedj_hu_17_male^5",
        "Danse Club 14 ",
        options = {
            loop = true
        }
    },
    ["danseclubp"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@shuffle@",
        "high_left_down",
        "Danse Club 16 ",
        options = {
            loop = true
        }
    },
    ["lapdance6"] = {
        "oddjobs@assassinate@multi@yachttarget@lapdance",
        "yacht_ld_f",
        "Lapdance 6",
        options = {
            loop = true
        }
    },
    ["lapdancewith"] = {
        "mini@strip_club@lap_dance_2g@ld_2g_p3",
        "ld_2g_p3_s2",
        "Lapdance Avec",
        options = {
            loop = true
        }
    },
    ["lapdancewith2"] = {
        "mini@strip_club@lap_dance_2g@ld_2g_p2",
        "ld_2g_p2_s2",
        "Lapdance Avec 2",
        options = {
            loop = true
        }
    },
    ["lapdancewith3"] = {
        "mini@strip_club@lap_dance_2g@ld_2g_p1",
        "ld_2g_p1_s2",
        "Lapdance Avec 3",
        options = {
            loop = true
        }
    },
    ["lapchair"] = {
        "mini@strip_club@lap_dance@ld_girl_a_song_a_p1",
        "ld_girl_a_song_a_p1_f",
        "Lapdance (chaise)",
        options = {
            loop = true
        }
    },
    ["lapchair2"] = {
        "mini@strip_club@lap_dance@ld_girl_a_song_a_p2",
        "ld_girl_a_song_a_p2_f",
        "Lapdance 2 (chaise)",
        options = {
            loop = true
        }
    },
    ["lapchair3"] = {
        "mini@strip_club@lap_dance@ld_girl_a_song_a_p3",
        "ld_girl_a_song_a_p3_f",
        "Lapdance 3 (chaise)",
        options = {
            loop = true
        }
    },
    ["dansecrankdat"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@shuffle@",
        "high_right_up",
        "Danse Crank Dat",
        options = {
            loop = true
        }
    },
    ["dansecrankdat2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@shuffle@",
        "high_right_down",
        "Danse Crank Dat 2",
        options = {
            loop = true
        }
    },
    ["boxdance"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@beach_boxing@",
        "med_right_down",
        "Danse Boxe Seul  ",
        options = {
            loop = true
        }
    },
    ["dansemonkey"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@techno_monkey@",
        "high_center",
        "Danse Singe",
        options = {
            loop = true
        }
    },
    ["dansemonkey2"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@techno_monkey@",
        "high_center_down",
        "Danse Singe 2  ",
        options = {
            loop = true
        }
    },
    ["dansemonkey3"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@techno_monkey@",
        "med_center_down",
        "Danse Singe 3  ",
        options = {
            loop = true
        }
    },
    ["dansehiphop"] = {
        "anim@amb@nightclub@mini@dance@dance_paired@dance_d@",
        "ped_a_dance_idle",
        "Danse Hip Hop",
        options = {
            loop = true
        }
    },
    ["dansehiphop2"] = {
        "anim@amb@nightclub@mini@dance@dance_paired@dance_b@",
        "ped_a_dance_idle",
        "Danse Hip Hop 2",
        options = {
            loop = true
        }
    },
    ["dansehiphop3"] = {
        "anim@amb@nightclub@mini@dance@dance_paired@dance_a@",
        "ped_a_dance_idle",
        "Danse Hip Hop 3",
        options = {
            loop = true
        }
    },
    ["hiphopslide"] = {
        "custom@hiphop_slide",
        "hiphop_slide",
        "Danse HipHop (glisser)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["hiphop1"] = {
        "custom@hiphop1",
        "hiphop1",
        "Danse HipHop 4",
        options = {
            moving = false,
            loop = true
        }
    },
    ["hiphop2"] = {
        "custom@hiphop2",
        "hiphop2",
        "Danse HipHop 5",
        options = {
            moving = false,
            loop = true
        }
    },
    ["hiphop3"] = {
        "custom@hiphop3",
        "hiphop3",
        "Danse HipHop 6",
        options = {
            moving = false,
            loop = true
        }
    },
    ["hiphopold"] = {
        "custom@hiphop90s",
        "hiphop90s",
        "Danse HipHop (vieux)",
        options = {
            moving = false,
            loop = true
        }
    },
    ["salsa"] = {
        "custom@salsa",
        "salsa",
        "Danse Salsa",
        options = {
            loop = true
        }
    },
    ["crossbounce"] = {
        "custom@crossbounce",
        "crossbounce",
        "Danse Cross bounce",
        options = {
            moving = false,
            loop = true
        }
    },
    ["dontstart"] = {
        "custom@dont_start",
        "dont_start",
        "Danse Dont Start",
        options = {
            moving = false,
            loop = true
        }
    },
    ["orangejustice"] = {
        "custom@orangejustice",
        "orangejustice",
        "Danse Orange Justice",
        options = {
            moving = false,
            loop = true
        }
    },
    ["renegade"] = {
        "custom@renegade",
        "renegade",
        "Danse Renegad",
        options = {
            moving = false,
            loop = true
        }
    },
    ["rickroll"] = {
        "custom@rickroll",
        "rickroll",
        "Danse Rick Roll",
        options = {
            moving = false,
            loop = true
        }
    },
    ["savage"] = {
        "custom@savage",
        "savage",
        "Danse Sauvage",
        options = {
            moving = false,
            loop = true
        }
    },
    ["sayso"] = {
        "custom@sayso",
        "sayso",
        "Danse Dis comme ça",
        options = {
            moving = false,
            loop = true
        }
    },
    ["takel"] = {
        "custom@take_l",
        "take_l",
        "Danse Prend le L",
        options = {
            moving = false,
            loop = true
        }
    },
    ["tslide"] = {
        "custom@toosie_slide",
        "toosie_slide",
        "Danse Tootsie Slide",
        options = {
            moving = false,
            loop = true
        }
    },
    ["clock"] = {
        "custom@around_the_clock",
        "around_the_clock",
        "Danse Around the clock",
        options = {
            moving = false,
            loop = true
        }
    },
    ["dansemoves"] = {
        "custom@dancemoves",
        "dancemoves",
        "Danse moves",
        options = {
            moving = false,
            loop = true
        }
    },
    ["discodance"] = {
        "custom@disco_dance",
        "disco_dance",
        "Danse Disco",
        options = {
            moving = false,
            loop = true
        }
    },
    ["electroshuffle"] = {
        "custom@electroshuffle_original",
        "electroshuffle_original",
        "Danse Electro",
        options = {
            moving = false,
            loop = true
        }
    },
    ["electroshuffle2"] = {
        "custom@electroshuffle",
        "electroshuffle",
        "Danse Electro 2",
        options = {
            moving = false,
            loop = true
        }
    },
    ["fresh"] = {
        "custom@fresh_fortnite",
        "fresh_fortnite",
        "Danse Frais",
        options = {
            moving = false,
            loop = true
        }
    },
    ["gylphic"] = {
        "custom@gylphic",
        "gylphic",
        "Danse Glyphique",
        options = {
            moving = false,
            loop = true
        }
    },
    ["hitit"] = {
        "custom@hitit",
        "hitit",
        "Danse Frappe le",
        options = {
            moving = false,
            loop = true
        }
    },
    ["inparty"] = {
        "custom@in_da_party",
        "in_da_party",
        "Danse Dans la fête",
        options = {
            moving = false,
            loop = true
        }
    },
    ["robotdance"] = {
        "custom@robotdance_fortnite",
        "robotdance_fortnite",
        "Danse Robot",
        options = {
            moving = false,
            loop = true
        }
    },
    ["frightfunk"] = {
        "custom@frightfunk",
        "frightfunk",
        "Danse Peur funk",
        options = {
            moving = false,
            loop = true
        }
    },
    ["gloss"] = {
        "custom@gloss",
        "gloss",
        "Danse Gloss",
        options = {
            moving = false,
            loop = true
        }
    },
    ["lastforever"] = {
        "custom@last_forever",
        "last_forever",
        "Danse Last Forever",
        options = {
            moving = false,
            loop = true
        }
    },
    ["smoothmoves"] = {
        "custom@smooth_moves",
        "smooth_moves",
        "Danse Mouvement Fluide",
        options = {
            moving = false,
            loop = true
        }
    },
    ["introducing"] = {
        "custom@introducing",
        "introducing",
        "Danse Introducing...",
        options = {
            moving = false,
            loop = true
        }
    },

    ["headspin"] = {
        "custom@headspin",
        "headspin",
        "Danse Headspin",
        options = {
            moving = false,
            loop = false
        }
    },
    ["pumpup"] = {
        "custom@hiphop_pumpup",
        "hiphop_pumpup",
        "Danse Hiphop Pumpup",
        options = {
            moving = false,
            loop = true
        }
    },

    ["salsatime"] = {
        "custom@salsatime",
        "salsatime",
        "Danse Salsa Time",
        options = {
            moving = false,
            loop = true
        }
    },
    ["samba"] = {
        "custom@samba",
        "samba",
        "Danse Samba",
        options = {
            moving = false,
            loop = true
        }
    },
    ["shockdance"] = {
        "custom@shockdance",
        "shockdance",
        "Danse Shock Dance",
        options = {
            moving = false,
            loop = true
        }
    },
    ["specialdance"] = {
        "custom@specialdance",
        "specialdance",
        "Danse Spéciale",
        options = {
            moving = false,
            loop = true
        }
    },
    ["toetwist"] = {
        "custom@toetwist",
        "toetwist",
        "Danse Toe twist",
        options = {
            moving = false,
            loop = true
        }
    },
    ["salsor"] = {
        "anim@mp_player_intuppersalsa_roll",
        "idle_a",
        "Danse Salso Roll",
        options = {
            loop = true
        }
    },
    ["unclej"] = {
        "anim@mp_player_intcelebrationfemale@uncle_disco",
        "uncle_disco",
        "Danse Uncle Josh ",
        options = {
            loop = true
        }
    },
    ["jlowdance"] = {
        "anim@amb@casino@mini@dance@dance_solo@female@var_a@",
        "low_center",
        "Danse lente · Female ",
        options = {
            loop = true
        }
    },
    ["jlowdance2"] = {
        "anim@amb@casino@mini@dance@dance_solo@female@var_a@",
        "high_center",
        "Danse lente 2 · Female",
        options = {
            loop = true
        }
    },
    ["jdrill8"] = {
        "anim@amb@nightclub@mini@dance@dance_solo@shuffle@",
        "med_center",
        "Danse Drill · Solo 2",
        options = {
            loop = true
        }
    },
    ["gangnamstyle"] = {
        "custom@gangnamstyle",
        "gangnamstyle",
        "Danse Gangnamstyle",
        options = {
            moving = false,
            loop = true
        }
    },
    ["makarena"] = {
        "custom@makarena",
        "makarena",
        "Danse Makarena",
        options = {
            moving = false,
            loop = true
        }
    },
    ["maraschino"] = {
        "custom@maraschino",
        "maraschino",
        "Danse Maraschino",
        options = {
            moving = false,
            loop = true
        }
    },
    ["breakdance"] = {
        "export@breakdance",
        "breakdance",
        "Danse Break Dance",
        options = {
            moving = false,
            loop = true
        }
    },
    ["danceold"] = {
        "anim@mp_player_intupperuncle_disco",
        "idle_a",
        "Dance Vieux",
        options = {
            loop = true
        }
    },
    ["dancewave"] = {
        "dancing_wave_part_one@anim",
        "wave_dance_1",
        "Danse Vague",
        options = {
            loop = true
        }
    },
    ["dancewave02"] = {
        "dancing_wave_part_one@anim",
        "wave_dance_2",
        "Danse Vague 2",
        options = {
            loop = true
        }
    },
    ["dancewave03"] = {
        "dancing_wave_part_one@anim",
        "wave_dance_3",
        "Danse Vague 3",
        options = {
            loop = true
        }
    },
    ["dancewave04"] = {
        "dancing_wave_part_one@anim",
        "wave_dance_4",
        "Danse Vague 4",
        options = {
            loop = true
        }
    },
    ["dancewave05"] = {
        "dancing_wave_part_one@anim",
        "tutankhamun_dance_1",
        "Danse Vague 5 - Tutankhamen",
        options = {
            loop = true
        }
    },
    ["dancewave06"] = {
        "dancing_wave_part_one@anim",
        "tutankhamun_dance_2",
        "Danse Vague - Tutankhamen 2",
        options = {
            loop = true
        }
    },
    ["dancewave07"] = {
        "dancing_wave_part_one@anim",
        "snake_dance_1",
        "Danse Vague 7 - Snake",
        options = {
            loop = true
        }
    },
    ["dancewave08"] = {
        "dancing_wave_part_one@anim",
        "slide_dance",
        "Danse Vague 8 - Slide",
        options = {
            loop = true
        }
    },
    ["dancewave09"] = {
        "dancing_wave_part_one@anim",
        "slide_dance_2",
        "Danse Vague 9 - Slide",
        options = {
            loop = true
        }
    },
    ["dancewave10"] = {
        "dancing_wave_part_one@anim",
        "robot_dance",
        "Danse Vague 10 - Robot",
        options = {
            loop = true
        }
    },
    ["dancewave11"] = {
        "dancing_wave_part_one@anim",
        "locking_dance",
        "Danse Vague 11 - Locking",
        options = {
            loop = true
        }
    },
    ["dancewave13"] = {
        "dancing_wave_part_one@anim",
        "flaire_dance",
        "Danse Vague 13 - Flaire",
        options = {
            loop = false
        }
    },
    ["dancewave14"] = {
        "dancing_wave_part_one@anim",
        "crowd_girl_dance",
        "Danse Vague 14 - Female Crowd",
        options = {
            loop = false
        }
    },
    ["dancewave15"] = {
        "dancing_wave_part_one@anim",
        "uprock_dance_1",
        "Danse Vague 15 - Uprock",
        options = {
            loop = true
        }
    },
    ["dancethriller"] = {
        "mj_thriller",
        "mj_thriller_dance",
        "Dance - Thriller",
        options = {
            loop = true
        }
    },

    ["dancedrink"] = {
        "anim@amb@nightclub_island@dancers@beachdanceprop@",
        "mi_idle_c_m01",
        "Danse Boire (Bière)",
        options = {
            propModel = "prop_beer_amopen",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                20.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink2"] = {
        "anim@amb@nightclub_island@dancers@beachdanceprop@",
        "mi_loop_f1",
        "Danse Boire 2 (Vin)",
        options = {
            propModel = "p_wine_glass_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.0900,
                0.0,
                0.0,
                0.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink3"] = {
        "anim@amb@nightclub_island@dancers@beachdanceprop@",
        "mi_loop_m04",
        "Danse Boire 3 (Whisky)",
        options = {
            propModel = "ba_prop_battle_whiskey_opaque_s",
            propBone = 28422,
            propPlacement = {
                -0.0100,
                0.0,
                0.0,
                0.0,
                0.0,
                10.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink4"] = {
        "anim@amb@nightclub_island@dancers@beachdanceprops@male@",
        "mi_idle_b_m04",
        "Danse Boire 4 (Whisky)",
        options = {
            propModel = "ba_prop_battle_whiskey_opaque_s",
            propBone = 28422,
            propPlacement = {
                -0.0100,
                0.0,
                0.0,
                0.0,
                0.0,
                10.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink5"] = {
        "anim@amb@nightclub_island@dancers@crowddance_single_props@",
        "hi_dance_prop_09_v1_female^3",
        "Danse Boire 5 (Vin)",
        options = {
            propModel = "p_wine_glass_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.0900,
                0.0,
                0.0,
                0.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink6"] = {
        "anim@amb@nightclub_island@dancers@crowddance_single_props@",
        "hi_dance_prop_09_v1_male^3",
        "Danse Boire 6 (Bière)",
        options = {
            propModel = "prop_beer_logopen",
            propBone = 28422,
            propPlacement = {
                0.0090,
                0.0010,
                -0.0310,
                180.0,
                180.0,
                -69.99
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink7"] = {
        "anim@amb@nightclub_island@dancers@crowddance_single_props@",
        "hi_dance_prop_11_v1_female^3",
        "Danse Boire 7 (Vin)",
        options = {
            propModel = "p_wine_glass_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.0900,
                0.0,
                0.0,
                0.00
            },
            loop = true,
            moving = false
        }
    },
    ["dancedrink8"] = {
        "anim@amb@nightclub_island@dancers@crowddance_single_props@",
        "hi_dance_prop_11_v1_female^1",
        "Danse Boire 8 (Vin)",
        options = {
            propModel = "p_wine_glass_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.0900,
                0.0,
                0.0,
                0.00
            },
            loop = true,
            moving = false
        }
    },
    ["dj2"] = {
        "anim@amb@nightclub@djs@solomun@",
        "sol_idle_ctr_mid_a_sol",
        "DJ 2",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj3"] = {
        "anim@amb@nightclub@djs@solomun@",
        "sol_dance_l_sol",
        "DJ 3",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj5"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_idle_cntr_a_dix",
        "DJ 5",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj6"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_idle_cntr_b_dix",
        "DJ 6",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj7"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_idle_cntr_g_dix",
        "DJ 7",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj8"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_idle_cntr_gb_dix",
        "DJ 8",
        options = {
            loop = true,
            moving = false
        }
    },
    ["dj9"] = {
        "anim@amb@nightclub@djs@dixon@",
        "dixn_sync_cntr_j_dix",
        "DJ 9",
        options = {
            loop = true,
            moving = false
        }
    },
    ["lapdance3"] = {
        "mini@strip_club@private_dance@part1",
        "priv_dance_p1",
        "Lapdance 3",
        options = {
            loop = true
        }
    },
    ["lapdance"] = {"mp_safehouse", "lap_dance_girl", "Lapdance"},
    ["lapdance2"] = {"mini@strip_club@private_dance@idle", "priv_dance_idle", "Lapdance 2", options =
    {
        loop = true,
    }},
    ["lapdance4"] = {"mini@strip_club@private_dance@part2", "priv_dance_p2", "Lapdance 4", options =
    {
        loop = true,
    }},
    ["lapdance5"] = {"mini@strip_club@private_dance@part3", "priv_dance_p3", "Lapdance 5", options =
    {
        loop = true,
    }},
    ["ddance1"] = {"divined@dances@new", "ddance1", "Divined Dance 1", options =
    {
        loop = true
    }},
    ["ddance2"] = {"divined@dances@new", "ddance2", "Divined Dance 2", options =
    {
        loop = true
    }},
    ["ddance3"] = {"divined@dances@new", "ddance3", "Divined Dance 3", options =
    {
        loop = true
    }},
    ["ddance4"] = {"divined@dances@new", "ddance4", "Divined Dance 4", options =
    {
        loop = true
    }},
    ["ddance5"] = {"divined@dances@new", "ddance5", "Divined Dance 5", options =
    {
        loop = true
    }},
    ["ddance6"] = {"divined@dances@new", "ddance6", "Divined Dance 6", options =
    {
        loop = true
    }},
    ["ddance7"] = {"divined@dances@new", "ddance7", "Divined Dance 7", options =
    {
        loop = true
    }},
    ["ddance8"] = {"divined@dances@new", "ddance8", "Divined Dance 8", options =
    {
        loop = true
    }},
    ["ddance9"] = {"divined@dances@new", "ddance9", "Divined Dance 9", options =
    {
        loop = true
    }},
    ["ddance10"] = {"divined@dances@new", "ddance10", "Divined Dance 10", options =
    {
        loop = true
    }},
    ["ddance11"] = {"divined@dances@new", "ddance11", "Divined Dance 11", options =
    {
        loop = true
    }},
    ["ddance12"] = {"divined@dances@new", "ddance12", "Divined Dance 12", options =
    {
        loop = true
    }},
    ["ddance13"] = {"divined@dances@new", "ddance13", "Divined Dance 13", options =
    {
        loop = true
    }},
    ["divdance1"] = {"divined@dancesv2@new", "divdance1", "Divined Dance 1", options =
    {
        loop = true
    }},
    ["divdance2"] = {"divined@dancesv2@new", "divdance2", "Divined Dance 2", options =
    {
        loop = true
    }},
    ["divdance3"] = {"divined@dancesv2@new", "divdance3", "Divined Dance 3", options =
    {
        loop = true
    }},
    ["divdance4"] = {"divined@dancesv2@new", "divdance4", "Divined Dance 4", options =
    {
        loop = true
    }},
    ["divdance5"] = {"divined@dancesv2@new", "divdance5", "Divined Dance 5", options =
    {
        loop = true
    }},
    ["divdance6"] = {"divined@dancesv2@new", "divdance6", "Divined Dance 6", options =
    {
        loop = true
    }},
    ["divdance7"] = {"divined@dancesv2@new", "divdance7", "Divined Dance 7", options =
    {
        loop = true
    }},
    ["divdance8"] = {"divined@dancesv2@new", "divdance8", "Divined Dance 8", options =
    {
        loop = true
    }},
    ["divdance9"] = {"divined@dancesv2@new", "divdance9", "Divined Dance 9", options =
    {
        loop = true
    }},
    ["divdance10"] = {"divined@dancesv2@new", "divdance10", "Divined Dance 10", options =
    {
        loop = true
    }},
    ["divdance11"] = {"divined@dancesv2@new", "divdance11", "Divined Dance 11", options =
    {
        loop = true
    }},
    ["divdance12"] = {"divined@dancesv2@new", "divdance12", "Divined Dance 12", options =
    {
        loop = true
    }},
    ["divdance13"] = {"divined@dancesv2@new", "divdance13", "Divined Dance 13", options =
    {
        loop = true
    }},
    ["divdance14"] = {"divined@dancesv2@new", "divdance14", "Divined Dance 14", options =
    {
        loop = true
    }},
    ["divbdance1"] = {"divined@breakdances@new", "divbdance1", "Divined Break Dance 1", options =
    {
        loop = true
    }},
    ["divbdance2"] = {"divined@breakdances@new", "divbdance2", "Divined Break Dance 2", options =
    {
        loop = true
    }},
    ["divbdance3"] = {"divined@breakdances@new", "divbdance3", "Divined Break Dance 3", options =
    {
        loop = true
    }},
    ["divbdance4"] = {"divined@breakdances@new", "divbdance4", "Divined Break Dance 4", options =
    {
        loop = true
    }},
    ["divbdance5"] = {"divined@breakdances@new", "divbdance5", "Divined Break Dance 5", options =
    {
        loop = true
    }},
    ["divbdance6"] = {"divined@breakdances@new", "divbdance6", "Divined Break Dance 6", options =
    {
        loop = true
    }},
    ["divbdance7"] = {"divined@breakdances@new", "divbdance7", "Divined Break Dance 7", options =
    {
        loop = true
    }},
    ["divbdance8"] = {"divined@breakdances@new", "divbdance8", "Divined Break Dance 8", options =
    {
        loop = true
    }},
    ["divbdance9"] = {"divined@breakdances@new", "divbdance9", "Divined Break Dance 9", options =
    {
        loop = true
    }},
    ["divbdance10"] = {"divined@breakdances@new", "divbdance10", "Divined Break Dance 10", options =
    {
        loop = true
    }},
    ["divbdance11"] = {"divined@breakdances@new", "divbdance11", "Divined Break Dance 11", options =
    {
        loop = true
    }},
    ["divbdance12"] = {"divined@breakdances@new", "divbdance12", "Divined Break Dance 12", options =
    {
        loop = true
    }},
    ["divbdance13"] = {"divined@breakdances@new", "divbdance13", "Divined Break Dance 13", options =
    {
        loop = true
    }},
    ["divbdance14"] = {"divined@breakdances@new", "divbdance14", "Divined Break Dance 14", options =
    {
        loop = true
    }},
    ["dbrdance1"] = {"divined@brdancesv2@new", "dbrdance1", "Divined Dance 1", options =
    {
        loop = true
    }},
    ["dbrdance2"] = {"divined@brdancesv2@new", "dbrdance2", "Divined Dance 2", options =
    {
        loop = true
    }},
    ["dbrdance3"] = {"divined@brdancesv2@new", "dbrdance3", "Divined Dance 3", options =
    {
        loop = true
    }},
    ["dbrdance4"] = {"divined@brdancesv2@new", "dbrdance4", "Divined Dance 4", options =
    {
        loop = true
    }},
    ["dbrdance5"] = {"divined@brdancesv2@new", "dbrdance5", "Divined Dance 5", options =
    {
        loop = true
    }},
    ["dbrdance6"] = {"divined@brdancesv2@new", "dbrdance6", "Divined Dance 6", options =
    {
        loop = true
    }},
    ["dbrdance7"] = {"divined@brdancesv2@new", "dbrdance7", "Divined Dance 7", options =
    {
        loop = true
    }},
    ["dbrdance8"] = {"divined@brdancesv2@new", "dbrdance8", "Divined Dance 8", options =
    {
        loop = true
    }},
    ["dbrdance9"] = {"divined@brdancesv2@new", "dbrdance9", "Divined Dance 9", options =
    {
        loop = true
    }},
    ["dbrdance10"] = {"divined@brdancesv2@new", "dbrdance10", "Divined Dance 10", options =
    {
        loop = true
    }},
    ["dbrdance11"] = {"divined@brdancesv2@new", "dbrdance11", "Divined Dance 11", options =
    {
        loop = true
    }},
    ["dbrdance12"] = {"divined@brdancesv2@new", "dbrdance12", "Divined Dance 12", options =
    {
        loop = true
    }},
    ["armswirl"] = {"custom@armswirl", "armswirl", "Arm Swirl", options =
    {
        loop = true,
        moving = false,
    }},
    ["armwave"] = {"custom@armwave", "armwave", "Arm Wave", options =
    {
        loop = true,
        moving = false,
    }},
    ["banddance"] = {"divined@tdances@new", "dtdance1", "Band Dance", options =
    {
        loop = true,
    }},
    ["bboydance"] = {"divined@tdances@new", "dtdance3", "BBoy Dance", options =
    {
        loop = true,
    }},
    ["gangwalk2"] = {"div@woowalk@test", "bloodwalk2", "Gang Walk", options =
    {
        loop = true
    }},
    ["blixkytwirl2"] = {"div@woowalk@test", "blixkytwirl2", "Blixky Twirl", options =
    {
        loop = true
    }},
    ["bopdance"] = {"divined@tdances@new", "dtdance2", "Bop", options =
    {
        loop = true,
    }},
    ["bunnyhop"] = {"divined@rpack@new", "bunnyhop", "Bunny Hop", options =
    {
        loop = true
    }},
    ["burpee"] = {"divined@rpack@new", "burpee", "Burpee", options =
    {
        loop = true
    }},
    ["capoeiramove"] = {"divined@tdances@new", "dtdance4", "Capoeira Move", options =
    {
        loop = true,
    }},
    ["gangwalk4"] = {"div@woowalk@test", "cripwalk2", "Gang Walk 4", options =
    {
        loop = true
    }},
    ["curvette"] = {"divined@drpack@new", "curvette", "Curvette", options =
    {
        loop = true
    }},
    ["dabloop"] = {"divined@tdances@new", "dtdance13", "Dab Loop", options =
    {
        loop = true,
    }},
    ["dougie"] = {"divined@drpack@new", "dougie", "Dougie", options =
    {
        loop = true
    }},
    ["floss"] = {"custom@floss", "floss", "Floss", options =
    {
        moving = false,
        loop = true,
    }},
    ["footwork"] = {"custom@footwork", "footwork", "Footwork", options =
    {
        moving = false,
        loop = true,
    }},
    ["tocry"] = {"divined@rpack@new", "dcry", "ToCry", options =
    {
        loop = true
    }},
    ["hiphopdance"] = {"divined@tdances@new", "dtdance5", "Hip Hop Dance", options =
    {
        loop = true,
    }},
    ["hipsterdance"] = {"divined@tdances@new", "dtdance6", "Hipster Dance", options =
    {
        loop = true,
    }},
    ["hippiedance"] = {"divined@tdances@new", "dtdance7", "Hippie Dance", options =
    {
        loop = true,
    }},
    ["hiphoptaunt"] = {"divined@tdances@new", "dtdance8", "Hip Hop Taunt", options =
    {
        loop = true,
    }},
    ["hilowave"] = {"divined@tdances@new", "dtdance9", "Hi Lo Wave", options =
    {
        loop = true,
    }},
    ["squaredance"] = {"divined@tdances@new", "dtdance10", "Square Dance", options =
    {
        loop = true,
    }},
    ["hotdance"] = {"divined@tdances@new", "dtdance11", "Hot Dance", options =
    {
        loop = true,
    }},
    ["hitemwithdat"] = {"divined@drillb2@new", "hitemwithdat", "Hit 'Em With Dat", options =
    {
        loop = true
    }},
    ["slutmeout"] = {"divined@drillb2@new", "slutmeout", "Slut Me Out", options =
    {
        loop = true
    }},
    ["hulahula"] = {"divined@tdances@new", "dtdance12", "Hula-Hula", options =
    {
        loop = true,
    }},
    ["kepler"] = {"divined@rpack@new", "kepler", "Wolfing", options =
    {
        loop = true
    }},
    ["kingdance"] = {"divined@tdances@new", "dtdance14", "The King's Dance", options =
    {
        loop = true,
    }},
    ["linedance"] = {"divined@tdances@new", "dtdance15", "Dance Line", options =
    {
        loop = true,
    }},
    ["magicman"] = {"divined@tdances@new", "dtdance16", "Magic Man", options =
    {
        loop = true,
    }},
    ["marat"] = {"divined@tdances@new", "dtdance17", "Marat", options =
    {
        loop = true,
    }},
    ["maskoff"] = {"divined@tdances@new", "dtdance18", "Mask Off", options =
    {
        loop = true,
    }},
    ["mellow"] = {"divined@tdances@new", "dtdance19", "Mellow", options =
    {
        loop = true,
    }},
    ["showroomdance"] = {"divined@tdances@new", "dtdance20", "Showroom Dance", options =
    {
        loop = true,
    }},
    ["windmillfloss"] = {"divined@tdances@new", "dtdance21", "Windmill Floss", options =
    {
        loop = true,
    }},
    ["woahdance"] = {"divined@tdances@new", "dtdance22", "Woah", options =
    {
        loop = true,
    }},
    ["woowalkinx"] = {"divined@drpack@new", "woowalkinx", "Woo Walk", options =
    {
        loop = true
    }},
    ["shootit"] = {"divined@drpack@new", "shootit", "Shoot Dance", options =
    {
        loop = true
    }},
    ["millyrocks"] = {"divined@drpack@new", "millyrocks", "Milly Rock", options =
    {
        loop = true
    }},
    ["bigmoney"] = {"divined@drpack@new", "shmoney", "Bigmoney Dance", options =
    {
        loop = true
    }},
    ["moodswings"] = {"divined@drpack@new", "moodswings", "Moodswings Dance", options =
    {
        loop = true
    }},
    ["whatyouknowboutlove"] = {"divined@drpack@new", "whatyouknowboutlove", "Pop Love", options =
    {
        loop = true
    }},
    ["twerkmocap2"] = {"divined@drillb2@new", "twerkmocap2", "Twerkalator", options =
    {
        loop = true
    }},
    ["sturdy2"] = {"divined@drillb2@new", "sturdy", "Get Sturdy", options =
    {
        loop = true
    }},
    ["walknstep"] = {"divined@drillb2@new", "walknstep", "Walk N Step", options =
    {
        loop = true
    }},
    ["sturdyground"] = {"divined@drillb2@new", "sturdyground", "Get Sturdy #2", options =
    {
        loop = true
    }},
    ["toomanyglockies"] = {"divined@drillb2@new", "toomanyglockies", "Too Many Glockies", options =
    {
        loop = true
    }},
    ["twerking"] = {"divined@drillb2@new", "twerking", "Shake Det Mfk", options =
    {
        loop = true
    }},
    ["toosieslide"] = {"divined@drillb2@new", "toosieslide", "Toosie Slide", options =
    {
        loop = true
    }},
    ["splitstwerk2"] = {"divined@drillb2@new", "splitstwerk2", "Twerk Splits", options =
    {
        loop = true
    }},
    ["thotiana"] = {"divined@drpack@new", "thotiana", "Thotiana", options =
    {
        loop = true
    }},
    ["twerk"] = {"switch@trevor@mocks_lapdance", "001443_01_trvs_28_idle_stripper", "Twerk", options =
    {
        loop = true,
    }},
    ["gangwalk3"] = {"divined@drpack@new", "bloodwalk", "Gang Walk 3", options =
    {
        loop = true
    }},
    ["gangwalk9"] = {"divined@drpack@new", "cripwalk3", "Gang Walk 9", options =
    {
        loop = true
    }},

    ["zdance1"] = {
        "zdance1@animations",
        "zdance1_clip",
        "ZDance 1",
        options = {
            loop = true
        }
    },
    ["zdance2"] = {
        "zdance2@animations",
        "zdance2_clip",
        "ZDance 2",
        options = {
            loop = true
        }
    },
    ["zdance3"] = {
        "zdance3@animations",
        "zdance3_clip",
        "ZDance 3",
        options = {
            loop = true
        }
    },
    ["zdance4"] = {
        "zdance4@animations",
        "zdance4_clip",
        "ZDance 4",
        options = {
            loop = true
        }
    },
    ["zdance5"] = {
        "zdance5@animations",
        "zdance5_clip",
        "ZDance 5",
        options = {
            loop = true
        }
    },
    ["zdance6"] = {
        "zdance6@animations",
        "zdance6_clip",
        "ZDance 6",
        options = {
            loop = true
        }
    },
    ["zdance7"] = {
        "zdance7@animations",
        "zdance7_clip",
        "ZDance 7",
        options = {
            loop = true
        }
    },
    ["zdance8"] = {
        "zdance8@animations",
        "zdance8_clip",
        "ZDance 8",
        options = {
            loop = true
        }
    },
    ["zdance9"] = {
        "zdance9@animations",
        "zdance9_clip",
        "ZDance 9",
        options = {
            loop = true
        }
    },
    ["zdance10"] = {
        "zdance10@animations",
        "zdance10_clip",
        "ZDance 10",
        options = {
            loop = true
        }
    },
    ["zdance11"] = {
        "zdance11@animations",
        "zdance11_clip",
        "ZDance 11",
        options = {
            loop = true
        }
    },
    ["zdance12"] = {
        "zdance12@animations",
        "zdance12_clip",
        "ZDance 12",
        options = {
            loop = true
        }
    },
    ["zdance13"] = {
        "zdance13@animations",
        "zdance13_clip",
        "ZDance 13",
        options = {
            loop = true
        }
    },
    ["zdance14"] = {
        "zdance14@animations",
        "zdance14_clip",
        "ZDance 14",
        options = {
            loop = true
        }
    },
    ["zdance15"] = {
        "zdance15@animations",
        "zdance15_clip",
        "ZDance 15",
        options = {
            loop = true
        }
    },
    ["zdance16"] = {
        "zdance16@animations",
        "zdance16_clip",
        "ZDance 16",
        options = {
            loop = true
        }
    },
    ["zdance17"] = {
        "zdance17@animations",
        "zdance17_clip",
        "ZDance 17",
        options = {
            loop = true
        }
    },
    ["zdance18"] = {
        "zdance18@animations",
        "zdance18_clip",
        "ZDance 18",
        options = {
            loop = true
        }
    },
    ["zdance19"] = {
        "zdance19@animations",
        "zdance19_clip",
        "ZDance 19",
        options = {
            loop = true
        }
    },
    ["zdance20"] = {
        "zdance20@animations",
        "zdance20_clip",
        "ZDance 20",
        options = {
            loop = true
        }
    },
    ["zdance21"] = {
        "zdance21@animations",
        "zdance21_clip",
        "ZDance 21",
        options = {
            loop = true
        }
    },
    ["zdance22"] = {
        "zdance22@animations",
        "zdance22_clip",
        "ZDance 22",
        options = {
            loop = true
        }
    },
    ["waitdance"] = {
        "waitdance@animations",
        "waitdanceclip",
        "Wait Dance Trend",
        options = {
            loop = true
        }
    },
    ["terminatordance"] = {
        "terminatordance@animations",
        "terminatordanceclip",
        "Terminator Dance",
        options = {
            loop = true,
        }
    },
    ["segadance"] = {
        "segadance@animations",
        "segadance_clip",
        "Sega Dance",
        options = {
            loop = true,
        }
    },
    ["rardance"] = {
        "robloxardance@animations",
        "robloxardanceclip",
        "R Ar Dance",
        options = {
            loop = true,
        }
    },
    ["pubghaidilaodance"] = {
        "pubghaidilaodance@animations",
        "pubghaidilaodance_clip",
        "Haidilao Dance",
        options = {
            loop = true,
        }
    },
    ["danceitsmylife"] = {
        "danceitsmylife@animations",
        "danceitsmylife_clip",
        "It's My Life Dance",
        options = {
            loop = true,
        }
    },
    ["pubgnastygirl"] = {
        "nastygirl@animations",
        "nastygirlclip",
        "Nasty Girl",
        options = {
            loop = true,
        }
    },
    ["psadbor1"] = {
        "psadbor1@animations",
        "psadbor1clip",
        "Joget Sadbor",
        options = {
            loop = true
        }
    },
    ["psadbor2"] = {
        "psadbor2@animations",
        "psadbor2clip",
        "Joget Sadbor Awal",
        options = {
            loop = true
        }
    },
    ["pfriches"] = {
        "pfriches@animations",
        "pfrichesclip",
        "Riches",
        options = {
            loop = true
        }
    },
    ["pfdesirable"] = {
        "pfdesirable@animations",
        "pfdesirableclip",
        "Desirable",
        options = {
            loop = true
        }
    },
    ["pftakeitslow"] = {
        "pftakeitslow@animations",
        "pftakeitslowclip",
        "Take It Slow",
        options = {
            loop = true
        }
    },
    ["pfthedog"] = {
        "pfthedog@animations",
        "pfthedogclip",
        "The Dog",
        options = {
            loop = true
        }
    },
    ["pfdrugswalk"] = {
        "pfsnoopswalk@animations",
        "pfsnoopswalkclip",
        "Drug's Walk",
        options = {
            loop = true
        }
    },
    ["pfrhythmofchaos"] = {
        "pfrhythmofchaos@animations",
        "pfrhythmofchaosclip",
        "Rhythm of Chaos",
        options = {
            loop = true
        }
    },
    ["pfmoongazer"] = {
        "pfmoongazer@animations",
        "pfmoongazerclip",
        "Moongazer",
        options = {
            loop = true
        }
    },
    ["pfcaffeinated"] = {
        "pfcaffeinated@animations",
        "pfcaffeinatedclip",
        "Caffeinated",
        options = {
            loop = true
        }
    },
    ["pfcaffeinatedold"] = {
        "pfcaffeinatedold@animations",
        "pfcaffeinatedoldclip",
        "Caffeinated Old",
        options = {
            loop = true
        }
    },
    ["pfcommitted"] = {
        "pfcommitted@animations",
        "pfcommittedclip",
        "Committed",
        options = {
            loop = true
        }
    },
    ["pfdimensional"] = {
        "pfdimensional@animations",
        "pfdimensionalclip",
        "Dimensional",
        options = {
            loop = true
        }
    },
    ["pfflytotokyo"] = {
        "pfflytotokyo@animations",
        "pfflytotokyoclip",
        "Fly To Tokyo",
        options = {
            loop = true
        }
    },
    ["pfattraction"] = {
        "pfattraction@animations",
        "pfattractionclip",
        "Attraction",
        options = {
            loop = true
        }
    },
    ["pfluciddreams"] = {
        "pfluciddreams@animations",
        "pfluciddreamsclip",
        "Lucid Dreams",
        options = {
            loop = true
        }
    },
    ["pfskeledance"] = {
        "pfskeledance@animations",
        "pfskeledanceclip",
        "Skele Dance",
        options = {
            loop = true
        }
    },
    ["pftheviper"] = {
        "pftheviper@animations",
        "pftheviperclip",
        "The Viper",
        options = {
            loop = true
        }
    },
    ["pfgethot"] = {
        "pfgethot@animations",
        "pfgethotclip",
        "Get Hot",
        options = {
            loop = true
        }
    },
    ["pfemptyoutyourpockets"] = {
        "pfemptyoutyourpockets@animations",
        "pfemptyoutyourpocketsclip",
        "Empty Out Your Pockets",
        options = {
            loop = true
        }
    },
    ["pfrapmonster"] = {
        "pfrapmonster@animations",
        "pfrapmonsterclip",
        "Rap Monster",
        options = {
            loop = true
        }
    },
    ["pfmaskoff"] = {
        "pfmaskoff@animations",
        "pfmaskoffclip",
        "Mask Off",
        options = {
            loop = true
        }
    },
    ["pfnuthinbutagthang"] = {
        "pfnuthinbutagthang@animations",
        "pfnuthinbutagthangclip",
        "Nuthin' But A G Thang",
        options = {
            loop = true
        }
    },
    ["pfcoffin"] = {
        "pfcoffin@animations",
        "pfcoffinclip",
        "Coffin",
        options = {
            loop = true
        }
    },
    ["pfcoffinmove"] = {
        "pfcoffinmove@animations",
        "pfcoffinmoveclip",
        "Coffin Move",
        options = {
            loop = true
        }
    },
    ["pfcalifornialove"] = {
        "pfcalifornialove@animations",
        "pfcalifornialoveclip",
        "California Love",
        options = {
            loop = true
        }
    },
    ["pfbyebyebye"] = {
        "pfbyebyebye@animations",
        "pfbyebyebyeclip",
        "Bye Bye Bye",
        options = {
            loop = true
        }
    },
    ["pfsoarabove"] = {
        "pfsoarabove@animations",
        "pfsoaraboveclip",
        "Soar Above",
        options = {
            loop = true
        }
    },
    ["pfalliwantforchristmas"] = {
        "pfalliwantforchristmas@animations",
        "pfalliwantforchristmasclip",
        "All I Want For Christmas",
        options = {
            loop = true
        }
    },
    ["president"] = {
        "ptrump@animations",
        "ptrumpclip",
        "President Dance",
        options = {
            loop = true
        }
    },
    ["presidentsup"] = {
        "ptrumpsup@animations",
        "ptrumpsupclip",
        "President Supporters Dance",
        options = {
            loop = true
        }
    },
    ["asiandance"] = {
        "jktdance@animations",
        "jktdance_clip",
        "Asian Teleport Dance",
        options = {
            loop = true,
        }
    },
    ["asiandance2"] = {
        "jktdance2@animations",
        "jktdance2_clip",
        "Asian Heavy Rotation Dance",
        options = {
            loop = true,
        }
    },
    ["asiandance3"] = {
        "jktdance3@animations",
        "jktdance3_clip",
    "Asian Cookie Dance",
        options = {
            loop = true,
        }
    },
    ["dancepaham"] = {
        "dancepaham@animations",
        "dancepaham_clip",
        "Kak Gem Paham",
        options = {
            loop = true,
        }
    },
    ["danceshikanoko"] = {
        "danceshikanoko@animations",
        "danceshikanoko_clip",
        "Shikanoko Dance",
        options = {
            loop = true,
        }
    },
    ["njditto"] = {
        "njditto@animations",
        "njdittoclip",
        "New Jeans Ditto Dance",
        options = {
            loop = true,
        }
    },
    ["letmeseedance"] = {
        "letmeseedance@animations",
        "letmeseedanceclip",
        "Let Me See Dance",
        options = {
            loop = true,
        }
    },
    ["lolidanceslow"] = {
        "lolidanceslow@animations",
        "lolidanceslow",
        "Loli Dance Slow",
        options = {
            loop = true,
        }
    },
    ["lolidancefast"] = {
        "lolidancefast@animations",
        "lolidancefast",
        "Loli Dance Fast",
        options = {
            loop = true,
        }
    },
    ["thickofit"] = {
        "thickofitdance@animations",
        "thickofitdanceclip",
        "Thick Of It 1950s Dance",
        options = {
            loop = true,
        }
    },
    ["ispeedance"] = {
        "ishowspeedcrispeyspraydance@animations",
        "ishowspeedcrispeyspraydanceclip",
        "Speed Dance",
        options = {
            loop = true,
        }
    },
    ["ifyoudance1"] = {
        "ifyoudancep1@animations",
        "ifyoudancep1_clip",
        "If You Dance Player 1",
        options = {
            loop = true,
        }
    },
    ["ifyoudance2"] = {
        "ifyoudancep2@animations",
        "ifyoudancep2_clip",
        "If You Dance Player 2",
        options = {
            loop = true,
        }
    },
    ["plingaguliguli"] = {
        "plingaguliguli@animations",
        "plingaguliguliclip",
        "Linga Guli Guli Dance Doodle",
        options = {
            loop = true
        }
    },
    ["plumbairibilangbos"] = {
        "plumbairibilangbos@animations",
        "plumbairibilangbosclip",
        "Goyang Lumba Iri Bilang Bos",
        options = {
            loop = true
        }
    },
    ["plumbalumbajoget"] = {
        "plumbalumbajoget@animations",
        "plumbalumbajogetclip",
        "Goyang Lumba Lumba Joget",
        options = {
            loop = true
        }
    },
    ["ppokedance"] = {
        "ppokedance@animations",
        "ppokedanceclip",
        "Poke Dance",
        options = {
            loop = true
        }
    },
    ["pkawaikutegomen"] = {
        "pkawaikutegomen@animations",
        "pkawaikutegomenclip",
        "Kawaikute Gomen Dance",
        options = {
            loop = true
        }
    },
    ["chipichapa"] = {
        "chipichapa@animations",
        "chipichapaclip",
        "Chipi Chipi Chapa Chapa Dance",
        options = {
            loop = true,
        }
    },

    ["pfapt"] = {
        "pazeee@fortnite@apt@animations",
        "pazeee@fortnite@apt@clip",
        "APT",
        options = {
            loop = true
        }
    },
    ["pfroar"] = {
        "pazeee@fortnite@roar@animations",
        "pazeee@fortnite@roar@clip",
        "Roar",
        options = {
            loop = true
        }
    },
    ["pffirework"] = {
        "pazeee@fortnite@firework@animations",
        "pazeee@fortnite@firework@clip",
        "Firework",
        options = {
            loop = true
        }
    },
    ["pfhumble"] = {
        "pazeee@fortnite@humble@animations",
        "pazeee@fortnite@humble@clip",
        "Humble",
        options = {
            loop = true
        }
    },
    ["pf360"] = {
        "pazeee@fortnite@360@animations",
        "pazeee@fortnite@360@clip",
        "360",
        options = {
            loop = true
        }
    },
    ["pfchasemedown"] = {
        "pazeee@fortnite@chasemedown@animations",
        "pazeee@fortnite@chasemedown@clip",
        "Chase Me Down",
        options = {
            loop = true
        }
    },
    ["pfsmitten"] = {
        "pazeee@fortnite@smitten@animations",
        "pazeee@fortnite@smitten@clip",
        "Smitten",
        options = {
            loop = true
        }
    },
    ["pfitsavibe"] = {
        "pazeee@fortnite@itsavibe@animations",
        "pazeee@fortnite@itsavibe@clip",
        "It's A Vibe",
        options = {
            loop = true
        }
    },
    ["pfpopularvibe"] = {
        "pazeee@fortnite@popularvibe@animations",
        "pazeee@fortnite@popularvibe@clip",
        "Popular Vibe",
        options = {
            loop = true
        }
    },
    ["pfsocialclimber"] = {
        "pazeee@fortnite@socialclimber@animations",
        "pazeee@fortnite@socialclimber@clip",
        "Social Climber",
        options = {
            loop = true
        }
    },
    ["pfcupidsarrow"] = {
        "pazeee@fortnite@cupidsarrow@animations",
        "pazeee@fortnite@cupidsarrow@clip",
        "Cupid's Arrow",
        options = {
            loop = true
        }
    },
    ["pfboysaliar"] = {
        "pazeee@fortnite@boysaliar@animations",
        "pazeee@fortnite@boysaliar@clip",
        "Boy's A Liar",
        options = {
            loop = true
        }
    },
    ["pfbizcochito"] = {
        "pazeee@fortnite@bizcochito@animations",
        "pazeee@fortnite@bizcochito@clip",
        "Bizcochito",
        options = {
            loop = true
        }
    },
    ["pfcelebrateme"] = {
        "pazeee@fortnite@celebrateme@animations",
        "pazeee@fortnite@celebrateme@clip",
        "Celebrate Me",
        options = {
            loop = true
        }
    },
    ["pfgoated"] = {
        "pazeee@fortnite@goated@animations",
        "pazeee@fortnite@goated@clip",
        "Goated",
        options = {
            loop = true
        }
    },
    ["pfnightout"] = {
        "pazeee@fortnite@nightout@animations",
        "pazeee@fortnite@nightout@clip",
        "Night Out",
        options = {
            loop = true
        }
    },
    ["pfrunitdown"] = {
        "pazeee@fortnite@runitdown@animations",
        "pazeee@fortnite@runitdown@clip",
        "Run It Down",
        options = {
            loop = true
        }
    },
    ["pfwithoutyou"] = {
        "pazeee@fortnite@withoutyou@animations",
        "pazeee@fortnite@withoutyou@clip",
        "Without You",
        options = {
            loop = true
        }
    },
    ["pfblahblahblah"] = {
        "pazeee@fortnite@blahblahblah@animations",
        "pazeee@fortnite@blahblahblah@clip",
        "Blah Blah Blah",
        options = {
            loop = true
        }
    },
    ["pfletsgetitstarted"] = {
        "pazeee@fortnite@letsgetitstarted@animations",
        "pazeee@fortnite@letsgetitstarted@clip",
        "Let's Get It Started",
        options = {
            loop = true
        }
    },
    ["pfbet"] = {
        "pazeee@fortnite@bet@animations",
        "pazeee@fortnite@bet@clip",
        "Bet",
        options = {
            loop = true
        }
    },
    ["pfratatata"] = {
        "pazeee@fortnite@ratatata@animations",
        "pazeee@fortnite@ratatata@clip",
        "Ratatata",
        options = {
            loop = true
        }
    },
    ["pftaste"] = {
        "pazeee@fortnite@taste@animations",
        "pazeee@fortnite@taste@clip",
        "Taste",
        options = {
            loop = true
        }
    },
    ["pfpleasepleaseplease"] = {
        "pazeee@fortnite@pleasepleaseplease@animations",
        "pazeee@fortnite@pleasepleaseplease@clip",
        "Please Please Please",
        options = {
            loop = true
        }
    }
}