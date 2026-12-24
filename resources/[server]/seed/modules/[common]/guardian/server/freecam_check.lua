--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local MAX_DISTANCE <const> = 30.0
local MAX_COORD <const> = 1000000.0

local function isFiniteVector(value)
    if type(value) ~= 'vector3' then
        return false
    end

    for _, component in ipairs({ value.x, value.y, value.z }) do
        if type(component) ~= 'number' or component ~= component then
            return false
        end

        if component == math.huge or component == -math.huge or math.abs(component) > MAX_COORD then
            return false
        end
    end

    return true
end

m.IsFiniteVector = isFiniteVector

function m.ValidateFreecam(camCoords, worldCoords)
    if not isFiniteVector(camCoords) or not isFiniteVector(worldCoords) then
        return false, 'invalidCoords'
    end

    local distance = #(camCoords - worldCoords)

    if distance > MAX_DISTANCE then
        return false, 'mismatch', distance
    end

    return true, nil, distance
end

function m.ValidateRenderingCam(cameraHandle)
    if type(cameraHandle) ~= 'number' or cameraHandle ~= math.floor(cameraHandle) then
        return false, 'invalidCamera'
    end

    if cameraHandle < -1 or cameraHandle > 255 then
        return false, 'invalidCamera'
    end

    return true
end
