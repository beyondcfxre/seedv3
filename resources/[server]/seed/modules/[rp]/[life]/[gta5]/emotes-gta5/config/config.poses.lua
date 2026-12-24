--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

CFG.Poses = {
    ["animgang1"] = {
        "mp_player_int_uppergang_sign_a",
        "mp_player_int_gang_sign_a",
        "Animation Gang #1 (gangsign)",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["animgang2"] = {
        "mp_player_int_uppergang_sign_b",
        "mp_player_int_gang_sign_b",
        "Animation Gang #2 (gangsign2)",
        options = {
            group = "gang",
            loop = true,
            moving = true
        }
    },
    ["animgang3"] = {
        "qpacc@gangsign1",
        "gangsign1_clip",
        "Animation Gang #3 (ugangsign1)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang4"] = {
        "qpacc@gangsign2",
        "gangsign2_clip",
        "Animation Gang #4 (ugangsign2)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang5"] = {
        "qpacc@gangsign3",
        "gangsign3_clip",
        "Animation Gang #5 (ugangsign3)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang6"] = {
        "qpacc@gangsign4",
        "gangsign4_clip",
        "Animation Gang #6 (ugangsign4)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang7"] = {
        "qpacc@gangsign5",
        "gangsign5_clip",
        "Animation Gang #7 (ugangsign5)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang8"] = {
        "qpacc@gangsign6",
        "gangsign6_clip",
        "Animation Gang #8 (ugangsign6)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang9"] = {
        "qpacc@gangsign7",
        "gangsign7_clip",
        "Animation Gang #9 (ugangsign7)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang10"] = {
        "qpacc@gangsign8",
        "gangsign8_clip",
        "Animation Gang #10 (ugangsign8)",
        options = {
            group = "gang",
            moving = true,
            loop = true
        }
    },
    ["animgang11"] = {
        "mogangsign1@animation",
        "mogangsign1_clip",
        "Animation Gang #11 (mog1)",
        options = {
            group = "gang",
            loop = true,
            moving = false
        }
    },

    ["gsigndeneme249"] = {"selfie@anim", "selfie_clip", "gsigndeneme249", options =
    {
        loop = true,
    }},
    ["gsigndeneme250"] = {"selfie2@anim", "selfie2_clip", "gsigndeneme250", options =
    {
        loop = true,
    }},
    ["gsigndeneme251"] = {"randompose1@anim", "randompose1_clip", "gsigndeneme251", options =
    {
        loop = true,
    }},
    ["gsigndeneme252"] = {"randompose2@anim", "randompose2_clip", "gsigndeneme252", options =
    {
        loop = true,
    }},
    ["gsigndeneme253"] = {"stripper1@anim", "stripper1_clip", "gsigndeneme253", options =
    {
        loop = true,
    }},
    ["gsigndeneme254"] = {"strip2@anim", "strip2_clip", "gsigndeneme254", options =
    {
        loop = true,
    }},
    ["gsigndeneme255"] = {"pose5@anim", "pose5_clip", "gsigndeneme255", options =
    {
        loop = true,
    }},
    ["gsigndeneme256"] = {"slavepose@anim", "slavepose_clip", "gsigndeneme256", options =
    {
        loop = true,
    }},
    ["gsigndeneme257"] = {"gangsign50@animation", "gangsign50_clip", "gsigndeneme257", options =
    {
        loop = true,
    }},
    ["pockets3"] = {"stanleylebougla@animation", "stanleylebougla_clip", "Pockets", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme259"] = {"217aim2xanimation", "aim2x_clip", "gsigndeneme259", options =
    {
        loop = true,
    }},
    ["gsigndeneme260"] = {"dollie_mods@follow_me_001", "follow_me_001", "gsigndeneme260", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme261"] = {"dollie_mods@follow_me_002", "follow_me_002", "gsigndeneme261", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme263"] = {"amb@world_human_hang_out_street@male_a@base", "base", "gsigndeneme263", options =
    {
        loop = true,
    }},
    ["gsigndeneme264"] = {"amb@world_human_hang_out_street@male_a@enter", "enter", "gsigndeneme264", options =
    {
        loop = true,
    }},
    ["gsigndeneme265"] = {"amb@world_human_hang_out_street@male_a@exit", "exit", "gsigndeneme265", options =
    {
        loop = true,
    }},
    ["gsigndeneme267"] = {"amb@world_human_hang_out_street@male_a@idle_a", "idle_b", "gsigndeneme267", options =
    {
        loop = true,
    }},
    ["gsigndeneme268"] = {"amb@world_human_hang_out_street@male_a@idle_a", "idle_c", "gsigndeneme268", options =
    {
        loop = true,
    }},
    ["gsigndeneme269"] = {"amb@world_human_hang_out_street@male_a@idle_a", "idle_d", "gsigndeneme269", options =
    {
        loop = true,
    }},
    ["gsigndeneme270"] = {"amb@world_human_hang_out_street@male_b@base", "base", "gsigndeneme270", options =
    {
        loop = true,
    }},
    ["gsigndeneme271"] = {"amb@world_human_hang_out_street@male_b@enter", "enter", "gsigndeneme271", options =
    {
        loop = true,
    }},
    ["gsigndeneme272"] = {"amb@world_human_hang_out_street@male_b@exit", "exit", "gsigndeneme272", options =
    {
        loop = true,
    }},
    ["gsigndeneme273"] = {"amb@world_human_hang_out_street@male_b@idle_a", "idle_a", "gsigndeneme273", options =
    {
        loop = true,
    }},
    ["gsigndeneme275"] = {"amb@world_human_hang_out_street@male_b@idle_a", "idle_c", "gsigndeneme275", options =
    {
        loop = true,
    }},
    ["gsigndeneme276"] = {"amb@world_human_hang_out_street@male_b@idle_a", "idle_d", "gsigndeneme276", options =
    {
        loop = true,
    }},
    ["gsigndeneme278"] = {"amb@world_human_hang_out_street@male_c@enter", "enter", "gsigndeneme278", options =
    {
        loop = true,
    }},
    ["gsigndeneme279"] = {"amb@world_human_hang_out_street@male_c@exit", "exit", "gsigndeneme279", options =
    {
        loop = true,
    }},
    ["gsigndeneme280"] = {"amb@world_human_hang_out_street@male_c@idle_a", "idle_a", "gsigndeneme280", options =
    {
        loop = true,
    }},
    ["gsigndeneme282"] = {"amb@world_human_hang_out_street@male_c@idle_a", "idle_c", "gsigndeneme282", options =
    {
        loop = true,
    }},
    ["gsigndeneme284"] = {"amb@world_human_hang_out_street@female_arm_side@base", "base", "gsigndeneme284", options =
    {
        loop = true,
    }},
    ["gsigndeneme285"] = {"amb@world_human_hang_out_street@female_arm_side@enter", "enter", "gsigndeneme285", options =
    {
        loop = true,
    }},
    ["gsigndeneme286"] = {"amb@world_human_hang_out_street@female_arm_side@exit", "exit", "gsigndeneme286", options =
    {
        loop = true,
    }},
    ["gsigndeneme287"] = {"amb@world_human_hang_out_street@female_arm_side@idle_a", "idle_a", "gsigndeneme287", options =
    {
        loop = true,
    }},
    ["gsigndeneme288"] = {"amb@world_human_hang_out_street@female_arm_side@idle_a", "idle_b", "gsigndeneme288", options =
    {
        loop = true,
    }},
    ["gsigndeneme289"] = {"amb@world_human_hang_out_street@female_arm_side@idle_a", "idle_c", "gsigndeneme289", options =
    {
        loop = true,
    }},
    ["gsigndeneme291"] = {"amb@world_human_hang_out_street@female_arms_crossed@base", "base", "gsigndeneme291", options =
    {
        loop = true,
    }},
    ["gsigndeneme292"] = {"amb@world_human_hang_out_street@female_arms_crossed@enter", "enter", "gsigndeneme292", options =
    {
        loop = true,
    }},
    ["gsigndeneme293"] = {"amb@world_human_hang_out_street@female_arms_crossed@exit", "exit", "gsigndeneme293", options =
    {
        loop = true,
    }},
    ["gsigndeneme295"] = {"amb@world_human_hang_out_street@female_arms_crossed@idle_a", "idle_b", "gsigndeneme295", options =
    {
        loop = true,
    }},
    ["gsigndeneme296"] = {"amb@world_human_hang_out_street@female_arms_crossed@idle_a", "idle_c", "gsigndeneme296", options =
    {
        loop = true,
    }},
    ["gsigndeneme298"] = {"amb@world_human_hang_out_street@female_hold_arm@base", "base", "gsigndeneme298", options =
    {
        loop = true,
    }},
    ["gsigndeneme299"] = {"amb@world_human_hang_out_street@female_hold_arm@enter", "enter", "gsigndeneme299", options =
    {
        loop = true,
    }},
    ["gsigndeneme300"] = {"amb@world_human_hang_out_street@female_hold_arm@exit", "exit", "gsigndeneme300", options =
    {
        loop = true,
    }},
    ["gsigndeneme302"] = {"amb@world_human_hang_out_street@female_hold_arm@idle_a", "idle_b", "gsigndeneme302", options =
    {
        loop = true,
    }},
    ["gsigndeneme303"] = {"amb@world_human_hang_out_street@female_hold_arm@idle_a", "idle_c", "gsigndeneme303", options =
    {
        loop = true,
    }},
    ["gsigndeneme305"] = {"betrex@sunglasses", "glasses", "gsigndeneme305", options =
    {
        loop = false,
    }},
    ["gsigndeneme306"] = {"chouko@freeheart", "freeheart", "gsigndeneme306", options =
    {
        loop = true,
    }},
    ["gsigndeneme307"] = {"chouko@nailpose", "nailpose", "gsigndeneme307", options =
    {
        loop = true,
    }},
    ["gsigndeneme308"] = {"chid@nyck", "chid_clip", "gsigndeneme308", options =
    {
        loop = true,
    }},
    ["gsigndeneme311"] = {"move_m@generic_idles@std", "idle_c", "gsigndeneme311", options =
    {
        loop = true,
    }},
    ["gsigndeneme312"] = {"move_m@generic_idles@std", "idle_d", "gsigndeneme312", options =
    {
        loop = true,
    }},
    ["gsigndeneme313"] = {"nhyza1@animation", "nhyza1_clip", "gsigndeneme313", options =
    {
        loop = false,
    }},
    ["gsigndeneme322"] = {"mymsign25@animacion", "mymsign25_clip", "gsigndeneme322", options =
    {
        loop = true,
    }},
    ["gsigndeneme323"] = {"mymsign67@animacion", "mymsign67_clip", "gsigndeneme323", options =
    {
        loop = true,
    }},
    ["gsigndeneme324"] = {"cast@sign1@animation", "cast@sign1_clip", "gsigndeneme324", options =
    {
        loop = true,
    }},
    ["gsigndeneme325"] = {"cast@sign2@animation", "cast@sign2_clip", "gsigndeneme325", options =
    {
        loop = true,
    }},
    ["gsigndeneme326"] = {"crip@animation", "crip_clip", "gsigndeneme326", options =
    {
        loop = true,
    }},
    ["gsigndeneme329"] = {"whitepower@animation", "whitepower_clip", "gsigndeneme329", options =
    {
        loop = true,
    }},
    ["gsigndeneme330"] = {"standhand2animation", "standhand2_clip", "gsigndeneme330", options =
    {
        loop = true,
    }},
    ["gsigndeneme331"] = {"standhand2@animation", "standhand2_clip", "gsigndeneme331", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme332"] = {"tidselfie01@animation", "tidselfie01_clip", "gsigndeneme332", options =
    {
        loop = true,
    }},
    ["gsigndeneme336"] = {"mggypiggypair1@animation", "mggypiggypair1_clip", "gsigndeneme336", options =
    {
        loop = true,
    }},
    ["gsigndeneme337"] = {"mggypiggypair2@animation", "mggypiggypair2_clip", "gsigndeneme337", options =
    {
        loop = true,
    }},
    ["gsigndeneme338"] = {"mggyselfie1@animation", "mggyselfie1_clip", "gsigndeneme338", options =
    {
        loop = true,
    }},
    ["gsigndeneme339"] = {"mggyselfie2@animation", "mggyselfie2_clip", "gsigndeneme339", options =
    {
        loop = true,
    }},
    ["gsigndeneme340"] = {"mggyselfie4@animation", "mggyselfie4_clip", "gsigndeneme340", options =
    {
        loop = true,
    }},
    ["gsigndeneme341"] = {"custom@animation", "sitting_clip", "gsigndeneme341", options =
    {
        loop = true,
    }},
    ["gsigndeneme343"] = {"mistress@mchmnk", "mistress_clip", "gsigndeneme343", options =
    {
        loop = true,
    }},
    ["gsigndeneme344"] = {"coupleero01fr@mchmnk", "coupleero01fr_clip", "gsigndeneme344", options =
    {
        loop = true,
    }},
    ["gsigndeneme345"] = {"coupleero01tw@mchmnk", "coupleero01tw_clip", "gsigndeneme345", options =
    {
        loop = true,
    }},
    ["gsigndeneme346"] = {"waitingfordaddy@mchmnk", "waitingfordaddy_clip", "gsigndeneme346", options =
    {
        loop = true,
    }},
    ["gsigndeneme347"] = {"tidsitting07@animation", "tidsitting07_clip", "gsigndeneme347", options =
    {
        loop = true,
    }},
    ["gsigndeneme348"] = {"tidstanding11@animation", "tidstanding11_clip", "gsigndeneme348", options =
    {
        loop = true,
    }},
    ["gsigndeneme349"] = {"tidstanding14@animation", "tidstanding14_clip", "gsigndeneme349", options =
    {
        loop = true,
    }},
    ["gsigndeneme350"] = {"tidstanding15@animation", "tidstanding15_clip", "gsigndeneme350", options =
    {
        loop = true,
    }},
    ["gsigndeneme351"] = {"tidstandingselfie11@animation", "tidstandingselfie11_clip", "gsigndeneme351", options =
    {
        loop = true,
    }},
    ["gsigndeneme352"] = {"tidstandingselfie12@animation", "tidstandingselfie12_clip", "gsigndeneme352", options =
    {
        loop = true,
    }},
    ["gsigndeneme353"] = {"christiandior@animation", "christiandior_clip", "gsigndeneme353", options =
    {
        propModel = 'p_ld_heist_bag_s_2',
        propBone = 24817,
        propPlacement = {vec3(-0.75, 0.18, -0.016), vec3(180.0, -90.0, 90.0)},
        moving = false,
        loop = true
    }},
    ["gsigndeneme354"] = {"christiandior2@animation", "christiandior2_clip", "gsigndeneme354", options =
    {
        propModel = "p_ld_heist_bag_s_2",
        propBone = 57005,
        propPlacement = {vec3(-0.335, -0.345, 0.245), vec3(300.0, 180.0, 30.0)},
        loop = true,
        moving = true,
    }},
    ["gsigndeneme356"] = {"longokillaanimation", "longokilla_clip", "gsigndeneme356", options =
    {
        loop = true,
    }},
    ["gsigndeneme357"] = {"cas2animation", "cas2_clip", "gsigndeneme357", options =
    {
        loop = true,
    }},
    ["gsigndeneme358"] = {"salutepose@animation", "salutepose_clip", "gsigndeneme358", options =
    {
        loop = true,
    }},
    ["gsigndeneme359"] = {"sheshanimation", "shesh_clip", "gsigndeneme359", options =
    {
        loop = true,
    }},
    ["gsigndeneme360"] = {"crouchinganimation", "crouching_clip", "gsigndeneme360", options =
    {
        loop = true,
    }},
    ["gsigndeneme361"] = {"femalepose6@animation", "femalepose6_clip", "gsigndeneme361", options =
    {
        loop = true,
    }},
    ["gsigndeneme362"] = {"femalepose5@animation", "femalepose5_clip", "gsigndeneme362", options =
    {
        loop = true,
    }},
    ["gsigndeneme363"] = {"freeanim1animation", "freeanim1_clip", "gsigndeneme363", options =
    {
        loop = true,
    }},
    ["gsigndeneme364"] = {"freeanim2animation", "freeanim2_clip", "gsigndeneme364", options =
    {
        loop = true,
    }},
    ["gsigndeneme365"] = {"mggycas2@animation", "mggycas2_clip", "gsigndeneme365", options =
    {
        loop = true,
    }},
    ["gsigndeneme366"] = {"mggycas1@animation", "mggycas1_clip", "gsigndeneme366", options =
    {
        loop = true,
    }},
    ["gsigndeneme367"] = {"mggymirror4@animation", "mggymirror4_clip", "gsigndeneme367", options =
    {
        loop = true,
    }},
    ["gsigndeneme368"] = {"mggymirror3@animation", "mggymirror3_clip", "gsigndeneme368", options =
    {
        loop = true,
    }},
    ["gsigndeneme369"] = {"mggymirror2@animation", "mggymirror2_clip", "gsigndeneme369", options =
    {
        loop = true,
    }},
    ["gsigndeneme370"] = {"mggymirror1@animation", "mggymirror1_clip", "gsigndeneme370", options =
    {
        loop = true,
    }},
    ["gsigndeneme371"] = {"bfflookback1@animation", "bfflookback1_clip", "gsigndeneme371", options =
    {
        loop = true,
    }},
    ["gsigndeneme372"] = {"bfflookback2@animation", "bfflookback2_clip", "gsigndeneme372", options =
    {
        loop = true,
    }},
    ["gsigndeneme373"] = {"bffcasualpose1@animation", "bffcasualpose1_clip", "gsigndeneme373", options =
    {
        loop = true,
    }},
    ["gsigndeneme374"] = {"bffcasualpose2@animation", "bffcasualpose2_clip", "gsigndeneme374", options =
    {
        loop = true,
    }},
    ["gsigndeneme375"] = {"bfffun1@animation", "bfffun1_clip", "gsigndeneme375", options =
    {
        loop = true,
    }},
    ["gsigndeneme376"] = {"bfffun2@animation", "bfffun2_clip", "gsigndeneme376", options =
    {
        loop = true,
    }},
    ["gsigndeneme377"] = {"bffhandhold1@animation", "bffhandhold1_clip", "gsigndeneme377", options =
    {
        loop = true,
    }},
    ["gsigndeneme378"] = {"bffhandhold2@animation", "bffhandhold2_clip", "gsigndeneme378", options =
    {
        loop = true,
    }},
    ["gsigndeneme379"] = {"mggycouplehug1@animation", "mggycouplehug1_clip", "gsigndeneme379", options =
    {
        loop = true,
    }},
    ["gsigndeneme380"] = {"mggycouplehug2@animation", "mggycouplehug2_clip", "gsigndeneme380", options =
    {
        loop = true,
    }},
    ["gsigndeneme381"] = {"mggycouplehugphone@animation", "mggycouplehugphone_clip", "gsigndeneme381", options =
    {
        loop = true,
    }},
    ["gsigndeneme2"] = {"pepitosign4@animation", "pepitosign4_clip", "gsigndeneme2", options =
    {
        loop = true,
    }},
    ["gsigndeneme3"] = {"westsidesign@animation", "westsidesign_clip", "gsigndeneme3", options =
    {
        loop = true,
    }},
    ["gsigndeneme4"] = {"banks@juiceplug", "banks2", "gsigndeneme4", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme5"] = {"banks@animation", "banks1", "gsigndeneme5", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme6"] = {"nocap5@animation", "nocap5_clip", "gsigndeneme6", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme7"] = {"nocap7@animation", "nocap7_clip", "gsigndeneme7", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme8"] = {"duoanim2@animation", "duoanim2_clip", "gsigndeneme8", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme25"] = {"instapose2@animation", "instapose2_clip", "gsigndeneme25", options =
    {
        loop = true,
    }},
    ["gsigndeneme26"] = {"instapose@animation", "instapose_clip", "gsigndeneme26", options =
    {
        loop = true,
    }},
    ["gsigndeneme27"] = {"gangpose@animation", "gangpose_clip", "gsigndeneme27", options =
    {
        loop = true,
    }},
    ["gsigndeneme29"] = {"ohgeesy@animation", "ohgeesy_clip", "gsigndeneme29", options =
    {
        loop = true,
    }},
    ["doublerr"] = {"pastel3@animation", "pastel3_clip", "Double R", options =
    {
        loop = true,
    }},
    ["gsigndeneme31"] = {"pastelpose1@animation", "pastelpose1_clip", "gsigndeneme31", options =
    {
        loop = true,
    }},
    ["gsigndeneme32"] = {"pasteldedos2@animation", "pasteldedos2_clip", "gsigndeneme32", options =
    {
        loop = true,
    }},
    ["gsigndeneme33"] = {"lukitophoto2@animation", "lukitophoto2_clip", "gsigndeneme33", options =
    {
        loop = true,
    }},
    ["gsigndeneme39"] = {"five@nyck", "five_clip", "gsigndeneme39", options =
    {
        loop = true,
    }},
    ["gsigndeneme40"] = {"capper@nyck", "capper_clip", "gsigndeneme40", options =
    {
        loop = true,
    }},
    ["gsigndeneme41"] = {"pose@nyck", "pose_clip", "gsigndeneme41", options =
    {
        loop = true,
    }},
    ["gsigndeneme42"] = {"pose2@nyck", "pose2_clip", "gsigndeneme42", options =
    {
        loop = true,
    }},
    ["gsigndeneme43"] = {"pose3@nyck", "pose3_clip", "gsigndeneme43", options =
    {
        loop = true,
    }},
    ["gsigndeneme44"] = {"mafiag@nyck", "mafiag_clip", "gsigndeneme44", options =
    {
        loop = true,
    }},
    ["gsigndeneme45"] = {"15idk@animation", "15idk_clip", "gsigndeneme45", options =
    {
        loop = true,
    }},
    ["gsigndeneme46"] = {"bkcr@animation", "bkcr_clip", "gsigndeneme46", options =
    {
        loop = true,
    }},
    ["gsigndeneme47"] = {"bhw@animation", "bhw_clip", "gsigndeneme47", options =
    {
        loop = true,
    }},
    ["gsigndeneme48"] = {"99mafia@animation", "99mafia_clip", "gsigndeneme48", options =
    {
        loop = true,
    }},
    ["gsigndeneme49"] = {"krank@animation", "krank_clip", "gsigndeneme49", options =
    {
        loop = true,
    }},
    ["gsigndeneme50"] = {"bangin@casual", "girl_clip", "gsigndeneme50", options =
    {
        loop = true,
    }},
    ["gsigndeneme51"] = {"bangin@casual", "man_clip", "gsigndeneme51", options =
    {
        loop = true,
    }},
    ["gsigndeneme52"] = {"hood@casual", "girl_clip", "gsigndeneme52", options =
    {
        loop = true,
    }},
    ["gsigndeneme53"] = {"hood@casual", "male_clip", "gsigndeneme53", options =
    {
        loop = true,
    }},
    ["gsigndeneme54"] = {"blooh@animation", "blooh_clip", "gsigndeneme54", options =
    {
        loop = true,
    }},
    ["gsigndeneme55"] = {"famf@animation", "famf_clip", "gsigndeneme55", options =
    {
        loop = true,
    }},
    ["gsigndeneme56"] = {"fuckb@animation", "fuckb_clip", "gsigndeneme56", options =
    {
        loop = true,
    }},
    ["gsigndeneme57"] = {"grabber@animation", "grabber_clip", "gsigndeneme57", options =
    {
        loop = true,
    }},
    ["gsigndeneme58"] = {"mfnapk@animation", "mfnapk_clip", "gsigndeneme58", options =
    {
        loop = true,
    }},
    ["SQMGS"] = {"neighbour@animation", "neighbour_clip", "Shiesty Queen Mafia", options =
    {
        loop = true,
    }},
    ["gsigndeneme60"] = {"nonapps@animation", "nonapps_clip", "gsigndeneme60", options =
    {
        loop = true,
    }},
    ["gsigndeneme61"] = {"zuna@animation", "zuna_clip", "gsigndeneme61", options =
    {
        loop = true,
    }},
    ["gsigndeneme62"] = {"holdhip@animation", "holdhip_clip", "gsigndeneme62", options =
    {
        loop = true,
    }},
    ["gsigndeneme63"] = {"holdhipb@animation", "holdhipb_clip", "gsigndeneme63", options =
    {
        loop = true,
    }},
    ["gsigndeneme64"] = {"holdass@animation", "holdass_clip", "gsigndeneme64", options =
    {
        loop = true,
    }},
    ["gsigndeneme65"] = {"holdassb@animation", "holdassb_clip", "gsigndeneme65", options =
    {
        loop = true,
    }},
    ["gsigndeneme66"] = {"coupleseat1@animation", "coupleseat1_clip", "gsigndeneme66", options =
    {
        loop = true,
    }},
    ["gsigndeneme67"] = {"coupleseat1b@animation", "coupleseat1b_clip", "gsigndeneme67", options =
    {
        loop = true,
    }},
    ["gsigndeneme68"] = {"crshx@fix", "fix", "gsigndeneme68", options =
    {
        loop = true,
    }},
    ["gsigndeneme69"] = {"crshx2@fix", "fix", "gsigndeneme69", options =
    {
        loop = true,
    }},
    ["gsigndeneme70"] = {"mymsign1@animacion", "mymsign1_clip", "gsigndeneme70", options =
    {
        loop = true,
    }},
    ["gsigndeneme71"] = {"mymsign20@animacion", "mymsign20_clip", "gsigndeneme71", options =
    {
        loop = true,
    }},
    ["gsigndeneme72"] = {"mymsign30@animacion", "mymsign30_clip", "gsigndeneme72", options =
    {
        loop = false,
    }},
    ["gsigndeneme74"] = {"eastside@marisfreepack", "eastside", "gsigndeneme74", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme75"] = {"duoanim1@animation", "duoanim1_clip", "gsigndeneme75", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme76"] = {"hassanblood@animation", "hb_clip", "gsigndeneme76", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme77"] = {"bloodkiller@marisfreegpack", "bloodkiller", "gsigndeneme77", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme78"] = {"mafiacrip@marisfreegsignpack", "mafiacrip", "gsigndeneme78", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme79"] = {"cripkiller@marisgfreepack", "cripkiller", "gsigndeneme79", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme80"] = {"showback_naybahood@crip", "showback_naybahood", "gsigndeneme80", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme81"] = {"187@animation", "187", "gsigndeneme81", options =
    {
        loop = true,
        moving = true,
    }},
    ["gsigndeneme82"] = {"rollin60spose2@animation", "rollin60spose2", "gsigndeneme82", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme83"] = {"43_gangster@crip", "43_gangster", "gsigndeneme83", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme84"] = {"cripkiler@marisfreegsigns", "cripkiler", "gsigndeneme84", options =
    {
        loop = true,
        moving = false,
    }},
    ["gsigndeneme85"] = {"anim@60sv2", "60sv2_clip", "gsigndeneme85", options =
    {
        loop = true,
    }},
    ["gsigndeneme86"] = {"anim@sixfingers", "six_clip", "gsigndeneme86", options =
    {
        loop = true,
    }},
    ["gsigndeneme87"] = {"anim@nhtnh", "nhtnh_clip", "gsigndeneme87", options =
    {
        loop = true,
    }},
    ["gsigndeneme88"] = {"anim@nayba", "nayba_clip", "gsigndeneme88", options =
    {
        loop = true,
    }},
    ["gsigndeneme89"] = {"anim@fcktrays", "fcktrays_clip", "gsigndeneme89", options =
    {
        loop = true,
    }},
    ["gsigndeneme90"] = {"anim@owe", "owe_clip", "gsigndeneme90", options =
    {
        loop = true,
    }},
    ["gsigndeneme91"] = {"sensual1@casual", "girl_clip", "gsigndeneme91", options =
    {
        loop = true,
    }},
    ["gsigndeneme92"] = {"sensual1@casual", "man_clip", "gsigndeneme92", options =
    {
        loop = true,
    }},
    ["gsigndeneme93"] = {"ygzpose@animation", "dream_clip", "gsigndeneme93", options =
    {
        loop = true,
    }},
    ["gsigndeneme94"] = {"downfingers@dreamdel", "dreamdel_clip", "gsigndeneme94", options =
    {
        loop = true,
    }},
    ["gsigndeneme95"] = {"woopose@custom_anim", "woo_clip", "gsigndeneme95", options =
    {
        loop = true,
    }},
    ["gsigndeneme96"] = {"sekposev3@animation", "v3", "gsigndeneme96", options =
    {
        loop = true,
    }},
    ["gsigndeneme97"] = {"sekpose2v3@animation", "v3", "gsigndeneme97", options =
    {
        loop = true,
    }},
    ["gsigndeneme98"] = {"sekpose2@animation", "clip", "gsigndeneme98", options =
    {
        loop = true,
    }},
    ["gsigndeneme99"] = {"doubleo@animation", "doubleo_clip", "gsigndeneme99", options =
    {
        loop = true,
    }},
    ["rsppose"] = {"glock@animation", "dk_clip", "Rockstar Phone Pose", options =
    {
        loop = true,
    }},
    ["leancuppose"] = {"lean@animation", "dk_clip", "Lean Cup Pose", options =
    {
        loop = true,
    }},
    ["shiestygunpose2"] = {"pastelgangsign2@animation", "pastelgangsign2_clip", "Shiesty Gun Pose 2", options =
    {
        loop = true,
    }},
    ["shiestygunpose3"] = {"pastelpistol@animation", "pastelpistol_clip", "Shiesty Gun Pose 3", options =
    {
        loop = true,
    }},
    ["civ_gang_pose"] = {"ney@animation", "ney_clip", "IG Pose", options =
    {
        loop = true,
    }},
    ["slimey_pose"] = {"idleney@animation", "idle_clip", "Slimey Pose", options =
    {
        loop = true,
    }},
    ["shiesty_pose3"] = {"leanwoface@animation", "lean_clip", "Shiesty Pose 3", options =
    {
        loop = true,
    }},
    ["offguard_pose"] = {"esse@drakowall", "drakowall_clip", "Off Guard Pose", options =
    {
        loop = true,
    }},
    ["shotta_pose"] = {"nbn@animation", "nbn_clip", "Shotta Pose", options =
    {
        loop = true,
    }},
    ["ig_pose4"] = {"lunyx@random002", "random002", "Bad Bitch Status 2", options =
    {
        loop = true,
        moving = false,
    }},
    ["ig_pose5"] = {"lunyx@random003", "random003", "Bad Bitch Status 3", options =
    {
        loop = true,
        moving = false,
    }},
    ["wallpose_4"] = {"leanganglit@animation", "leanganglit_clip", "Wall Pose", options =
    {
        loop = true,
    }},
    ["shlass_pose"] = {"shlass@animation", "shlass_clip", "Shlass Pose", options =
    {
        loop = true,
    }},
    ["double3_pose"] = {"gangsign1@animation", "gangsign1_clip", "Double 3", options =
    {
        loop = true,
    }},
    ["doublec"] = {"doublec@animation", "doublec_clip", "Double C", options =
    {
        loop = true,
    }},
    ["handsup_pose"] = {"handsup@animation", "handsup_clip", "Hands Up Pose", options =
    {
        group = "police",
        loop = true,
    }},
    ["holdhands"] = {"holdhands@anim", "holdhands_clip", "Hold Hands Pose", options =
    {
        loop = false,
    }},
    ["kiss_pose"] = {"syx@kiss02a", "kiss02a", "Kiss Pose", options =
    {
        group = "couple",
        loop = true,
    }},
    ["kiss_pose2"] = {"syx@kiss02b", "kiss02b", "Kiss Pose 2", options =
    {
        group = "couple",
        loop = true,
    }},
    ["cute_pose"] = {"syx@cute01", "cute01", "Cute Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["cute_pose2"] = {"syx@cute02", "cute02", "Cute Pose 2", options =
    {
        loop = true,
        moving = false,
    }},
    ["cute_pose3"] = {"syx@cute03", "cute03", "Cute Pose 3", options =
    {
        loop = true,
        moving = false,
    }},
    ["chillpose_2"] = {"lunyx@rgmp06", "rgmp06", "Chill Pose 2", options =
    {
        loop = true,
        moving = true,
    }},
    ["chillpose_3"] = {"lunyx@rgmp07", "rgmp07", "Chill Pose 3", options =
    {
        loop = true,
        moving = true,
    }},
    ["twofingers"] = {"rollz@twofingers", "twofingers_clip", "Two Finger Pose", options =
    {
        loop = true
    }},
    ["doublefingerpose"] = {"rollz@leanmiddle", "leanmiddle_clip", "Double Middle Finger Pose", options =
    {
        loop = true
    }},
    ["playboypose"] = {"anim@playboyig", "playboy_clip", "Playboy Pose", options =
    {
        loop = true
    }},
    ["rabbitsign_pose"] = {"anim@doublerabbit", "rabbit_clip", "Rabbit Sign Pose", options =
    {
        loop = true
    }},
    ["neighborhood_pose"] = {"nhcanimation", "nhc_clip", "Neighborhood Pose", options =
    {
        group = "gang",
        loop = true
    }},
    ["posesign_15"] = {"gangisgn1animation", "gangisgn1_clip", "Sign Pose", options =
    {
        loop = true
    }},
    ["chillpose_7"] = {"gangsign2animation", "gangsign2_clip", "Chill Pose 7", options =
    {
        loop = true
    }},
    ["jgabgtaunt"] = {"switch@franklin@gang_taunt_p1", "gang_taunt_loop_lamar", "Gang Taunt", options =
    {
        group = "gang",
        moving = true,
        loop = true
    }},
    ["jdj5"] = {"mini@strip_club@idles@dj@base", "base", "DJ 5", options = {
        moving = false,
        loop = true
    }},
    ["cantsee"] = { "custom@cant_see", "cant_see", "Can't See", options =
    {
        loop = true,
        moving = true,
    }},
    ["copsearch"] = {"custom@police", "police", "Cop Search", options =
    {
        group = "police",
        moving = false,
        duration = 8000,
    }},
    ["sus"] = {"custom@suspect", "suspect", "Suspect", options =
    {
        moving = false,
    }},
    ["woowalk"] = {"div@woowalk@test", "woowalk", "Woo Walk", options =
    {
        loop = true
    }},
    ["sturdy3"] = {"div@woowalk@test", "sturdy2", "Get Sturdy", options =
    {
        loop = true
    }},
    ["pastel_fingers"] = {"pastelblood@animation", "pastelblood_clip", "Pastel Fingers", options =
    {
        loop = true,
    }},
    ["dreick"] = {"217@aim2x@animation", "aim2x_clip", "Yeah You", options =
    {
        loop = true,
    }},
    ["neighborhood60"] = {"mvpsign3@animacion", "mvpsign3_clip", "Neighborhood 60s", options =
    {
        group = "gang",
        loop = true,
    }},
    ["fuckgang"] = {"cripsgangsign@animation", "cripsgangsign_clip", "Fuck Gang", options =
    {
        group = "gang",
        loop = true,
    }},
    ["bk_sign"] = {"69nine@animation", "69nine_clip", "Blo Killa", options =
    {
        loop = true,
    }},
    ["chillpose"] = {"chillpose@animation", "chillpose_clip", "Chill Pose", options =
    {
        loop = true,
    }},
    ["couple1"] = {"couple1@animation", "couple1_clip", "Couple 1", options =
    {
        group = "couple",
        loop = true,
    }},
    ["couple2"] = {"couple2@animation", "couple2_clip", "Couple 2", options =
    {
        group = "couple",
        loop = true,
    }},

    ["pockets2"] = {"maosnobolso@animation", "maosnobolso_clip", "Pockets 2", options =
    {
        loop = true,
        moving = true,
    }},
    ["dathrees"] = {"paspose@animation", "paspose_clip", "Da 3s Pose", options =
    {
        loop = true,
    }},
    ["cigarpose"] = {"cigarpose@animation", "cigarpose_clip", "Cigar Pose", options =
    {
        loop = true,
    }},
    ["bkgun2"] = {"drunk@animation", "drunk_clip", "BK Gun Pose", options =
    {
        loop = true,
    }},
    ["packemup"] = {"posepis@animation", "posepis_clip", "Pack Em Up Pose", options =
    {
        loop = true,
    }},
    ["gun_pose"] = {"leangunanimation", "leangun_clip", "Lean Gun Pose", options =
    {
        loop = true,
    }},
    ["whiskapose"] = {"whiskaspose1@stand", "whiskaspose1_makebywhiskas", "Whiska Pose", options =
    {
        loop = true,
    }},
    ["sad_bihh"] = {"whiskaspose2@stand", "whiskaspose2_makebywhiskas", "Sad Bitch", options =
    {
        loop = true,
    }},
    ["whiskapose2"] = {"whiskaspose3@stand", "whiskaspose3_makebywhiskas", "Whiskapose 2", options =
    {
        loop = true,
    }},
    ["holdrackz"] = {"holdracks@animation", "rackz_clip", "Holding Rackz", options =
    {
        loop = true,
    }},
    ["Shiesty Pose"] = {"customdeneme@anim", "customdeneme_clip", "Shiesty Pose", options =
    {
        loop = true,
    }},
    ["nhone_pose"] = {"nhoneanimation", "nhone_clip", "Nhone Pose", options =
    {
        loop = true,
    }},
    ["gangsign_finger"] = {"ceek2animation", "ceek2_clip", "Finger", options =
    {
        group = "gang",
        loop = true,
    }},
    ["4kt_finger"] = {"foek1animation", "foek1_clip", "4KT Finger", options =
    {
        loop = true,
    }},
    ["head_tilt"] = {"drillz@headtilt_anim", "headtilt_clip", "Bad Bitch", options =
    {
        loop = true,
    }},
    ["layonback"] = {"drillz@laydown_anim", "laydown_clip", "Laying Down", options =
    {
        loop = true,
    }},
    ["selfie_wall"] = {"drillz@selfiewall_anim", "selfiewall_clip", "Selfie On Wall", options =
    {
        loop = true,
    }},
    ["sitgirl_pose"] = {"drillz@leanfemalesit_anim", "leanfemalesit_clip", "Female Sit Pose", options =
    {
        loop = true,
    }},
    ["hollon_wait"] = {"drillz@ruby_anim", "ruby_clip", "Female Hollon Wait", options =
    {
        loop = true,
    }},
    ["female_handair"] = {"posing1@animation", "posing1_clip", "Hand In Air Female", options =
    {
        loop = true,
    }},
    ["female_gangpose"] = {"posing2@animation", "posing2_clip", "Female Gang Pose", options =
    {
        group = "gang",
        loop = true,
    }},
    ["back_bird"] = {"posing3@animation", "posing3_clip", "Female Middle Finger", options =
    {
        loop = true,
    }},
    ["west_sign"] = {"sureno@rabbit1", "rabbit_clip", "WestSide", options =
    {
        loop = true,
    }},
    ["east_sign"] = {"sureno@thrtn", "thrtn_clip", "EastSide", options =
    {
        loop = true,
    }},
    ["shiesty_pose2"] = {"ney3@animation", "ney_clip", "Shiesty Pose 2", options =
    {
        loop = true,
    }},
    ["female_peace1"] = {"rollz@walkpeace", "walkpeace_clip", "Female Peace", options =
    {
        loop = true,
    }},
    ["trippiered"] = {"wrldmods@trippieredd", "trippieredd", "Trippie Red", options =
    {
        loop = true,
    }},
    ["move_bihh"] = {"lunyx@random001", "random001", "Quit Looking Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["holding_cash"] = {"syx@cute04", "cute04", "Holding Cash", options =
    {
        loop = true,
        moving = false,
    }},
    ["cute_pose4"] = {"syx@cute05", "cute05", "Cute Pose 4", options =
    {
        loop = true,
        moving = false,
    }},
    ["5nem"] = {"lunyx@rgmp01", "rgmp01", "RGMP Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["wipetear"] = {"lunyx@rgmp02", "rgmp02", "Wipe Tear Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["handspocket2"] = {"lunyx@rgmp03", "rgmp03", "Hands In Pockets 2", options =
    {
        loop = true,
        moving = true,
    }},
    ["gdk"] = {"gdkanimationanimation", "gdkanimation_clip", "GDK", options =
    {
        loop = true,
    }},
    ["moneyspread_1"] = {"moneyspread1@animation", "moneyspread1_clip", "Money Spread 1", options =
    {
        loop = true
    }},
    ["Alchemy"] = {"divined@rpack@new", "alchemy", "Alchemy", options =
    {
        loop = true
    }},
    ["badmood"] = {"divined@rpack@new", "badmood", "Bad Mood", options =
    {
        loop = true
    }},
    ["callme"] = {"divined@rpack@new", "callme", "Call Me", options =
    {
        loop = true
    }},
    ["coronet"] = {"divined@rpack@new", "coronet", "Cornet", options =
    {
        loop = true
    }},
    ["callacab"] = {"divined@rpack@new", "hailcab", "Call A Cab", options =
    {
        loop = true
    }},
    ["mindblown3"] = {"divined@rpack@new", "mindblown", "Mind Blown", options =
    {
        loop = true
    }},
    ["uproar"] = {"divined@rpack@new", "uproar", "Preparing Fight", options =
    {
        loop = true
    }},
    ["yeet"] = {"divined@rpack@new", "yeet", "Yeet", options =
    {
        loop = true
    }},
    ["fuckoffdude"] = {"drillz@femalefuckoff_anim", "fuckoff_clip", "Female Fuck Off", options =
    {
        loop = true
    }},
    ["fuckdaopps"] = {"drillz@fucktheopps_anim", "fucktheopps_clip", "Fuck Da Opps", options =
    {
        loop = true
    }},
    ["fuckyounigha"] = {"drillz@fuckyou_anim", "fuckyou_clip", "Fuck You", options =
    {
        loop = true
    }},
    ["oneleg_pose"] = {"drillz@oneleg_anim", "oneleg_clip", "Female One Leg Pose", options =
    {
        loop = true
    }},
    ["femalethebird"] = {"drillz@thebirdfemale_anim", "thebird_clip", "The Bird Female", options =
    {
        loop = true
    }},
    ["f13_gang"] = {"f13ganganimation", "f13gang_clip", "F13 Gang Pose", options =
    {
        group = "gang",
        loop = true
    }},
    ["criyah"] = {"cosmocrippah", "crippah_clip", "Criyah", options =
    {
        loop = true
    }},
    ["nord_sign"] = {"anim@sureno", "sureno_clip", "Nord Gang Pose", options =
    {
        group = "gang",
        loop = true
    }},
    ["gutta_pose"] = {"anim@guttagang", "gutta_clip", "Gutta Pose", options =
    {
        loop = true
    }},
    ["rifle_relaxed"] = {"anim@fog_rifle_relaxed", "rifle_relaxed_clip", "Holding Rifle", options =
    {
        loop = true,
        moving = false,
    }},
    ["pointman"] = {"anim@stack_pointman", "pointman_clip", "Pointing Rifle", options =
    {
        loop = true,
        moving = false,
    }},
    ["twoman_pd"] = {"anim@stack_two_man", "two_man_clip", "PD Pose", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["threeman_pd"] = {"anim@stack_three_man", "three_man_clip", "PD Pose 2", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["low_leanpd"] = {"anim@highlow_low_lean", "low_lean_clip", "PD Pose 3", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["high_leanpd"] = {"anim@highlow_high_lean", "high_lean_clip", "PD Pose 4", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["pistol_westside"] = {"anim@gang_pistol_westside", "pistol_westside_clip", "Pistol Westside", options =
    {
        loop = true,
        moving = false,
    }},
    ["westside_pose6"] = {"anim@gang_one", "gang_one_clip", "West Side Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["52duece"] = {"anim@gang_two", "gang_two_clip", "52 Duece", options =
    {
        loop = true,
        moving = false,
    }},
    ["femalepeace_2"] = {"anim@peace_selfie", "peace_clip", "Female Peace Gang Pose", options =
    {
        group = "gang",
        loop = true,
        moving = false,
    }},
    ["fsitselfie"] = {"anim@female_selfie_1st_01", "f_selfie_1st_01_clip", "Female Sit Selfie", options =
    {
        loop = true,
        moving = false,
    }},
    ["kneeselfie"] = {"anim@selfie_knees_cute", "knees_cute_clip", "Knees Selfie", options =
    {
        loop = true,
        moving = false,
    }},
    ["mchairlean"] = {"anim@sw_sit_chill", "sit_chill_clip", "Male Lean Chair", options =
    {
        loop = true,
        moving = false,
    }},
    ["swchillpose"] = {"anim@sw_chill_pose", "chill_pose_clip", "SW Chill Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["pdpose5"] = {"anim@stance_handgun", "handgun_clip", "PD Pose 5", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["pdpose7"] = {"anim@shooter_stance", "stance_clip", "PD Pose 7", options =
    {
        group = "police",
        loop = true,
        moving = false,
    }},
    ["thotpose"] = {"thot_pose", "thot_clip", "Thot Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["fyoup"] = {"anim@fuck_you_selfie", "fuck_you_selfie_clip", "Fuck You Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["da5pose"] = {"lunyx@random@v3@pose001", "random@v3@pose001", "Da 5s Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["thinkingc"] = {"lunyx@random@v3@pose002", "random@v3@pose002", "Male Thinking", options =
    {
        loop = true,
        moving = true,
    }},
    ["frailpose"] = {"lunyx@random@v3@pose003", "random@v3@pose003", "Female Rail Pose", options =
    {
        loop = true,
        moving = false,
    }},
    ["twisthips"] = {"lunyx@random@v3@pose004", "random@v3@pose004", "Twisted Hips", options =
    {
        loop = true,
        moving = false,
    }},
    ["holdbag1"] = {"lunyx@random@v3@pose005", "random@v3@pose005", "Holding Bag 1", options =
    {
        loop = true,
        moving = false,
    }},
    ["ewwpose"] = {"lunyx@random@v3@pose006", "random@v3@pose006", "Eww Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["unipeace"] = {"lunyx@random@v3@pose007", "random@v3@pose007", "Bro Peace Pose", options =
    {
        loop = true,
        moving = true,
    }},

    ["sispeace"] = {"lunyx@random@v3@pose008", "random@v3@pose008", "Sis Peace Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["rockstapocket"] = {"lunyx@random@v3@pose009", "random@v3@pose009", "Rockstar Pose", options =
    {
        loop = true,
        moving = true,
    }},
    ["holdsalt"] = {"lunyx@random@v3@pose010", "random@v3@pose010", "Holding Salt", options =
    {
        loop = true,
        moving = true,
    }},
    ["handovahead"] = {"lunyx@random@v3@pose011", "random@v3@pose011", "Hand Over Head", options =
    {
        loop = true,
        moving = true,
    }},
    ["handovahead2"] = {"lunyx@random@v3@pose012", "random@v3@pose012", "Hand Over Head 2", options =
    {
        loop = true,
        moving = true,
    }},
    ["highpeace"] = {"lunyx@random@v3@pose013", "random@v3@pose013", "High Peace", options =
    {
        loop = true,
        moving = true,
    }},
    ["lowpeace"] = {"lunyx@random@v3@pose014", "random@v3@pose014", "Low Peace", options =
    {
        loop = true,
        moving = true,
    }},
    ["ladysit"] = {"lunyx@random@v3@pose015", "random@v3@pose015", "Lady Sit", options =
    {
        loop = true,
        moving = false,
        sitWidth = 0.473,
        preset = "sit",
        sitOffset = vec3(0.0, -0.07, 0.525)
    }},
    ["ladysit2"] = {"lunyx@random@v3@pose016", "random@v3@pose016", "Lady Sit 2", options =
    {
        loop = true,
        moving = false,
    }},
    ["hugmyself"] = {"lunyx@random@v3@pose017", "random@v3@pose017", "Hug Myself", options =
    {
        group = "couple",
        loop = true,
        moving = true,
    }},
    ["hornears"] = {"lunyx@random@v3@pose018", "random@v3@pose018", "Horn Ears", options =
    {
        loop = true,
        moving = true,
    }},
    ["poppa"] = {"lunyx@random@v3@pose019", "random@v3@pose019", "Poppa Selfie", options =
    {
        loop = true,
        moving = true,
    }},
    ["ladypose3"] = {"lunyx@random@v3@pose020", "random@v3@pose020", "Lady Pose 3", options =
    {
        loop = true,
        moving = false,
    }},
    ["ladyhips"] = {"testanim@alina", "testanim_clip", "Lady Hips Pose", options =
    {
        loop = true,
    }},
    ["hoepose"] = {"hoe@anim", "hoe_clip", "Hoe Pose", options =
    {
        loop = true,
    }},
    ["hoepose2"] = {"hoe2@anim", "hoe2_clip", "Hoe Pose 2", options =
    {
        loop = true,
    }},
    ["doggystyle"] = {"expertmode@anim", "expertmode_clip", "Doggy Style High", options =
    {
        loop = true,
    }},
    ["hiptilt"] = {"pose1@anim", "pose1_clip", "Hips Tilt Pose", options =
    {
        loop = true,
    }},
    ["doggystyle2"] = {"expertmode2@anim", "expertmode2_clip", "Doggy Style Low", options =
    {
        loop = true,
    }},
    ["onefootpose"] = {"1foot@anim", "1foot_clip", "1 Foot Pose", options =
    {
        loop = true,
    }},
    ["glovebox"] = {"car1@anim", "car1_clip", "Dig Glovebox", options =
    {
        loop = true,
    }},
    ["carpose2"] = {"car2@anim", "car2_clip", "Car Pose 2", options =
    {
        loop = true,
    }},
    ["haiphuthon"] = {"divined@drpack@new", "haiphuthon", "Haiphuthon", options =
    {
        loop = true
    }},
    ["tokyochall"] = {"divined@drpack@new", "tokyochall", "Tokyo Challenge", options =
    {
        loop = true
    }},
    ["circlecrunch"] = {"custom@circle_crunch", "circle_crunch", "Circle Crunch", options =
    {
        loop = true,
        moving = false,
    }},

    ["pb_wd1a"] = {
        "pbxpb@weddingdaypk",
        "pb1a",
        "Wedding Day 1a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd1b"] = {
        "pbxpb@weddingdaypk",
        "pb1b",
        "Wedding Day 1b",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd2a"] = {
        "pbxpb@weddingdaypk",
        "pb2a",
        "Wedding Day 2a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd2b"] = {
        "pbxpb@weddingdaypk",
        "pb2b",
        "Wedding Day 2b",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd3a"] = {
        "pbxpb@weddingdaypk",
        "pb3a",
        "Wedding Day 3a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd3b"] = {
        "pbxpb@weddingdaypk",
        "pb3b",
        "Wedding Day 3b",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd4a"] = {
        "pbxpb@weddingdaypk",
        "pb4a",
        "Wedding Day 4a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd4"] = {
        "pbxpb@weddingdaypk",
        "pb4b",
        "Wedding Day 4b",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd5a"] = {
        "pbxpb@weddingdaypk",
        "pb5a",
        "Wedding Day 5a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd5b"] = {
        "pbxpb@weddingdaypk",
        "pb5b",
        "Wedding Day 5b",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd6a"] = {
        "pbxpb@weddingdaypk",
        "pb6a",
        "Wedding Day 6a",
        options = {
            group = "couple",
            loop = true
        }
    },
    ["pb_wd6b"] = {
        "pbxpb@weddingdaypk",
        "pb6b",
        "Wedding Day 6b",
        options = {
            group = "couple",
            loop = true
        }
    },
}