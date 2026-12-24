--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

if MAP == 'london' then
    CFG.Casinos = {}
else
    CFG.Casinos = {
        ['diamond_casino'] = {
            insideCoords = vector3(980.400, 51.388, 69.223),
            chipsPed = { model = `u_f_m_casinocash_01`, coords = vector4(949.903, 33.404, 70.664, 57.437) },
            rouletteTables = {
                {
                    model = `vw_prop_casino_roulette_01`,
                    coords = vec3(998.9738, 57.7717, 68.4328),
                    heading = 13.0,
                    ped = { model = `s_m_y_casino_01`, variation = 1 },
                    spawn = true
                },
                {
                    model = `vw_prop_casino_roulette_01`,
                    coords = vec3(999.8859, 54.4033, 68.4328),
                    heading = 193.0,
                    ped = { model = `s_f_y_casino_01`, variation = 1 },
                    spawn = true
                },
                {
                    model = `vw_prop_casino_roulette_01`,
                    coords = vec3(1004.7904, 57.2951, 68.4328),
                    heading = 283.0,
                    ped = { model = `s_f_y_casino_01`, variation = 3 },
                    spawn = true
                },
                {
                    model = `vw_prop_casino_roulette_01b`,
                    coords = vec3(984.3021, 55.9354, 69.2328),
                    heading = 344.0,
                    ped = { model = `s_m_y_casino_01`, variation = 3 },
                    spawn = true
                },
                {
                    model = `vw_prop_casino_roulette_01b`,
                    coords = vec3(982.1644, 52.2040, 69.2328),
                    heading = 284.0,
                    ped = { model = `s_f_y_casino_01`, variation = 5 },
                    spawn = true
                },
                {
                    model = `vw_prop_casino_roulette_01b`,
                    coords = vec3(985.9124, 49.0105, 69.2328),
                    heading = 224.0,
                    ped = { model = `s_m_y_casino_01`, variation = 4 },
                    spawn = true
                },
            },
            holdemTables = {
                { model = 'unity_holdem_table_small', coords = vec3(994.9095, 58.2183, 68.4328), heading = 63.0, spawn = true, ped = { model = `s_f_y_casino_01`, variation = 3 } },
                { model = 'unity_holdem_table_small', coords = vec3(998.4394, 61.0319, 68.4328), heading = 13.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 4 } },
                { model = 'unity_holdem_table_small', coords = vec3(996.3485, 51.7359, 68.4328), heading = 143.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 2 } },
                { model = 'unity_holdem_table_small', coords = vec3(1000.8312, 50.8807, 68.4328), heading = 198.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 1 } },
                { model = 'unity_holdem_table_small', coords = vec3(1004.0335, 53.2874, 68.4328), heading = 237.7, spawn = true, ped = { model = `s_f_y_casino_01`, variation = 2 } },
                { model = 'unity_holdem_table_small', coords = vec3(1002.3830, 60.5079, 68.4328), heading = 333.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 5 } }
            },
            blackjackTables = {
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(993.2344, 43.6160, 69.2328), heading = 283.0, spawn = true, ped = { model = `s_f_y_casino_01`, variation = 4 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(991.4650, 40.0943, 69.2328), heading = 203.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 8 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(987.2684, 42.2034, 69.2327), heading = 102.7, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 7 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(989.0378, 45.7245, 69.2327), heading = 27.7, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 6 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(985.9037, 60.5594, 69.2327), heading = 182.7, spawn = true, ped = { model = `s_f_y_casino_01`, variation = 4 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(982.4893, 62.9040, 69.2327), heading = 102.7, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 6 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(985.0480, 66.6303, 69.2328), heading = 8.0, spawn = true, ped = { model = `s_m_y_casino_01`, variation = 4 } },
                { model = `vw_prop_casino_blckjack_01b`, coords = vec3(988.4625, 64.2856, 69.2328), heading = 283.0, spawn = true, ped = { model = `s_f_y_casino_01`, variation = 5 } }
            },
            insideTrackScreens = {
                vec3(947.813843, 76.115273, 69.032761),
                vec3(948.715149, 76.323349, 69.032761),
                vec3(952.550842, 77.245674, 69.032555),
                vec3(953.452209, 77.453285, 69.032761),
                vec3(954.450928, 77.683861, 69.032761),
                vec3(955.352234, 77.891937, 69.032761),
                vec3(959.198792, 78.743683, 69.032761),
                vec3(960.100037, 78.951767, 69.032761),
                vec3(947.731140, 78.918503, 69.032761),
                vec3(948.632446, 79.126595, 69.032761),
                vec3(951.932312, 79.924713, 69.032761),
                vec3(952.833618, 80.132797, 69.032761),
                vec3(953.832336, 80.363373, 69.032761),
                vec3(954.733521, 80.571930, 69.032761),
                vec3(958.044250, 81.299484, 69.032761),
                vec3(958.945557, 81.507553, 69.032761)
            },
            slotsMachinesCoords = {
            },
            insideTrackBigScreenCoords = vec3(954.099, 85.433, 72.098),
            blackjackPercentage = 1,
            insideTrackPercentage = 10,
            roulettePercentage = 4,
            slotMachinePercentage = 4,
        }
    }
end

CFG.CasinoChipPrice = 50

CFG.LuckyWheels = {}

CFG.DefaultSlotsMachineBet = 100
CFG.MaxSlotsMachineBet = 1000

CFG.SlotsMachineMessages = {
    LOSE = i18n('too_bad'),
    WIN = i18n('casino_slots_win'),
    JACKPOT = i18n('casino_slots_jackpot'),
    WELCOME = i18n('casino_slots_welcome'),
    START = i18n('casino_slots_start')
}

CFG.RouletteTimeBeforeSpin = DEV and 30 * 1000 or 40 * 1000

CFG.PokerTimeBeforeStart = DEV and 20 * 1000 or 40 * 1000
CFG.PokerTimeToPlay = 15 * 1000

CFG.BlackjackTimeBeforeStart = DEV and 15 * 1000 or 40 * 1000
CFG.BlackjackTimeToPlay = 45 * 1000

CFG.HoldemTimeBeforeStart = DEV and 5 * 1000 or 10 * 1000
CFG.HoldemTimeToPlay = DEV and 20 * 1000 or 30 * 1000
CFG.HoldemSmallBlind = 50
CFG.HoldemBigBlind = 100
CFG.HoldemMinBuyIn = 2000
CFG.HoldemMaxBuyIn = 20000

CFG.InsideTrackBetMultiplier = 3
CFG.InsideTrackRaceDuration = DEV and 20 or 60
CFG.InsideTrackTimeBeforeRace = DEV and 60 * 1000 or 60 * 1000 * 5

Modules.Get('casino-gta5'):CFG(CFG)