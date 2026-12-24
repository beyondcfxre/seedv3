--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("armories-gta5")
local CFG = m:CFG()

local weaponsMod = Modules.Get('weapons')

local worldEditorMod = Modules.Get('world-editor')

local ENGRAVED_WEAPON_COMPS = {
    [`COMPONENT_PISTOL_VARMOD_LUXE`] = true,
    [`COMPONENT_COMBATPISTOL_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_HEAVYPISTOL_VARMOD_LUXE`] = true,
    [`COMPONENT_APPISTOL_VARMOD_LUXE`] = true,
    [`COMPONENT_MICROSMG_VARMOD_LUXE`] = true,
    [`COMPONENT_SMG_VARMOD_LUXE`] = true,
    [`COMPONENT_ASSAULTRIFLE_VARMOD_LUXE`] = true,
    [`COMPONENT_CARBINERIFLE_VARMOD_LUXE`] = true,
    [`COMPONENT_ADVANCEDRIFLE_VARMOD_LUXE`] = true,
    [`COMPONENT_MG_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_COMBATMG_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_PUMPSHOTGUN_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_SNIPERRIFLE_VARMOD_LUXE`] = true,
    [`COMPONENT_MARKSMANRIFLE_VARMOD_LUXE`] = true,
    [`COMPONENT_ASSAULTSMG_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_PISTOL50_VARMOD_LUXE`] = true,
    [`COMPONENT_SAWNOFFSHOTGUN_VARMOD_LUXE`] = true,
    [`COMPONENT_BULLPUPRIFLE_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_SNSPISTOL_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_SPECIALCARBINE_VARMOD_LOWRIDER`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_BASE`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_PIMP`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_BALLAS`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_DOLLAR`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_DIAMOND`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_HATE`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_LOVE`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_PLAYER`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_KING`] = true,
    [`COMPONENT_KNUCKLE_VARMOD_VAGOS`] = true,
    [`COMPONENT_SWITCHBLADE_VARMOD_BASE`] = true,
    [`COMPONENT_SWITCHBLADE_VARMOD_VAR1`] = true,
    [`COMPONENT_SWITCHBLADE_VARMOD_VAR2`] = true,
    [`COMPONENT_BAT_VARMOD_XM3`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_01`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_02`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_03`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_04`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_05`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_06`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_07`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_08`] = true,
    [`COMPONENT_BAT_VARMOD_XM3_09`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_01`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_02`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_03`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_04`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_05`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_06`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_07`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_08`] = true,
    [`COMPONENT_KNIFE_VARMOD_XM3_09`] = true,
    [`COMPONENT_REVOLVER_VARMOD_BOSS`] = true,
    [`COMPONENT_REVOLVER_VARMOD_GOON`] = true,
    [`COMPONENT_GUNRUN_MK2_UPGRADE`] = true,
    [`COMPONENT_APPISTOL_VARMOD_SECURITY`] = true,
    [`COMPONENT_PUMPSHOTGUN_VARMOD_SECURITY`] = true,
    [`COMPONENT_MICROSMG_VARMOD_SECURITY`] = true,
    [`COMPONENT_PUMPSHOTGUN_VARMOD_XM3`] = true,
    [`COMPONENT_MICROSMG_VARMOD_XM3`] = true,
    [`COMPONENT_MICROSMG_VARMOD_FRN`] = true
}

function m.IsWeaponCompEngraved(componentHash)
    return ENGRAVED_WEAPON_COMPS[normalizeHash(componentHash)] ~= nil
end

local CAMO_MOD_WEAPON_COMPS = {
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_ASSAULTRIFLE_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_CARBINERIFLE_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_COMBATMG_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_HEAVYSNIPER_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_PISTOL_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_SMG_MK2_CAMO_IND_01`] = true,

    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_PUMPSHOTGUN_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_REVOLVER_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_SNSPISTOL_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_MARKSMANRIFLE_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_SPECIALCARBINE_MK2_CAMO_IND_01`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_02`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_03`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_04`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_05`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_06`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_07`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_08`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_09`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_10`] = true,
    [`WEAPONCOMPONENT_DLC_BULLPUPRIFLE_MK2_CAMO_IND_01`] = true,

    [`WEAPONCOMPONENT_DLC_HEAVYRIFLE_CAMO`] = true,
    [`component_heavyrifle_camo1`] = true
}

function m.IsWeaponCompACamoMod(componentHash)
    return CAMO_MOD_WEAPON_COMPS[normalizeHash(componentHash)] ~= nil
end

local MK2_VARIANTS <const> = {
    [`WEAPON_PISTOL_MK2`] = true,
    [`WEAPON_SMG_MK2`] = true,
    [`WEAPON_ASSAULTRIFLE_MK2`] = true,
    [`WEAPON_CARBINERIFLE_MK2`] = true,
    [`WEAPON_COMBATMG_MK2`] = true,
    [`WEAPON_HEAVYSNIPER_MK2`] = true,

    [`WEAPON_PUMPSHOTGUN_MK2`] = true,
    [`WEAPON_SPECIALCARBINE_MK2`] = true,
    [`WEAPON_SNSPISTOL_MK2`] = true,
    [`WEAPON_MARKSMANRIFLE_MK2`] = true,
    [`WEAPON_REVOLVER_MK2`] = true,
    [`WEAPON_BULLPUPRIFLE_MK2`] = true
}

function m.IsWeaponAnMK2Variant(weaponHash)
    return MK2_VARIANTS[normalizeHash(weaponHash)] ~= nil
end

local TINTS_GROUPS ={
    ["parachute_bag"] = {
        {"PS_BAG_0", "PD_CONTENT_9", 0, 0},

        {"PS_BAG_47", "PD_CONTENT_11", 9000, 47},
        {"PS_BAG_49", "PD_CONTENT_11", 9000, 49},
        {"PS_BAG_51", "PD_CONTENT_11", 9000, 51},
        {"PS_BAG_48", "PD_CONTENT_11", 9000, 48},
        {"PS_BAG_50", "PD_CONTENT_11", 9000, 50},
        {"PS_BAG_13", "PD_CONTENT_9", 0, 13},
        {"PS_BAG_22", "PD_CONTENT_9", 15000, 22},
        {"PS_BAG_2", "PD_CONTENT_9", 15000, 2},
        {"PS_BAG_20", "PD_CONTENT_9", 15000, 20},
        {"PS_BAG_18", "PD_CONTENT_9", 15000, 18},
        {"PS_BAG_3", "PD_CONTENT_9", 15000, 3},
        {"PS_BAG_5", "PD_CONTENT_9", 15000, 5},
        {"PS_BAG_31", "PD_CONTENT_10", 15000, 31},
        {"PS_BAG_15", "PD_CONTENT_9", 15000, 15},
        {"PS_BAG_32", "PD_CONTENT_10", 15000, 32},
        {"PS_BAG_33", "PD_CONTENT_10", 15000, 33},
        {"PS_BAG_28", "PD_CONTENT_10", 15000, 28},
        {"PS_BAG_26", "PD_CONTENT_9", 15000, 26},
        {"PS_BAG_27", "PD_CONTENT_10", 15000, 27},
        {"PS_BAG_6", "PD_CONTENT_9", 15000, 6},
        {"PS_BAG_7", "PD_CONTENT_9", 15000, 7},
        {"PS_BAG_34", "PD_CONTENT_10", 15000, 34},
        {"PS_BAG_62", "PD_CONTENT_34", 15000, 62},
        {"PS_BAG_24", "PD_CONTENT_9", 15000, 24},
        {"PS_BAG_11", "PD_CONTENT_9", 15000, 11},
        {"PS_BAG_14", "PD_CONTENT_9", 15000, 14},
        {"PS_BAG_8", "PD_CONTENT_9", 15000, 8},
        {"PS_BAG_35", "PD_CONTENT_10", 15000, 35},
        {"PS_BAG_36", "PD_CONTENT_10", 15000, 36},
        {"PS_BAG_19", "PD_CONTENT_9", 15000, 19},
        {"PS_BAG_29", "PD_CONTENT_10", 15000, 29},
        {"PS_BAG_37", "PD_CONTENT_10", 15000, 37},
        {"PS_BAG_38", "PD_CONTENT_10", 15000, 38},
        {"PS_BAG_16", "PD_CONTENT_9", 15000, 16},
        {"PS_BAG_63", "PD_CONTENT_34", 15000, 63},
        {"PS_BAG_39", "PD_CONTENT_10", 15000, 39},
        {"PS_BAG_30", "PD_CONTENT_10", 15000, 30},
        {"PS_BAG_40", "PD_CONTENT_10", 15000, 40},
        {"PS_BAG_21", "PD_CONTENT_9", 15000, 21},
        {"PS_BAG_9", "PD_CONTENT_9", 15000, 9},
        {"PS_BAG_41", "PD_CONTENT_10", 15000, 41},
        {"PS_BAG_42", "PD_CONTENT_10", 15000, 42},
        {"PS_BAG_43", "PD_CONTENT_10", 15000, 43},
        {"PS_BAG_44", "PD_CONTENT_10", 15000, 44},
        {"PS_BAG_4", "PD_CONTENT_9", 15000, 4},
        {"PS_BAG_17", "PD_CONTENT_9", 15000, 17},
        {"PS_BAG_12", "PD_CONTENT_9", 15000, 12},
        {"PS_BAG_23", "PD_CONTENT_9", 15000, 23},
        {"PS_BAG_10", "PD_CONTENT_9", 15000, 10},
        {"PS_BAG_1", "PD_CONTENT_9", 15000, 1},
        {"PS_BAG_25", "PD_CONTENT_9", 15000, 25},
        {"", "", 0, 52},
        {"", "", 0, 53},
        {"", "", 0, 54},
        {"", "", 0, 55},
        {"", "", 0, 56},
        {"", "", 0, 57},
        {"", "", 0, 58},
        {"", "", 0, 59},
        {"", "", 0, 60},
        {"", "", 0, 61},
        {"PS_BAG_64", "PD_CONTENT_45", 0, 64},
        {"PS_BAG_66", "PD_CONTENT_45", 0, 66},
        {"PS_BAG_65", "PD_CONTENT_45", 0, 65},
        {"PS_BAG_67", "PD_CONTENT_45", 0, 67},
    },
    ["parachute_sail"] = {
        {"PS_CAN_0", "PSD_CAN_0", 21500, 8},
        {"PS_CAN_1", "PSD_CAN_1", 22100, 9},
        {"PS_CAN_2", "PSD_CAN_2", 23900, 10},
        {"PS_CAN_3", "PSD_CAN_3", 24800, 11},
        {"PS_CAN_4", "PSD_CAN_4", 21000, 12},
        {"PS_CAN_5", "PSD_CAN_5", 25000, 13},
        {"PM_TINT5", "PD_TINT5", 18500, 5},
        {"PM_TINT1", "PD_TINT1", 19250, 1},
        {"PM_TINT2", "PD_TINT2", 18750, 2},
        {"PM_TINT7", "PD_TINT7", 19000, 7},
        {"PM_TINT4", "PD_TINT4", 12500, 4},
        {"PM_TINT3", "PD_TINT3", 19500, 3},
        {"PM_TINT0", "PD_TINT0", 19750, 0},
        {"PM_TINT6", "PD_TINT6", 20000, 6},
        {"PS_CAN_6", "PSD_CAN_6", 0, 14},
        {"PS_CAN_7", "PSD_CAN_7", 0, 15},
        {"PS_CAN_8", "PSD_CAN_8", 0, 16},
        {"PS_CAN_9", "PSD_CAN_9", 0, 17},
    },
    ["raypistol"] = {
        {"RWT_TINT0", "", 0},
        {"RWT_TINT1", "", 0},
        {"RWT_TINT2", "", 0},
        {"RWT_TINT3", "", 0},
        {"RWT_TINT4", "", 0},
        {"RWT_TINT5", "", 0},
        {"RWT_TINT6", "", 0},
    },
    ["raycarbine"] = {
        {"RWT_TINT7", "", 0},
        {"RWT_TINT1", "", 0},
        {"RWT_TINT2", "", 0},
        {"RWT_TINT3", "", 0},
        {"RWT_TINT4", "", 0},
        {"RWT_TINT5", "", 0},
        {"RWT_TINT6", "", 0},
    },
    ["firework"] = {
        {"FW_TINT0", "FWD_TYPE1", 0},
        {"FW_TINT1", "FWD_TYPE1", 0},
        {"FW_TINT2", "FWD_TYPE1", 0},
        {"FW_TINT3", "FWD_TYPE2", 0},
        {"FW_TINT4", "FWD_TYPE2", 0},
        {"FW_TINT5", "FWD_TYPE2", 0},
        {"FW_TINT6", "FWD_TYPE3", 0},
        {"FW_TINT7", "FWD_TYPE3", 0},
        {"FW_TINT8", "FWD_TYPE3", 0},
        {"FW_TINT9", "FWD_TYPE4", 0},
        {"FW_TINT10", "FWD_TYPE4", 0},
        {"FW_TINT11", "FWD_TYPE4", 0},
    },
    ["mk2_camo"] = {
        {"WCT_TINT_0", "", 5000, 0},
        {"WCT_TINT_1", "", 5000, 1},
        {"WCT_TINT_2", "", 5000, 2},
        {"WCT_TINT_3", "", 5000, 3},
        {"WCT_TINT_4", "", 5000, 4},
        {"WCT_TINT_5", "", 5000, 5},
        {"WCT_TINT_6", "", 5000, 6},
        {"WCT_TINT_7", "", 5000, 7},
        {"WCT_TINT_8", "", 5000, 8},
        {"WCT_TINT_9", "", 5000, 9},
        {"WCT_TINT_10", "", 5000, 10},
        {"WCT_TINT_11", "", 5000, 11},
        {"WCT_TINT_12", "", 5000, 12},
        {"WCT_TINT_13", "", 5000, 13},
        {"WCT_TINT_14", "", 5000, 14},
        {"WCT_TINT_15", "", 5000, 15},
        {"WCT_TINT_16", "", 5000, 16},
        {"WCT_TINT_17", "", 5000, 17},
        {"WCT_TINT_18", "", 5000, 18},
        {"WCT_TINT_19", "", 5000, 19},
        {"WCT_TINT_20", "", 5000, 20},
        {"WCT_TINT_21", "", 5000, 21},
        {"WCT_TINT_22", "", 5000, 22},
        {"WCT_TINT_23", "", 5000, 23},
        {"WCT_TINT_24", "", 5000, 24},
        {"WCT_TINT_25", "", 5000, 25},
        {"WCT_TINT_26", "", 5000, 26},
        {"WCT_TINT_27", "", 5000, 27},
        {"WCT_TINT_28", "", 5000, 28},
        {"WCT_TINT_29", "", 5000, 29},
        {"WCT_TINT_30", "", 5000, 30},
        {"WCT_TINT_31", "", 5000, 31},
    },
    ["default"] = {
        {"WM_TINT0", "", 500, 0},
        {"WM_TINT4", "", 5000, 4},
        {"WM_TINT1", "", 5250, 1},
        {"WM_TINT6", "", 5500, 6},
        {"WM_TINT5", "", 5750, 5},
        {"WM_TINT3", "", 7500, 3},
        {"WM_TINT2", "", 10000, 2},
        {"WM_TINT7", "", 12500, 7},
    }
}

local formattedTintGroups = {}
local clipPrices = {}
local componentTypePrices = {}
local componentPricesByHash = {}

local function eachPriceEntry(list, keyName, fn)
    if type(list) ~= 'table' then
        return
    end

    if list[1] ~= nil then
        for _, entry in ipairs(list) do
            if type(entry) == 'table' and entry[keyName] ~= nil then
                fn(entry[keyName], entry)
            end
        end

        return
    end

    for key, entry in pairs(list) do
        fn(key, entry)
    end
end

local function priceOf(entry)
    return type(entry) == 'table' and tonumber(entry.price) or tonumber(entry)
end

local function indexTintGroups()
    table.wipe(formattedTintGroups)

    local pricesByGroup = {}
    eachPriceEntry(CFG.TintGroupsPrices, 'group', function(group, entry)
        if type(entry) == 'table' then
            pricesByGroup[group] = { multiplier = tonumber(entry.multiplier) or 1.0, minPrice = tonumber(entry.minPrice) or 0 }
        end
    end)

    for tintGroup, tints in pairs(TINTS_GROUPS) do
        local tgPrices = pricesByGroup[tintGroup]

        if tgPrices then
            local formattedTints = {}

            for i = 1, #tints do
                local tint = tints[i]

                formattedTints[i] = {
                    nameLabel = tint[1],
                    descLabel = tint[2],
                    price = math.max(tint[3] * tgPrices.multiplier, tgPrices.minPrice),
                    index = tint[4] or (i - 1)
                }
            end

            formattedTintGroups[tintGroup] = formattedTints
        end
    end
end

local function indexSettings()
    table.wipe(clipPrices)
    eachPriceEntry(CFG.ClipsSelling, 'clip', function(clip, entry)
        clipPrices[clip] = priceOf(entry)
    end)

    table.wipe(componentTypePrices)
    eachPriceEntry(CFG.ComponentsTypesPrices, 'type', function(componentType, entry)
        componentTypePrices[componentType] = priceOf(entry)
    end)

    table.wipe(componentPricesByHash)
    eachPriceEntry(CFG.ComponentsPrices, 'component', function(component, entry)
        componentPricesByHash[normalizeHash(GetHashKey(component))] = priceOf(entry)
    end)

    indexTintGroups()
end

m:On('settingsInit', indexSettings)
indexSettings()
m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'ClipsSelling', 'ComponentsTypesPrices', 'ComponentsPrices', 'TintGroupsPrices') then
        return
    end

    indexSettings()
end)

function m.GetClipPrice(clipName)
    return clipPrices[clipName]
end

function m.GetParachuteBags()
    return formattedTintGroups['parachute_bag']
end

function m.GetParachuteSails()
    return formattedTintGroups['parachute_sail']
end

function m.GetWeaponTintData(weaponHash)
    if m.IsWeaponAnMK2Variant(weaponHash) then
        return formattedTintGroups['mk2_camo']
    end

    local specialDefaultTintWeapons = {
        [`WEAPON_MUSKET`] = true,
        [`WEAPON_FLAREGUN`] = true,
        [`WEAPON_FIREWORK`] = true,
        [`WEAPON_MARKSMANPISTOL`] = true,
        [`WEAPON_DBSHOTGUN`] = true
    }

    local tintGroup = formattedTintGroups['default']

    if specialDefaultTintWeapons[normalizeHash(weaponHash)] then
        tintGroup = table.clone(tintGroup)
        tintGroup[1].nameLabel = "WM_TINTDF"
    end

    return tintGroup
end

local weaponComponentsAttachBonesTypes = {
    ["WAPClip"] = "clip",
    ["WAPFlsh"] = "flash",
    ["WAPFlshLasr"] = "flashlight",
    ["WAPScop"] = "scope",
    ["WAPSupp"] = "suppressor",
    ["WAPGrip"] = "grip",
    ["WAPBarrel"] = "barrel"
}

function m.GetWeaponComponentAttachBoneType(attachBone)
    local attachBoneSlotStartPos = string.find(attachBone, "_")
    if attachBoneSlotStartPos then
        attachBone = string.sub(attachBone, 1, attachBoneSlotStartPos - 1)
    end

    return weaponComponentsAttachBonesTypes[attachBone]
end

function m.GetWeaponComponentPrice(componentHash, weaponHash)
    componentHash = normalizeHash(componentHash)

    local price = componentPricesByHash[componentHash]

    if price then
        return price
    end

    if m.IsWeaponCompACamoMod(componentHash) then
        return componentTypePrices['camo']
    end

    if m.IsWeaponCompEngraved(componentHash) then
        return componentTypePrices['engraved']
    end

    local weapon = weaponsMod.GetWeapon(weaponHash)
    IO.Debug(('armories-gta5.GetWeaponComponentPrice weapon: %s, weaponHash: %i'):format(Utils.StringSerializer(weapon), weaponHash))
    if not weapon then
        return nil
    end

    local weaponComponent = weapon:GetComponent(componentHash)
    IO.Debug(('armories-gta5.GetWeaponComponentPrice weaponComponent: %s'):format(Utils.StringSerializer(weaponComponent)))
    if not weaponComponent then
        return nil
    end

    local weaponComponentType = m.GetWeaponComponentAttachBoneType(weaponComponent.attachBone)
    if weaponComponentType then
        local weaponComponentTypedIndex = 1

        for otherComponentHashKey, otherWeaponComponent in pairs(weapon.components) do
            if otherWeaponComponent.attachBone == weaponComponent.attachBone and otherWeaponComponent.index < weaponComponent.index then
                weaponComponentTypedIndex = weaponComponentTypedIndex + 1
            end
        end

        IO.Debug(('armories-gta5.GetWeaponComponentPrice calculated weapon component level: %u'):format(weaponComponentTypedIndex))
        return (componentTypePrices[weaponComponentType] or 0) * weaponComponentTypedIndex
    end

    return nil
end

function m.IsMissingWeaponLicense(action, inventory)
    local requiredFor = CFG.WeaponLicenseRequiredFor

    return requiredFor ~= nil and requiredFor[action] == true and not inventory:HasItem('weapon_license')
end

function m.GetWeaponDurability(weapon, invItemExtra)
    local maxDurability = weapon.parameters.durability
    if not maxDurability or maxDurability <= 0 then
        return nil, nil
    end

    return math.max(0, math.min(invItemExtra.durability or maxDurability, maxDurability)), maxDurability
end

function m.GetRepairOptions()
    local options = CFG.RepairOptions or {}

    return options.enabled ~= false, options.soldWeaponsOnly ~= false, options.unlistedFullPrice or 0
end

function m.FindWeaponCategoryPrice(itemName)
    local manager = worldEditorMod.GetNodeManager('weapon-categories')

    for _, category in pairs(manager and manager:GetAllNodes() or {}) do
        local items = category.items or {}

        for i = 1, #items do
            if items[i].item == itemName and items[i].price then
                return items[i].price
            end
        end
    end

    return nil
end

function m.GetWeaponRepairPrice(weapon, invItemExtra, weaponPrice)
    local durability, maxDurability = m.GetWeaponDurability(weapon, invItemExtra)
    if not durability or durability >= maxDurability then
        return nil
    end

    local repair = CFG.Repair or {}
    local _, _, unlistedFullPrice = m.GetRepairOptions()
    local fullPrice = weaponPrice and weaponPrice * (repair.priceMultiplier or 0) or unlistedFullPrice

    return math.max(math.ceil(fullPrice * (maxDurability - durability) / maxDurability), repair.minPrice or 0)
end

function m.GetWeaponClipNameFromAmmoType(ammo)
    for clipName, clipCfg in pairs(GlobalCFG.WeaponsClips) do
        if clipCfg.ammo == ammo then
            return clipName
        end
    end

    return nil
end

local PARACHUTE_BAG_GROUPS = {
    { min = 0,  max = 0,  alts = { 1, 2, 3, 4, 5, 6, 7, 8, 19, 48, 62 } },
    { min = 1,  max = 26, alts = { 10, 11, 12, 13, 14, 15, 16, 17, 18, 49, 64 } },
    { min = 27, max = 46, alts = { 21, 22, 23, 24, 25, 26, 27, 28, 29, 50, 65 } },
    { min = 47, max = 51, alts = { 31, 32, 33, 34, 35, 36, 37, 38, 39, 51, 66 } },
    { min = 52, max = 61, alts = { 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 69 } },
    { min = 62, max = 63, alts = { 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80 } },
    { min = 64, max = 66, alts = { 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99 } },
    { min = 67, max = 67, alts = { 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110 } },
}

local PARACHUTE_BAG_TEXTURES = {
    [0] = 0,
    [1] = 0,  [2] = 1,  [3] = 2,  [4] = 3,  [5] = 4,  [6] = 5,  [7] = 6,  [8] = 7,
    [9] = 8,  [10] = 9, [11] = 10, [12] = 11, [13] = 12, [14] = 13, [15] = 14, [16] = 15,
    [17] = 16, [18] = 17, [19] = 18, [20] = 19, [21] = 20, [22] = 21, [23] = 22, [24] = 23,
    [25] = 24, [26] = 25,
    [27] = 0, [28] = 1, [29] = 2, [30] = 3, [31] = 4, [32] = 5, [33] = 6, [34] = 7,
    [35] = 8, [36] = 9, [37] = 10, [38] = 11, [39] = 12, [40] = 13, [41] = 14, [42] = 15,
    [43] = 16, [44] = 17, [45] = 18, [46] = 19,
    [47] = 0, [48] = 1, [49] = 2, [50] = 3, [51] = 4,
    [52] = 0, [53] = 1, [54] = 1, [55] = 2, [56] = 3, [57] = 4, [58] = 5, [59] = 6,
    [60] = 7, [61] = 8,
    [62] = 0, [63] = 1,
    [64] = 0, [65] = 1, [66] = 2,
    [67] = 0,
}

local PARACHUTE_MALE_UPPER_ALT = {
    [0] = { 1, 2 },  [1] = { 1, 2 },  [2] = { 7, 7 },  [3] = { 3, 3 },
    [4] = { 3, 3 },  [5] = { 1, 2 },  [6] = { 2, 2 },  [7] = { 3, 3 },
    [8] = { 1, 8 },  [9] = { 1, 2 },  [10] = { 3, 3 }, [11] = { 2, 8 },
    [12] = { 1, 2 }, [13] = { 2, 7 }, [14] = { 6, 6 }, [15] = { 5, 2 },
}

local PARACHUTE_FEMALE_UPPER_ALT = {
    [0] = { 1, 2 },  [1] = { 7, 7 },  [2] = { 3, 4 },  [3] = { 5, 6 },
    [4] = { 1, 2 },  [5] = { 1, 2 },  [6] = { 7, 7 },  [7] = { 7, 7 },
    [8] = { 7, 7 },  [9] = { 2, 2 },  [10] = { 7, 7 }, [11] = { 1, 2 },
    [12] = { 1, 2 }, [13] = { 1, 2 }, [14] = { 4, 8 }, [15] = { 1, 2 },
}

local function getParachuteBagDrawable(iBagIndex, altIndex)
    for _, group in ipairs(PARACHUTE_BAG_GROUPS) do
        if iBagIndex >= group.min and iBagIndex <= group.max then
            return group.alts[altIndex] or 0
        end
    end

    return 0
end

function m.GetParachuteBagComponent(isMale, torso2Variation, hasArmor, iBagIndex)
    local upperAlts = isMale and PARACHUTE_MALE_UPPER_ALT or PARACHUTE_FEMALE_UPPER_ALT
    local entry = upperAlts[torso2Variation]
    local altIndex

    if entry then
        altIndex = hasArmor and entry[2] or entry[1]
    else
        altIndex = hasArmor and 2 or 1
    end

    local drawable = getParachuteBagDrawable(iBagIndex, altIndex)
    local texture = PARACHUTE_BAG_TEXTURES[iBagIndex] or 0

    return drawable, texture
end