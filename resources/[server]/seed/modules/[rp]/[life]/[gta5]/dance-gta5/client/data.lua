--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")

m.Stage = {
    IDLE = "idle",
    INTRO = "intro",
    DANCING = "dancing",
    FLOURISH = "flourish",
    MOVE_FLOURISH = "moveFlourish",
    STOP = "stop",
}

m.BeatState = {
    DEFAULT = "default",
    HOLD = "hold",
}

m.Level = {
    ONE = 0,
    TWO = 1,
    THREE = 2,
    FOUR = 3,
}

m.AudioTag = {
    NULL = 0,
    LOW = 1,
    MEDIUM = 2,
    HIGH = 3,
    HIGH_HANDS = 4,
}

m.FlourishDict = {
    FULLBODY = "full",
    UPPERBODY = "upper",
}

m.LightColour = {
    HIT = { 0, 255, 0 },
    FAIL = { 255, 0, 200 },
    MISS = { 0, 0, 255 },
    DEFAULT = { 255, 255, 255 },
}

m.FallbackBpm = 120.0
m.MusicDropoutGraceMs = 1000
m.MaxBpm = 140.0
m.MinSpeedMultiplier, m.MaxSpeedMultiplier = 0.8, 1.2
m.BreakoutTime = 1500
m.UpperBodyClipsetVariable = "DanceUpperBodyClipset"

m.Styles = {
    { label = "dance_style_0", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@FEMALE@VAR_A", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@FEMALE@VAR_A@" },
    { label = "dance_style_1", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@FEMALE@VAR_B", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@FEMALE@VAR_B@" },
    { label = "dance_style_2", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@MALE@VAR_B", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@MALE@VAR_B@" },
    { label = "dance_style_3", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@MALE@VAR_A", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@MALE@VAR_A@" },
    { label = "dance_style_4", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@JUMPER", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@JUMPER@" },
    { label = "dance_style_5", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@TECHNO_MONKEY", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@TECHNO_MONKEY@" },
    { label = "dance_style_6", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@SHUFFLE", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@SHUFFLE@" },
    { label = "dance_style_7", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@TECHNO_KARATE", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@TECHNO_KARATE@" },
    { label = "dance_style_8", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@BEACH_BOXING", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@BEACH_BOXING@" },
    { label = "dance_style_9", clipset = "NIGHTCLUB@DANCE_MINIGAME@DANCE_SOLO@SAND_TRIP", dict = "ANIM@AMB@NIGHTCLUB@MINI@DANCE@DANCE_SOLO@SAND_TRIP@" },
}

m.DefaultFemaleStyle, m.DefaultMaleStyle = 1, 3

m.Actions = {
    { key = "BANGING_TUNES_LEFT", label = "dance_action_banging_tunes_left", full = "banging_tunes_left", fullClip = "banging_tunes" },
    { key = "BANGING_TUNES", label = "dance_action_banging_tunes", full = "banging_tunes", fullClip = "banging_tunes" },
    { key = "BANGING_TUNES_RIGHT", label = "dance_action_banging_tunes_right", full = "banging_tunes_right", fullClip = "banging_tunes" },
    { key = "OH_SNAP", label = "dance_action_oh_snap", full = "oh_snap", fullClip = "oh_snap" },
    { key = "CATS_CRADLE", label = "dance_action_cats_cradle", full = "cats_cradle", fullClip = "cats_cradle" },
    { key = "RAISE_THE_ROOF", label = "dance_action_raise_the_roof", full = "raise_the_roof", fullClip = "raise_the_roof" },
    { key = "FIND_THE_FISH", label = "dance_action_find_the_fish", full = "find_the_fish", fullClip = "find_the_fish" },
    { key = "SALSA_ROLL", label = "dance_action_salsa_roll", full = "salsa_roll", fullClip = "salsa_roll" },
    { key = "HEART_PUMPING", label = "dance_action_heart_pumping", full = "heart_pumping", fullClip = "heart_pumping" },
    { key = "UNCLE_DISCO", label = "dance_action_uncle_disco", full = "uncle_disco", fullClip = "uncle_disco" },
    { key = "CROWD_INVITATION", label = "dance_action_crowd_invitation", full = "crowd_invitation", fullClip = "crowd_invitation" },
    { key = "DRIVER", label = "dance_action_driver", full = "driver", fullClip = "driver" },
    { key = "RUNNER", label = "dance_action_runner", full = "runner", fullClip = "runner" },
    { key = "SHOOTING", label = "dance_action_shooting", full = "shooting", fullClip = "shooting" },
    { key = "SUCK_IT", label = "dance_action_suck_it", full = "suck_it", fullClip = "suck_it" },
    { key = "TAKE_SELFIE", label = "dance_action_take_selfie", full = "take_selfie", fullClip = "take_selfie", prop = `prop_phone_ing_02`, propBone = rageE.PedBoneTag.PH_L_Hand },
}

m.DefaultAction = 2

for _, action in ipairs(m.Actions) do
    action.upperDict = "anim@mp_player_intupper" .. action.key:lower()
    action.upperClipsetName = "NIGHTCLUB@DANCE_MINIGAME@UPPERBODY@" .. action.key
    action.upperClipset = GetHashKey(action.upperClipsetName)
end

m.DanceClips = {}

for _, intensity in ipairs({ "HIGH", "MED", "LOW" }) do
    for _, horizontal in ipairs({ "CENTER", "LEFT", "RIGHT" }) do
        for _, vertical in ipairs({ "", "_DOWN", "_UP" }) do
            m.DanceClips[#m.DanceClips + 1] = intensity .. "_" .. horizontal .. vertical
        end
    end
end
