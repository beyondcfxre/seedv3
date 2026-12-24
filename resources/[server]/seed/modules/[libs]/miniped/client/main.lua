--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('miniped')

local minipeds = {}

local normalizedX, normalizedY = 0.5, 0.5
local depth = 1.0
local scale = 0.20
local uiScale = 1.0
local REFERENCE_FOV = 50.0

local prevCamAt, prevCamRot, prevFov = nil, nil, nil
local prevFrameTime = nil
local predictedAt, predictedRot, predictedFov = nil, nil, nil

local function wrapAngle(angle)
    return (angle + 180.0) % 360.0 - 180.0
end

local function predictCamera()
    local camAt = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
    local fov = GetFinalRenderedCamFov()
    local frameTime = GetFrameTime()

    if prevCamAt and prevFrameTime > 0.0 then
        local ratio = frameTime / prevFrameTime

        predictedAt = camAt + (camAt - prevCamAt) * ratio
        predictedRot = vec3(
            camRot.x + wrapAngle(camRot.x - prevCamRot.x) * ratio,
            camRot.y + wrapAngle(camRot.y - prevCamRot.y) * ratio,
            camRot.z + wrapAngle(camRot.z - prevCamRot.z) * ratio
        )
        predictedFov = fov + (fov - prevFov) * ratio
    else
        predictedAt, predictedRot, predictedFov = camAt, camRot, fov
    end

    prevCamAt, prevCamRot, prevFov = camAt, camRot, fov
    prevFrameTime = frameTime
end

local function eulersToMatrix(rotation)
    local pitch, roll, yaw = math.rad(rotation.x), math.rad(rotation.y), math.rad(rotation.z)
    local sp, cp, sr, cr, sy, cy = math.sin(pitch), math.cos(pitch), math.sin(roll), math.cos(roll), math.sin(yaw), math.cos(yaw)

    return vec3(-sy * cp, cy * cp, sp),
        vec3(cy * cr - sy * sp * sr, sy * cr + cy * sp * sr, -cp * sr),
        vec3(cy * sr + sy * sp * cr, sy * sr - cy * sp * cr, cp * cr)
end

local function updatePed(ped, miniped)
    local screenX = miniped.screenX or normalizedX
    local camForward, camRight, camUp = eulersToMatrix(predictedRot)
    local tanHalfFov = math.tan(math.rad(predictedFov) * 0.5)

    local fovScale = tanHalfFov / math.tan(math.rad(REFERENCE_FOV) * 0.5)
    local pedScale = scale * fovScale * uiScale
    local pedDepth = scale * uiScale
    local zOffset = miniped.zOffset * fovScale * uiScale
    local xOffset = miniped.xOffset * fovScale * uiScale

    local offsetX = (screenX - 0.5) * 2.0 * uiScale
    local offsetY = (normalizedY - 0.5) * 2.0 * uiScale
    local aspectRatio = GetAspectRatio(false)
    local worldOffsetX = offsetX * depth * tanHalfFov * aspectRatio
    local worldOffsetY = offsetY * depth * tanHalfFov

    local faceForward, faceRight = camForward, camRight
    local widthScale = 1.0

    if miniped.screenX then
        local lateral = worldOffsetX + xOffset
        local distance = math.sqrt(depth * depth + lateral * lateral)
        local sinAngle, cosAngle = lateral / distance, depth / distance

        faceForward = camForward * cosAngle + camRight * sinAngle
        faceRight = camRight * cosAngle - camForward * sinAngle

        local lateralAtReferenceFov = lateral / fovScale

        widthScale = cosAngle * math.sqrt(depth * depth + lateralAtReferenceFov * lateralAtReferenceFov) / depth
    end

    local at = predictedAt
        + (camForward * depth)
        + (camRight * (worldOffsetX + xOffset))
        + (camUp * (zOffset - worldOffsetY))

    local scaledForward = faceForward * -pedDepth
    local scaledRight = faceRight * -pedScale * widthScale
    local scaledUp = camUp * pedScale

    SetEntityMatrix(ped,
        scaledForward.x, scaledForward.y, scaledForward.z,
        scaledRight.x, scaledRight.y, scaledRight.z,
        scaledUp.x, scaledUp.y, scaledUp.z,
        at.x, at.y, at.z
    )

    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    ForcePedMotionState(ped, `MOTIONSTATE_NONE`, true, 1, true)
    SetEntityAngularVelocity(ped, 0.0, 0.0, 0.0)
    SetPedCapsule(ped, 0.001)
end

local wakeUpdates = SEED.WakeThread(function()
    while next(minipeds) ~= nil do
        predictCamera()

        for ped, miniped in pairs(minipeds) do
            if DoesEntityExist(ped) then
                updatePed(ped, miniped)
            else
                minipeds[ped] = nil
            end
        end

        m.UpdateDof(minipeds)

        Wait(0)
    end

    m.UpdateDof(minipeds)
    prevCamAt, prevCamRot, prevFov, prevFrameTime = nil, nil, nil, nil
end)

function m.SetScale(value)
    uiScale = value or 1.0
end

function m.GetScale()
    return uiScale
end

function m.Create(zOffset, xOffset, screenX, blur)
    local playerPed = CPlayer().Ped
    local ped = GAME.SpawnPed(GetEntityModel(playerPed), CPlayer().Coords + vec3(0.0, 0.0, 50.0), 0.0, false, true)

    SetEntityCollision(ped, false, false)
    SetEntityCompletelyDisableCollision(ped, false, false)
    SetPedAoBlobRendering(ped, false)
    SetEntityInvincible(ped, true)
    ClonePedToTarget(playerPed, ped)
    SetEntityCanBeDamaged(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, true)

    minipeds[ped] = { zOffset = zOffset or 0.0, xOffset = xOffset or 0.0, screenX = screenX, blur = blur }
    wakeUpdates()

    return ped
end

function m.Refresh(pedId)
    if minipeds[pedId] and DoesEntityExist(pedId) then
        ClonePedToTarget(CPlayer().Ped, pedId)
    end
end

function m.SetCamera(pedId, cameraIdx)
    if not minipeds[pedId] then
        return
    end

    if cameraIdx == 1 then
        normalizedX, normalizedY = 0.5, 1.6
        depth = 2.0
    elseif cameraIdx == 2 then
        normalizedX, normalizedY = 0.5, 0.98
        depth = 2.5
    elseif cameraIdx == 3 then
        normalizedX, normalizedY = 0.5, 0.78
        depth = 2.5
    end
end