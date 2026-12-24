--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('freecam-gta5')

local CFG = {}
CFG.MaxDistance = 10.0
CFG.MaxHeight = 1.5

CFG.DefaultOffset = vec3(0.0, 2.5, 0.5)
CFG.VehicleChaseDistance = 3.0
CFG.VehicleChaseHeight = 0.5

CFG.Speed = 0.08
CFG.SpeedMin = 0.02
CFG.SpeedMax = 0.3

CFG.FovMin = 10.0
CFG.FovMax = 90.0
CFG.ZoomStep = 5.0

CFG.Smoothing = 0.08

CFG.ShotHoldDuration = 600
CFG.ShotTransitionDuration = 700

m:CFG(CFG)