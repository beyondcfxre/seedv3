--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('megaphone-gta5')

local CFG <const> = {}

CFG.Item = 'police_megaphone'

CFG.Prop = {
    model = `prop_megaphone_01`,
    boneTag = rageE.PedBoneTag.PH_R_Hand,
    offset = vec3(0.05, 0.054, -0.006),
    rotation = vec3(-71.8855, -13.0889, -16.0242),
    rotOrder = rageE.EulerRotOrder.XZY
}

CFG.Anim = {
    dict = 'molly@megaphone',
    name = 'megaphone_clip'
}

m:CFG(CFG)
