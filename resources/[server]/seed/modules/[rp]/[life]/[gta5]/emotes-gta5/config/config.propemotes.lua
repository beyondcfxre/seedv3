--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

CFG.PropEmotes = {
    ["umbrella"] = {
        "amb@world_human_drinking@coffee@male@base",
        "base",
        "Umbrella",
        options = {
            propModel = "p_amb_brolly_01",
            propBone = 0xDEAD,
            propPlacement = {vec3(0.15, 0.005, 0.0), vec3(87.0, -20.0, 180.0)},
            loop = true,
            moving = true
        }
    },

    ["notepad"] = {
        "missheistdockssetup1clipboard@base",
        "base",
        "Notepad",
        options = {
            propModel = "prop_notepad_01",
            propBone = 0x49D9,
            propPlacement = {vec3(0.1, 0.02, 0.05), vec3(10.0, 0.0, 0.0)},
            secondPropModel = "prop_pencil_01",
            secondPropBone = 0xE5F2,
            secondPropPlacement = {vec3(0.11, -0.02, 0.001), vec3(-120.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["box"] = {
        "anim@heists@box_carry@",
        "idle",
        "Box",
        options = {
            group = "carry",
            propModel = "hei_prop_heist_box",
            propBone = 0xEB95,
            propPlacement = {vec3(0.025, 0.08, 0.255), vec3(-145.0, 290.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["rose"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Rose",
        options = {
            propModel = "prop_single_rose",
            propBone = 0x49D9,
            propPlacement = {vec3(0.13, 0.15, 0.0), vec3(-100.0, 0.0, -20.0)},
            loop = true,
            moving = true
        }
    },
    ["suitcase"] = {
        "missheistdocksprep1hold_cellphone",
        "static",
        "Suitcase",
        options = {
            propModel = "prop_ld_suitcase_01",
            propBone = 0xDEAD,
            propPlacement = {vec3(0.39, 0.0, 0.0), vec3(0.0, 266.0, 60.0)},
            loop = true,
            moving = true
        }
    },
    ["suitcase2"] = {
        "missheistdocksprep1hold_cellphone",
        "static",
        "Suitcase 2",
        options = {
            propModel = "prop_security_case_01",
            propBone = 0xDEAD,
            propPlacement = {vec3(0.10, 0.0, 0.0), vec3(0.0, 280.0, 53.0)},
            loop = true,
            moving = true
        }
    },
    ["mugshot"] = {
        "mp_character_creation@customise@male_a",
        "loop",
        "Mugshot",
        options = {
            group = "police",
            propModel = "prop_police_id_board",
            propBone = 0xE5F4,
            propPlacement = {vec3(0.12, 0.24, 0.0), vec3(5.0, 0.0, 70.0)},
            loop = true,
            moving = true
        }
    },
    ["coffee"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Coffee",
        options = {
            propModel = "p_amb_coffeecup_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["whiskey"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Whiskey",
        options = {
            propModel = "prop_drink_whisky",
            propBone = 0x6F06,
            propPlacement = {vec3(0.01, -0.01, -0.06), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["beer"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Beer",
        options = {
            propModel = "prop_amb_beer_bottle",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["cup"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Cup",
        options = {
            propModel = "prop_plastic_cup_02",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["donut"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Donut",
        options = {
            propModel = "prop_amb_donut",
            propBone = 0x49D9,
            propPlacement = {vec3(0.13, 0.05, 0.02), vec3(-50.0, 16.0, 60.0)},
            moving = true
        }
    },
    ["burger"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Burger",
        options = {
            propModel = "prop_cs_burger_01",
            propBone = 0x49D9,
            propPlacement = {vec3(0.13, 0.05, 0.02), vec3(-50.0, 16.0, 60.0)},
            moving = true
        }
    },
    ["sandwich"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Sandwich",
        options = {
            propModel = "prop_sandwich_01",
            propBone = 0x49D9,
            propPlacement = {vec3(0.13, 0.05, 0.02), vec3(-50.0, 16.0, 60.0)},
            moving = true
        }
    },
    ["soda"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Soda",
        options = {
            propModel = "prop_ecola_can",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0.0, 0.0, 130.0)},
            loop = true,
            moving = true
        }
    },
    ["egobar"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Ego Bar",
        options = {
            propModel = "prop_choc_ego",
            propBone = 0xEB95,
            propPlacement = {vec3(0), vec3(0)},
            moving = true
        }
    },
    ["wine"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Wine",
        options = {
            propModel = "prop_drink_redwine",
            propBone = 0x49D9,
            propPlacement = {vec3(0.10, -0.03, 0.03), vec3(-100.0, 0.0, -10.0)},
            moving = true,
            loop = true
        }
    },
    ["flute"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Flute",
        options = {
            propModel = "prop_champ_flute",
            propBone = 0x49D9,
            propPlacement = {vec3(0.10, -0.03, 0.03), vec3(-100.0, 0.0, -10.0)},
            moving = true,
            loop = true
        }
    },
    ["champagne"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Champagne",
        options = {
            propModel = "prop_drink_champ",
            propBone = 0x49D9,
            propPlacement = {vec3(0.10, -0.03, 0.03), vec3(-100.0, 0.0, -10.0)},
            moving = true,
            loop = true
        }
    },
    ["guitar"] = {
        "amb@world_human_musician@guitar@male@idle_a",
        "idle_b",
        "Guitar",
        options = {
            propModel = "prop_acc_guitar_01",
            propBone = 0x60F2,
            propPlacement = {vec3(-0.1, 0.31, 0.1), vec3(0.0, 20.0, 150.0)},
            moving = true,
            loop = true
        }
    },
    ["guitar2"] = {
        "switch@trevor@guitar_beatdown",
        "001370_02_trvs_8_guitar_beatdown_idle_busker",
        "Guitar 2",
        options = {
            propModel = "prop_acc_guitar_01",
            propBone = 0x60F2,
            propPlacement = {vec3(-0.05, 0.31, 0.1), vec3(0.0, 20.0, 150.0)},
            moving = true,
            loop = true
        }
    },
    ["guitarelectric"] = {
        "amb@world_human_musician@guitar@male@idle_a",
        "idle_b",
        "Guitar Electric",
        options = {
            propModel = "prop_el_guitar_01",
            propBone = 0x60F2,
            propPlacement = {vec3(-0.1, 0.31, 0.1), vec3(0.0, 20.0, 150.0)},
            moving = true,
            loop = true
        }
    },
    ["guitarelectric2"] = {
        "amb@world_human_musician@guitar@male@idle_a",
        "idle_b",
        "Guitar Electric 2",
        options = {
            propModel = "prop_el_guitar_03",
            propBone = 0x60F2,
            propPlacement = {vec3(-0.1, 0.31, 0.1), vec3(0.0, 20.0, 150.0)},
            moving = true,
            loop = true
        }
    },
    ["book"] = {
        "cellphone@",
        "cellphone_text_read_base",
        "Book",
        options = {
            propModel = "prop_novel_01",
            propBone = 0x188E,
            propPlacement = {vec3(0.15, 0.03, -0.065), vec3(0.0, 180.0, 90.0)},
            moving = true,
            loop = true
        }
    },
    ["bouquet"] = {
        "impexp_int-0",
        "mp_m_waremech_01_dual-0",
        "Bouquet",
        options = {
            propModel = "prop_snow_flower_02",
            propBone = 0x60F1,
            propPlacement = {vec3(-0.29, 0.40, -0.02), vec3(-90.0, -90.0, 0.0)},
            moving = true,
            loop = true
        }
    },
    ["teddy"] = {
        "impexp_int-0",
        "mp_m_waremech_01_dual-0",
        "Teddy",
        options = {
            propModel = "v_ilev_mr_rasberryclean",
            propBone = 0x60F1,
            propPlacement = {vec3(-0.20, 0.46, -0.016), vec3(-180.0, -90.0, 0.0)},
            moving = true,
            loop = true
        }
    },
    ["backpack"] = {
        "move_p_m_zero_rucksack",
        "idle",
        "Backpack",
        options = {
            propModel = "p_michael_backpack_s",
            propBone = 0x60F2,
            propPlacement = {vec3(0.07, -0.11, -0.05), vec3(0.0, 90.0, 175.0)},
            moving = true,
            loop = true
        }
    },
    ["clipboard"] = {
        "missfam4",
        "base",
        "Clipboard",
        options = {
            propModel = "p_amb_clipboard_01",
            propBone = 0x8CBD,
            propPlacement = {vec3(0.16, 0.08, 0.1), vec3(-130.0, -50.0, 0.0)},
            moving = true,
            loop = true
        }
    },
    ["map"] = {
        "amb@world_human_tourist_map@male@base",
        "base",
        "Map",
        options = {
            propModel = "prop_tourist_map_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            moving = true,
            loop = true
        }
    },
    ["beg"] = {
        "amb@world_human_bum_freeway@male@base",
        "base",
        "Beg",
        options = {
            propModel = "prop_beggers_sign_03",
            propBone = 0xE5F4,
            propPlacement = {vec3(0.19, 0.18, 0.0), vec3(5.0, 0.0, 40.0)},
            loop = true,
            moving = true
        }
    },
    ["makeitrain"] = {
        "anim@mp_player_intupperraining_cash",
        "idle_a",
        "Make It Rain",
        options = {
            propModel = "prop_anim_cash_pile_01",
            propBone = 0xEB95,
            propPlacement = {vec3(0), vec3(180.0, 0.0, 70.0)},
            moving = true,
            loop = true,
            ptfxAsset = "scr_xs_celebration",
            ptfxName = "scr_xs_money_rain",
            ptfxPlacement = {vec3(0.0, 0.0, -0.09), vec3(-80.0, 0.0, 0.0), 1.0},
            ptfxInfo = "makeitrain",
            ptfxWait = 500
        }
    },
    ["camera"] = {
        "amb@world_human_paparazzi@male@base",
        "base",
        "Camera",
        options = {
            propModel = "prop_pap_camera_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {vec3(0), vec3(0), 1.0},
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["champagnespray"] = {
        "anim@mp_player_intupperspray_champagne",
        "idle_a",
        "Champagne Spray",
        options = {
            propModel = "ba_prop_battle_champ_open",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            moving = true,
            loop = true,
            ptfxAsset = "scr_ba_club",
            ptfxName = "scr_ba_club_champagne_spray",
            ptfxPlacement = {vec3(0), vec3(0)},
            ptfxInfo = "spraychamp",
            ptfxWait = 500
        }
    },
    ["brief3"] = {
        "missheistdocksprep1hold_cellphone",
        "static",
        "Brief 3",
        options = {
            propModel = "prop_ld_case_01",
            propBone = 0xDEAD,
            propPlacement = {vec3(0.10, 0.0, 0.0), vec3(0.0, 280.0, 53.0)},
            loop = true,
            moving = true
        }
    },
    ["tablet"] = {
        "amb@world_human_tourist_map@male@base",
        "base",
        "Tablet",
        options = {
            propModel = "prop_cs_tablet",
            propBone = 0x6F06,
            propPlacement = {vec3(0.0, -0.03, 0.0), vec3(20.0, -90.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tablet2"] = {
        "amb@code_human_in_bus_passenger_idles@female@tablet@idle_a",
        "idle_a",
        "Tablet 2",
        options = {
            propModel = "prop_cs_tablet",
            propBone = 0x6F06,
            propPlacement = {vec3(-0.05, 0.0, 0.0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["phonecall"] = {
        "cellphone@",
        "cellphone_call_listen_base",
        "Phone Call",
        options = {
            propModel = "prop_npc_phone_02",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true
        }
    },
    ["phone"] = {
        "cellphone@",
        "cellphone_text_read_base",
        "Phone",
        options = {
            propModel = "prop_npc_phone_02",
            propBone = 0x6F06,
            propPlacement = {vec3(0), vec3(0)},
            loop = true,
            moving = true,
            preset = "phone"
        }
    },
    ["clean"] = {
        "timetable@floyd@clean_kitchen@base",
        "base",
        "Clean",
        options = {
            propModel = "prop_sponge_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.0, 0.0, -0.01), vec3(90.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["clean2"] = {
        "amb@world_human_maid_clean@",
        "base",
        "Clean 2",
        options = {
            propModel = "prop_sponge_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.0, 0.0, -0.01), vec3(90.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["selfiev2"] = {
        "anim@peace_selfie",
        "peace_clip",
        "Peace SelfieV2",
        options = {
            propModel = "prop_npc_phone_02",
            propBone = 0x6F06,
            propPlacement = {vec3(0.1, -0.01, -0.05), vec3(0, 60, 160)},
            loop = true,
            moving = false
        }
    },
    ["selfiev4"] = {
        "anim@female_selfie_1st_01",
        "f_selfie_1st_01_clip",
        "Peace SelfieV3",
        options = {
            propModel = "prop_npc_phone_02",
            propBone = 0x6F06,
            propPlacement = {vec3(0.09, 0.08, -0.05), vec3(-120, -90, 360)},
            loop = true,
            moving = false
        }
    },
    ["bskballdunckclip"] = {
        "anim@male_bskball_dunk",
        "bskball_dunk_clip",
        "Basket Ball Dunk Clip",
        options = {
            propModel = "prop_bskball_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.1, 0.02, -0.12), vec3(-120, -90, 360)},
            loop = true,
            moving = false
        }
    },
    ["photoposeclip"] = {
        "anim@male_bskball_photo_pose",
        "photo_pose_clip",
        "Photo Pose Clip",
        options = {
            propModel = "prop_bskball_01",
            propBone = 0x6F06,
            propPlacement = {vec3(-0.65, 0.35, 0.3), vec3(-90, 90, 190)},
            loop = true,
            moving = true
        }
    },
    ["bskballholdclip"] = {
        "anim@male_bskball_hold",
        "bskball_hold_clip",
        "Basket Hold Clip",
        options = {
            propModel = "prop_bskball_01",
            propBone = 0x6F06,
            propPlacement = {vec3(0.06, 0.02, -0.12), vec3(-100, 90, 120)},
            loop = true,
            moving = true
        }
    },
    ["jdgrave"] = {
        "anim@amb@drug_field_workers@rake@male_a@base",
        "base",
        "Digging Grave  ",
        options = {
            moving = false,
            loop = true,
            propModel = "prop_tool_shovel006",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.1, -0.6), vec3(0.0, 0.0, 180.0)}
        }
    },
    ["jmleaning"] = {
        "amb@world_human_leaning@male@wall@back@mobile@base",
        "base",
        "Mobile Leaning · Male  ",
        options = {
            moving = false,
            loop = true,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)}
        }
    },
    ["jreadmessages"] = {
        "anim@amb@carmeet@take_photos@male_a@base",
        "base",
        "Read Messages · Male  ",
        options = {
            moving = false,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            preset = "phone"
        }
    },
    ["jreadmessages2"] = {
        "anim@amb@carmeet@take_photos@female_b@base",
        "base",
        "Read Messages 2 · Female  ",
        options = {
            moving = false,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            preset = "phone"
        }
    },
    ["jtextingmale"] = {
        "amb@world_human_stand_mobile_fat@male@text@base",
        "base",
        "Texting · Male  ",
        options = {
            moving = true,
            loop = true,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            preset = "phone"
        }
    },
    ["jselfiewc"] = {
        "cellphone@self@franklin@",
        "west_coast",
        "Selfie West Coast ",
        options = {
            moving = false,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["jleaningwallback"] = {
        "anim@amb@casino@peds@",
        "amb_world_human_leaning_male_wall_back_mobile_idle_a",
        "Leaning Wall Back · Male",
        options = {
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["jselfie3"] = {
        "cellphone@self@michael@",
        "finger_point",
        "Selfie Finger ",
        options = {
            moving = false,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["jselfie4"] = {
        "cellphone@self@franklin@",
        "chest_bump",
        "Selfie Chest Bump ",
        options = {
            moving = false,
            propModel = "prop_amb_phone",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["protest"] = {
        "rcmnigel1d",
        "base_club_shoulder",
        "protest",
        options = {
            propModel = "prop_cs_protest_sign_01",
            propBone = 57005,
            propPlacement = {vec3(0.1820, 0.2400, 0.0600), vec3(-69.3774235, 5.9142048, -13.9572354)},
            loop = true,
            moving = true
        }
    },
    ["binoculars"] = {
        "amb@world_human_binoculars@male@idle_b",
        "idle_f",
        "Binoculars",
        options = {
            propModel = "prop_binoc_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["binoculars2"] = {
        "amb@world_human_binoculars@male@idle_a",
        "idle_c",
        "Binoculars 2",
        options = {
            propModel = "prop_binoc_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tennisplay"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Tennis Play",
        options = {
            propModel = "prop_tennis_bag_01",
            propBone = 57005,
            propPlacement = {vec3(0.27, 0.0, 0.0), vec3(91.0, 0.0, -82.9999951)},
            secondPropModel = "prop_tennis_rack_01",
            secondPropBone = 60309,
            secondPropPlacement = {vec3(0.0800, 0.0300, 0.0), vec3(-130.2907295, 3.8782324, 6.58822)},
            loop = true,
            moving = true
        }
    },
    ["weights"] = {
        "amb@world_human_muscle_free_weights@male@barbell@base",
        "base",
        "Weights",
        options = {
            propModel = "prop_curl_bar_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["weights2"] = {
        "amb@world_human_muscle_free_weights@male@barbell@idle_a",
        "idle_d",
        "Weights 2",
        options = {
            propModel = "prop_curl_bar_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["fuel"] = {
        "weapons@misc@jerrycan@",
        "fire",
        "fuel",
        options = {
            propModel = "w_am_jerrycan",
            propBone = 57005,
            propPlacement = {vec3(0.1800, 0.1300, -0.2400), vec3(-165.8693883, -11.2122753, -32.9453021)},
            loop = true,
            moving = true
        }
    },
    ["fuelcarry"] = {
        "weapons@misc@jerrycan@franklin",
        "idle",
        "Fuel Carry",
        options = {
            group = "carry",
            propModel = "w_am_jerrycan",
            propBone = 28422,
            propPlacement = {vec3(0.26, 0.050, 0.0300), vec3(80.0, 180.0, 79.99)},
            loop = true,
            moving = true
        }
    },
    ["ssign"] = {
        "rcmnigel1d",
        "base_club_shoulder",
        "Steal Stop Sign ",
        options = {
            propModel = "prop_sign_road_01a",
            propBone = 60309,
            propPlacement = {vec3(-0.1390, -0.9870, 0.4300), vec3(-67.3315314, 145.0627869, -4.4318885)},
            loop = true,
            moving = true
        }
    },
    ["conehead"] = {
        "move_m@drunk@verydrunk_idles@",
        "fidget_07",
        "Cone Head ",
        options = {
            propModel = "prop_roadcone02b",
            propBone = 31086,
            propPlacement = {vec3(0.0500, 0.0200, -0.000), vec3(30.0000004, 90.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray",
        options = {
            group = "carry",
            propModel = "prop_food_bs_tray_03",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.0400, -0.1390), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray2"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 2",
        options = {
            group = "carry",
            propModel = "prop_food_bs_tray_02",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.0400, -0.1390), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray3"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 3",
        options = {
            group = "carry",
            propModel = "prop_food_cb_tray_02",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.0400, -0.1390), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray4"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 4",
        options = {
            group = "carry",
            propModel = "prop_food_tray_02",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.0400, -0.1390), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray5"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 5",
        options = {
            group = "carry",
            propModel = "prop_food_tray_03",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.0400, -0.1390), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray6"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 6",
        options = {
            group = "carry",
            propModel = "prop_food_bs_tray_02",
            propBone = 57005,
            propPlacement = {vec3(0.2500, 0.1000, 0.0700), vec3(-110.5483936, 73.3529273, -16.338362)},
            secondPropModel = "prop_food_bs_tray_03",
            secondPropBone = 18905,
            secondPropPlacement = {vec3(0.2200, 0.1300, -0.1000), vec3(-127.7725487, 110.2074758, -3.5886263)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray7"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 7",
        options = {
            group = "carry",
            propModel = "prop_food_cb_tray_02",
            propBone = 57005,
            propPlacement = {vec3(0.2500, 0.1000, 0.0700), vec3(-110.5483936, 73.3529273, -16.338362)},
            secondPropModel = "prop_food_cb_tray_02",
            secondPropBone = 18905,
            secondPropPlacement = {vec3(0.2200, 0.1300, -0.1000), vec3(-127.7725487, 110.2074758, -3.5886263)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodtray8"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Food Tray 8",
        options = {
            group = "carry",
            propModel = "prop_food_tray_02",
            propBone = 57005,
            propPlacement = {vec3(0.2500, 0.1000, 0.0700), vec3(-110.5483936, 73.3529273, -16.338362)},
            secondPropModel = "prop_food_tray_03",
            secondPropBone = 18905,
            secondPropPlacement = {vec3(0.2200, 0.1300, -0.1000), vec3(-127.7725487, 110.2074758, -3.5886263)},
            loop = true,
            moving = true
        }
    },
    ["carrypizza"] = {
        "anim@heists@box_carry@",
        "idle",
        "Carry Pizza Box",
        options = {
            group = "carry",
            propModel = "prop_pizza_box_02",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.1000, -0.1590), vec3(20.0000007, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodbag"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Carry Food Bag",
        options = {
            group = "carry",
            propModel = "prop_food_bs_bag_01",
            propBone = 57005,
            propPlacement = {vec3(0.3800, 0.0, -0.0300), vec3(0.0017365, -79.9999997, 110.0651988)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodbag2"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Carry Food Bag 2",
        options = {
            group = "carry",
            propModel = "prop_food_cb_bag_01",
            propBone = 57005,
            propPlacement = {vec3(0.3800, 0.0, -0.0300), vec3(0.0017365, -79.9999997, 110.0651988)},
            loop = true,
            moving = true
        }
    },
    ["carryfoodbag3"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Carry Food Bag 3",
        options = {
            group = "carry",
            propModel = "prop_food_bag1",
            propBone = 57005,
            propPlacement = {vec3(0.3800, 0.0, -0.0300), vec3(0.0017365, -79.9999997, 110.0651988)},
            loop = true,
            moving = true
        }
    },
    ["tag"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@male@",
        "shake_can_male",
        "Tagging Shake Can Male",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tag2"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@heeled@",
        "shake_can_female",
        "Tagging Shake Can Female",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tag3"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@male@",
        "spray_can_var_01_male",
        "Tagging Male 1",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tag4"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@male@",
        "spray_can_var_02_male",
        "Tagging Male 2",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tag5"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@heeled@",
        "spray_can_var_01_female",
        "Tagging Female 1",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["tag6"] = {
        "anim@scripted@freemode@postertag@graffiti_spray@heeled@",
        "spray_can_var_02_female",
        "Tagging Female 2",
        options = {
            group = "gang",
            propModel = "prop_cs_spray_can",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0700), vec3(0.0017365, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["beans"] = {
        "anim@scripted@island@special_peds@pavel@hs4_pavel_ig5_caviar_p1",
        "base_idle",
        "Beans",
        options = {
            propModel = "h4_prop_h4_caviar_tin_01a",
            propBone = 60309,
            propPlacement = {vec3(0.0, 0.0, -0.0300), vec3(0.0, 0.0, 0.0)},
            secondPropModel = "h4_prop_h4_caviar_spoon_01a",
            secondPropBone = 28422,
            secondPropPlacement = {vec3(0.0, 0.0400, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["newscam"] = {
        "missfinale_c2mcs_1",
        "fin_c2_mcs_1_camman",
        "News Camera",
        options = {
            propModel = "prop_v_cam_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0300, 0.0100), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["newsmic"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "News Microphone",
        options = {
            propModel = "p_ing_microphonel_01",
            propBone = 4154,
            propPlacement = {vec3(-0.0, -0.0200, 0.1100), vec3(0.0, 0.0, 60.0)},
            loop = true,
            moving = true
        }
    },
    ["skymic"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Sky9 Microphone",
        options = {
            propModel = "p_ing_microphonel_02",
            propBone = 4154,
            propPlacement = {vec3(-0.0, -0.0200, 0.1100), vec3(0.0, 0.0, 60.0)},
            loop = true,
            moving = true
        }
    },
    ["pericomic"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Perico Microphone",
        options = {
            propModel = "p_ing_microphonel_03",
            propBone = 4154,
            propPlacement = {vec3(-0.0, -0.0200, 0.1100), vec3(0.0, 0.0, 60.0)},
            loop = true,
            moving = true
        }
    },
    ["newsmic2"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Hold a microphone 2",
        options = {
            propModel = "prop_microphone_02",
            propBone = 18905,
            propPlacement = {vec3(0.11, 0.03, 0.03), vec3(-100.0, 0.0, -10.0)},
            moving = true,
            loop = true
        }
    },
    ["newsbmic"] = {
        "missfra1",
        "mcs2_crew_idle_m_boom",
        "News Boom Microphone",
        options = {
            propModel = "prop_v_bmike_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["bbqf"] = {
        "amb@prop_human_bbq@male@idle_a",
        "idle_b",
        "BBQ (Female)",
        options = {
            propModel = "prop_fish_slice_01",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["pump"] = {
        "missfbi4prepp1",
        "idle",
        "Pumpkin",
        options = {
            propModel = "prop_veg_crop_03_pump",
            propBone = 28422,
            propPlacement = {vec3(0.0200, 0.0600, -0.1200), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["pump2"] = {
        "anim@heists@box_carry@",
        "idle",
        "Pumpkin 2",
        options = {
            propModel = "prop_veg_crop_03_pump",
            propBone = 28422,
            propPlacement = {vec3(0.0100, -0.16000, -0.2100), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["mop"] = {
        "missfbi4prepp1",
        "idle",
        "Mop",
        options = {
            propModel = "prop_cs_mop_s",
            propBone = 28422,
            propPlacement = {vec3(-0.0200, -0.0600, -0.2000), vec3(-13.377, 10.3568, 17.9681)},
            loop = true,
            moving = true
        }
    },
    ["mop6"] = {
        "move_mop",
        "idle_scrub_small_player",
        "Mop 2",
        options = {
            propModel = "prop_cs_mop_s",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.1200), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["rake"] = {
        "anim@amb@drug_field_workers@rake@male_a@base",
        "base",
        "Rake",
        options = {
            propModel = "prop_tool_rake",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["rake2"] = {
        "anim@amb@drug_field_workers@rake@male_a@idles",
        "idle_b",
        "Rake 2",
        options = {
            propModel = "prop_tool_rake",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["rake3"] = {
        "anim@amb@drug_field_workers@rake@male_b@base",
        "base",
        "Rake 3",
        options = {
            propModel = "prop_tool_rake",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["rake4"] = {
        "anim@amb@drug_field_workers@rake@male_b@idles",
        "idle_d",
        "Rake 4",
        options = {
            propModel = "prop_tool_rake",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["broom"] = {
        "anim@amb@drug_field_workers@rake@male_a@base",
        "base",
        "Broom",
        options = {
            propModel = "prop_tool_broom",
            propBone = 28422,
            propPlacement = {vec3(-0.0100, 0.0400, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["broom2"] = {
        "anim@amb@drug_field_workers@rake@male_a@idles",
        "idle_b",
        "Broom 2",
        options = {
            propModel = "prop_tool_broom",
            propBone = 28422,
            propPlacement = {vec3(-0.0100, 0.0400, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["broom3"] = {
        "anim@amb@drug_field_workers@rake@male_b@base",
        "base",
        "Broom 3",
        options = {
            propModel = "prop_tool_broom",
            propBone = 28422,
            propPlacement = {vec3(-0.0100, 0.0400, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["broom4"] = {
        "anim@amb@drug_field_workers@rake@male_b@idles",
        "idle_d",
        "Broom 4",
        options = {
            propModel = "prop_tool_broom",
            propBone = 28422,
            propPlacement = {vec3(-0.0100, 0.0400, -0.0300), vec3(0.0, 0.0, 0.0)},
            loop = true
        }
    },
    ["champw"] = {
        "anim@move_f@waitress",
        "idle",
        "Champagne Waiter",
        options = {
            propModel = "vw_prop_vw_tray_01a",
            propBone = 28422,
            propPlacement = {vec3(0.0, 0.0, 0.0100), vec3(0.0, 0.0, 0.0)},
            secondPropModel = "prop_champ_cool",
            secondPropBone = 28422,
            secondPropPlacement = {vec3(0.0, 0.0, 0.010), vec3(0.0, 0.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["shit"] = {
        "missfbi3ig_0",
        "shit_loop_trev",
        "Shit",
        options = {
            propModel = "prop_toilet_roll_01",
            propBone = 28422,
            propPlacement = {vec3(0.0700, -0.02000, -0.2100), vec3(0.0, 0.0, 0.0)},
            secondPropModel = "prop_big_shit_01",
            secondPropBone = 0,
            secondPropPlacement = {vec3(-0.0100, 0.0600, -0.1550), vec3(101.3015175, 7.3512213, -29.2665794)},
            loop = true,
            moving = false
        }
    },
    ["gift"] = {
        "bz@give_love@anim",
        "bz_give",
        "Gift",
        options = {
            propModel = "bzzz_prop_gift_orange",
            propBone = 57005,
            propPlacement = {
                0.15,
                -0.03,
                -0.14,
                -77.0,
                -120.0,
                40.0
            },
            moving = true
        }
    },
    ["gift2"] = {
        "bz@give_love@anim",
        "bz_give",
        "Gift 2",
        options = {
            propModel = "bzzz_prop_gift_purple",
            propBone = 57005,
            propPlacement = {
                0.15,
                -0.03,
                -0.14,
                -77.0,
                -120.0,
                40.0
            },
            moving = true
        }
    },
    ["cake"] = {
        "anim@heists@box_carry@",
        "idle",
        "Birthday Cake",
        options = {
            propModel = "bzzz_prop_cake_birthday_001",
            propBone = 18905,
            propPlacement = {
                0.33,
                0.09,
                0.2,
                -128.0,
                -245.0,
                2.0
            },
            moving = true
        }
    },
    ["cake2"] = {
        "anim@heists@box_carry@",
        "idle",
        "Baby Cake",
        options = {
            propModel = "bzzz_prop_cake_baby_001",
            propBone = 18905,
            propPlacement = {
                0.33,
                0.09,
                0.2,
                -94.0,
                -162.0,
                -44.0
            },
            moving = true
        }
    },
    ["cake3"] = {
        "anim@heists@box_carry@",
        "idle",
        "Casino Cake",
        options = {
            propModel = "bzzz_prop_cake_casino001",
            propBone = 18905,
            propPlacement = {
                0.33,
                0.09,
                0.2,
                -54.0,
                -72.0,
                -6.0
            },
            moving = true
        }
    },
    ["cake4"] = {
        "anim@heists@box_carry@",
        "idle",
        "Love Cake",
        options = {
            propModel = "bzzz_prop_cake_love_001",
            propBone = 18905,
            propPlacement = {
                0.28,
                0.06,
                0.2,
                -54.0,
                -72.0,
                -6.0
            },
            moving = true
        }
    },
    ["cakew"] = {
        "anim@move_f@waitress",
        "idle",
        "Cake Waiter - Birthday",
        options = {
            propModel = "bzzz_prop_cake_birthday_001",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0100,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["cakew2"] = {
        "anim@move_f@waitress",
        "idle",
        "Cake Waiter - Baby",
        options = {
            propModel = "bzzz_prop_cake_baby_001",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0100,
                0.0,
                0.0,
                80.0
            },
            loop = true,
            moving = true
        }
    },
    ["cakew3"] = {
        "anim@move_f@waitress",
        "idle",
        "Cake Waiter - Casino",
        options = {
            propModel = "bzzz_prop_cake_casino001",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0100,
                0.0,
                0.0,
                -160.0
            },
            loop = true,
            moving = true
        }
    },
    ["cakew4"] = {
        "anim@move_f@waitress",
        "idle",
        "Cake Waiter - Love",
        options = {
            propModel = "bzzz_prop_cake_love_001",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0100,
                0.0,
                0.0,
                180.0
            },
            loop = true,
            moving = true
        }
    },
    ["weights3"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_004",
        "Weights 3 - Pose",
        options = {
            propModel = "prop_barbell_01",
            propBone = 28422,
            propPlacement = {vec3(0.0660, 0.0100, -0.0300), vec3(90.0, 90.0, -79.9999)},
            loop = true
        }
    },
    ["weights4"] = {
        "frabi@malepose@solo@firstsport",
        "pose_sport_003",
        "Weights 4 - Pose",
        options = {
            propModel = "prop_barbell_01",
            propBone = 60309,
            propPlacement = {vec3(0.0520, -0.0010, 0.0131), vec3(21.5428, 70.2098, 74.5019)},
            secondPropModel = "prop_barbell_01",
            secondPropBone = 28422,
            secondPropPlacement = {vec3(0.0660, 0.0100, -0.0300), vec3(90.0, 90.0, -79.9999)},
            loop = true
        }
    },
    ["weights5"] = {
        "frabi@femalepose@solo@firstsport",
        "fem_pose_sport_001",
        "Weights 5 - Female Pose",
        options = {
            propModel = "v_res_tre_weight",
            propBone = 28422,
            propPlacement = {vec3(0.0580, -0.0060, 0.0300), vec3(-11.8498, 170.2644, 7.8352)},
            secondPropModel = "v_res_tre_weight",
            secondPropBone = 60309,
            secondPropPlacement = {vec3(0.0880, 0.0, 0.0590), vec3(-29.1132, -128.5627, 13.7517)},
            loop = true
        }
    },
    ["weights6"] = {
        "frabi@femalepose@solo@firstsport",
        "fem_pose_sport_002",
        "Weights 6 - Female Pose 2",
        options = {
            propModel = "v_res_tre_weight",
            propBone = 28422,
            propPlacement = {vec3(0.0700, 0.0400, -0.0600), vec3(24.5966, 6.4814, -13.9845)},
            secondPropModel = "v_res_tre_weight",
            secondPropBone = 60309,
            secondPropPlacement = {vec3(0.0550, -0.0070, -0.0309), vec3(-20.5854, -15.0123, 0.5710)},
            loop = true,
            moving = false
        }
    },
    ["weights7"] = {
        "frabi@femalepose@solo@firstsport",
        "fem_pose_sport_003",
        "Weights 7 - Female Pose 3",
        options = {
            propModel = "prop_freeweight_01",
            propBone = 28422,
            propPlacement = {vec3(0.0500, 0.0100, -0.0200), vec3(88.6283, -51.8805, 54.3903)},
            Loop = true,
            moving = false
        }
    },
    ["umbrella2"] = {
        "rcmnigel1d",
        "base_club_shoulder",
        "Umbrella 2",
        options = {
            propModel = "p_amb_brolly_01",
            propBone = 28422,
            propPlacement = {
                0.0700,
                0.0100,
                0.1100,
                2.3402393,
                -150.9605721,
                57.3374916
            },
            loop = true,
            moving = true
        }
    },
    ["dollar"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Dollar",
        options = {
            propModel = "p_banknote_onedollar_s",
            propBone = 60309,
            propPlacement = {
                -0.0020,
                -0.0030,
                0.0320,
                82.2434,
                -106.9746,
                1.3733
            },
            loop = true,
            moving = true
        }
    },
    ["fishing1"] = {
        "amb@world_human_stand_fishing@idle_a",
        "idle_a",
        "Fishing 1",
        options = {
            propModel = "prop_fishing_rod_01",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = false
        }
    },
    ["fishing2"] = {
        "amb@world_human_stand_fishing@idle_a",
        "idle_b",
        "Fishing 2",
        options = {
            propModel = "prop_fishing_rod_01",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = false
        }
    },
    ["fishing3"] = {
        "amb@world_human_stand_fishing@idle_a",
        "idle_c",
        "Fishing 3",
        options = {
            propModel = "prop_fishing_rod_01",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = false
        }
    },
    ["boombox"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Boombox",
        options = {
            propModel = "prop_boombox_01",
            propBone = 57005,
            propPlacement = {
                0.27,
                0.0,
                0.0,
                0.0,
                263.0,
                58.0
            },
            loop = true,
            moving = true
        }
    },
    ["boombox2"] = {
        "molly@boombox1",
        "boombox1_clip",
        "Boombox 2",
        options = {
            propModel = "prop_cs_sol_glasses",
            propBone = 31086,
            propPlacement = {
                0.0440,
                0.0740,
                0.0,
                -160.9843,
                -88.7288,
                -0.6197
            },
            secondPropModel = "prop_ghettoblast_02",
            secondPropBone = 10706,
            secondPropPlacement = {
                -0.2310,
                -0.0770,
                0.2410,
                -179.7256,
                176.7406,
                23.0190
            },
            loop = true,
            moving = true
        }
    },
    ["toolbox"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Toolbox",
        options = {
            propModel = "prop_tool_box_04",
            propBone = 28422,
            propPlacement = {
                0.3960,
                0.0410,
                -0.0030,
                -90.0,
                0.0,
                90.00
            },
            loop = true,
            moving = true
        }
    },
    ["toolbox2"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Toolbox 2",
        options = {
            propModel = "imp_prop_tool_box_01a",
            propBone = 28422,
            propPlacement = {
                0.3700,
                0.0200,
                0.0,
                90.0,
                0.0,
                -90.00
            },
            loop = true,
            moving = true
        }
    },
    ["gbag"] = {
        "missfbi4prepp1",
        "_idle_garbage_man",
        "Garbage Bag",
        options = {
            propModel = "prop_cs_street_binbag_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0400,
                -0.0200,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beerbox"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Beer Box 1",
        options = {
            group = "carry",
            propModel = "v_ret_ml_beerdus",
            propBone = 57005,
            propPlacement = {
                0.22,
                0.0,
                0.0,
                0.0,
                266.0,
                48.0
            },
            loop = true,
            moving = true
        }
    },
    ["beerbox2"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Beer Box 2",
        options = {
            group = "carry",
            propModel = "v_ret_ml_beeram",
            propBone = 57005,
            propPlacement = {
                0.22,
                0.0,
                0.0,
                0.0,
                266.0,
                48.0
            },
            loop = true,
            moving = true
        }
    },
    ["beerbox3"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Beer Box 3",
        options = {
            group = "carry",
            propModel = "v_ret_ml_beerpride",
            propBone = 57005,
            propPlacement = {
                0.22,
                0.0,
                0.0,
                0.0,
                266.0,
                48.0
            },
            loop = true,
            moving = true
        }
    },
    ["beerbox4"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Beer Box 4",
        options = {
            group = "carry",
            propModel = "v_ret_ml_beerbar",
            propBone = 57005,
            propPlacement = {
                0.22,
                0.0,
                0.0,
                0.0,
                266.0,
                60.0
            },
            loop = true,
            moving = true
        }
    },
    ["whiskeyb"] = {
        "amb@world_human_drinking@beer@male@idle_a",
        "idle_a",
        "Whiskey Bottle",
        options = {
            propModel = "ba_prop_battle_whiskey_bottle_2_s",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.05,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beer2"] = {
        "amb@world_human_drinking@beer@male@idle_a",
        "idle_c",
        "Beer 2",
        options = {
            propModel = "prop_amb_beer_bottle",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.06,
                0.0,
                15.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beer3"] = {
        "amb@world_human_drinking@beer@male@idle_a",
        "idle_a",
        "Beer 3",
        options = {
            propModel = "p_cs_bottle_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beer4"] = {
        "amb@world_human_drinking@beer@male@idle_a",
        "idle_b",
        "Beer 4 - Pour One Out For The Homies",
        options = {
            propModel = "p_cs_bottle_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = false,
            moving = true
        }
    },
    ["beer5"] = {
        "amb@world_human_drinking@beer@male@idle_a",
        "idle_c",
        "Beer 5",
        options = {
            propModel = "p_cs_bottle_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beerf"] = {
        "amb@world_human_drinking@beer@female@idle_a",
        "idle_a",
        "Beer Female",
        options = {
            propModel = "prop_amb_beer_bottle",
            propBone = 28422,
            propPlacement = {
                0.0,
                -0.0,
                0.05,
                15.0,
                15.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beercan"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Beer Can",
        options = {
            propModel = "v_res_tt_can01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                80.0
            },
            loop = true,
            moving = true
        }
    },
    ["beercan2"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Beer Can 2",
        options = {
            propModel = "v_res_tt_can02",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                -150.0
            },
            loop = true,
            moving = true
        }
    },
    ["beercan3"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Beer Can 3",
        options = {
            propModel = "h4_prop_h4_can_beer_01a",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.0700,
                0.0,
                0.0,
                90.0
            },
            loop = true,
            moving = true
        }
    },
    ["wine2"] = {
        "amb@world_human_drinking@beer@female@idle_a",
        "idle_e",
        "Wine 2 - Bottle",
        options = {
            propModel = "prop_wine_rose",
            propBone = 28422,
            propPlacement = {
                -0.0,
                0.04,
                -0.19,
                10.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["apple"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Apple",
        options = {
            propModel = "sf_prop_sf_apple_01b",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0150,
                -0.0200,
                -124.6964,
                -166.5760,
                8.4572
            },
            moving = true
        }
    },
    ["taco"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Taco",
        options = {
            propModel = "prop_taco_01",
            propBone = 60309,
            propPlacement = {
                -0.0170,
                0.0070,
                -0.0210,
                107.9846,
                -105.0251,
                55.7779
            },
            moving = true
        }
    },
    ["hotdog"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Hotdog",
        options = {
            propModel = "prop_cs_hotdog_02",
            propBone = 60309,
            propPlacement = {
                -0.0300,
                0.0100,
                -0.0100,
                95.1071,
                94.7001,
                -66.9179
            },
            moving = true
        }
    },
    ["bagel"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Bagel",
        options = {
            propModel = "p_ing_bagel_01",
            propBone = 18905,
            propPlacement = {
                0.14,
                0.05,
                0.03,
                145.3975,
                -53.8984,
                4.8412
            },
            moving = true
        }
    },
    ["donut2"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Donut Chocolate",
        options = {
            propModel = "bzzz_foodpack_donut002",
            propBone = 60309,
            propPlacement = {
                0.0,
                -0.0300,
                -0.0100,
                10.0,
                0.0,
                -1.0000
            },
            moving = true
        }
    },
    ["donut3"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Donut Raspberry",
        options = {
            propModel = "bzzz_foodpack_donut001",
            propBone = 60309,
            propPlacement = {
                0.0,
                -0.0300,
                -0.0100,
                10.0,
                0.0,
                -1.0000
            },
            moving = true
        }
    },
    ["desert"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Eat dessert",
        options = {
            propModel = "bzzz_food_dessert_a",
            propBone = 18905,
            propPlacement = {
                0.15,
                0.03,
                0.03,
                -42.0,
                -36.0,
                0.0
            },
            moving = true
        }
    },
    ["croissant"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Croissant",
        options = {
            propModel = "bzzz_foodpack_croissant001",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0,
                -0.0100,
                0.0,
                0.0,
                90.0000
            },
            moving = true
        }
    },
    ["gingerbread"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Xmas Gingerbread Man",
        options = {
            propModel = "bzzz_food_xmas_gingerbread_a",
            propBone = 18905,
            propPlacement = {
                0.16,
                0.04,
                0.03,
                18.0,
                164.0,
                -5.0
            },
            moving = true
        }
    },
    ["candycane"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Xmas Candy Cane - Red",
        options = {
            propModel = "bzzz_food_xmas_lollipop_a",
            propBone = 18905,
            propPlacement = {
                0.16,
                0.02,
                0.03,
                -73.0,
                146.0,
                -5.0
            },
            moving = true
        }
    },
    ["macaroon"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Macaroon",
        options = {
            propModel = "bzzz_food_xmas_macaroon_a",
            propBone = 18905,
            propPlacement = {
                0.15,
                0.07,
                0.0,
                38.0,
                7.0,
                7.0
            },
            moving = true
        }
    },
    ["pizzaslice"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Pizza Slice - Jalapeño And Peperoni",
        options = {
            propModel = "knjgh_pizzaslice1",
            propBone = 60309,
            propPlacement = {
                0.0500,
                -0.0200,
                -0.0200,
                73.6928,
                -66.7427,
                68.3677
            },
            moving = true
        }
    },
    ["burgerpose"] = {
        "brugershot_dark_fixed@dark",
        "brugershot_dark_fixed_clip",
        "Burger - Pose",
        options = {
            propModel = "prop_cs_burger_01",
            propBone = 60309,
            propPlacement = {
                0.0460,
                0.0140,
                0.0460,
                3.4346,
                20.1823,
                -10.000
            },
            secondPropModel = "ba_prop_battle_sports_helmet",
            secondPropBone = 28422,
            secondPropPlacement = {
                0.0400,
                -0.0100,
                -0.2000,
                176.3835,
                -169.3724,
                19.6834
            },
            loop = true,
            moving = true
        }
    },
    ["soda2"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Soda 2 - Sprunk Can",
        options = {
            propModel = "ng_proc_sodacan_01b",
            propBone = 28422,
            propPlacement = {
                0.0050,
                -0.0010,
                -0.0800,
                0.0,
                0.0,
                160.0
            },
            loop = true,
            moving = true
        }
    },
    ["soda3"] = {
        "amb@code_human_wander_drinking@male@base",
        "static",
        "Soda 3 - P's & Q's Cup",
        options = {
            propModel = "v_ret_fh_bscup",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0400,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["soda4"] = {
        "amb@code_human_wander_drinking@male@base",
        "static",
        "Soda 4 - Burger Shot Cup",
        options = {
            propModel = "prop_cs_bs_cup",
            propBone = 28422,
            propPlacement = {
                0.0060,
                0.0010,
                0.0,
                0.0,
                0.0,
                -150.0
            },
            loop = true,
            moving = true
        }
    },
    ["soda9"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Soda 9 - Orange Flavoured Can",
        options = {
            propModel = "prop_orang_can_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                130.0
            },
            loop = true,
            moving = true
        }
    },
    ["edrink"] = {
        "mp_player_intdrink",
        "loop_bottle",
        "Energy Drink - Bottle",
        options = {
            propModel = "prop_energy_drink",
            propBone = 60309,
            propPlacement = {
                0.0080,
                0.0010,
                0.0160,
                3.5690,
                4.6611,
                -49.9065
            },
            moving = true,
            loop = true
        }
    },
    ["edrink2"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Energy Drink - Can",
        options = {
            propModel = "sf_prop_sf_can_01a",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                -110.0
            },
            moving = true,
            loop = true
        }
    },
    ["edrink3"] = {
        "amb@world_human_drinking@coffee@male@idle_a",
        "idle_c",
        "Energy Drink - XXL Can",
        options = {
            propModel = "sf_p_sf_grass_gls_s_01a",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                -0.1400,
                0.0,
                0.0,
                9.0000
            },
            moving = true,
            loop = true
        }
    },
    ["water"] = {
        "mp_player_intdrink",
        "loop_bottle",
        "Water Bottle",
        options = {
            propModel = "vw_prop_casino_water_bottle_01a",
            propBone = 60309,
            propPlacement = {
                0.0080,
                0.0,
                -0.0500,
                0.0,
                0.0,
                -40.0000
            },
            moving = true,
            loop = true
        }
    },
    ["candy"] = {
        "mp_player_inteat@pnq",
        "loop",
        "Candy",
        options = {
            propModel = "prop_candy_pqs",
            propBone = 60309,
            propPlacement = {
                -0.0300,
                0.0180,
                0.0,
                180.0,
                180.0,
                -88.099
            },
            moving = true
        }
    },
    ["lollipop1"] = {
        "mp_player_inteat@burger",
        "mp_player_int_eat_burger",
        "Lollipop Spiral Red",
        options = {
            propModel = "natty_lollipop_spiral01",
            propBone = 60309,
            propPlacement = {
                -0.0100,
                0.0200,
                -0.0100,
                -175.1935,
                97.6975,
                20.9598
            },
            moving = true
        }
    },
    ["lollipop2a"] = {
        "anim@heists@humane_labs@finale@keycards",
        "ped_a_enter_loop",
        "Lollipop Spin Red",
        options = {
            propModel = "natty_lollipop_spin01",
            propBone = 60309,
            propPlacement = {
                -0.0300,
                -0.0500,
                0.0500,
                112.4227,
                -128.8559,
                15.6107
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Case Carry",
        options = {
            group = "carry",
            propModel = "sf_prop_sf_guitar_case_01a",
            propBone = 28422,
            propPlacement = {
                0.2800,
                -0.2000,
                -0.0600,
                0.0,
                0.0,
                15.0000
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry2"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Accoustic",
        options = {
            group = "carry",
            propModel = "prop_acc_guitar_01",
            propBone = 28422,
            propPlacement = {
                0.1500,
                -0.1400,
                -0.0200,
                -101.5083,
                5.7251,
                29.4987
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry5"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Electric",
        options = {
            group = "carry",
            propModel = "prop_el_guitar_01",
            propBone = 28422,
            propPlacement = {
                0.1100,
                -0.1200,
                -0.0500,
                -80.0,
                0.0,
                21.9999
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry6"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Electric 2",
        options = {
            group = "carry",
            propModel = "prop_el_guitar_02",
            propBone = 28422,
            propPlacement = {
                0.1100,
                -0.1200,
                -0.0500,
                -80.0,
                0.0,
                21.9999
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry7"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Electric 3",
        options = {
            group = "carry",
            propModel = "prop_el_guitar_03",
            propBone = 28422,
            propPlacement = {
                0.1100,
                -0.1200,
                -0.0500,
                -80.0,
                0.0,
                21.9999
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry8"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Electric 4",
        options = {
            group = "carry",
            propModel = "vw_prop_casino_art_guitar_01a",
            propBone = 28422,
            propPlacement = {
                0.1100,
                -0.1200,
                -0.0500,
                -80.0,
                0.0,
                21.9999
            },
            loop = true,
            moving = true
        }
    },
    ["guitarcarry9"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guitar Carry Electric 5",
        options = {
            group = "carry",
            propModel = "sf_prop_sf_el_guitar_02a",
            propBone = 28422,
            propPlacement = {
                0.1100,
                -0.1200,
                -0.0500,
                -80.0,
                0.0,
                21.9999
            },
            loop = true,
            moving = true
        }
    },
    ["bookb"] = {
        "holding_book_1@dark",
        "holding_book_1_clip",
        "Book 2",
        options = {
            propModel = "prop_cs_book_01",
            propBone = 57005,
            propPlacement = {
                0.0900,
                0.0900,
                -0.0400,
                80.1585,
                158.5623,
                24.7080
            },
            loop = true,
            moving = true
        }
    },
    ["bookc"] = {
        "holding_book_2@dark",
        "holding_book_2_clip",
        "Book 3",
        options = {
            propModel = "prop_michael_backpack",
            propBone = 40269,
            propPlacement = {
                0.0300,
                -0.1600,
                -0.0900,
                -170.7740,
                112.8415,
                -20.0836
            },
            secondPropModel = "prop_cs_book_01",
            secondPropBone = 18905,
            secondPropPlacement = {
                0.0400,
                0.0400,
                0.0300,
                -69.0815,
                176.3905,
                19.3724
            },
            loop = true,
            moving = true
        }
    },
    ["bookd"] = {
        "holding_book_3@dark",
        "holding_book_3_clip",
        "Book 4",
        options = {
            propModel = "prop_cs_stock_book",
            propBone = 18905,
            propPlacement = {
                0.0700,
                0.0400,
                0.0700,
                0.0,
                0.0,
                -15.0000
            },
            loop = true,
            moving = true
        }
    },
    ["booke"] = {
        "holding_book_4@dark",
        "holding_book_4_clip",
        "Book 5",
        options = {
            propModel = "prop_cs_stock_book",
            propBone = 57005,
            propPlacement = {
                0.0100,
                0.0100,
                -0.0600,
                15.1511,
                3.1232,
                -21.2448
            },
            loop = true,
            moving = true
        }
    },
    ["bookf"] = {
        "holding_book_5@dark",
        "holding_book_5_clip",
        "Book 6",
        options = {
            propModel = "v_ilev_mp_bedsidebook",
            propBone = 18905,
            propPlacement = {
                0.2100,
                0.0600,
                0.0400,
                170.6161,
                -14.2960,
                28.8727
            },
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["map2"] = {
        "amb@code_human_in_bus_passenger_idles@female@tablet@idle_a",
        "idle_a",
        "Map 2",
        options = {
            propModel = "prop_tourist_map_01",
            propBone = 28422,
            propPlacement = {
                -0.05,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beg2"] = {
        "amb@world_human_bum_freeway@male@base",
        "base",
        "Beg 2",
        options = {
            propModel = "prop_beggers_sign_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beg3"] = {
        "amb@world_human_bum_freeway@male@base",
        "base",
        "Beg 3",
        options = {
            propModel = "prop_beggers_sign_02",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0800,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["beg4"] = {
        "amb@world_human_bum_freeway@male@base",
        "base",
        "Beg 4",
        options = {
            propModel = "prop_beggers_sign_04",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0800,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["newspaper"] = {
        "amb@world_human_clipboard@male@idle_a",
        "idle_a",
        "Newspaper",
        options = {
            propModel = "prop_cliff_paper",
            propBone = 60309,
            propPlacement = {
                0.0970,
                -0.0280,
                -0.0170,
                107.4008,
                3.2712,
                -10.5080
            },
            moving = true,
            loop = true
        }
    },
    ["newspaper2"] = {
        "amb@world_human_clipboard@male@idle_a",
        "idle_a",
        "Newspaper 2",
        options = {
            propModel = "ng_proc_paper_news_quik",
            propBone = 60309,
            propPlacement = {
                0.1590,
                0.0290,
                -0.0100,
                90.9998,
                0.0087,
                0.5000
            },
            moving = true,
            loop = true
        }
    },
    ["newspaper3"] = {
        "amb@world_human_clipboard@male@idle_a",
        "idle_a",
        "Newspaper 3",
        options = {
            propModel = "ng_proc_paper_news_rag",
            propBone = 60309,
            propPlacement = {
                0.1760,
                -0.00070,
                0.0200,
                99.8306,
                3.2841,
                -4.7185
            },
            moving = true,
            loop = true
        }
    },
    ["pornmag"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine",
        options = {
            propModel = "prop_porn_mag_02",
            propBone = 60309,
            propPlacement = {
                0.1000,
                -0.0360,
                -0.0300,
                -86.9096,
                179.2527,
                13.8804
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag2"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 2",
        options = {
            propModel = "prop_cs_magazine",
            propBone = 60309,
            propPlacement = {
                0.0800,
                -0.0490,
                -0.0500,
                87.9369,
                -0.4292,
                -14.3925
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag3"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 3",
        options = {
            propModel = "prop_porn_mag_03",
            propBone = 60309,
            propPlacement = {
                0.1000,
                -0.0700,
                -0.0200,
                -90.0,
                -180.0,
                22.7007
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag4"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 4",
        options = {
            propModel = "v_res_tt_pornmag01",
            propBone = 60309,
            propPlacement = {
                -0.0200,
                -0.0300,
                0.0,
                88.9862,
                0.2032,
                -20.0016
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag5"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 5",
        options = {
            propModel = "v_res_tt_pornmag02",
            propBone = 60309,
            propPlacement = {
                -0.0200,
                -0.0300,
                0.0,
                88.9862,
                0.2032,
                -20.0016
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag6"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 6",
        options = {
            propModel = "v_res_tt_pornmag03",
            propBone = 60309,
            propPlacement = {
                -0.0200,
                -0.0300,
                0.0,
                88.9862,
                0.2032,
                -20.0016
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["pornmag7"] = {
        "amb@world_human_clipboard@male@base",
        "base",
        "Porn Magazine 7",
        options = {
            propModel = "v_res_tt_pornmag04",
            propBone = 60309,
            propPlacement = {
                -0.0200,
                -0.0300,
                0.0,
                88.9862,
                0.2032,
                -20.0016
            },
            moving = true,
            loop = true
        },
        AdultAnimation = true
    },
    ["camera2"] = {
        "amb@world_human_paparazzi@male@base",
        "base",
        "Camera 2",
        options = {
            propModel = "prop_pap_camera_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["camera3"] = {
        "cellphone@female",
        "cellphone_text_read_base_cover_low",
        "Camera 3",
        options = {
            propModel = "prop_ing_camera_01",
            propBone = 28422,
            propPlacement = {
                0.0100,
                -0.0300,
                0.0520,
                -172.0487,
                -163.9389,
                -29.0221
            },
            loop = false,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["camera4"] = {
        "chocoholic@single110a",
        "single110a_clip",
        "Camera 4",
        options = {
            propModel = "prop_ing_camera_01",
            propBone = 28422,
            propPlacement = {
                0.0710,
                0.0150,
                -0.0420,
                -68.3220,
                99.6144,
                2.9027
            },
            loop = false,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["camera5"] = {
        "chocoholic@single110b",
        "single110b_clip",
        "Camera 5",
        options = {
            propModel = "prop_ing_camera_01",
            propBone = 60309,
            propPlacement = {
                0.0980,
                0.0560,
                0.1330,
                -15.8221,
                107.0825,
                -16.0159
            },
            loop = false,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["camera6"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Camera 6 - Carry News Camera",
        options = {
            group = "carry",
            propModel = "prop_v_cam_01",
            propBone = 28422,
            propPlacement = {
                0.2100,
                0.0300,
                -0.0100,
                90.0,
                176.0,
                79.9999
            },
            loop = false,
            moving = true
        }
    },
    ["brief"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Briefcase",
        options = {
            propModel = "prop_ld_case_01",
            propBone = 57005,
            propPlacement = {
                0.12,
                0.0,
                0.0,
                0.0,
                255.0,
                80.0
            },
            loop = true,
            moving = true
        }
    },
    ["brief2"] = {
        "missheistdocksprep1hold_cellphone",
        "static",
        "Briefcase 2",
        options = {
            propModel = "prop_ld_case_01",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.0,
                0.0,
                0.0,
                280.0,
                53.0
            },
            loop = true,
            moving = true
        }
    },
    ["guncase"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Guncase",
        options = {
            propModel = "prop_gun_case_01",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.02,
                -0.02,
                40.0,
                145.0,
                115.0
            },
            loop = true,
            moving = true
        }
    },
    ["wt"] = {
        "cellphone@",
        "cellphone_text_read_base",
        "Walkie Talkie",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["wt2"] = {
        "anim@radio_pose_3",
        "radio_holding_gun",
        "Walkie Talkie 2",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 60309,
            propPlacement = {
                0.0750,
                0.0470,
                0.0110,
                -97.9442,
                3.7058,
                -23.2367
            },
            loop = true,
            preset = "radio"
        }
    },
    ["wt3"] = {
        "anim@radio_left",
        "radio_left_clip",
        "Walkie Talkie 3 Left",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 60309,
            propPlacement = {
                0.0750,
                0.0470,
                0.0110,
                -97.9442,
                3.7058,
                -23.2367
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["wt4"] = {
        "anim@male@holding_radio",
        "holding_radio_clip",
        "Walkie Talkie 4",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 28422,
            propPlacement = {
                0.0750,
                0.0230,
                -0.0230,
                -90.0,
                0.0,
                -59.9999
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["hitchhike"] = {
        "random@hitch_lift",
        "idle_f",
        "Hitchhike",
        options = {
            propModel = "w_am_jerrycan",
            propBone = 18905,
            propPlacement = {
                0.32,
                -0.0100,
                0.0,
                -162.423,
                74.83,
                58.79
            },
            secondPropModel = "prop_michael_backpack",
            secondPropBone = 40269,
            secondPropPlacement = {
                -0.07,
                -0.21,
                -0.11,
                -144.93,
                117.358,
                -6.16
            },
            loop = true,
            moving = true
        }
    },
    ["dinner"] = {
        "anim@scripted@island@special_peds@pavel@hs4_pavel_ig5_caviar_p1",
        "base_idle",
        "Dinner",
        options = {
            propModel = "prop_cs_plate_01",
            propBone = 60309,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            secondPropModel = "h4_prop_h4_caviar_spoon_01a",
            secondPropBone = 28422,
            secondPropPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true
        }
    },
    ["microck"] = {
        "lunyx@mic@p1",
        "mic@p1",
        "Microphone Rock",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 28422,
            propPlacement = {
                0.0300,
                0.0200,
                -0.0300,
                162.9608,
                -91.1712,
                -3.8249
            },
            loop = true,
            moving = true
        }
    },
    ["microckb"] = {
        "lunyx@mic@p2",
        "mic@p2",
        "Microphone Rock 2",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 60309,
            propPlacement = {
                0.0350,
                0.0180,
                0.0290,
                -180.0,
                -13.0,
                0.0000
            },
            loop = true,
            moving = true
        }
    },
    ["microckc"] = {
        "lunyx@mic@p3",
        "mic@p3",
        "Microphone Rock 3",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 28422,
            propPlacement = {
                0.0300,
                0.0200,
                -0.0300,
                162.9608,
                -91.1712,
                -3.8249
            },
            loop = true,
            moving = true
        }
    },
    ["microckd"] = {
        "lunyx@mic@p4",
        "mic@p4",
        "Microphone Rock 4",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 28422,
            propPlacement = {
                0.0300,
                0.0200,
                -0.0300,
                162.9608,
                -91.1712,
                -3.8249
            },
            loop = true,
            moving = true
        }
    },
    ["microcke"] = {
        "lunyx@mic@p5",
        "mic@p5",
        "Microphone Rock 5",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 60309,
            propPlacement = {
                0.0370,
                0.0130,
                0.0150,
                -173.6259,
                -93.5253,
                4.6450
            },
            loop = true,
            moving = true
        }
    },
    ["microckf"] = {
        "lunyx@mic@p6",
        "mic@p6",
        "Microphone Rock 6",
        options = {
            propModel = "v_ilev_fos_mic",
            propBone = 28422,
            propPlacement = {
                -0.4410,
                -1.0600,
                -0.4800,
                -57.7266,
                51.8164,
                3.0976
            },
            loop = true,
            moving = true
        }
    },
    ["microckg"] = {
        "lunyx@mic@p7",
        "mic@p7",
        "Microphone Rock 7",
        options = {
            propModel = "v_ilev_fos_mic",
            propBone = 28422,
            propPlacement = {
                -0.8210,
                -0.0900,
                -1.1900,
                -2.5478,
                36.3684,
                -11.7503
            },
            loop = true,
            moving = true
        }
    },
    ["microckh"] = {
        "lunyx@mic@p8",
        "mic@p8",
        "Microphone Rock 8",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 60309,
            propPlacement = {
                0.0370,
                0.0130,
                0.0150,
                -173.6259,
                -93.5253,
                4.6450
            },
            loop = true,
            moving = true
        }
    },
    ["microcki"] = {
        "lunyx@mic@p9",
        "mic@p9",
        "Microphone Rock 9",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 28422,
            propPlacement = {
                0.0300,
                0.0200,
                -0.0300,
                162.9608,
                -91.1712,
                -3.8249
            },
            loop = true,
            moving = true
        }
    },
    ["microckj"] = {
        "lunyx@mic@p10",
        "mic@p10",
        "Microphone Rock 10",
        options = {
            propModel = "sf_prop_sf_mic_01a",
            propBone = 28422,
            propPlacement = {
                0.0300,
                0.0200,
                -0.0300,
                162.9608,
                -91.1712,
                -3.8249
            },
            loop = true,
            moving = true
        }
    },
    ["leafblower2"] = {
        "amb@world_human_gardener_leaf_blower@base",
        "base",
        "Leaf Blower",
        options = {
            propModel = "prop_leaf_blower_01",
            propBone = 28422,
            propPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0
            },
            loop = true,
            moving = true,
            ptfxAsset = "scr_armenian3",
            ptfxName = "ent_anim_leaf_blower",
            ptfxPlacement = {
                1.0,
                0.0,
                -0.25,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "useleafblower",
            ptfxWait = 2000,
            ptfxCanHold = true
        }
    },
    ["pump3"] = {
        "missfbi4prepp1",
        "idle",
        "Pumpkin 3",
        options = {
            propModel = "reh_prop_reh_lantern_pk_01a",
            propBone = 28422,
            propPlacement = {
                0.0010,
                0.0660,
                -0.0120,
                171.9169,
                179.8707,
                -39.9860
            },
            loop = true,
            moving = true
        }
    },
    ["pump4"] = {
        "missfbi4prepp1",
        "idle",
        "Pumpkin 4",
        options = {
            propModel = "reh_prop_reh_lantern_pk_01b",
            propBone = 28422,
            propPlacement = {
                0.0010,
                0.0660,
                -0.0120,
                171.9169,
                179.8707,
                -39.9860
            },
            loop = true,
            moving = true
        }
    },
    ["pump5"] = {
        "missfbi4prepp1",
        "idle",
        "Pumpkin 5",
        options = {
            propModel = "reh_prop_reh_lantern_pk_01c",
            propBone = 28422,
            propPlacement = {
                0.0010,
                0.0660,
                -0.0120,
                171.9169,
                179.8707,
                -39.9860
            },
            loop = true,
            moving = true
        }
    },
    ["shit2"] = {
        "missfbi3ig_0",
        "nill",
        "Shit While Walking",
        options = {
            propModel = "prop_toilet_roll_01",
            propBone = 28422,
            propPlacement = {
                0.0700,
                -0.02000,
                -0.2100,
                0,
                0,
                0.0,
                0.0
            },
            loop = true,
            moving = true,
            ptfxAsset = "scr_amb_chop",
            ptfxName = "ent_anim_dog_poo",
            ptfxNoPropModel = true,
            ptfxBone = 11816,
            ptfxPlacement = {
                0.0,
                0.0,
                -0.1,
                0.0,
                0.0,
                0.0,
                1.4
            },
            ptfxInfo = "poop",
            ptfxWait = 0,
            ptfxCanHold = true
        }
    },
    ["cameraphotography"] = {
        "mrwitt@photographic_journey_f",
        "mrwitt",
        "Camera Photography",
        options = {
            propModel = "prop_pap_camera_01",
            propBone = 26613,
            propPlacement = {
                0.0280,
                -0.1350,
                0.1120,
                -86.9428843,
                157.9882355,
                80.8053557
            },
            loop = true,
            moving = true,
            ptfxAsset = "scr_bike_business",
            ptfxName = "scr_bike_cfid_camera_flash",
            ptfxPlacement = {
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                0.0,
                1.0
            },
            ptfxInfo = "camera",
            ptfxWait = 200
        }
    },
    ["axe"] = {
        "rcmnigel1d",
        "base_club_shoulder",
        "Axe",
        options = {
            propModel = "prop_tool_fireaxe",
            propBone = 18905,
            propPlacement = {
                0.0800,
                -0.2090,
                0.0900,
                -82.6677,
                -141.2988,
                12.3308
            },
            loop = true,
            moving = true
        }
    },
    ["axe2"] = {
        "melee@large_wpn@streamed_core",
        "ground_attack_on_spot",
        "Axe - Ground Impact",
        options = {
            propModel = "prop_tool_fireaxe",
            propBone = 57005,
            propPlacement = {
                0.0160,
                -0.3140,
                -0.0860,
                -97.1455,
                165.0749,
                13.9114
            },
            loop = true,
            moving = false
        }
    },
    ["axe3"] = {
        "rcmnigel1d",
        "base_club_shoulder",
        "Axe - Pickaxe",
        options = {
            propModel = "prop_tool_pickaxe",
            propBone = 57005,
            propPlacement = {
                0.0400,
                -0.2550,
                -0.1380,
                -109.0238,
                163.6144,
                20.6091
            },
            loop = true,
            moving = true
        }
    },
    ["axe4"] = {
        "melee@large_wpn@streamed_core",
        "ground_attack_on_spot",
        "Axe - Pickaxe Ground Impact",
        options = {
            propModel = "prop_tool_pickaxe",
            propBone = 57005,
            propPlacement = {
                0.08,
                -0.4,
                -0.10,
                80.0,
                -20.0,
                175.0
            },
            loop = true,
            moving = false
        }
    },
    ["medbox"] = {
        "move_weapon@jerrycan@generic",
        "idle",
        "Medic Box",
        options = {
            group = "carry",
            propModel = "xm_prop_smug_crate_s_medical",
            propBone = 28422,
            propPlacement = {
                0.2500,
                0.0200,
                -0.0100,
                90.0,
                0.0,
                -81.9999
            },
            loop = true,
            moving = true
        }
    },
    ["old2"] = {
        "zimmerframe_walk@dark",
        "zimmerframe_walk_clip",
        "Old Man Zimmerframe",
        options = {
            propModel = "v_res_d_zimmerframe",
            propBone = 28252,
            propPlacement = {
                0.9500,
                -0.6640,
                -0.5470,
                -122.4053,
                85.0955,
                23.1787
            },
            loop = true,
            moving = true
        }
    },
    ["airportbag3"] = {
        "chocoholic@single63",
        "single63_clip",
        "Airport Bag 3 - Pose",
        options = {
            propModel = "prop_suitcase_03",
            propBone = 58869,
            propPlacement = {
                0.2100,
                0.4100,
                -0.3600,
                56.9074,
                -6.1917,
                -24.3334
            },
            loop = true
        }
    },
    ["megaphone3"] = {
        "anim@rifle_megaphone",
        "rifle_holding_megaphone",
        "Megaphone 3",
        options = {
            propModel = "prop_megaphone_01",
            propBone = 60309,
            propPlacement = {
                0.0480,
                0.0190,
                0.0160,
                -94.8944,
                -2.3093,
                -10.9030
            },
            loop = true,
            moving = true
        }
    },
    ["gamer2"] = {
        "lay_controller@dark",
        "lay_controller_clip",
        "Gamer Laying On Stomach",
        options = {
            propModel = "prop_controller_01",
            propBone = 18905,
            propPlacement = {
                0.1350,
                0.0360,
                0.0950,
                -180.0,
                -72.9699,
                0.0000
            },
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["study"] = {
        "study_pc_finally_fixed@dark",
        "study_pc_finally_fixed_clip",
        "Study",
        options = {
            propModel = "xm_prop_x17_laptop_lester_01",
            propBone = 28422,
            propPlacement = {
                0.1650,
                0.1010,
                -0.1470,
                -159.2533,
                -145.7418,
                -79.5760
            },
            loop = true,
            exitEmote = "getup",
            exitEmoteType = "Exits"
        }
    },
    ["skatekneel"] = {
        "drx@skateboard3",
        "drx",
        "Skateboard Kneeling - Male",
        options = {
            propModel = "taymckenzienz_skateboard02",
            propBone = 64064,
            propPlacement = {
                0.2000,
                -0.0600,
                0.0,
                -61.0100,
                4.4024,
                -16.913
            },
            loop = true,
            moving = false
        }
    },
    ["skatekneel2"] = {
        "drx@skateboard3",
        "drx",
        "Skateboard Kneeling 2 - Female",
        options = {
            propModel = "taymckenzienz_skateboard01",
            propBone = 64064,
            propPlacement = {
                0.2000,
                -0.0600,
                0.0,
                -61.0100,
                4.4024,
                -16.913
            },
            loop = true,
            moving = false
        }
    },
    ["skatehold6"] = {
        "chocoholic@skate4",
        "skate4_clip",
        "Skateboard - Hold Male 3",
        options = {
            propModel = "taymckenzienz_skateboard02",
            propBone = 28422,
            propPlacement = {
                0.2780,
                -0.0200,
                -0.0700,
                -180.0,
                28.0,
                0.0
            },
            loop = true,
            moving = false
        }
    },
    ["skatehold7"] = {
        "drx@skateboard2",
        "drx",
        "Skateboard - Hold Male DRX",
        options = {
            propModel = "taymckenzienz_skateboard02",
            propBone = 64080,
            propPlacement = {
                0.2670,
                -0.0060,
                0.0560,
                -0.2472,
                -13.1506,
                -33.6511
            },
            loop = true,
            moving = true
        }
    },
    ["skatehold8"] = {
        "drx@skateboard2",
        "drx",
        "Skateboard - Hold Female DRX",
        options = {
            propModel = "taymckenzienz_skateboard01",
            propBone = 64080,
            propPlacement = {
                0.2670,
                -0.0060,
                0.0560,
                -0.2472,
                -13.1506,
                -33.6511
            },
            loop = true,
            moving = true
        }
    },
    ["poolcue"] = {
        "pool_pack_1@dark",
        "pool_pack_1_clip",
        "Play Pool",
        options = {
            propModel = "prop_pool_cue",
            propBone = 57005,
            propPlacement = {
                0.0900,
                0.2000,
                0.0800,
                -61.4338,
                -7.2194,
                3.1642
            },
            loop = true,
            moving = true
        }
    },
    ["poolcue2"] = {
        "pool_pack_2@dark",
        "pool_pack_2_clip",
        "Play Pool 2 (Pose)",
        options = {
            propModel = "prop_pool_cue",
            propBone = 57005,
            propPlacement = {
                0.1200,
                -0.5200,
                -0.1200,
                -78.0400,
                -1.4526,
                1.8479
            },
            loop = true,
            moving = false
        }
    },
    ["poolcue3"] = {
        "pool_pack_3@dark",
        "pool_pack_3_clip",
        "Play Pool 3 (Pose)",
        options = {
            propModel = "prop_pool_cue",
            propBone = 57005,
            propPlacement = {
                0.1200,
                -0.3500,
                -0.0200,
                -90.0,
                0.0,
                0.0
            },
            loop = true,
            moving = false
        }
    },
    ["poolcue4"] = {
        "pool_pack_4@dark",
        "pool_pack_4_clip",
        "Play Pool 4 (Pose)",
        options = {
            propModel = "prop_pool_cue",
            propBone = 61163,
            propPlacement = {
                0.2600,
                -0.1600,
                -0.3100,
                -31.8144,
                14.4214,
                -13.2854
            },
            loop = true,
            moving = false
        }
    },
    ["poolcue5"] = {
        "pool_pack_5@dark",
        "pool_pack_5_clip",
        "Play Pool 5",
        options = {
            propModel = "prop_pool_cue",
            propBone = 57005,
            propPlacement = {
                0.0700,
                0.5500,
                0.1000,
                -76.6157,
                -9.5838,
                2.9748
            },
            loop = true,
            moving = true
        }
    },
    ["businessbag"] = {
        "mrwitt@dark_appearance_with_bag_male",
        "mrwitt",
        "Business Bag",
        options = {
            propModel = "prop_med_bag_01b",
            propBone = 60309,
            propPlacement = {
                0.3050,
                0.0200,
                0.0790,
                43.8282,
                -54.1834,
                -88.4424
            },
            loop = true,
            moving = true
        }
    },
    ["squatcash"] = {
        "mrwitt@checked_shirt_squat_male",
        "mrwitt",
        "Squat Cash - Pose",
        options = {
            propModel = "prop_cash_pile_02",
            propBone = 28422,
            propPlacement = {
                0.0880,
                0.0440,
                0.0030,
                149.6422,
                -164.7312,
                25.2203
            },
            loop = true,
            moving = false
        }
    },
    ["raiseglass"] = {
        "chocoholic@duo32",
        "duo32_clip",
        "Raise Your Glass",
        options = {
            propModel = "p_champ_flute_s",
            propBone = 64065,
            propPlacement = {
                0.0140,
                0.0310,
                -0.0990,
                0.0,
                0.0,
                0.0000
            },
            loop = true,
            moving = true
        }
    },
    ["raiseglass2"] = {
        "chocoholic@duo34",
        "duo34_clip",
        "Raise Your Glass 2",
        options = {
            propModel = "p_champ_flute_s",
            propBone = 64065,
            propPlacement = {
                0.0260,
                0.0190,
                -0.1280,
                -14.9999,
                0.0,
                -2.9999
            },
            loop = true,
            moving = true
        }
    },

    ["psixa"] = {
        "pazeee@sixa@animations",
        "pazeee@sixa@clip",
        "Six Homeless 1",
        options = {
            propModel = "v_ret_gc_cup",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.04,
                -0.04,
                -60.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixb"] = {
        "pazeee@sixb@animations",
        "pazeee@sixb@clip",
        "Six Homeless 2",
        options = {
            propModel = "v_ret_gc_cup",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.04,
                -0.04,
                -60.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixc"] = {
        "pazeee@sixc@animations",
        "pazeee@sixc@clip",
        "Six Homeless 3",
        options = {
            propModel = "v_ret_gc_cup",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.04,
                -0.04,
                -60.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixd"] = {
        "pazeee@sixd@animations",
        "pazeee@sixd@clip",
        "Six Homeless 4",
        options = {
            propModel = "v_ret_gc_cup",
            propBone = 18905,
            propPlacement = {
                0.110,
                0.04,
                0.04,
                -115.4,
                -16.012,
                -37.158,
            },
            loop = true
        }
    },
    ["psixe"] = {
        "pazeee@sixe@animations",
        "pazeee@sixe@clip",
        "Six Homeless 5",
        options = {
            propModel = "v_ret_gc_cup",
            propBone = 52301,
            propPlacement = {
                0.330,
                0.060,
                -0.560,
                -90.0,
                0.0,
                20.0,
            },
            loop = true
        }
    },
    ["psixh"] = {
        "pazeee@sixh@animations",
        "pazeee@sixh@clip",
        "Six Watch Phone 1",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.150,
                0.06,
                -0.05,
                -176.3,
                -10.6,
                19.6,
            },
            loop = true
        }
    },
    ["psixi"] = {
        "pazeee@sixi@animations",
        "pazeee@sixi@clip",
        "Six Watch Phone 2 Shock",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.130,
                0.04,
                -0.08,
                -176.3,
                -10.6,
                19.6,
            },
            loop = true
        }
    },
    ["psixk"] = {
        "pazeee@sixk@animations",
        "pazeee@sixk@clip",
        "Six Watch Phone 4 Tiktok",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.150,
                0.069,
                -0.0240,
                -126.4,
                -112.6,
                20.3,
            },
            loop = true
        }
    },
    ["psixl"] = {
        "pazeee@sixl@animations",
        "pazeee@sixl@clip",
        "Six Trash / Garbage Collector 1",
        options = {
            propModel = "a3d_grabber",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.01,
                -0.01,
                -113.3,
                -153.4,
                14.6,
            },
            secondPropModel = 'a3d_trashbag',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.0100,
                0.2500,
                0.160,
                -5.0,
                -120.3,
                -8.6,
            },
            loop = true
        }
    },
    ["psixm"] = {
        "pazeee@sixm@animations",
        "pazeee@sixm@clip",
        "Six Trash / Garbage Collector 2",
        options = {
            propModel = "a3d_grabber",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.01,
                -0.01,
                -113.3,
                -153.4,
                14.6,
            },
            secondPropModel = 'a3d_trashbag',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.100,
                0.100,
                0.260,
                0.0,
                -90.0,
                -90.0,
            },
            loop = true
        }
    },
    ["psixn"] = {
        "pazeee@sixn@animations",
        "pazeee@sixn@clip",
        "Six Trash / Garbage Collector 3",
        options = {
            propModel = "a3d_grabber",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.01,
                -0.01,
                -113.3,
                -153.4,
                14.6,
            },
            secondPropModel = 'a3d_trashbag',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.3100,
                -0.0700,
                -0.090,
                -5.24,
                -148.0,
                52.0,
            },
            loop = true
        }
    },
    ["psixo"] = {
        "pazeee@sixo@animations",
        "pazeee@sixo@clip",
        "Six Trash / Garbage Collector 4",
        options = {
            propModel = "a3d_grabber",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.01,
                -0.01,
                -113.3,
                -153.4,
                14.6,
            },
            secondPropModel = 'a3d_trashbag',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.100,
                0.200,
                0.240,
                0.0,
                -90.0,
                -90.0,
            },
            loop = true
        }
    },
    ["psixp"] = {
        "pazeee@sixp@animations",
        "pazeee@sixp@clip",
        "Six Phone Take Photo Video 1",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.130,
                0.07,
                -0.02,
                -119.5,
                -103.6,
                -3.7,
            },
            loop = true
        }
    },
    ["psixq"] = {
        "pazeee@sixq@animations",
        "pazeee@sixq@clip",
        "Six Phone Take Photo Video 2",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.130,
                0.07,
                -0.02,
                -119.5,
                -103.6,
                -3.7,
            },
            loop = true
        }
    },
    ["psixr"] = {
        "pazeee@sixr@animations",
        "pazeee@sixr@clip",
        "Six Phone Take Photo Video 3",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.130,
                0.11,
                -0.05,
                -102.7,
                -39.4,
                -5.4,
            },
            loop = true
        }
    },
    ["psixs"] = {
        "pazeee@sixs@animations",
        "pazeee@sixs@clip",
        "Six Phone Take Photo Video 4",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.140,
                0.06,
                -0.06,
                -129.8,
                -31.4,
                -19.3,
            },
            secondPropModel = 'prop_player_phone_02',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.120,
                0.060,
                0.040,
                -72.8,
                -162.8,
                32.2,
            },
            loop = true
        }
    },
    ["psixt"] = {
        "pazeee@sixt@animations",
        "pazeee@sixt@clip",
        "Six Phone Take Photo Video 5",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.1280,
                0.06,
                -0.03,
                -139.2,
                -111.6,
                -5.4,
            },
            loop = true
        }
    },
    ["psixu"] = {
        "pazeee@sixu@animations",
        "pazeee@sixu@clip",
        "Six Phone Take Photo Video 6",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.120,
                0.08,
                -0.06,
                -113.3,
                -26.5,
                -14.66,
            },
            loop = true
        }
    },
    ["psixv"] = {
        "pazeee@sixv@animations",
        "pazeee@sixv@clip",
        "Six Phone Take Photo Video 7",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 18905,
            propPlacement = {
                0.140,
                0.05,
                0.02,
                -83.16,
                -5.31,
                -20.2,
            },
            loop = true
        }
    },
    ["psixw"] = {
        "pazeee@sixw@animations",
        "pazeee@sixw@clip",
        "Six Phone Take Photo Video 8 Move",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.07,
                -0.02,
                -144.9,
                -117.3,
                6.1,
            },
            loop = true,
			moving = true
        }
    },
    ["psixx"] = {
        "pazeee@sixx@animations",
        "pazeee@sixx@clip",
        "Six Phone Take Photo Video 9 Lay",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.07,
                -0.02,
                -144.9,
                -117.3,
                6.1,
            },
            loop = true
        }
    },
    ["psixzc"] = {
        "pazeee@sixzc@animations",
        "pazeee@sixzc@clip",
        "Six Carry Box 1 Move",
        options = {
            group = "carry",
            propModel = "hei_prop_heist_wooden_box",
            propBone = 57005,
            propPlacement = {
                0.180,
                -0.120,
                -0.350,
                -70.07,
                -6.79,
                8.8,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzh"] = {
        "pazeee@sixzh@animations",
        "pazeee@sixzh@clip",
        "Six Carry Box 6 Move",
        options = {
            group = "carry",
            propModel = "hei_prop_heist_wooden_box",
            propBone = 57005,
            propPlacement = {
                0.210,
                0.270,
                -0.28,
                9.9,
                0.0,
                -30.0,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzi"] = {
        "pazeee@sixzi@animations",
        "pazeee@sixzi@clip",
        "Six Carry Big Box 7 Move",
        options = {
            group = "carry",
            propModel = "prop_box_wood06a",
            propBone = 24818,
            propPlacement = {
                -0.310,
                -0.50,
                0.0,
                10.0,
                90.0,
                0.0,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzj"] = {
        "pazeee@sixzj@animations",
        "pazeee@sixzj@clip",
        "Six Carry Big Box 8 Move",
        options = {
            group = "carry",
            propModel = "prop_box_wood08a",
            propBone = 24818,
            propPlacement = {
                0.150,
                -0.150,
                0.0,
                79.9,
                -90.0,
                0.0,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzk"] = {
        "pazeee@sixzk@animations",
        "pazeee@sixzk@clip",
        "Six Gym Barbell 1",
        options = {
            propModel = "prop_barbell_02",
            propBone = 18905,
            propPlacement = {
                0.120,
                0.20,
                -0.02,
                -14.35,
                40.54,
                75.98,
            },
            secondPropModel = 'prop_muscle_bench_03',
            secondPropBone = 52301,
            secondPropPlacement = {
                -0.690,
                0.420,
                0.110,
                -107.4,
                118.4,
                -9.84,
            },
            loop = true
        }
    },
    ["psixzl"] = {
        "pazeee@sixzl@animations",
        "pazeee@sixzl@clip",
        "Six Gym Barbell 2",
        options = {
            propModel = "prop_barbell_02",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.060,
                0.0,
                25.5,
                -27.2,
                67.7,
            },
            secondPropModel = 'prop_muscle_bench_01',
            secondPropBone = 52301,
            secondPropPlacement = {
                -0.590,
                -0.050,
                0.0,
                -108.8,
                108.8,
                -6.7,
            },
            loop = true
        }
    },
    ["psixzm"] = {
        "pazeee@sixzm@animations",
        "pazeee@sixzm@clip",
        "Six Gym Barbell 3",
        options = {
            propModel = "prop_barbell_02",
            propBone = 18905,
            propPlacement = {
                0.080,
                0.0,
                0.03,
                25.5,
                -27.2,
                67.7,
            },
            secondPropModel = 'prop_muscle_bench_01',
            secondPropBone = 52301,
            secondPropPlacement = {
                -0.480,
                -0.030,
                0.360,
                -100.3,
                148.4,
                -17.2,
            },
            loop = true
        }
    },
    ["psixzn"] = {
        "pazeee@sixzn@animations",
        "pazeee@sixzn@clip",
        "Six Gym Barbell 4",
        options = {
            propModel = "prop_barbell_02",
            propBone = 18905,
            propPlacement = {
                0.080,
                -0.060,
                0.01,
                44.56,
                -45.4,
                75.8,
            },
            secondPropModel = 'prop_barbell_02',
            secondPropBone = 57005,
            secondPropPlacement = {
                0.110,
                0.050,
                -0.03,
                16.73,
                -19.42,
                58.52,
            },
            loop = true
        }
    },
    ["psixzo"] = {
        "pazeee@sixzo@animations",
        "pazeee@sixzo@clip",
        "Six Gym Barbell 5",
        options = {
            propModel = "prop_barbell_02",
            propBone = 57005,
            propPlacement = {
                0.250,
                0.250,
                0.07,
                43.02,
                -27.08,
                52.88,
            },
            loop = true
        }
    },
    ["psixzq"] = {
        "pazeee@sixzq@animations",
        "pazeee@sixzq@clip",
        "Six Gym Barbell 7 Easy",
        options = {
            propModel = "prop_barbell_02",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.060,
                0.0,
                25.50,
                -27.27,
                67.73,
            },
            loop = true
        }
    },
    ["psixzzc"] = {
        "pazeee@sixzzc@animations",
        "pazeee@sixzzc@clip",
        "Six Sit Edge 5 Phone Female",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.050,
                -0.05,
                -99.52,
                -5.05,
                -9.5,
            },
            loop = true
        }
    },
    ["psixzzc2"] = {
        "pazeee@sixzzc2@animations",
        "pazeee@sixzzc2@clip",
        "Six Sit Edge 5 Phone Male",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 57005,
            propPlacement = {
                0.10,
                0.050,
                -0.05,
                -99.52,
                -5.05,
                -9.5,
            },
            loop = true
        }
    },
    ["psixzzk"] = {
        "pazeee@sixzzk@animations",
        "pazeee@sixzzk@clip",
        "Six Cool Pose Jason",
        options = {
            propModel = "w_pi_pistol50",
            propBone = 60309,
            propPlacement = {
                0.10,
                0.060,
                -0.01,
                -118.62,
                -5.07,
                11.274,
            },
            loop = true
        }
    },
    ["psixzzm"] = {
        "pazeee@sixzzm@animations",
        "pazeee@sixzzm@clip",
        "Six Cool Weapon Pose Jason",
        options = {
            propModel = "w_pi_pistol50",
            propBone = 28422,
            propPlacement = {
                0.0980,
                0.0620,
                -0.01,
                -57.70,
                12.55,
                -20.62,
            },
            loop = true
        }
    },
    ["psixzzn"] = {
        "pazeee@sixzzn@animations",
        "pazeee@sixzzn@clip",
        "Six Cool Weapon Pose Lucia",
        options = {
            propModel = "w_pi_pistol50",
            propBone = 28422,
            propPlacement = {
                0.0990,
                0.050,
                0.0,
                -57.70,
                12.55,
                -20.62,
            },
            secondPropModel = 'ch_prop_ch_security_case_02a',
            secondPropBone = 60309,
            secondPropPlacement = {
                -0.130,
                0.160,
                0.28,
                -54.46,
                7.569,
                32.08,
            },
            loop = true
        }
    },
    ["psixzzo"] = {
        "pazeee@sixzzo@animations",
        "pazeee@sixzzo@clip",
        "Six Cool Weapon Pose Lucia Lower",
        options = {
            propModel = "w_pi_pistol50",
            propBone = 28422,
            propPlacement = {
                0.0990,
                0.050,
                0.0,
                -57.70,
                12.55,
                -20.62,
            },
            secondPropModel = 'ch_prop_ch_security_case_02a',
            secondPropBone = 60309,
            secondPropPlacement = {
                -0.130,
                0.160,
                0.28,
                -54.46,
                7.569,
                32.08,
            },
            loop = true
        }
    },
    ["psixzzt"] = {
        "pazeee@sixzzt@animations",
        "pazeee@sixzzt@clip",
        "Six Crazy People With Weapon",
        options = {
            propModel = "w_mg_mg",
            propBone = 57005,
            propPlacement = {
                0.130,
                0.06,
                0.0,
                -50.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixzzu"] = {
        "pazeee@sixzzu@animations",
        "pazeee@sixzzu@clip",
        "Six Cool Baseball 1",
        options = {
            propModel = "p_cs_bbbat_01",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.03,
                0.0,
                -68.82,
                7.09,
                -18.74,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzv"] = {
        "pazeee@sixzzv@animations",
        "pazeee@sixzzv@clip",
        "Six Cool Baseball 2",
        options = {
            propModel = "p_cs_bbbat_01",
            propBone = 57005,
            propPlacement = {
                0.110,
                0.04,
                0.0,
                -63.65,
                4.41,
                -8.97,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzw"] = {
        "pazeee@sixzzw@animations",
        "pazeee@sixzzw@clip",
        "Six Cool Baseball 3",
        options = {
            propModel = "p_cs_bbbat_01",
            propBone = 57005,
            propPlacement = {
                0.090,
                0.06,
                0.0,
                -70.0,
                0.0,
                0.0,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzx"] = {
        "pazeee@sixzzx@animations",
        "pazeee@sixzzx@clip",
        "Six Cool Baseball 4",
        options = {
            propModel = "p_cs_bbbat_01",
            propBone = 57005,
            propPlacement = {
                0.090,
                0.06,
                0.0,
                -70.0,
                0.0,
                0.0,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzy"] = {
        "pazeee@sixzzy@animations",
        "pazeee@sixzzy@clip",
        "Six Cool Golf Clubs",
        options = {
            propModel = "prop_golf_iron_01",
            propBone = 57005,
            propPlacement = {
                0.140,
                0.07,
                0.0,
                52.99,
                -112.7,
                -33.82,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzz"] = {
        "pazeee@sixzzz@animations",
        "pazeee@sixzzz@clip",
        "Six Carry Bag 1",
        options = {
            group = "carry",
            propModel = "prop_big_bag_01",
            propBone = 57005,
            propPlacement = {
                0.260,
                -0.04,
                -0.08,
                -45.55,
                -31.31,
                64.97,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzza"] = {
        "pazeee@sixzzza@animations",
        "pazeee@sixzzza@clip",
        "Six Carry Bag 2",
        options = {
            group = "carry",
            propModel = "prop_big_bag_01",
            propBone = 18905,
            propPlacement = {
                0.240,
                -0.07,
                -0.07,
                -118.59,
                64.091,
                62.655,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzzb"] = {
        "pazeee@sixzzzb@animations",
        "pazeee@sixzzzb@clip",
        "Six Carry Box Beer",
        options = {
            group = "carry",
            propModel = "v_ret_ml_beerbar",
            propBone = 18905,
            propPlacement = {
                0.1890,
                0.08,
                0.09,
                13.59,
                -133.82,
                -28.66,
            },
            loop = true,
			moving = true
        }
    },
    ["psixzzzf"] = {
        "pazeee@sixzzzf@animations",
        "pazeee@sixzzzf@clip",
        "Six Worker Hammer 1",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -76.832,
                41.763,
                -15.18,
            },
            loop = true
        }
    },
    ["psixzzzg"] = {
        "pazeee@sixzzzg@animations",
        "pazeee@sixzzzg@clip",
        "Six Worker Hammer 2 Hit Hand",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -77.241,
                39.48,
                -5.44,
            },
            loop = true
        }
    },
    ["psixzzzh"] = {
        "pazeee@sixzzzh@animations",
        "pazeee@sixzzzh@clip",
        "Six Worker Dual Hammer Move",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -70.0,
                0.0,
                0.0,
            },
            secondPropModel = 'w_me_hammer',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.080,
                -0.02,
                0.03,
                -110.0,
                0.0,
                0.0,
            },
			moving = true,
            loop = true
        }
    },
    ["psixzzzi"] = {
        "pazeee@sixzzzi@animations",
        "pazeee@sixzzzi@clip",
        "Six Funny Hammer Dance 1",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -76.832,
                41.763,
                -15.18,
            },
            secondPropModel = 'w_me_hammer',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.080,
                -0.02,
                0.03,
                -110.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixzzzj"] = {
        "pazeee@sixzzzj@animations",
        "pazeee@sixzzzj@clip",
        "Six Funny Hammer Dance 2",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -76.832,
                41.763,
                -15.18,
            },
            secondPropModel = 'w_me_hammer',
            secondPropBone = 18905,
            secondPropPlacement = {
                0.080,
                -0.02,
                0.03,
                -110.0,
                0.0,
                0.0,
            },
            loop = true
        }
    },
    ["psixzzzk"] = {
        "pazeee@sixzzzk@animations",
        "pazeee@sixzzzk@clip",
        "Six Hammer Backward Move",
        options = {
            propModel = "w_me_hammer",
            propBone = 57005,
            propPlacement = {
                0.080,
                -0.01,
                -0.02,
                -76.832,
                41.763,
                -15.18,
            },
            loop = true
        }
    },
    ["psixzzzl"] = {
        "pazeee@sixzzzl@animations",
        "pazeee@sixzzzl@clip",
        "Six Say VCB 1 Hold Phone",
        options = {
            propModel = "prop_player_phone_02",
            propBone = 18905,
            propPlacement = {
                0.130,
                0.05,
                0.01,
                -99.99,
                -3.45,
                -9.70,
            },
            loop = true
        }
    },

    ["pradioa"] = {
        "pazeee@radioa@animations",
        "pazeee@radioa@clip",
        "PRadio A Right Front",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.060,
                -0.010,
                -119.52,
                -157.824,
                46.041,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiob"] = {
        "pazeee@radiob@animations",
        "pazeee@radiob@clip",
        "PRadio B Left Front",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 18905,
            propPlacement = {
                0.141,
                0.066,
                0.0110,
                -120.8,
                -33.752,
                -32.259,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioc"] = {
        "pazeee@radioc@animations",
        "pazeee@radioc@clip",
        "PRadio C Right Side",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.060,
                0.0,
                -119.52,
                -157.824,
                46.041,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiod"] = {
        "pazeee@radiod@animations",
        "pazeee@radiod@clip",
        "PRadio D Left Side",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 18905,
            propPlacement = {
                0.154,
                0.067,
                0.010,
                -120.8,
                -33.752,
                -32.259,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioe"] = {
        "pazeee@radioe@animations",
        "pazeee@radioe@clip",
        "PRadio E Right Cover",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.060,
                0.0,
                -119.52,
                -157.824,
                46.041,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiof"] = {
        "pazeee@radiof@animations",
        "pazeee@radiof@clip",
        "PRadio F Left Cover",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 18905,
            propPlacement = {
                0.154,
                0.067,
                0.010,
                -120.8,
                -33.752,
                -32.259,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioi"] = {
        "pazeee@radioi@animations",
        "pazeee@radioi@clip",
        "PRadio I Right Bad Signal",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.060,
                0.0,
                -119.52,
                -157.824,
                46.041,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradioj"] = {
        "pazeee@radioj@animations",
        "pazeee@radioj@clip",
        "PRadio J Right Broken",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 57005,
            propPlacement = {
                0.160,
                0.060,
                0.0,
                -119.52,
                -157.824,
                46.041,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },
    ["pradiop"] = {
        "pazeee@radiop@animations",
        "pazeee@radiop@clip",
        "PRadio P Float Left",
        options = {
                        propModel = "prop_cs_hand_radio",
            propBone = 60309,
            propPlacement = {
                0.120,
                0.050,
                0.190,
                -59.618,
                -30.381,
                -72.701,
            },
            loop = true,
            moving = true,
            preset = "radio"
        }
    },

    ["trophycupa"] = {
        "pazeee@trophycupa@animations",
        "pazeee@trophycupa@clip",
        "Trophy Cup Leader Celebration",
        options = {
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 18905,
            propPlacement = {vec3(0.01, -0.130, 0.070), vec3(-119.7605, -46.523, -7.253)},
            loop = true
        }
    },
    ["trophycupb"] = {
        "pazeee@trophycupb@animations",
        "pazeee@trophycupb@clip",
        "Trophy Cup Leader Celebration Move",
        options = {
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 18905,
            propPlacement = {vec3(0.01, -0.130, 0.070), vec3(-119.7605, -46.523, -7.253)},
            loop = true,
            moving = true
        }
    },
    ["trophycupi"] = {
        "pazeee@trophycupi@animations",
        "pazeee@trophycupi@clip",
        "Trophy Cup Hug",
        options = {
            group = "couple",
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 18905,
            propPlacement = {vec3(0.18, -0.560, 0.150), vec3(-90.0, -150.0, -10.0)},
            loop = true,
            moving = true
        }
    },
    ["trophycupj"] = {
        "pazeee@trophycupj@animations",
        "pazeee@trophycupj@clip",
        "Trophy Cup Show The World!",
        options = {
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 18905,
            propPlacement = {vec3(-0.14, -0.30, 0.070), vec3(-132.898, -84.342, -31.149)},
            loop = true,
            moving = true
        }
    },
    ["trophycupk"] = {
        "pazeee@trophycupk@animations",
        "pazeee@trophycupk@clip",
        "Trophy Cup Head",
        options = {
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 24818,
            propPlacement = {vec3(0.52, 0.070, 0.0), vec3(0.0, 90.0, 0.0)},
            loop = true,
            moving = true
        }
    },
    ["trophycupl"] = {
        "pazeee@trophycupl@animations",
        "pazeee@trophycupl@clip",
        "Trophy Cup Double Champions",
        options = {
            propModel = "xs_prop_trophy_cup_01a",
            propBone = 18905,
            propPlacement = {vec3(0.01, -0.130, 0.070), vec3(-119.7605, -46.523, -7.253)},
            secondPropModel = 'xs_prop_trophy_cup_01a',
            secondPropBone = 57005,
            secondPropPlacement = {
                0.030,
                -0.160,
                -0.090,
                -60.479,
                29.5201,
                -2.083
            },
            loop = true,
            moving = true
        }
    },
    ["trophycupm"] = {
        "pazeee@trophycupm@animations",
        "pazeee@trophycupm@clip",
        "Mexican Wave With Chair",
        options = {
            propModel = "v_ilev_chair02_ped",
            propBone = 52301,
            propPlacement = {vec3(-0.48, 0.270, 0.09), vec3(-103.262, 117.992, -12.304)},
            loop = true
        }
    },


}

CFG.SmokingEmotes = {
    smokingCigarette = {
        'amb@world_human_aa_smoke@male@idle_a',
        'idle_c',
        'Smoke',
        options = {
            propModel = 'prop_cs_ciggy_01',
            propBone = 0x6F06,
            propPlacement = { vec3(0.02, 0.0, 0.0), vec3(0) },
            loop = true,
            moving = true,
            scripted = true
        },
        smoking = {
            lifetime = 3 * 60 * 1000,
            puffCost = 15 * 1000,
            restPhase = 0.60,
            mouthPhase = 0.72,
            raiseTime = 1000,
            holdTime = 1000,
            lowerTime = 900,
            throw = { dict = 'anim@mp_player_intcelebration%s@smoke_flick', clip = 'smoke_flick', startPhase = 0.18, duration = 1300, releaseTime = 830 },
            exhale = { scale = 1.4, duration = 1800, noseChance = 0.35, noseDuration = 1300, color = vec3(0.8, 0.8, 0.82), alpha = 10.0, density = 3 },
            lockHead = true,
            headTurn = -3.0,
            keepHint = 'emotes_smoking_extinguish',
            burntOutHint = 'emotes_smoking_burnt_out_cigarette'
        }
    },
    smokingJoint = {
        'timetable@gardener@smoking_joint',
        'smoke_idle',
        'Joint',
        options = {
            propModel = 'p_amb_joint_01',
            propBone = 0xFA40,
            propPlacement = { vec3(0.032, 0.027, 0.042), vec3(-9.089, -77.716, -106.645) },
            propRotOrder = rageE.EulerRotOrder.YXZ,
            loop = true,
            moving = true,
            scripted = true
        },
        smoking = {
            lifetime = 2 * 60 * 1000,
            puffCost = 15 * 1000,
            restPhase = 0.155,
            mouthPhase = 0.11,
            raiseTime = 1400,
            holdTime = 1800,
            lowerTime = 1200,
            throw = { dict = 'anim@mp_player_intcelebration%s@smoke_flick', clip = 'smoke_flick', startPhase = 0.18, duration = 1300, releaseTime = 830 },
            exhale = { scale = 1.7, duration = 2400, noseChance = 0.5, noseDuration = 1800, color = vec3(0.75, 0.75, 0.75), alpha = 10.0, density = 3 },
            lockHead = true,
            headTurn = -3.0,
            keepHint = 'emotes_smoking_extinguish',
            burntOutHint = 'emotes_smoking_burnt_out_joint'
        }
    },
    smokingVape = {
        'seed_vape_v1',
        'vape_gta6_custom',
        'Vape',
        options = {
            propModel = 'redwood_vape',
            propBone = 0x6F06,
            propPlacement = { vec3(0.0703, 0.0401, -0.0249), vec3(90.0, 150.0, 0.0) },
            propRotOrder = rageE.EulerRotOrder.YXZ,
            loop = true,
            moving = true,
            scripted = true
        },
        smoking = {
            lifetime = 5 * 60 * 1000,
            puffCost = 15 * 1000,
            restPhase = 0.16,
            mouthPhase = 0.32,
            raiseTime = 800,
            holdTime = 1200,
            lowerTime = 1000,
            throw = { dict = 'anim@mp_player_intcelebration%s@smoke_flick', clip = 'smoke_flick', startPhase = 0.18, duration = 1300, releaseTime = 830 },
            exhale = { scale = 2.6, duration = 2800, noseChance = 0.0, noseDuration = 0, color = vec3(0.9, 0.9, 0.92), alpha = 10.0, density = 3 },
            lockHead = true,
            headTurn = 15.0,
            keepHint = 'emotes_smoking_stow',
            burntOutHint = 'emotes_smoking_burnt_out_vape'
        }
    }
}

CFG.SmokeExhale = {
    asset = 'scr_mp_cig',
    mouth = 'ent_anim_cig_exhale_mth',
    mouthCar = 'ent_anim_cig_exhale_mth_car',
    nose = 'ent_anim_cig_exhale_nse',
    noseCar = 'ent_anim_cig_exhale_nse_car',
    mouthOffset = vec3(0.0, 0.1, -0.012),
    noseOffset = vec3(0.0, 0.085, 0.03)
}
