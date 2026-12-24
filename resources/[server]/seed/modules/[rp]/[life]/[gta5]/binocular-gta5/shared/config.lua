--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('binocular-gta5')

local CFG = {}

CFG.item = "binoculars"

CFG.maxRotationInVehicle = 100.0

CFG.minZoomLevel = 5.0
CFG.maxZoomLevel = 70.0
CFG.defaultZoomLevel = (CFG.maxZoomLevel + CFG.minZoomLevel) * 0.5

CFG.zoomSpeed = 10.0
CFG.movementSpeed = 8.0

m:CFG(CFG)
