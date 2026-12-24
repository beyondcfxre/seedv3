--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Jobs = { 'police', 'ambulance' }
CFG.StaffPermission = 'staff_remove_billboards'

CFG.Styles = {
    { id = 'police', labelKey = 'police_tape_style_police', job = 'police' },
    { id = 'lspd', labelKey = 'police_tape_style_lspd', job = 'police' },
    { id = 'crime', labelKey = 'police_tape_style_crime', job = 'police' },
    { id = 'ems', labelKey = 'police_tape_style_ems', job = 'ambulance' },
    { id = 'danger', labelKey = 'police_tape_style_danger', job = 'police' },
}

CFG.Placement = {
    Reach = 8.0,
    MaxLength = 15.0,
    MinLength = 0.75,
    GroundNormalZ = 0.75,
    SurfaceOffset = 0.015,
    PostTieDrop = 0.06,
    PostSnap = 0.5,
    CooldownMs = 600,
}

CFG.Posts = {
    { model = `prop_roadcone01a`, labelKey = 'police_tape_post_tall_cone' },
    { model = `prop_roadcone02a`, labelKey = 'police_tape_post_small_cone' },
    { model = `prop_mp_cone_02`, labelKey = 'police_tape_post_striped_cone' },
    { model = `prop_air_conelight`, labelKey = 'police_tape_post_light_cone' },
}

CFG.Tape = {
    Width = 0.075,
    Repeat = 1.2,
    SagBase = 0.015,
    SagPerMeter = 0.018,
}

CFG.Render = {
    DrawDistance = 60.0,
    FarDistance = 18.0,
    MaxTriangles = 600,
    RefreshMs = 500,
    NightBrightness = 0.45,
    WindSway = 0.006,
}

CFG.Physics = {
    Enabled = true,
    Distance = 30.0,
    CandidateRefreshMs = 200,
    PedRadius = 0.3,
    PedPush = 0.8,
    VehiclePush = 1.5,
    TearSpeedKmh = 25.0,
    Tear = true,
    TornRemoveAfter = 180,
}

CFG.Removal = {
    Distance = 1.5,
    HintDistance = 4.0,
    RefreshMs = 100,
}
CFG.RemoveDistance = 5.0

CFG.Limits = {
    PerCharacter = 30,
    Total = 600,
}

CFG.SectorCheckIntervalMs = 1000

CFG.Animation = { dict = 'pickup_object', name = 'putdown_low', duration = 900 }

Modules.Get("police-tape-gta5"):CFG(CFG)
