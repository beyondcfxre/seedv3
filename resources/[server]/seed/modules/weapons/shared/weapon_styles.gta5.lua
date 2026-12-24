--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

m.WEAPON_STYLE_KINDS = { 'pistol', 'smg', 'rifle', 'shotgun', 'mg', 'sniper', 'heavy', 'melee' }
m.WEAPON_STYLE_SLOTS = { 'draw', 'holster', 'carry', 'aim' }
m.WEAPON_STYLE_WINDOWS = { draw = 3000, holster = 1600 }

m.UNLOCKED_STYLES_EXTRA = 'unlockedWeaponStyles'

local MIN_STYLE_SPEED <const> = 0.5
local STYLE_FILL_RATIO <const> = 0.6

local KIND_OF_GROUP <const> = {
    group_pistol = 'pistol',
    group_smg = 'smg',
    group_rifle = 'rifle',
    group_shotgun = 'shotgun',
    group_mg = 'mg',
    group_sniper = 'sniper',
    group_heavy = 'heavy',
    group_melee = 'melee'
}

local ALL_KINDS <const> = m.WEAPON_STYLE_KINDS
local LONG_KINDS <const> = { 'smg', 'rifle', 'shotgun', 'mg', 'sniper', 'heavy' }
local RIFLE_KINDS <const> = { 'smg', 'rifle', 'shotgun', 'sniper' }
local BACK_KINDS <const> = { 'smg', 'rifle', 'shotgun', 'mg', 'sniper' }
local PISTOL_KINDS <const> = { 'pistol' }
local HEAVY_KINDS <const> = { 'mg', 'heavy' }
local MELEE_KINDS <const> = { 'melee' }
local SIDEARM_KINDS <const> = { 'pistol', 'smg' }
local ONE_HAND_KINDS <const> = { 'pistol', 'smg', 'melee' }
local TWO_HAND_KINDS <const> = { 'smg', 'rifle', 'shotgun', 'mg', 'sniper' }

local function holdStyle(family, name, label, kinds, price)
    local id = ('seed_hold_%s_%s'):format(family, name)
    return { key = ('carry_%s_%s'):format(family, name), slot = 'carry', label = label, kinds = kinds, dict = id, clipset = id, price = price }
end

local STYLES <const> = {
    { key = 'draw_default', slot = 'draw', label = 'weapon_style_default', kinds = ALL_KINDS, dict = 'reaction@intimidation@1h', clip = 'intro', at = 1000, span = 4333 },
    { key = 'draw_express', slot = 'draw', label = 'weapon_style_express', kinds = ALL_KINDS, dict = 'reaction@intimidation@1h', clip = 'intro', from = 0.15, length = 1800, at = 700, span = 1800 },
    { key = 'draw_cop', slot = 'draw', label = 'weapon_style_cop', kinds = SIDEARM_KINDS, dict = 'reaction@intimidation@cop@unarmed', clip = 'intro', at = 900, span = 2067, price = 200 },
    { key = 'draw_cop_belt', slot = 'draw', label = 'weapon_style_cop_belt', kinds = SIDEARM_KINDS, dict = 'rcmjosh4', clip = 'josh_leadout_cop2', length = 1100, at = 300, span = 1100, price = 300 },
    { key = 'draw_reflex', slot = 'draw', label = 'weapon_style_reflex', kinds = PISTOL_KINDS, dict = 'combat@reaction_aim@pistol', clip = '0', at = 470, span = 1333, price = 300 },
    { key = 'draw_reflex_2', slot = 'draw', label = 'weapon_style_reflex_2', kinds = PISTOL_KINDS, dict = 'combat@reaction_aim@pistol', clip = '-0', at = 470, span = 1333, price = 300 },
    { key = 'draw_reflex_rifle', slot = 'draw', label = 'weapon_style_reflex', kinds = RIFLE_KINDS, dict = 'combat@reaction_aim@rifle', clip = '0', at = 330, span = 1333, price = 300 },
    { key = 'draw_reflex_rifle_2', slot = 'draw', label = 'weapon_style_reflex_2', kinds = RIFLE_KINDS, dict = 'combat@reaction_aim@rifle', clip = '-0', at = 330, span = 1333, price = 300 },
    { key = 'draw_back', slot = 'draw', label = 'weapon_style_back', kinds = BACK_KINDS, dict = 'mp_parachute_outro@male@lose', clip = 'lose', from = 0.2, length = 1250, at = 600, span = 1250, price = 500 },
    { key = 'draw_quick_1h', slot = 'draw', label = 'weapon_style_quick', kinds = PISTOL_KINDS, dict = 'weapons@holster_1h', clip = 'unholster', at = 250, span = 800, price = 200 },
    { key = 'draw_quick_2h', slot = 'draw', label = 'weapon_style_quick', kinds = LONG_KINDS, dict = 'weapons@holster_2h', clip = 'unholster', at = 270, span = 867, price = 200, freeKinds = HEAVY_KINDS },
    { key = 'draw_quick_melee', slot = 'draw', label = 'weapon_style_quick', kinds = MELEE_KINDS, dict = 'melee@holster', clip = 'unholster', at = 180, span = 833 },

    { key = 'holster_default', slot = 'holster', label = 'weapon_style_default', kinds = ALL_KINDS, dict = 'reaction@intimidation@1h', clip = 'outro', at = 1600, span = 3500 },
    { key = 'holster_express', slot = 'holster', label = 'weapon_style_express', kinds = ALL_KINDS, dict = 'reaction@intimidation@1h', clip = 'outro', from = 0.15, length = 1500, at = 940, span = 1500 },
    { key = 'holster_cop', slot = 'holster', label = 'weapon_style_cop', kinds = SIDEARM_KINDS, dict = 'reaction@intimidation@cop@unarmed', clip = 'outro', at = 1500, span = 1667, price = 200 },
    { key = 'holster_reflex', slot = 'holster', label = 'weapon_style_reflex', kinds = PISTOL_KINDS, dict = 'combat@reaction_aim@pistol', clip = '0', reverse = true, at = 870, span = 1333, price = 300 },
    { key = 'holster_reflex_2', slot = 'holster', label = 'weapon_style_reflex_2', kinds = PISTOL_KINDS, dict = 'combat@reaction_aim@pistol', clip = '-0', reverse = true, at = 870, span = 1333, price = 300 },
    { key = 'holster_reflex_rifle', slot = 'holster', label = 'weapon_style_reflex', kinds = RIFLE_KINDS, dict = 'combat@reaction_aim@rifle', clip = '0', reverse = true, at = 1000, span = 1333, price = 300 },
    { key = 'holster_back', slot = 'holster', label = 'weapon_style_back', kinds = BACK_KINDS, dict = 'mp_parachute_outro@male@lose', clip = 'lose', from = 0.2, length = 500, at = 300, span = 500, price = 500 },
    { key = 'holster_spin', slot = 'holster', label = 'weapon_style_spin', kinds = PISTOL_KINDS, dict = 'anim@weapons@pistol@doubleaction_holster', clip = 'holster', at = 1800, span = 1833, speed = 1.15, price = 500 },
    { key = 'holster_quick_1h', slot = 'holster', label = 'weapon_style_quick', kinds = PISTOL_KINDS, dict = 'weapons@holster_1h', clip = 'holster', at = 480, span = 500, price = 200 },
    { key = 'holster_quick_2h', slot = 'holster', label = 'weapon_style_quick', kinds = LONG_KINDS, dict = 'weapons@holster_2h', clip = 'holster', at = 480, span = 500, price = 200, freeKinds = HEAVY_KINDS },
    { key = 'holster_quick_melee', slot = 'holster', label = 'weapon_style_quick', kinds = MELEE_KINDS, dict = 'melee@holster', clip = 'holster', at = 600, span = 667 },

    { key = 'carry_default', slot = 'carry', label = 'weapon_style_default', kinds = ALL_KINDS },
    { key = 'carry_gangster', slot = 'carry', label = 'weapon_style_gangster', kinds = SIDEARM_KINDS, clipset = 'move_m@gangster@generic' },
    { key = 'carry_gangster_2', slot = 'carry', label = 'weapon_style_gangster_2', kinds = SIDEARM_KINDS, clipset = 'move_m@gangster@var_i', price = 500 },
    { key = 'carry_tough', slot = 'carry', label = 'weapon_style_tough', kinds = ONE_HAND_KINDS, clipset = 'move_m@tough_guy@' },
    { key = 'carry_cop', slot = 'carry', label = 'weapon_style_cop', kinds = SIDEARM_KINDS, clipset = 'move_m@business@a', price = 500 },
    { key = 'carry_ballistic', slot = 'carry', label = 'weapon_style_ballistic', kinds = LONG_KINDS, clipset = 'move_ballistic_2h' },
    { key = 'carry_muscle', slot = 'carry', label = 'weapon_style_muscle', kinds = ONE_HAND_KINDS, clipset = 'move_m@muscle@a', price = 500 },
    { key = 'carry_brave', slot = 'carry', label = 'weapon_style_brave', kinds = ONE_HAND_KINDS, clipset = 'move_m@brave', price = 500 },
    { key = 'carry_confident', slot = 'carry', label = 'weapon_style_confident', kinds = ONE_HAND_KINDS, clipset = 'move_m@confident', price = 500 },
    { key = 'carry_trevor', slot = 'carry', label = 'weapon_style_trevor', kinds = ONE_HAND_KINDS, clipset = 'move_p_m_two', price = 1000 },
    { key = 'carry_franklin', slot = 'carry', label = 'weapon_style_franklin', kinds = ONE_HAND_KINDS, clipset = 'move_p_m_one', price = 1000 },
    { key = 'carry_lamar', slot = 'carry', label = 'weapon_style_lamar', kinds = SIDEARM_KINDS, clipset = 'anim_group_move_lemar_alley', price = 1000 },
    { key = 'carry_hipster', slot = 'carry', label = 'weapon_style_hipster', kinds = ONE_HAND_KINDS, clipset = 'move_m@hipster@a', price = 750 },
    { key = 'carry_casual', slot = 'carry', label = 'weapon_style_casual', kinds = ONE_HAND_KINDS, clipset = 'move_m@casual@a', price = 500 },
    { key = 'carry_swagger', slot = 'carry', label = 'weapon_style_swagger', kinds = ONE_HAND_KINDS, clipset = 'move_m@swagger', price = 750 },
    { key = 'carry_sassy', slot = 'carry', label = 'weapon_style_sassy', kinds = ONE_HAND_KINDS, clipset = 'move_m@sassy', price = 750 },
    { key = 'carry_shady', slot = 'carry', label = 'weapon_style_shady', kinds = ONE_HAND_KINDS, clipset = 'move_m@shadyped@a', price = 750 },
    holdStyle('pistol', 'chest_ready', 'weapon_style_hold_chest', SIDEARM_KINDS, 1000),
    holdStyle('pistol', 'chest_ready_2hand', 'weapon_style_hold_chest_two_hands', SIDEARM_KINDS, 1000),
    holdStyle('pistol', 'compressed_low_ready', 'weapon_style_hold_low_two_hands', SIDEARM_KINDS, 1250),
    holdStyle('pistol', 'compressed_low_ready_1hand_run', 'weapon_style_hold_compact', SIDEARM_KINDS, 1250),
    holdStyle('pistol', 'low_ready_high_run', 'weapon_style_hold_high', SIDEARM_KINDS, 1250),
    holdStyle('pistol', 'position_sul', 'weapon_style_hold_sul', SIDEARM_KINDS, 1500),
    holdStyle('pistol', 'temple_index', 'weapon_style_hold_temple', SIDEARM_KINDS, 1500),
    holdStyle('rifle', 'high_port', 'weapon_style_hold_high_port', TWO_HAND_KINDS, 1000),
    holdStyle('rifle', 'position_sul', 'weapon_style_hold_sul', TWO_HAND_KINDS, 1500),
    holdStyle('rifle', 'relaxed_cradle', 'weapon_style_hold_cradle', TWO_HAND_KINDS, 1000),
    holdStyle('rifle', 'sling_down', 'weapon_style_hold_sling_down', TWO_HAND_KINDS, 1250),
    holdStyle('rifle', 'sling_high', 'weapon_style_hold_sling_high', TWO_HAND_KINDS, 1250),
    holdStyle('rifle', 'sling_relaxed', 'weapon_style_hold_upright', TWO_HAND_KINDS, 1250),
    holdStyle('rifle', 'standard_low_ready', 'weapon_style_hold_standard_low', TWO_HAND_KINDS, 1000),

    { key = 'aim_default', slot = 'aim', label = 'weapon_style_default', kinds = PISTOL_KINDS },
    { key = 'aim_gang', slot = 'aim', label = 'weapon_style_gang', kinds = PISTOL_KINDS, override = 'Gang1H', clipsets = { 'weapons@pistol_1h@gang', 'weapons@pistol_1h@gang_str', 'combat_fire_variations_gang_pistol_1H' }, price = 2500 },
    { key = 'aim_hillbilly', slot = 'aim', label = 'weapon_style_hillbilly', kinds = PISTOL_KINDS, override = 'Hillbilly', clipsets = { 'weapons@pistol_1h@hillbilly', 'weapons@pistol_1h@hillbilly_str', 'combat_fire_variations_hillbilly_pistol_1H' }, price = 2500 }
}

local DEFAULT_STYLE_KEYS <const> = {
    draw = 'draw_default',
    holster = 'holster_default',
    carry = 'carry_default',
    aim = 'aim_default'
}

m.WeaponStyles = {}

for i = 1, #STYLES do
    m.WeaponStyles[STYLES[i].key] = STYLES[i]
end

function m.GetWeaponStyleTiming(style)
    local window = m.WEAPON_STYLE_WINDOWS[style.slot]
    if not window or not style.span then
        return style.speed or 1.0, style.at
    end

    local speed = style.speed or math.min(1.0, math.max(MIN_STYLE_SPEED, style.span / (window * STYLE_FILL_RATIO)))
    return speed, math.min(math.floor(style.at / speed + 0.5), window)
end

local function hasKind(kinds, kind)
    for i = 1, #kinds do
        if kinds[i] == kind then
            return true
        end
    end

    return false
end

local function styleFitsKind(style, kind)
    return hasKind(style.kinds, kind)
end

function m.GetWeaponStylePrice(style, kind)
    if not style.price or (style.freeKinds and hasKind(style.freeKinds, kind)) then
        return nil
    end

    return style.price
end

function m.GetWeaponStyleKind(weapon)
    return KIND_OF_GROUP[weapon.group]
end

function m.GetWeaponStylesFor(kind, slot)
    local styles = {}

    for i = 1, #STYLES do
        local style = STYLES[i]

        if style.slot == slot and styleFitsKind(style, kind) then
            styles[#styles + 1] = style
        end
    end

    return styles
end

function m.GetWeaponStyleOfKind(key, kind)
    local style = m.WeaponStyles[key]
    if style and styleFitsKind(style, kind) then
        return style
    end

    return nil
end

function m.IsDefaultWeaponStyle(style)
    return DEFAULT_STYLE_KEYS[style.slot] == style.key
end

function m.GetDefaultWeaponStyle(slot)
    local key = DEFAULT_STYLE_KEYS[slot]
    return key and m.WeaponStyles[key] or nil
end