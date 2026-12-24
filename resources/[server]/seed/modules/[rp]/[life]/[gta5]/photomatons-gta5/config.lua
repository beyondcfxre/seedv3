--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.PropModel = 'unity_snapmaticbooth'

CFG.SpawnProps = true

CFG.InteractionOffset = vec3(-0.5, -0.3, 0.3)
CFG.InteractionDistance = 1.0

CFG.Cooldown = 30 * 1000

CFG.SitOffset = vec4(-0.121, -0.933, 0.589, 0.000)
CFG.SitAnim = { dict = 'amb@prop_human_seat_chair_mp@male@generic@idle_a', anim = 'idle_a' }

CFG.SitTilt = 6.0

CFG.FacialDicts = { male = 'facials@gen_male@base', female = 'facials@gen_female@base' }
CFG.Expressions = {
    { clip = 'mood_happy_1', label = 'photomatons_expression_smile' },
    { clip = 'mood_normal_1', label = 'photomatons_expression_neutral' },
    { clip = 'mood_smug_1', label = 'photomatons_expression_confident' },
    { clip = 'mood_angry_1', label = 'photomatons_expression_serious' },
    { clip = 'mood_sulk_1', label = 'photomatons_expression_glum' }
}

CFG.Gaze = {
    range = { x = 0.35, up = 0.08, down = 0.25 },
    sensitivity = 1.0
}

CFG.Camera = {
    offset = vec3(0.0, 0.0, -0.1),
    headOffset = 0.05,
    pitch = 7.0,
    yaw = 0.0,
    framing = { x = 0.0, y = 0.0 },
    fov = 35.0
}

CFG.PhotoSize = { width = 384, height = 512 }

CFG.CaptureHeight = 0.7

CFG.Flash = {
    duration = 400,
    sound = { name = 'Camera_Shoot', set = 'Phone_Soundset_Franklin' }
}

CFG.Blip = {
    sprite = 184,
    colour = 4,
    scale = 0.5,
    name = 'Photomaton'
}

CFG.Locations = {
    vec4(-974.318, -2754.498, 19.169, 280.453)
}

Modules.Get('photomatons-gta5'):CFG(CFG)
