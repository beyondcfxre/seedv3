--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local worldEditorMod = Modules.Get('world-editor')

local function getLuckyWheelsManager()
    return IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('lucky-wheels') or worldEditorMod.GetNodeManager('lucky-wheels')
end

function m.GetLuckyWheel(wheelId)
    local manager = getLuckyWheelsManager()
    return manager and manager:GetNode(wheelId) or nil
end

function m.GetAllLuckyWheels()
    local manager = getLuckyWheelsManager()
    return manager and manager:GetAllNodes() or {}
end

m.Errors = {
    [0x1] = i18n('generic_error'),
    [0x2] = i18n('not_enough_money'),
    [0x3] = i18n('casino_err_not_enough_chips'),
    [0x4] = i18n('casino_err_seat_taken'),
    [0x5] = i18n('casino_err_game_unavailable'),
    [0x6] = i18n('casino_err_bet_too_high'),
    [0x7] = i18n('casino_err_already_bet_race'),
    [0x8] = i18n('casino_err_closed'),
    [0x9] = i18n('casino_err_bet_too_low'),
    [0xA] = i18n('casino_err_already_bet'),
    [0xB] = i18n('casino_err_cannot_pay'),
    [0xC] = i18n('casino_err_wheel_spinning'),
    [0xD] = i18n('casino_err_wheel_cooldown'),
    [0xE] = i18n('casino_err_table_not_enough_chips'),
    [0xF] = i18n('casino_err_not_your_turn'),
    [0x10] = i18n('casino_err_invalid_action'),
    [0x11] = i18n('casino_err_invalid_raise')
}

m.PokerCheckCallControl = 191
m.PokerRaiseControl = 74
m.PokerAllInControl = 73
m.PokerLookCardsControl = 22
m.PokerRulesControl = 45
m.HoldemFoldControl = 44

m.LeaveControl = 194
m.ChangeBetControl = 22
m.MakeSpinControl = 191
m.RouletteBetControl = 24
m.ChangeCameraControl = 21
m.TableBetControl = 191
m.PokerPlayControl = 74
m.BlackjackDoubleControl = 74
m.BlackjackStayControl = 191
m.BlackjackRequestControl = 73

m.LuckyWheelAnimDict = 'anim_casino_a@amb@casino@games@lucky7wheel@male'
m.LuckyWheelAnimDictFemale = 'anim_casino_a@amb@casino@games@lucky7wheel@female'
m.LuckyWheelSpinAnim = 'enter_to_armraisedidle'

m.DealerVariations = {
    [`s_m_y_casino_01`] = {
        {
            vars = {
                { 0, 2, 2, 0 },
                { 1, 1, 0, 0 },
                { 2, 4, 0, 0 },
                { 3, 0, 3, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 2, 1, 0 },
                { 1, 1, 0, 0 },
                { 2, 2, 0, 0 },
                { 3, 0, 3, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 2, 1, 0 },
                { 1, 1, 0, 0 },
                { 2, 2, 0, 0 },
                { 3, 0, 3, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 4, 2, 0 },
                { 1, 1, 0, 0 },
                { 2, 3, 0, 0 },
                { 3, 0, 0, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 4, 0, 0 },
                { 1, 1, 0, 0 },
                { 2, 0, 0, 0 },
                { 3, 0, 0, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 5, 2, 0 },
                { 1, 1, 0, 0 },
                { 2, 1, 0, 0 },
                { 3, 0, 3, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 1, 0, 0 },
                { 1, 1, 0, 0 },
                { 2, 1, 0, 0 },
                { 3, 0, 2, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            },
            customVoiceName = `S_M_Y_Casino_01_WHITE_01`
        },

        {
            vars = {
                { 0, 3, 0, 0 },
                { 1, 1, 0, 0 },
                { 2, 2, 0, 0 },
                { 3, 0, 0, 0 },
                { 4, 0, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 1, 0, 0 },
                { 10, 1, 0, 0 },
                { 11, 1, 0, 0 }
            }
        }
    },
    [`s_f_y_casino_01`] = {
        {
            vars = {
                { 0, 2, 0, 0 },
                { 1, 0, 0, 0 },
                { 2, 2, 0, 0 },
                { 3, 2, 3, 0 },
                { 4, 0, 0, 0 },
                { 6, 0, 0, 0 },
                { 7, 0, 0, 0 },
                { 8, 2, 0, 0 },
                { 10, 0, 0, 0 },
                { 11, 0, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 2, 1, 0 },
                { 1, 0, 0, 0 },
                { 2, 2, 1, 0 },
                { 3, 3, 3, 0 },
                { 4, 1, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 2, 0, 0 },
                { 8, 3, 0, 0 },
                { 10, 0, 0, 0 },
                { 11, 0, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 4, 0, 0 },
                { 1, 0, 0, 0 },
                { 2, 4, 0, 0 },
                { 3, 2, 1, 0 },
                { 4, 1, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 1, 0, 0 },
                { 8, 2, 0, 0 },
                { 10, 0, 0, 0 },
                { 11, 0, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 3, 0, 0 },
                { 1, 0, 0, 0 },
                { 2, 0, 0, 0 },
                { 3, 0, 1, 0 },
                { 4, 1, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 1, 0, 0 },
                { 8, 2, 0, 0 },
                { 10, 0, 0, 0 },
                { 11, 0, 0, 0 }
            }
        },

        {
            vars = {
                { 0, 5, 1, 0 },
                { 1, 0, 0, 0 },
                { 2, 5, 0, 0 },
                { 3, 0, 2, 0 },
                { 4, 1, 0, 0 },
                { 6, 1, 0, 0 },
                { 7, 1, 0, 0 },
                { 8, 2, 0, 0 },
                { 10, 0, 0, 0 },
                { 11, 0, 0, 0 }
            },
            customVoiceName = `S_F_Y_Casino_01_LATINA_01`
        }
    }
}

m.SlotsMachinesModels = {
    `vw_prop_casino_slot_01a`,
    `vw_prop_casino_slot_06a`,
    `vw_prop_casino_slot_05a`,
    `vw_prop_casino_slot_08a`,
    `vw_prop_casino_slot_07a`,
    `vw_prop_casino_slot_02a`,
    `vw_prop_casino_slot_04a`,
    `vw_prop_casino_slot_03a`,
}

m.SlotsMachinesData = {
    [`vw_prop_casino_slot_01a`] = {
        renderTargetName = 'machine_01a',
        reelModel = 'vw_prop_casino_slot_01a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_ak_npc_sounds',
        theme = 1
    },
    [`vw_prop_casino_slot_06a`] = {
        renderTargetName = 'machine_06a',
        reelModel = 'vw_prop_casino_slot_06a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_kd_npc_sounds',
        theme = 6
    },
    [`vw_prop_casino_slot_05a`] = {
        renderTargetName = 'machine_05a',
        reelModel = 'vw_prop_casino_slot_05a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_ds_npc_sounds',
        theme = 5
    },
    [`vw_prop_casino_slot_08a`] = {
        renderTargetName = 'machine_08a',
        reelModel = 'vw_prop_casino_slot_08a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_hz_npc_sounds',
        theme = 8
    },
    [`vw_prop_casino_slot_07a`] = {
        renderTargetName = 'machine_07a',
        reelModel = 'vw_prop_casino_slot_07a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_td_npc_sounds',
        theme = 7
    },
    [`vw_prop_casino_slot_02a`] = {
        renderTargetName = 'machine_02a',
        reelModel = 'vw_prop_casino_slot_02a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_ir_npc_sounds',
        theme = 2
    },
    [`vw_prop_casino_slot_04a`] = {
        renderTargetName = 'machine_04a',
        reelModel = 'vw_prop_casino_slot_04a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_fs_npc_sounds',
        theme = 4
    },
    [`vw_prop_casino_slot_03a`] = {
        renderTargetName = 'machine_03a',
        reelModel = 'vw_prop_casino_slot_03a_reels',
        audioRef = 'dlc_vw_casino_slot_machine_rsr_npc_sounds',
        theme = 3
    }
}

m.ReelsSymbolsRotations = {
    [1] = 0.0,
    [2] = 23.0,
    [3] = 45.0,
    [4] = 68.0,
    [5] = 113.0,
    [6] = 158.0
}

m.CardsModels = {
    `vw_prop_cas_card_club_ace`,
    `vw_prop_cas_card_club_02`,
    `vw_prop_cas_card_club_03`,
    `vw_prop_cas_card_club_04`,
    `vw_prop_cas_card_club_05`,
    `vw_prop_cas_card_club_06`,
    `vw_prop_cas_card_club_07`,
    `vw_prop_cas_card_club_08`,
    `vw_prop_cas_card_club_09`,
    `vw_prop_cas_card_club_10`,
    `vw_prop_cas_card_club_jack`,
    `vw_prop_cas_card_club_queen`,
    `vw_prop_cas_card_club_king`,
    `vw_prop_cas_card_dia_ace`,
    `vw_prop_cas_card_dia_02`,
    `vw_prop_cas_card_dia_03`,
    `vw_prop_cas_card_dia_04`,
    `vw_prop_cas_card_dia_05`,
    `vw_prop_cas_card_dia_06`,
    `vw_prop_cas_card_dia_07`,
    `vw_prop_cas_card_dia_08`,
    `vw_prop_cas_card_dia_09`,
    `vw_prop_cas_card_dia_10`,
    `vw_prop_cas_card_dia_jack`,
    `vw_prop_cas_card_dia_queen`,
    `vw_prop_cas_card_dia_king`,
    `vw_prop_cas_card_hrt_ace`,
    `vw_prop_cas_card_hrt_02`,
    `vw_prop_cas_card_hrt_03`,
    `vw_prop_cas_card_hrt_04`,
    `vw_prop_cas_card_hrt_05`,
    `vw_prop_cas_card_hrt_06`,
    `vw_prop_cas_card_hrt_07`,
    `vw_prop_cas_card_hrt_08`,
    `vw_prop_cas_card_hrt_09`,
    `vw_prop_cas_card_hrt_10`,
    `vw_prop_cas_card_hrt_jack`,
    `vw_prop_cas_card_hrt_queen`,
    `vw_prop_cas_card_hrt_king`,
    `vw_prop_cas_card_spd_ace`,
    `vw_prop_cas_card_spd_02`,
    `vw_prop_cas_card_spd_03`,
    `vw_prop_cas_card_spd_04`,
    `vw_prop_cas_card_spd_05`,
    `vw_prop_cas_card_spd_06`,
    `vw_prop_cas_card_spd_07`,
    `vw_prop_cas_card_spd_08`,
    `vw_prop_cas_card_spd_09`,
    `vw_prop_cas_card_spd_10`,
    `vw_prop_cas_card_spd_jack`,
    `vw_prop_cas_card_spd_queen`,
    `vw_prop_cas_card_spd_king`
}

m.PokerCardsValues = {
    [2] = 2,
    [15] = 2,
    [28] = 2,
    [41] = 2,
    [3] = 3,
    [16] = 3,
    [29] = 3,
    [42] = 3,
    [4] = 4,
    [17] = 4,
    [30] = 4,
    [43] = 4,
    [5] = 5,
    [18] = 5,
    [31] = 5,
    [44] = 5,
    [6] = 6,
    [19] = 6,
    [32] = 6,
    [45] = 6,
    [7] = 7,
    [20] = 7,
    [33] = 7,
    [46] = 7,
    [8] = 8,
    [21] = 8,
    [34] = 8,
    [47] = 8,
    [9] = 9,
    [22] = 9,
    [35] = 9,
    [48] = 9,
    [10] = 10,
    [23] = 10,
    [36] = 10,
    [49] = 10,
    [11] = 11,
    [24] = 11,
    [37] = 11,
    [50] = 11,
    [12] = 12,
    [25] = 12,
    [38] = 12,
    [51] = 12,
    [13] = 13,
    [26] = 13,
    [39] = 13,
    [52] = 13,
    [1] = 14,
    [14] = 14,
    [27] = 14,
    [40] = 14
}

m.BlackjackCardsValues = {
    [2] = 2,
    [15] = 2,
    [28] = 2,
    [41] = 2,
    [3] = 3,
    [16] = 3,
    [29] = 3,
    [42] = 3,
    [4] = 4,
    [17] = 4,
    [30] = 4,
    [43] = 4,
    [5] = 5,
    [18] = 5,
    [31] = 5,
    [44] = 5,
    [6] = 6,
    [19] = 6,
    [32] = 6,
    [45] = 6,
    [7] = 7,
    [20] = 7,
    [33] = 7,
    [46] = 7,
    [8] = 8,
    [21] = 8,
    [34] = 8,
    [47] = 8,
    [9] = 9,
    [22] = 9,
    [35] = 9,
    [48] = 9,
    [10] = 10,
    [23] = 10,
    [36] = 10,
    [49] = 10,
    [11] = 10,
    [24] = 10,
    [37] = 10,
    [50] = 10,
    [12] = 10,
    [25] = 10,
    [38] = 10,
    [51] = 10,
    [13] = 10,
    [26] = 10,
    [39] = 10,
    [52] = 10,
    [1] = 11,
    [14] = 11,
    [27] = 11,
    [40] = 11
}

m.InsideTrackHorsesPresets = {
    { 15553363, 5474797, 9858144, 4671302 },
    { 16724530, 3684408, 14807026, 16777215 },
    { 13560920, 15582764, 16770746, 7500402 },
    { 16558591, 5090807, 10446437, 7493977 },
    { 5090807, 16558591, 3815994, 9393493 },
    { 16269415, 16767010, 10329501, 16777215 },
    { 2263807, 16777215, 9086907, 3815994 },
    { 4879871, 16715535, 3815994, 16777215 },
    { 16777215, 2263807, 16769737, 15197642 },
    { 16338779, 16777215, 11166563, 6974058 },
    { 16777215, 16559849, 5716493, 3815994 },
    { 16760644, 3387257, 16701597, 16777215 },
    { 6538729, 2249420, 16777215, 3815994 },
    { 15913534, 15913534, 16304787, 15985375 },
    { 15655629, 16240452, 16760474, 13664854 },
    { 16320263, 16777215, 14920312, 16773316 },
    { 7176404, 15138618, 6308658, 13664854 },
    { 4879871, 8453903, 11382189, 15724527 },
    { 16777215, 16777215, 16754809, 16777215 },
    { 16732497, 16732497, 3815994, 16777215 },
    { 5739220, 5739220, 11382189, 15724527 },
    { 16712909, 6935639, 8742735, 3877137 },
    { 2136867, 16777215, 16761488, 3877137 },
    { 3118422, 10019244, 14932209, 6121086 },
    { 2136867, 10241979, 8081664, 3815994 },
    { 16769271, 13724403, 9852728, 14138263 },
    { 13724403, 16769271, 6444881, 14138263 },
    { 10017279, 4291288, 16304787, 15985375 },
    { 1071491, 4315247, 14935011, 6121086 },
    { 3861944, 16627705, 14932209, 6121086 },
    { 15583546, 4671303, 11836798, 3090459 },
    { 15567418, 4671303, 9985296, 3815994 },
    { 5701417, 16711680, 16771760, 6970713 },
    { 16760303, 5986951, 12353664, 15395562 },
    { 8907670, 2709022, 9475214, 4278081 },
    { 5429688, 6400829, 16777215, 16773316 },
    { 15138618, 5272210, 14920312, 16773316 },
    { 10241979, 12396337, 14920312, 15395562 },
    { 16777215, 13481261, 13667152, 3815994 },
    { 5077874, 16777215, 15444592, 7820105 },
    { 10408040, 2960685, 7424036, 10129549 },
    { 7754308, 16777215, 12944259, 3815994 },
    { 16736955, 16106560, 16771760, 6970713 },
    { 16106560, 16770224, 16767659, 15843765 },
    { 9573241, 14703194, 9789279, 3815994 },
    { 44799, 14703194, 10968156, 16777215 },
    { 7143224, 16753956, 10975076, 4210752 },
    { 7895160, 4013373, 5855577, 11645361 },
    { 16075595, 6869196, 13530742, 7105644 },
    { 16090955, 6272992, 16777215, 16777215 },
    { 13313356, 13313356, 5849409, 11623516 },
    { 13911070, 5583427, 14935011, 6121086 },
    { 8604661, 10408040, 12944259, 3815994 },
    { 9716612, 2960685, 16767659, 6708313 },
    { 7806040, 16777215, 16765601, 14144436 },
    { 15632075, 11221989, 16777215, 16770037 },
    { 1936722, 14654697, 16763851, 3815994 },
    { 10377543, 3815994, 14807026, 16777215 },
    { 16775067, 11067903, 16770746, 7500402 },
    { 16741712, 8669718, 16777215, 16777215 },
    { 16515280, 6318459, 3815994, 9393493 },
    { 65526, 16515280, 10329501, 16777215 },
    { 16711680, 4783925, 3815994, 3815994 },
    { 65532, 4783925, 16766671, 15197642 },
    { 16760303, 16760303, 3815994, 14207663 },
    { 16770048, 16770048, 3815994, 3815994 },
    { 16737792, 16737792, 11166563, 6974058 },
    { 12773119, 12773119, 5716493, 3815994 },
    { 16777215, 16763043, 16701597, 16777215 },
    { 6587161, 6587161, 16777215, 3815994 },
    { 6329328, 16749602, 3815994, 3815994 },
    { 15793920, 16519679, 14920312, 15395562 },
    { 15466636, 10724259, 16760474, 13664854 },
    { 11563263, 327629, 6308658, 13664854 },
    { 58867, 16777215, 16754809, 8082236 },
    { 4909311, 16777215, 5849409, 11623516 },
    { 3700643, 7602233, 9852728, 14138263 },
    { 16777215, 1017599, 8742735, 3877137 },
    { 16772022, 16772022, 16761488, 3877137 },
    { 7849983, 5067443, 8081664, 3815994 },
    { 15913534, 7602233, 6444881, 14138263 },
    { 12320733, 16775618, 11836798, 3090459 },
    { 15240846, 16777215, 9985296, 3815994 },
    { 14967137, 3702939, 3815994, 14207663 },
    { 6343571, 3702939, 12353664, 15395562 },
    { 16761374, 15018024, 9475214, 4278081 },
    { 16743936, 3756172, 16777215, 16773316 },
    { 2899345, 5393472, 16777215, 4210752 },
    { 11645361, 16777215, 16771542, 10123632 },
    { 3421236, 5958825, 16771542, 3815994 },
    { 15851871, 5395026, 15444592, 7820105 },
    { 16777215, 9463517, 7424036, 10129549 },
    { 16760556, 16733184, 16767659, 15843765 },
    { 4781311, 15771930, 16765601, 14144436 },
    { 16760556, 10287103, 16767659, 6708313 },
    { 13083490, 16777215, 9789279, 3815994 },
    { 13810226, 9115524, 5855577, 11645361 },
    { 14176336, 9115524, 13530742, 7105644 },
    { 16770310, 16751169, 16772294, 16777215 }
}