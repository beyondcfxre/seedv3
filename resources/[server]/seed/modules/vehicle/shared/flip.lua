--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local CFG = m:CFG()

local MIN_UP_Z <const> = math.cos(math.rad(CFG.Flip.MinTilt))

function m.IsFlipped(vehicle)
    local rotation = IS_SERVER and GetEntityRotation(vehicle) or GetEntityRotation(vehicle, 2)

    return math.cos(math.rad(rotation.x)) * math.cos(math.rad(rotation.y)) < MIN_UP_Z
end
