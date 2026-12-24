--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local STRIKES_DICT <const> = 'muay@thai@bodhix@anims'
local MOVES_DICT <const> = 'fighting@bodhix@moves'
local DODGES_DICT <const> = 'dogging_moves'

local SCENE_DICTS <const> = {
    'finishers_part_one@anim',
    'finishers_part_two@anim',
    'finishers_part_three@anim',
}

m.Dicts = { STRIKES_DICT, MOVES_DICT, DODGES_DICT, SCENE_DICTS[1], SCENE_DICTS[2], SCENE_DICTS[3] }

m.StrikesDict = STRIKES_DICT

m.GuardClip = 'block_position'

m.Moves = {
    jab = { input = 'punch', kind = 'punch', tier = 1, clip = 'hit_jab', dur = 0.90, dmg = 6, reach = 0.70, impact = 0.44, react = 'react_jab', block = 'block_front_hits', slip = 'slip_jab' },
    cross = { input = 'punch', kind = 'punch', tier = 1, clip = 'hit_cross', dur = 1.00, dmg = 8, reach = 0.83, impact = 0.43, react = 'react_cross', block = 'block_front_hits', slip = 'slip_cross' },
    left_hook = { input = 'punch', kind = 'punch', tier = 1, clip = 'hit_left_hook', dur = 0.83, dmg = 9, reach = 0.58, impact = 0.30, react = 'react_hook_left', block = 'block_left_hits', slip = 'slip_left_hook' },
    right_hook = { input = 'punch', kind = 'punch', tier = 1, clip = 'hit_right_hook', dur = 1.07, dmg = 9, reach = 0.69, impact = 0.50, react = 'react_hook_right', block = 'block_right_hits', slip = 'slip_right_hook' },
    left_uppercut = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_left_uppercut', dur = 0.80, dmg = 10, reach = 0.57, impact = 0.36, react = 'react_uppercuts', block = 'block_front_hits', slip = 'slip_cross' },
    right_uppercut = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_right_uppercut', dur = 1.03, dmg = 10, reach = 0.60, impact = 0.45, react = 'react_uppercuts', block = 'block_front_hits', slip = 'slip_cross' },
    body_jab = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_jab_body', dur = 1.13, dmg = 7, reach = 0.76, impact = 0.35, react = 'react_jab_body', block = 'block_front_hits', slip = 'slip_jab' },
    body_cross = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_cross_body', dur = 1.23, dmg = 8, reach = 0.90, impact = 0.57, react = 'react_cross_body', block = 'block_front_hits', slip = 'slip_cross' },
    body_left_hook = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_left_hook_body', dur = 1.40, dmg = 9, reach = 0.78, impact = 0.42, react = 'react_left_hook_body', block = 'block_left_hits', slip = 'slip_left_hook' },
    body_right_hook = { input = 'punch', kind = 'punch', tier = 2, clip = 'hit_right_hook_body', dur = 1.23, dmg = 9, reach = 0.75, impact = 0.54, react = 'react_right_hook_body', block = 'block_right_hits', slip = 'slip_right_hook' },
    power_left = { input = 'punch', kind = 'punch', tier = 3, clip = 'hit_power_left', dur = 2.03, dmg = 12, reach = 0.70, impact = 0.45, react = 'react_hook_left', block = 'block_left_hits', slip = 'slip_left_hook' },
    power_right = { input = 'punch', kind = 'punch', tier = 3, clip = 'hit_power_right', dur = 1.73, dmg = 12, reach = 0.60, impact = 0.43, react = 'react_hook_right', block = 'block_right_hits', slip = 'slip_right_hook' },
    spinning_backfist_left = { input = 'punch', kind = 'punch', tier = 3, clip = 'hit_spinning_left', dur = 2.67, dmg = 11, reach = 0.67, impact = 0.45, react = 'react_hook_left', block = 'block_left_hits', slip = 'slip_left_hook' },
    spinning_backfist_right = { input = 'punch', kind = 'punch', tier = 3, clip = 'hit_spinning_right', dur = 2.00, dmg = 11, reach = 0.75, impact = 0.47, react = 'react_hook_right', block = 'block_right_hits', slip = 'slip_right_hook' },
    superman_left = { input = 'punch', kind = 'punch', opener = true, clip = 'hit_superman_left', dur = 1.67, dmg = 13, reach = 0.73, impact = 0.42, react = 'react_cross', block = 'block_front_hits', slip = 'slip_jab' },
    superman_right = { input = 'punch', kind = 'punch', opener = true, clip = 'hit_superman_right', dur = 1.33, dmg = 13, reach = 0.66, impact = 0.50, react = 'react_cross', block = 'block_front_hits', slip = 'slip_jab' },

    elbow_left = { input = 'punch', kind = 'elbow', tier = 2, clip = 'elbow_hook_left', dur = 0.67, dmg = 14, reach = 0.52, impact = 0.52, react = 'react_hook_left', block = 'block_left_hits', slip = 'slip_left_hook' },
    elbow_right = { input = 'punch', kind = 'elbow', tier = 2, clip = 'elbow_hook_right', dur = 0.77, dmg = 14, reach = 0.49, impact = 0.40, react = 'react_hook_right', block = 'block_right_hits', slip = 'slip_right_hook' },
    uppercut_elbow_left = { input = 'punch', kind = 'elbow', tier = 2, clip = 'elbow_uppercut_left', dur = 0.87, dmg = 14, reach = 0.44, impact = 0.63, react = 'react_uppercuts', block = 'block_front_hits', slip = 'slip_cross' },
    uppercut_elbow_right = { input = 'punch', kind = 'elbow', tier = 2, clip = 'elbow_uppercut_right', dur = 0.67, dmg = 14, reach = 0.48, impact = 0.45, react = 'react_uppercuts', block = 'block_front_hits', slip = 'slip_cross' },
    chipping_elbow_left = { input = 'punch', kind = 'elbow', tier = 3, clip = 'elbow_chipping_left', dur = 1.20, dmg = 15, reach = 0.42, impact = 0.50, react = 'react_cross', block = 'block_front_hits', slip = 'slip_cross' },
    chipping_elbow_right = { input = 'punch', kind = 'elbow', tier = 3, clip = 'elbow_chipping_right', dur = 1.03, dmg = 15, reach = 0.47, impact = 0.58, react = 'react_cross', block = 'block_front_hits', slip = 'slip_cross' },
    spinning_elbow_left = { input = 'punch', kind = 'elbow', tier = 3, clip = 'elbow_spinning_left', dur = 2.83, dmg = 16, reach = 0.48, impact = 0.31, react = 'react_hook_left', block = 'block_left_hits', slip = 'slip_left_hook' },
    spinning_elbow_right = { input = 'punch', kind = 'elbow', tier = 3, clip = 'elbow_spinning_right', dur = 2.33, dmg = 16, reach = 0.51, impact = 0.51, react = 'react_hook_right', block = 'block_right_hits', slip = 'slip_right_hook' },
    flying_elbow_left = { input = 'punch', kind = 'elbow', opener = true, clip = 'elbow_flying_left', dur = 1.30, dmg = 17, reach = 0.57, impact = 0.48, react = 'react_cross', block = 'block_front_hits', slip = 'slip_cross' },
    flying_elbow_right = { input = 'punch', kind = 'elbow', opener = true, clip = 'elbow_flying_right', dur = 1.27, dmg = 17, reach = 0.50, impact = 0.42, react = 'react_cross', block = 'block_front_hits', slip = 'slip_cross' },

    left_kick = { input = 'kick', kind = 'kick', tier = 1, clip = 'kick_left', dur = 1.43, dmg = 11, reach = 0.86, impact = 0.33, react = 'react_kick_left', block = 'block_left_kicks', slip = 'slip_high_kicks' },
    right_kick = { input = 'kick', kind = 'kick', tier = 1, clip = 'kick_right', dur = 1.53, dmg = 11, reach = 0.82, impact = 0.45, react = 'react_kick_right', block = 'block_right_kicks', slip = 'slip_high_kicks' },
    left_teep = { input = 'kick', kind = 'kick', tier = 1, clip = 'kick_teep_left', dur = 1.00, dmg = 8, reach = 0.99, impact = 0.53, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_jab' },
    right_teep = { input = 'kick', kind = 'kick', tier = 1, clip = 'kick_teep_right', dur = 1.17, dmg = 8, reach = 1.00, impact = 0.54, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_jab' },
    left_knee = { input = 'kick', kind = 'knee', tier = 1, clip = 'knee_left', dur = 1.70, dmg = 12, reach = 0.61, impact = 0.59, react = 'react_knee_left', block = 'block_front_hits', slip = 'slip_cross' },
    right_knee = { input = 'kick', kind = 'knee', tier = 1, clip = 'knee_right', dur = 1.50, dmg = 12, reach = 0.55, impact = 0.64, react = 'react_knee_right', block = 'block_front_hits', slip = 'slip_cross' },
    axe_kick_left = { input = 'kick', kind = 'kick', tier = 2, clip = 'kick_axe_left', dur = 1.40, dmg = 14, reach = 0.80, impact = 0.43, react = 'react_high_kick_left', block = 'block_left_kicks', slip = 'slip_high_kicks' },
    axe_kick_right = { input = 'kick', kind = 'kick', tier = 2, clip = 'kick_axe_right', dur = 1.33, dmg = 14, reach = 0.83, impact = 0.50, react = 'react_high_kick_right', block = 'block_right_kicks', slip = 'slip_high_kicks' },
    back_kick_left = { input = 'kick', kind = 'kick', tier = 2, clip = 'kick_back_left', dur = 2.63, dmg = 14, reach = 0.96, impact = 0.74, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_high_kicks' },
    back_kick_right = { input = 'kick', kind = 'kick', tier = 2, clip = 'kick_back_right', dur = 2.60, dmg = 14, reach = 0.85, impact = 0.70, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_high_kicks' },
    spinning_kick_left = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_spinning_left', dur = 2.53, dmg = 16, reach = 0.75, impact = 0.75, react = 'react_high_kick_left', block = 'block_left_kicks', slip = 'slip_high_kicks' },
    spinning_kick_right = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_spinning_right', dur = 2.13, dmg = 16, reach = 0.65, impact = 0.70, react = 'react_high_kick_right', block = 'block_right_kicks', slip = 'slip_high_kicks' },
    spinning_hook_kick_left = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_spinning_hook_left', dur = 2.97, dmg = 17, reach = 0.82, impact = 0.77, react = 'react_high_kick_left', block = 'block_left_kicks', slip = 'slip_high_kicks' },
    spinning_hook_kick_right = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_spinning_hook_right', dur = 2.70, dmg = 17, reach = 0.85, impact = 0.67, react = 'react_high_kick_right', block = 'block_right_kicks', slip = 'slip_high_kicks' },
    jumping_back_kick_left = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_back_jumping_left', dur = 3.20, dmg = 17, reach = 0.94, impact = 0.58, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_high_kicks' },
    jumping_back_kick_right = { input = 'kick', kind = 'kick', tier = 3, clip = 'kick_back_jumping_right', dur = 3.17, dmg = 17, reach = 0.88, impact = 0.60, react = 'react_kick_teep', block = 'block_front_hits', slip = 'slip_high_kicks' },
    flying_knee_left = { input = 'kick', kind = 'knee', opener = true, clip = 'knee_flying_left', dur = 1.97, dmg = 16, reach = 0.61, impact = 0.58, react = 'react_knee_left', block = 'block_front_hits', slip = 'slip_cross' },
    flying_knee_right = { input = 'kick', kind = 'knee', opener = true, clip = 'knee_flying_right', dur = 2.27, dmg = 16, reach = 0.62, impact = 0.56, react = 'react_knee_right', block = 'block_front_hits', slip = 'slip_cross' },

    low_kick_left = { input = 'low', kind = 'low', tier = 1, clip = 'kick_low_left', dur = 1.43, dmg = 8, reach = 0.80, impact = 0.44, react = 'react_kick_low_left', block = 'block_left_kicks', slip = 'slip_low_kicks' },
    low_kick_right = { input = 'low', kind = 'low', tier = 1, clip = 'kick_low_right', dur = 1.67, dmg = 8, reach = 0.80, impact = 0.54, react = 'react_kick_low_right', block = 'block_right_kicks', slip = 'slip_low_kicks' },
    calf_kick_left = { input = 'low', kind = 'low', tier = 2, clip = 'kick_calf_left', dur = 2.00, dmg = 9, reach = 0.70, impact = 0.31, react = 'react_kick_calf_left', block = 'block_left_kicks', slip = 'slip_low_kicks' },
    calf_kick_right = { input = 'low', kind = 'low', tier = 2, clip = 'kick_calf_right', dur = 1.60, dmg = 9, reach = 0.75, impact = 0.53, react = 'react_kick_calf_right', block = 'block_right_kicks', slip = 'slip_low_kicks' },
}

m.ReactionSnaps = {
    block_front_hits = 0.06, block_left_hits = 0.10, block_left_kicks = 0.03, block_right_hits = 0.09, block_right_kicks = 0.14,
    react_cross = 0.03, react_cross_body = 0.03, react_high_kick_left = 0.03, react_high_kick_right = 0.11,
    react_hook_left = 0.03, react_hook_right = 0.07, react_jab = 0.04, react_jab_body = 0.05,
    react_kick_calf_left = 0.02, react_kick_calf_right = 0.10, react_kick_left = 0.07, react_kick_low_left = 0.20,
    react_kick_low_right = 0.15, react_kick_right = 0.12, react_kick_teep = 0.06, react_knee_left = 0.15,
    react_knee_right = 0.08, react_left_hook_body = 0.03, react_right_hook_body = 0.02, react_uppercuts = 0.02,
    slip_cross = 0.03, slip_high_kicks = 0.02, slip_jab = 0.12, slip_left_hook = 0.04, slip_low_kicks = 0.05,
    slip_right_hook = 0.03,
}

m.Dodges = {
    left = { { dict = DODGES_DICT, clip = 'doge_left_clip' }, { dict = MOVES_DICT, clip = 'n_doge_left' } },
    right = { { dict = DODGES_DICT, clip = 'doge_right_clip' }, { dict = MOVES_DICT, clip = 'n_doge_right' } },
    back = { { dict = MOVES_DICT, clip = 'n_doge_back' }, { dict = DODGES_DICT, clip = 'doge_clip' } },
    neutral = { { dict = DODGES_DICT, clip = 'twist_doge_clip' } },
}

m.Scenes = {
    finisher = {
        durations = { 1.60, 2.20, 2.05, 2.34, 3.60, 3.00, 3.00, 2.65, 3.05, 3.50, 3.00, 3.00, 3.50, 3.20, 3.50 },
        victims = {
            { 0.00, 1.01, 180 }, { 0.00, 0.85, 180 }, { 0.25, 0.46, 183 }, { 0.00, 1.15, 180 }, { 0.00, 1.16, 180 },
            { 0.00, 1.74, 180 }, { 0.00, 1.20, 180 }, { 0.00, 0.79, 180 }, { 0.00, 1.14, 180 }, { -0.27, 1.41, 177 },
            { 0.33, 1.70, 188 }, { -0.20, 1.70, 182 }, { 0.00, 1.63, 180 }, { 0.02, 0.59, 173 }, { -0.34, 0.47, 183 },
        },
        hits = {
            { 0.16, 0.35 },
            { 0.11, 0.30, 0.54 },
            { 0.12, 0.27, 0.50, 0.57 },
            { 0.25, 0.33, 0.45, 0.55 },
            { 0.08, 0.18, 0.28, 0.40, 0.48, 0.54 },
            { 0.10, 0.18, 0.25, 0.35, 0.68 },
            { 0.20, 0.31, 0.43, 0.63 },
            { 0.23, 0.53 },
            { 0.14, 0.20, 0.36 },
            { 0.08, 0.27, 0.41, 0.70 },
            { 0.05, 0.15, 0.30, 0.55, 0.67 },
            { 0.09, 0.18, 0.48 },
            { 0.06, 0.14, 0.46 },
            { 0.08, 0.15, 0.55, 0.60 },
            { 0.14, 0.24, 0.32, 0.43, 0.51, 0.61 },
        },
        falls = { 0.54, 0.70, 0.49, 0.55, 0.61, 0.68, 0.81, 0.38, 0.40, 0.79, 0.71, 0.86, 0.57, 0.55, 0.57 },
        ends = { 0.73, 0.83, 0.61, 0.64, 0.67, 0.77, 0.91, 0.75, 0.47, 0.90, 0.75, 0.99, 0.59, 0.62, 0.64 },
        attackerClip = 'finisher_%d_atc',
        victimClip = 'finisher_%d_vic',
    },
    counter = {
        durations = { 1.10, 1.10, 1.41, 1.40, 1.70, 1.75, 1.25, 2.00, 2.00, 2.70, 1.70, 1.80, 1.80, 1.60, 2.30 },
        victims = {
            { 0.00, 1.37, 180 }, { 0.00, 0.86, 180 }, { -0.28, 0.86, 179 }, { 0.00, 1.11, 180 }, { 0.00, 1.08, 180 },
            { 0.00, 1.06, 180 }, { 0.00, 0.77, 180 }, { 0.00, 1.33, 180 }, { 0.00, 1.12, 180 }, { 0.00, 0.81, 180 },
            { 0.00, 1.22, 180 }, { 0.00, 1.38, 180 }, { 0.00, 1.08, 180 }, { 0.00, 0.70, 180 }, { -0.16, 1.53, 180 },
        },
        hits = {
            { 0.17, 0.48 }, { 0.55 }, { 0.20, 0.49 }, { 0.20, 0.51 }, { 0.16, 0.31, 0.59 }, { 0.35, 0.56 }, { 0.18, 0.28 },
            { 0.13, 0.39 }, { 0.21, 0.40, 0.64 }, { 0.10, 0.18, 0.33, 0.51 }, { 0.18, 0.42 }, { 0.33, 0.57 }, { 0.48 },
            { 0.16, 0.35, 0.61 }, { 0.25, 0.48, 0.68 },
        },
        attackerClip = 'counter_atk_%d',
        victimClip = 'counter_vic_%d',
    },
}

function m.GetSceneDict(index)
    return SCENE_DICTS[math.ceil(index / 5)]
end

function m.GetFinisherPool(owned)
    local pool, seen = {}, {}

    for _, list in ipairs({ CFG.FreeFinishers, owned or {} }) do
        for i = 1, #list do
            local index = list[i]

            if not seen[index] and m.Scenes.finisher.durations[index] then
                seen[index] = true
                pool[#pool + 1] = index
            end
        end
    end

    return pool
end

function m.GetSceneClipMs(kind, index)
    return m.Scenes[kind].durations[index] * 1000 / CFG.SceneAnimSpeed[kind]
end

function m.GetSceneDurationMs(kind, index)
    local scene = m.Scenes[kind]
    return m.GetSceneClipMs(kind, index) * (scene.ends and scene.ends[index] or 1.0)
end

function m.GetStrikeDurationMs(move)
    return move.dur * 1000 / CFG.AnimSpeed
end

function m.GetMaxTier(comboDepth)
    return math.min(3, 1 + math.floor((comboDepth or 0) / 2))
end

function m.GetStrikeStaminaCost(move)
    return CFG.StrikeStaminaCost[move.kind] + CFG.TierStaminaBonus * ((move.tier or 2) - 1)
end
