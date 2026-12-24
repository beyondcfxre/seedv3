--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.ValidOvenItems = {
    ['seizure'] = 0,

    ['weapon_tecpistol'] = 825000,
    ['weapon_appistol'] = 200000,
    ['weapon_snspistol'] = 140000,
    ['weapon_pistol'] = 224000,
    ['weapon_vintagepistol'] = 210000,
    ['weapon_pistol50'] = 320000,
    ['weapon_heavypistol'] = 364000,
    ['weapon_revolver'] = 392000,

    ['weapon_knife'] = 3000,
    ['weapon_dagger'] = 4000,
    ['weapon_knuckle'] = 1000,
    ['weapon_bat'] = 1000,
    ['weapon_switchblade'] = 4000,
    ['weapon_stone_hatchet'] = 2000,
    ['weapon_battleaxe'] = 5000,
    ['weapon_hatchet'] = 4000,

    ['weapon_machinepistol'] = 259000,
    ['weapon_sawnoffshotgun'] = 320000,
    ['weapon_minismg'] = 370000,
    ['weapon_microsmg'] = 525000,
    ['weapon_smg'] = 960000,

    ['weapon_gusenberg'] = 1005000,
    ['weapon_compactrifle'] = 1500000,
    ['weapon_militaryrifle'] = 4200000,
    ['weapon_assaultrifle'] = 17500000,
    ['weapon_battlerifle'] = 2500000,

    ['new_meth_pooch'] = 2500,
    ['new_weed_pooch'] = 650,
    ['new_opium_pooch'] = 2100,
    ['new_coke_pooch'] = 2600,

    ['weed_seed'] = 120,
    ['coca_seed'] = 135,
    ['opium_seed'] = 125
}

CFG.ClosestVehiclesMinDistance = 10.0

Modules.Get('items-ovens-gta5'):CFG(CFG)
