--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')
local player <const> = CPlayer()

local MODE_SELFIE <const> = 1
local MODE_VEHICLE <const> = 2
local HEAD_BONE <const> = 31086
local PELVIS_BONE <const> = 11816
local REAR_OFFSET <const> = vector3(0.0, 0.5, 0.6)
local ROLL_SPEED <const> = 0.5

local ROLL_SNAP <const> = 3.0
local ROLL_SNAP_HOLD <const> = 400

local SENSOR_HEIGHT <const> = 24.0
local CIRCLE_OF_CONFUSION <const> = 0.01
local DEFAULT_APERTURE <const> = 8.0
local DOF_MAX_DISTANCE <const> = 500.0

local FOCUS_CHANGE <const> = 0.3
local FOCUS_STABLE <const> = 0.1
local FOCUS_SETTLE <const> = 600

local FOCUS_POINT_RESET <const> = 20.0

local DOF_PROBE_START <const> = 0.3

local DOF_FOCUS_EASE <const> = 0.15

local LOD_BOOST <const> = 1.5
local TAN_HALF_DEFAULT_FOV <const> = math.tan(math.rad(45.0) / 2.0)
local SHADOW_SAMPLE_TYPE <const> = 'CSM_ST_SOFT16'
local PAD_ZOOM_SPEED <const> = 1.0

local DISABLED_CONTROLS <const> = {
    rageE.Controls.INPUT_LOOK_LR,
    rageE.Controls.INPUT_WEAPON_WHEEL_NEXT,
    rageE.Controls.INPUT_WEAPON_WHEEL_PREV,
    rageE.Controls.INPUT_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_SELECT_PREV_WEAPON,
    rageE.Controls.INPUT_ENTER,
    rageE.Controls.INPUT_VEH_EXIT,
    rageE.Controls.INPUT_COVER,
    rageE.Controls.INPUT_CONTEXT,
    rageE.Controls.INPUT_PICKUP,
    rageE.Controls.INPUT_VEH_RADIO_WHEEL,
    rageE.Controls.INPUT_VEH_HORN,
    rageE.Controls.INPUT_VEH_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_VEH_SELECT_PREV_WEAPON,
    rageE.Controls.INPUT_VEH_FLY_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_VEH_FLY_SELECT_PREV_WEAPON,
    rageE.Controls.INPUT_PREV_WEAPON,
    rageE.Controls.INPUT_NEXT_WEAPON,
}

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local cam

local camCfg

local selfie = false
local mode = 0
local fov = 60.0
local zoom = 1
local pitch = 0.0
local roll = 0.0
local yaw = 0.0
local followMode = 0
local sensitivity = 0
local radioDisabled = false
local rolling = 0.0
local targetHeading = nil
local highQuality = false
local aperture = DEFAULT_APERTURE
local focusDistance = DOF_MAX_DISTANCE
local focusTarget = DOF_MAX_DISTANCE

local focusCandidate
local focusCandidateSince = 0

local focusPoint

local function getLimits(inVehicle)
    if selfie then
        local selfieCfg <const> = camCfg.Selfie
        return selfieCfg.MaxFov, selfieCfg.MinFov, selfieCfg.DefaultFov
    elseif inVehicle then
        local vehicle <const> = camCfg.Vehicle
        return vehicle.MaxFOV, vehicle.Zoom and vehicle.MinFOV or vehicle.MaxFOV, vehicle.DefaultFOV
    end

    return camCfg.MaxFOV, camCfg.MinFOV, camCfg.DefaultFOV
end

local function fovToZoom(value, inVehicle)
    local max <const>, min <const>, default <const> = getLimits(inVehicle)

    value = m.util.clamp(value, min, max)

    if value == default then
        return 1
    elseif value < default then
        return value <= 0 and 1 or default / value
    end

    return 1 - (value - default) / (max - default) * 0.5
end

local function zoomToFov(level, inVehicle)
    local max <const>, min <const>, default <const> = getLimits(inVehicle)
    local lowest <const> = default < max and 0.5 or 1
    local highest <const> = (min < default and min > 0) and default / min or 1

    level = m.util.clamp(level, lowest, highest)

    if level == 1 then
        return default
    elseif level > 1 then
        return default / level
    end

    return default + (1 - level) * 2 * (max - default)
end

local function sendZoomLevels(inVehicle)
    local max <const>, min <const> = getLimits(inVehicle)
    local widest <const>, closest <const> = fovToZoom(max, inVehicle), fovToZoom(min, inVehicle)
    local levels <const> = { 1 }

    if widest < 1 then
        table.insert(levels, 1, widest)
    end

    if closest > 2 then
        levels[#levels + 1] = 2
    end

    if closest > 5 then
        levels[#levels + 1] = 5
    elseif closest > 3 then
        levels[#levels + 1] = 3
    end

    m.UI.Send('camera:setZoomLevels', levels)
end

local function getMode(inVehicle)
    return (selfie and MODE_SELFIE or 0) | (inVehicle and MODE_VEHICLE or 0)
end

local function getFocusDirection()
    local rotation <const> = GetFinalRenderedCamRot(2)
    local forward <const> = Utils.Math.RotationToDirection(rotation)

    if not focusPoint then
        return forward
    end

    local turned <const> = math.abs(rotation.x - focusPoint.rotation.x)
        + math.abs((rotation.z - focusPoint.rotation.z + 180.0) % 360.0 - 180.0)

    if turned > FOCUS_POINT_RESET then
        focusPoint = nil
        m.UI.Send('camera:focusPoint', nil)
        return forward
    end

    local right <const> = norm(cross(forward, vector3(0.0, 0.0, 1.0)))
    local up <const> = cross(right, forward)
    local tanY <const> = math.tan(math.rad(GetFinalRenderedCamFov()) / 2.0)
    local tanX <const> = tanY * GetAspectRatio(false)

    return norm(forward + right * ((focusPoint.x * 2.0 - 1.0) * tanX) + up * ((1.0 - focusPoint.y * 2.0) * tanY))
end

local function getFocusDistance(ped)
    local lens <const> = GetFinalRenderedCamCoord()
    local direction <const> = getFocusDirection()
    local from <const> = lens + direction * DOF_PROBE_START
    local to <const> = lens + direction * DOF_MAX_DISTANCE
    local _, hit <const>, coords <const> = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y,
        from.z, to.x, to.y, to.z, -1, selfie and 0 or ped, 7))

    return (hit and hit ~= 0) and #(coords - lens) or DOF_MAX_DISTANCE
end

local function getDofLimits(distance)
    local focal <const> = SENSOR_HEIGHT / 2.0 / math.tan(math.rad(GetCamFov(cam)) / 2.0)
    local hyperfocal <const> = focal * focal / (aperture * CIRCLE_OF_CONFUSION) + focal
    local subject <const> = distance * 1000.0
    local near <const> = subject * (hyperfocal - focal) / (hyperfocal + subject - 2.0 * focal)
    local far <const> = subject < hyperfocal and subject * (hyperfocal - focal) / (hyperfocal - subject) or math.huge

    return near / 1000.0, math.min(far / 1000.0, DOF_MAX_DISTANCE * 10.0)
end

local function updateFocus(ped)
    local target <const> = getFocusDistance(ped)

    if math.abs(target - focusTarget) <= focusTarget * FOCUS_CHANGE then
        focusCandidate = nil
    elseif not focusCandidate or math.abs(target - focusCandidate) > focusCandidate * FOCUS_STABLE then
        focusCandidate = target
        focusCandidateSince = GetGameTimer()
    elseif GetGameTimer() - focusCandidateSince >= FOCUS_SETTLE then
        focusTarget = target
        focusCandidate = nil

        if not focusPoint then
            m.UI.Send('camera:focusChanged')
        end
    end

    focusDistance = focusDistance + (target - focusDistance) * DOF_FOCUS_EASE

    local near <const>, far <const> = getDofLimits(focusDistance)

    SetCamNearDof(cam, math.max(0.05, near))
    SetCamFarDof(cam, far)
    SetUseHiDof()
end

local function isInTrunk(ped)
    local attachedTo <const> = GetEntityAttachedTo(ped)

    return attachedTo ~= 0 and IsEntityAVehicle(attachedTo) and not IsPedInVehicle(ped, attachedTo, false)
end

local function tick()
    local ped <const> = player.Ped
    local inVehicle <const> = player.InVehicle or player.IsEnteringVehicle

    local fullscreen <const> = impl('IsCameraFullscreen') == true

    if fullscreen ~= highQuality then
        highQuality = fullscreen
        SetCamUseShallowDofMode(cam, fullscreen)
        SetNoiseoveride(fullscreen)

        if fullscreen then
            SetCamDofStrength(cam, 1.0)
            SetNoisinessoveride(0.0)
            CascadeShadowsSetShadowSampleType(SHADOW_SAMPLE_TYPE)
        else
            CascadeShadowsClearShadowSampleType()
        end
    end

    if fullscreen then
        updateFocus(ped)
        OverrideLodscaleThisFrame(LOD_BOOST * math.max(1.0, TAN_HALF_DEFAULT_FOV / math.tan(math.rad(GetCamFov(cam)) / 2.0)))
    end

    local newMode <const> = getMode(inVehicle)

    if newMode ~= mode then
        mode = newMode
        fov = select(3, getLimits(inVehicle))
        sendZoomLevels(inVehicle)
        SetCamFov(cam, fov)
    end

    SetFollowPedCamViewMode(0)
    SetGameplayCamRelativeHeading(0)

    for i = 1, #DISABLED_CONTROLS do
        DisableControlAction(0, DISABLED_CONTROLS[i], true)
    end

    SetPedResetFlag(ped, 47, true)

    local speed <const> = sensitivity * (math.max(fov, 1) / camCfg.MaxFOV) / 5
    local lookX <const> = GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_LR)
    local padAims <const> = m.UI.PadDrives()

    if lookX ~= 0 and not inVehicle and (padAims or not IsNuiFocused()) then
        targetHeading = ((targetHeading or GetEntityHeading(ped)) - lookX * speed) % 360.0
    end

    if targetHeading then
        local reached <const> = lookX == 0 and math.abs((targetHeading - GetEntityHeading(ped) + 180.0) % 360.0 - 180.0) < 0.5

        if not inVehicle then
            SetEntityHeading(ped, targetHeading)
        end

        if inVehicle or reached then
            targetHeading = nil
        end
    end

    if not camCfg.AllowRunning then
        DisableControlAction(0, rageE.Controls.INPUT_SPRINT, true)
    end

    local phone <const> = m.impl.GetPhoneObject()

    if phone then
        SetEntityVisible(phone, false, false)
    end

    if selfie and not inVehicle then
        local offset <const>, rotation <const> = camCfg.Selfie.Offset, camCfg.Selfie.Rotation
        AttachCamToPedBone_2(cam, ped, 0, rotation.x + pitch, rotation.y, rotation.z, offset.x, offset.y, offset.z, true)
    elseif not inVehicle then
        local position <const> = GetOffsetFromEntityInWorldCoords(ped, REAR_OFFSET.x, REAR_OFFSET.y, REAR_OFFSET.z)
        local head <const> = GetPedBoneCoords(ped, HEAD_BONE, 0.0, 0.0, 0.0)

        SetEntityLocallyInvisible(ped)
        DetachCam(cam)
        SetCamCoord(cam, position.x, position.y, math.abs(head.z - position.z) > 0.2 and head.z or position.z)
        SetCamRot(cam, pitch, roll, GetEntityHeading(ped), 2)
    elseif selfie then
        AttachCamToPedBone_2(cam, ped, 0, pitch + 80.0, 0.0, -180.0, 0.0, 0.2, 0.5, true)
    else
        SetEntityLocallyInvisible(ped)
        AttachCamToPedBone_2(cam, ped, GetPedBoneIndex(ped, PELVIS_BONE), pitch, 0.0, yaw, 0.0, 0.0, 0.55, true)
    end

    if inVehicle then
        if not radioDisabled then
            radioDisabled = true
            SetUserRadioControlEnabled(false)
        end
    else
        if radioDisabled then
            radioDisabled = false
            SetUserRadioControlEnabled(true)
        end

        yaw = 0.0
    end

    if not selfie then
        SetPedResetFlag(ped, 69, true)
    end

    local max <const>, min <const> = getLimits(inVehicle)
    local currentFov <const> = GetCamFov(cam)
    local rounded <const> = m.util.round(fovToZoom(currentFov, inVehicle), 1)

    fov = m.util.clamp(fov, min, max)

    if rounded ~= zoom then
        zoom = rounded
        m.UI.Send('camera:setZoom', rounded)
    end

    if math.abs(currentFov - fov) > 0.05 then
        SetCamFov(cam, currentFov + (fov - currentFov) / 25)
    end

    if IsNuiFocused() and not padAims then
        return
    end

    if inVehicle then
        yaw = m.util.clamp(yaw - lookX * speed, camCfg.Vehicle.MinLeftRight, camCfg.Vehicle.MaxLeftRight)
    end

    if IsDisabledControlPressed(0, rageE.Controls.INPUT_CELLPHONE_SCROLL_FORWARD) then
        fov = fov + 5
    elseif IsDisabledControlPressed(0, rageE.Controls.INPUT_CELLPHONE_SCROLL_BACKWARD) then
        fov = fov - 5
    end

    if padAims and not (inVehicle and GetPedInVehicleSeat(GetVehiclePedIsIn(ped, false), -1) == ped) then
        local triggers <const> = GetDisabledControlNormal(0, rageE.Controls.INPUT_AIM)
            - GetDisabledControlNormal(0, rageE.Controls.INPUT_ATTACK)

        if triggers ~= 0 then
            fov = fov + triggers * PAD_ZOOM_SPEED
        end
    end

    local lookY <const> = GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_UD)

    if lookY ~= 0 then
        if inVehicle then
            pitch = m.util.clamp(pitch - lookY * speed, camCfg.Vehicle.MaxLookDown, camCfg.Vehicle.MaxLookUp)
        else
            pitch = m.util.clamp(pitch - lookY * speed, camCfg.MaxLookDown, camCfg.MaxLookUp)
        end
    end
end

function m.impl.EnableWalkableCam(selfieMode)
    if cam or isInTrunk(player.Ped) then
        return
    end

    local inVehicle <const> = player.InVehicle or player.IsEnteringVehicle

    camCfg = m:CFG().Camera
    selfie = selfieMode == true
    mode = getMode(inVehicle)
    fov = select(3, getLimits(inVehicle))
    followMode = GetFollowPedCamViewMode()
    pitch, roll, yaw = 0.0, 0.0, 0.0
    sensitivity = GetProfileSetting(754) + 10
    zoom = 1
    cam = m.bridge.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    aperture = DEFAULT_APERTURE
    focusPoint = nil
    highQuality = false

    m.impl.SetPhoneAction('camera')

    m:Thread(function()
        while true do
            Wait(0)

            if not cam then
                break
            end

            if isInTrunk(player.Ped) then
                m.impl.DisableWalkableCam()
                break
            end

            tick()
        end

        if radioDisabled then
            radioDisabled = false
            SetUserRadioControlEnabled(true)
        end
    end)

    local camCoords <const>, camRotation <const> = GetFinalRenderedCamCoord(), GetFinalRenderedCamRot(2)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamRot(cam, camRotation.x, camRotation.y, camRotation.z, 2)
    SetCamFov(cam, fov)
    RenderScriptCams(true, false, 0, true, true)
    SetCamActive(cam, true)
    m.UI.Send('camera:setZoom', 1)
    m.UI.Send('camera:setRoll', roll)
    sendZoomLevels(inVehicle)
    m.impl.RefreshAnimationsInterval()
end

function m.impl.DisableWalkableCam()
    if not cam then
        return
    end

    RenderScriptCams(false, false, 0, true, true)
    m.bridge.DestroyCam(cam, false)
    SetNoiseoveride(false)
    CascadeShadowsClearShadowSampleType()

    local phone <const> = m.impl.GetPhoneObject()

    if phone then
        SetEntityVisible(phone, true, false)
    end

    SetFollowPedCamViewMode(followMode)
    m.impl.SetPhoneAction(impl('IsInCall') and 'call' or 'default')
    cam = nil
    rolling = 0.0
    targetHeading = nil
    m.impl.RefreshAnimationsInterval()
end

function m.impl.ToggleSelfieCam(enabled)
    local was <const> = selfie

    selfie = enabled == true

    if was ~= selfie then
        roll, pitch = 0.0, 0.0
        m.UI.Send('camera:setRoll', roll)
        m.impl.RefreshPhoneObjectLandscape()
    end
end

function m.impl.IsWalkingCamEnabled()
    return cam ~= nil
end

function m.impl.IsSelfieCam()
    return selfie
end

function m.impl.SetCameraZoom(level)
    if cam then
        fov = zoomToFov(level, player.InVehicle or player.IsEnteringVehicle)
    end
end

function m.impl.SetCameraFocusPoint(x, y)
    focusPoint = { x = math.max(0.0, math.min(x, 1.0)), y = math.max(0.0, math.min(y, 1.0)),
        rotation = GetFinalRenderedCamRot(2) }
end

function m.impl.SetCameraAperture(fNumber)
    aperture = math.max(1.0, fNumber)
end

m:On('keyPressed', function(key)
    if key ~= 'LevelCamera' or not cam or not camCfg.Roll then
        return
    end

    rolling = 0.0
    roll = 0.0

    m.UI.Send('camera:setRoll', roll)
end)

m:On('keyPressed', function(key)
    if not cam or not camCfg.Roll or (key ~= 'RollLeft' and key ~= 'RollRight') then
        return
    end

    local direction <const> = key == 'RollLeft' and -ROLL_SPEED or ROLL_SPEED

    rolling = direction

    m:Thread(function()
        while cam and rolling == direction do
            Wait(0)

            local previous <const> = roll

            roll = roll + direction

            if previous ~= 0.0 and (roll == 0.0 or (previous < 0.0) ~= (roll < 0.0)) then
                roll = 0.0
                m.UI.Send('camera:setRoll', roll)

                local holdUntil <const> = GetGameTimer() + ROLL_SNAP_HOLD

                while cam and rolling == direction and GetGameTimer() < holdUntil do
                    Wait(0)
                end
            else
                m.UI.Send('camera:setRoll', roll)
            end
        end
    end)
end)

m:On('keyReleased', function(key)
    if (key == 'RollLeft' and rolling < 0) or (key == 'RollRight' and rolling > 0) then
        rolling = 0.0

        if roll ~= 0.0 and math.abs(roll) < ROLL_SNAP then
            roll = 0.0
            m.UI.Send('camera:setRoll', roll)
        end
    end
end)
