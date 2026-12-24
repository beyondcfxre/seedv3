--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('dj-gta5')
local CFG <const> = {}

CFG.PlayListMaxSize = 20

CFG.BoomboxLimit = 3
CFG.BoomboxPlacementDelay = 10 * 1000
CFG.BoomboxModel = `prop_boombox_01`
CFG.BoomboxReach = 1.6
CFG.BoomboxServerReach = 3.0

CFG.BoomboxHandling = {
    Dict = 'pickup_object',
    PickupClip = 'pickup_low',
    PutDownClip = 'putdown_low',
    TurnMs = 600,
    DurationMs = 1000,
    GrabMs = 450,
    ReleaseMs = 500,
    HandBone = 57005,
    HandOffset = vec3(0.27, 0.0, 0.0),
    HandRotation = vec3(0.0, 263.0, 58.0),
    HandRotOrder = 1
}

CFG.Co2Cannon = {
    Models = { 'ba_prop_club_smoke_machine' },
    Range = 30.0,
    AudienceRange = 80.0,
    Asset = 'scr_ba_club',
    Effect = 'scr_ba_club_smoke_machine',
    Scale = 5.0,
    Offset = vec3(0.0, 0.0, 0.0),
    Rotation = vec3(0.0, -10.0, -90.0),
    DurationS = { Default = 6, Min = 1, Max = 10 },
    Intensity = { Default = 5, Min = 1, Max = 5 }
}

CFG.Confetti = {
    Asset = 'seed_confetti',
    EffectPrefix = 'seed_confetti_',
    Scale = 1.0,
    Height = 3.0,
    TickMs = 400,
    AreaPerBurst = 12.0,
    MaxBurstsPerTick = 6,
    AudienceRange = 80.0,
    DurationS = { Default = 15, Min = 5, Max = 60, Step = 5 },
    MULTICOLOUR = 'multicolour',
    Colours = { 'white', 'red', 'blue', 'green', 'yellow', 'pink', 'purple', 'orange', 'gold' },
    DefaultColour = 'multicolour'
}

m:CFG(CFG)