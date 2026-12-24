--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local FreeCamera = {}

FreeCamera.New = SEED.UnsupportedHelper('FreeCamera.New',
    'FreeCamera is implemented in client/drivers/cam.lua')

setmetatable(FreeCamera, {
    __call = function(_, ...)
        return FreeCamera.New(...)
    end
})

SEED.Classes.FreeCamera = FreeCamera
