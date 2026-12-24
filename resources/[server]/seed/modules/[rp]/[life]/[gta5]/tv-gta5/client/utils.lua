--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tv-gta5')

local glm = require('glm')

function m.GetVectorLength(vector)
    return math.sqrt(glm.dot(vector, vector))
end

function m.NormalizeVector(vector)
    local vecLength = m.GetVectorLength(vector)
    return vecLength == 0 and vector or vector / vecLength
end

function m.ProjectVectorOntoPlane(vector, planeNormal)
    return vector - planeNormal * glm.dot(vector, planeNormal)
end

function m.RotateAroundAxis(vec, axis, angle)
    local cosA = math.cos(angle)
    local sinA = math.sin(angle)

    return vec * cosA + glm.cross(axis, vec) * sinA + axis * (glm.dot(axis, vec) * (1 - cosA))
end

function m.CalculateEulerRotationOffset(originalRight, originalForward, originalUp, targetRight, targetForward, targetUp)
    originalRight, originalForward, originalUp = m.NormalizeVector(originalRight), m.NormalizeVector(originalForward), m.NormalizeVector(originalUp)
    targetRight, targetForward, targetUp = m.NormalizeVector(targetRight), m.NormalizeVector(targetForward), m.NormalizeVector(targetUp)

    local forwardProjectedOnPlane = m.ProjectVectorOntoPlane(targetForward, originalUp)
    if m.GetVectorLength(forwardProjectedOnPlane) < 1e-6 then
        forwardProjectedOnPlane = originalForward
    end

    forwardProjectedOnPlane = m.NormalizeVector(forwardProjectedOnPlane)
    local yawAngle = math.atan(glm.dot(forwardProjectedOnPlane, originalRight), glm.dot(forwardProjectedOnPlane, originalForward))

    local rotatedForward = m.RotateAroundAxis(originalForward, originalUp, yawAngle)
    local rotatedRight = m.RotateAroundAxis(originalRight, originalUp, yawAngle)
    local rotatedUp = originalUp

    local upProjectedOnPlane = m.ProjectVectorOntoPlane(targetUp, rotatedRight)
    if m.GetVectorLength(upProjectedOnPlane) < 1e-6 then
        upProjectedOnPlane = rotatedUp
    end

    upProjectedOnPlane = m.NormalizeVector(upProjectedOnPlane)
    local pitchAngle = math.atan(glm.dot(upProjectedOnPlane, -rotatedForward), glm.dot(upProjectedOnPlane, rotatedUp))

    local finalForward = m.RotateAroundAxis(rotatedForward, rotatedRight, pitchAngle)
    local finalUp = m.RotateAroundAxis(rotatedUp, rotatedRight, pitchAngle)
    local finalRight = rotatedRight

    local finalUpProjectedOnPlane = m.ProjectVectorOntoPlane(targetUp, finalForward)
    if m.GetVectorLength(finalUpProjectedOnPlane) < 1e-6 then
        finalUpProjectedOnPlane = finalUp
    end

    finalUpProjectedOnPlane = m.NormalizeVector(finalUpProjectedOnPlane)
    local rollAngle = math.atan(glm.dot(finalUpProjectedOnPlane, finalRight), glm.dot(finalUpProjectedOnPlane, finalUp))

    return vec3(math.deg(pitchAngle), math.deg(rollAngle), math.deg(yawAngle))
end

function m.CalculatePositionOffset(originalCenter, rotatedRight, rotatedForward, rotatedUp, targetCenter)
    local displacement = targetCenter - originalCenter
    local rotatedPositions = { rotatedRight, rotatedForward, rotatedUp }
    local positions = {}
    for i = 1, #rotatedPositions do
        positions[#positions + 1] = glm.dot(displacement, rotatedPositions[i])
    end

    return vec3(table.unpack(positions))
end

function m.ApplyRotationOffset(forward, right, up, rotOffset)
    local pitch = math.rad(rotOffset.x)
    local roll = math.rad(rotOffset.y)
    local yaw = math.rad(rotOffset.z)

    forward = m.RotateAroundAxis(forward, up, yaw)
    right = m.RotateAroundAxis(right, up, yaw)

    forward = m.RotateAroundAxis(forward, right, pitch)
    up = m.RotateAroundAxis(up, right, pitch)

    right = m.RotateAroundAxis(right, forward, roll)
    up = m.RotateAroundAxis(up, forward, roll)

    return forward, right, up
end
