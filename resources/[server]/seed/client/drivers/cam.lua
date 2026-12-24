--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local HAS_CUSTOM_ESCAPE <const> = IS_GTA5

local createdCams = {}

function SEED.CreateCam(camName, active)
    local cam = CreateCam(camName, active)
    createdCams[cam] = true
    return cam
end

exports('game_CreateCam', SEED.CreateCam)

function SEED.CreateCamWithParams(camName, pos, rot, fov, active, rotationOrder)
    local cam = CreateCamWithParams(camName, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, fov, active, rotationOrder)
    createdCams[cam] = true
    return cam
end

local function forceArgsVector(args, pos)
    if type(args[pos]) == 'vector3' then
        return args[pos]
    end

    local vec = vec3(args[pos], table.remove(args, pos + 1), table.remove(args, pos + 1))
    args[pos] = vec
    return vec
end

exports('game_CreateCamWithParams', function(camName, ...)
    local args = { ... }
    local pos = forceArgsVector(args, 1)
    local rot = forceArgsVector(args, 2)
    return SEED.CreateCamWithParams(camName, pos, rot, table.unpack(args, 3))
end)

function SEED.DoesCamExist(cam)
    return DoesCamExist(cam) and createdCams[cam]
end

function SEED.GetCams()
    return createdCams
end

function SEED.DestroyCam(cam, scriptHostCam)
    if not DoesCamExist(cam) then
        return
    end

    DestroyCam(cam, scriptHostCam)
    createdCams[cam] = nil
end

exports('game_DestroyCam', SEED.DestroyCam)

function SEED.DestroyCamSmooth(cam, duration, onDone)
    duration = duration or 500

    RenderScriptCams(false, true, duration, true, true)
    SetTimeout(duration, function()
        SEED.DestroyCam(cam)

        if onDone then
            onDone()
        end
    end)
end

do
    local createdRotatingCams = {}
    local rotatingCamIBMgr = nil
    local disableRotation = false

    local ZOOM_NAME = "Zoom"
    local ROTATE_NAME = i18n("rotate")

    local SMOOTH_TAU <const> = 0.10
    local ZOOM_STEP <const> = 0.15
    local ZOOM_MIN_FACTOR <const> = 0.5
    local ZOOM_MIN_DIST <const> = 0.35
    local ZOOM_MAX_FACTOR <const> = 2.0
    local OBSTACLE_FLAGS <const> = 1 | 2 | 16
    local OBSTACLE_MARGIN <const> = 0.2
    local HITBOX_MIN_SCALE <const> = 1.0 / 3.0
    local PITCH_MIN <const> = -15.0
    local PITCH_MAX <const> = 60.0
    local DOF_NEAR_FACTOR <const> = 0.55
    local DOF_FAR_FACTOR <const> = 0.9

    local function refreshInstructionalButtons()
        if not rotatingCamIBMgr then
            local rageMenu = Modules.Get('rage-menu')

            rotatingCamIBMgr = rageMenu.InstructionalButton.New()
            rotatingCamIBMgr:Visible(true)
        end

        rotatingCamIBMgr:Remove(ROTATE_NAME, nil)
        rotatingCamIBMgr:Remove(ZOOM_NAME, nil)

        local camObj <const> = createdRotatingCams[#createdRotatingCams]

        if camObj.enableZoomTweak then
            rotatingCamIBMgr:Add(ROTATE_NAME, { keys = { { mouse = 'left', pad = camObj.enablePitch and 'stick_r' or 'stick_r_horizontal' } } }, 1)
            rotatingCamIBMgr:Add(ZOOM_NAME, { keys = { { mouse = 'wheel', pad = 'lt' }, { pad = 'rt' } }, sep = '/' }, 2)
        end

        rotatingCamIBMgr:Refresh()
    end

    function SEED.DisableRotatingCameraThisFrame(state)
        disableRotation = state
    end

    local function applyDofPlanes(camObj)
        SetCamNearDof(camObj.handle, math.max(0.05, camObj.targetDist * (1.0 - DOF_NEAR_FACTOR)))
        SetCamFarDof(camObj.handle, camObj.targetDist * (1.0 + DOF_FAR_FACTOR))
    end

    local function getZoomBounds(camObj)
        local minDist = math.max(ZOOM_MIN_DIST, camObj.baseDist * ZOOM_MIN_FACTOR)
        local maxDist = camObj.baseDist * (camObj.zoomMaxFactor or ZOOM_MAX_FACTOR)

        if camObj.maxDist then
            maxDist = math.max(minDist, math.min(maxDist, camObj.maxDist))
        end

        return minDist, maxDist
    end

    local function refreshVuePreviewCam()
        local ui = Modules.Get('ui')
        if not ui or not ui.vueUi then
            return
        end

        local camObj = createdRotatingCams[#createdRotatingCams]
        local scale = 1.0

        if camObj then
            local minDist, maxDist = getZoomBounds(camObj)
            local t = maxDist > minDist and Utils.Math.LimitWithinRange((camObj.targetDist - minDist) / (maxDist - minDist), 0.0, 1.0) or 0.0
            scale = 1.0 - t * (1.0 - HITBOX_MIN_SCALE)
        end

        ui.vueUi:SendMessage({ action = "setPreviewCam", active = camObj ~= nil and camObj.enableZoomTweak, scale = scale })
    end

    function SEED.RotateEntityCameraBy(delta)
        local camObj = createdRotatingCams[#createdRotatingCams]
        if not camObj or not camObj.enableZoomTweak or disableRotation then
            return
        end

        camObj.smoothTau = nil
        camObj.targetHeading = camObj.targetHeading + delta
    end

    function SEED.PitchEntityCameraBy(delta)
        local camObj = createdRotatingCams[#createdRotatingCams]
        if not camObj or not camObj.enablePitch or not camObj.enableZoomTweak or disableRotation then
            return
        end

        camObj.smoothTau = nil
        camObj.targetPitch = Utils.Math.LimitWithinRange(camObj.targetPitch + delta, PITCH_MIN, PITCH_MAX)
    end

    function SEED.ZoomEntityCameraBy(steps)
        local camObj = createdRotatingCams[#createdRotatingCams]
        if not camObj or not camObj.enableZoomTweak then
            return
        end

        camObj.smoothTau = nil
        camObj.targetDist = Utils.Math.LimitWithinRange(camObj.targetDist + steps * ZOOM_STEP, getZoomBounds(camObj))
        applyDofPlanes(camObj)
        refreshVuePreviewCam()
    end

    function SEED.SetRotatingEntityCameraTarget(bone, zOffset, distFromEntity, headingOffset, smoothTau, pitch, sideOffset)
        local camObj = createdRotatingCams[#createdRotatingCams]
        if not camObj then
            return false
        end

        camObj.bone = bone
        camObj.zOffset = zOffset or 0.0
        camObj.smoothTau = smoothTau
        if distFromEntity then
            camObj.baseDist = distFromEntity
            camObj.targetDist = distFromEntity
        end

        applyDofPlanes(camObj)
        refreshVuePreviewCam()

        if headingOffset then
            camObj.targetHeading = GetEntityHeading(camObj.entity) + 90.0 + headingOffset
        end

        if pitch then
            camObj.targetPitch = Utils.Math.LimitWithinRange(pitch, PITCH_MIN, PITCH_MAX)
        end

        if sideOffset then
            camObj.targetSideOffset = sideOffset
        end

        return true
    end

    SEED.PANEL_CAM_SIDE_OFFSET = 0.11

    function SEED.CreateRotatingEntityCamera(entity, options)
        if not entity then
            IO.Error("SEED.CreateRotatingEntityCamera entity is undefined")
            return nil, nil
        end

        local bone, zOffset, distFromEntity = options.bone, options.zOffset or 0.0, options.distFromEntity
        local enableZoomTweak, autoRender, enablePitch, zoomMaxFactor = options.enableZoomTweak, options.autoRender, options.enablePitch, options.zoomMaxFactor
        local followPlayer = options.followPlayer == true

        if followPlayer then
            entity = PlayerPedId()
        end

        if autoRender == nil then
            autoRender = true
        end

        enableZoomTweak = enableZoomTweak ~= false

        local avoidObstacles = options.avoidObstacles
        if avoidObstacles == nil then
            avoidObstacles = autoRender
        end

        local isCamAlreadyCreated = #createdRotatingCams > 0
        local heading = isCamAlreadyCreated and createdRotatingCams[#createdRotatingCams].heading or GetEntityHeading(entity) + 90.0

        if options.headingOffset ~= nil then
            heading = GetEntityHeading(entity) + 90.0 + options.headingOffset
        end

        local cam = SEED.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
        local initialPitch = Utils.Math.LimitWithinRange(options.pitch or 0.0, PITCH_MIN, PITCH_MAX)
        local camObj = {
            handle = cam,
            entity = entity,
            heading = heading,
            targetHeading = heading,
            pitch = initialPitch,
            targetPitch = initialPitch,
            bone = bone,
            zOffset = zOffset,
            dist = distFromEntity,
            targetDist = distFromEntity,
            baseDist = distFromEntity,
            sideOffset = options.sideOffset or 0.0,
            targetSideOffset = options.sideOffset or 0.0,
            maxDist = options.maxDist,
            enableZoomTweak = enableZoomTweak,
            enablePitch = enablePitch == true,
            zoomMaxFactor = zoomMaxFactor,
            avoidObstacles = avoidObstacles
        }
        local camObjIdx = #createdRotatingCams + 1
        createdRotatingCams[camObjIdx] = camObj

        refreshInstructionalButtons()
        refreshVuePreviewCam()

        SetCamRot(cam, 0.0, 0.0, 0.0, rageE.EulerRotOrder.YXZ)
        SetCamUseShallowDofMode(cam, true)
        SetCamDofStrength(cam, 1.0)
        applyDofPlanes(camObj)

        local function disableControls()
            local actions = IS_GTA5 and
                { 24, 25, 30, 31, 32, 33, 34, 35, 44, 205, 206, 14, 15 } or
                { `INPUT_ATTACK`, `INPUT_AIM`, `INPUT_MOVE_LR`, `INPUT_MOVE_UD`, `INPUT_MOVE_UP_ONLY`, `INPUT_MOVE_DOWN_ONLY`, `INPUT_MOVE_LEFT_ONLY`, `INPUT_MOVE_RIGHT_ONLY`, `INPUT_COVER`, `INPUT_FRONTEND_LB`, `INPUT_FRONTEND_RB` }

            for i = 1, #actions do
                DisableControlAction(0, actions[i], true)
            end
        end

        local function calculatePosition(coords, angle, pitch)
            local angleRad, pitchRad = math.rad(angle), math.rad(pitch)
            local cosPitch = math.cos(pitchRad)
            local theta = vec3(cosPitch * math.cos(angleRad), cosPitch * math.sin(angleRad), math.sin(pitchRad))
            return coords + camObj.dist * theta
        end

        Citizen.CreateThreadNow(function()
            while true do
                if followPlayer and not DoesEntityExist(entity) then
                    entity = PlayerPedId()
                    camObj.entity = entity
                end

                if not DoesCamExist(cam) or not DoesEntityExist(entity) then
                    SEED.DestroyCam(cam, false)
                    local camsLen = #createdRotatingCams

                    for i = 1, camsLen do
                        if createdRotatingCams[i].handle == cam then
                            camsLen = camsLen - 1
                            table.remove(createdRotatingCams, i)
                            break
                        end
                    end

                    refreshVuePreviewCam()

                    if camsLen == 0 then
                        RenderScriptCams(false, false, 0, true, true)
                    else
                        refreshInstructionalButtons()
                    end

                    break
                end

                disableControls()

                if IS_GTA5 then
                    InvalidateIdleCam()
                end

                local coords = camObj.bone and GetPedBoneCoords(entity, camObj.bone) or GetEntityCoords(entity, false)
                local targetAnchor = vec3(coords.x, coords.y, coords.z + camObj.zOffset)
                local alpha = 1.0 - math.exp(-GetFrameTime() / (camObj.smoothTau or SMOOTH_TAU))

                camObj.anchor = camObj.anchor and (camObj.anchor + (targetAnchor - camObj.anchor) * alpha) or targetAnchor
                camObj.dist = camObj.dist + (camObj.targetDist - camObj.dist) * alpha
                camObj.heading = (camObj.heading + ((camObj.targetHeading - camObj.heading + 180.0) % 360.0 - 180.0) * alpha) % 360.0
                camObj.targetHeading = camObj.targetHeading % 360.0
                camObj.pitch = camObj.pitch + (camObj.targetPitch - camObj.pitch) * alpha
                camObj.sideOffset = camObj.sideOffset + (camObj.targetSideOffset - camObj.sideOffset) * alpha

                local viewAnchor = camObj.anchor
                if camObj.sideOffset ~= 0.0 then
                    local headingRad = math.rad(camObj.heading)
                    viewAnchor = viewAnchor + vec3(math.sin(headingRad), -math.cos(headingRad), 0.0) * (camObj.sideOffset * camObj.dist)
                end

                local camCoords = calculatePosition(viewAnchor, camObj.heading, camObj.pitch)
                local camCoordsToLook = calculatePosition(viewAnchor, camObj.heading - 180.0, -camObj.pitch)

                if camObj.avoidObstacles then
                    local length = #(camCoords - camObj.anchor)

                    if camObj.probe then
                        local status, hit, hitCoords = GetShapeTestResult(camObj.probe)
                        if status ~= 1 then
                            camObj.obstacleDist = (status == 2 and hit and hit ~= 0) and #(hitCoords - camObj.probeFrom) or nil
                            camObj.probe = nil
                        end
                    end

                    if not camObj.probe then
                        local reach = length * math.max(1.0, camObj.targetDist / camObj.dist) + OBSTACLE_MARGIN
                        local probeTo = camObj.anchor + (camCoords - camObj.anchor) * (reach / length)
                        camObj.probeFrom = camObj.anchor
                        camObj.probe = StartShapeTestLosProbe(camObj.anchor.x, camObj.anchor.y, camObj.anchor.z, probeTo.x, probeTo.y, probeTo.z, OBSTACLE_FLAGS, entity, 4)
                    end

                    local free = camObj.obstacleDist and math.max(ZOOM_MIN_DIST, camObj.obstacleDist - OBSTACLE_MARGIN) or length
                    local held = camObj.freeDist and camObj.freeDist < length - 0.01
                    camObj.freeDist = (held and free >= camObj.freeDist) and camObj.freeDist + (free - camObj.freeDist) * alpha or free

                    if camObj.freeDist < length then
                        camCoords = camObj.anchor + (camCoords - camObj.anchor) * (camObj.freeDist / length)
                    end

                    local hasGround, groundZ = GetGroundZFor_3dCoord(camCoords.x, camCoords.y, camObj.anchor.z + 0.5, false)
                    if hasGround and camCoords.z < groundZ + OBSTACLE_MARGIN then
                        camCoords = vec3(camCoords.x, camCoords.y, groundZ + OBSTACLE_MARGIN)
                    end
                end

                SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
                PointCamAtCoord(cam, camCoordsToLook.x, camCoordsToLook.y, camCoordsToLook.z)

                disableRotation = false

                SetUseHiDof()

                rotatingCamIBMgr:Draw()

                Wait(0)
            end

            if #createdRotatingCams == 0 then
                rotatingCamIBMgr:Destroy()
                rotatingCamIBMgr = nil
            end
        end)

        if autoRender then
            SetCamActive(cam, true)
            RenderScriptCams(true, true, 750, true, true)
        end

        return cam, rotatingCamIBMgr
    end

    function SEED.IsAnyRotativeEntityCameraActive()
        return #createdRotatingCams ~= 0
    end
end

do
    local function clampCameraRotation(rot)
        return vec3(Utils.Math.LimitWithinRange(rot.x, -90.0, 90.0), rot.y % 360, rot.z % 360)
    end

    local function getSmartControlNormal(control)
        if type(control) == 'table' then
            return GetDisabledControlNormal(0, control[1]) - GetDisabledControlNormal(0, control[2])
        end

        return GetDisabledControlNormal(0, control)
    end

    local function eulerToMatrix(rot)
        local radX = math.rad(rot.x)
        local radY = math.rad(rot.y)
        local radZ = math.rad(rot.z)

        local sinX = math.sin(radX)
        local sinY = math.sin(radY)
        local sinZ = math.sin(radZ)

        local cosX = math.cos(radX)
        local cosY = math.cos(radY)
        local cosZ = math.cos(radZ)

        local vecX = {}
        local vecY = {}
        local vecZ = {}

        vecX.x = cosY * cosZ
        vecX.y = cosY * sinZ
        vecX.z = -sinY

        vecY.x = cosZ * sinX * sinY - cosX * sinZ
        vecY.y = cosX * cosZ - sinX * sinY * sinZ
        vecY.z = cosY * sinX

        vecZ.x = -cosX * cosZ * sinY + sinX * sinZ
        vecZ.y = -cosZ * sinX + cosX * sinY * sinZ
        vecZ.z = cosX * cosY

        vecX = vec3(vecX.x, vecX.y, vecX.z)
        vecY = vec3(vecY.x, vecY.y, vecY.z)
        vecZ = vec3(vecZ.x, vecZ.y, vecZ.z)

        return { vecX, vecY, vecZ }
    end

    local freeCamIBMgr = nil
    local activeFreeCam = nil
    local SPEED_BUTTON_NAME = i18nU("speed")

    local function initActiveCamThread()
        SEED.Thread(function()
            while activeFreeCam do
                activeFreeCam:Tick()
                Wait(0)
            end
        end)
    end

    local BASE_CONTROL_MAPPING = {
        LOOK_X = 1 ,
        LOOK_Y = 2 ,

        MOVE_X = 30 ,
        MOVE_Y = 31 ,
        MOVE_Z = { 22 , 52  },

        MOVE_FAST = 15 ,
        MOVE_SLOW = 14
    }

    local BASE_CONTROL_SETTINGS = {
        LOOK_SENSITIVITY_X = 5.0,
        LOOK_SENSITIVITY_Y = 5.0
    }

    local BASE_CAMERA_SETTINGS = {
        FOV = nil,

        ENABLE_EASING = true,
        EASING_DURATION = 750,

        KEEP_COORDS = false,
        KEEP_ROTATION = false,

        ROTATION_SMOOTHING = 0,
        MOVEMENT_SMOOTHING = 0
    }

    local SPEED_MIN = 0.2
    local SPEED_MAX = 10.0
    local SPEED_CHANGE_RATE = 0.8

    local function calculateAdjustedRate(current, min, max, baseRate)
        local normalizedPosition <const> = (current - min) / (max - min)

        local scaleFactor <const> = math.max(0.1, 4 * normalizedPosition * (1 - normalizedPosition))

        return baseRate * scaleFactor
    end

    local FreeCamera = {}
    local __instance = {
        __index = FreeCamera,
        __type = "FreeCamera"
    }

    function FreeCamera.New()
        local self = setmetatable(EventBase(), __instance)

        self.handle = nil
        self.isFrozen = false
        self.isLookLocked = false
        self.isMoveLocked = false
        self.isSpeedLocked = false

        self.coords = nil
        self.rotation = nil
        self.vec = { nil, nil, nil }
        self.fov = nil

        self.targetRotation = nil
        self.targetCoords = nil

        self.speed = 1.2
        self.speedMin = SPEED_MIN
        self.speedMax = SPEED_MAX
        self.speedChangeRate = SPEED_CHANGE_RATE

        self.settings = Utils.Table.Clone(BASE_CAMERA_SETTINGS)

        self.controlMapping = Utils.Table.Clone(BASE_CONTROL_MAPPING)
        self.controlSettings = Utils.Table.Clone(BASE_CONTROL_SETTINGS)

        self.controlsVisible = true
        self.enabledControls = {}

        return self
    end

    function FreeCamera:GetInitialCoords()
        if self.settings.KEEP_COORDS and self.coords then
            return self.coords
        end

        if self.attachTo then
            return GetEntityCoords(self.attachTo)
        end

        return GetFinalRenderedCamCoord()
    end

    function FreeCamera:GetInitialRotation()
        if self.settings.KEEP_ROTATION and self.rotation then
            return self.rotation
        end

        if self.attachTo then
            local rot = GetEntityRotation(self.attachTo, rageE.EulerRotOrder.YXZ)
            return vec3(rot.x, 0.0, rot.z)
        end

        local rot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
        return vec3(rot.x, 0.0, rot.z)
    end

    function FreeCamera:IsFrozen()
        return self.isFrozen
    end

    function FreeCamera:SetFrozen(frozen)
        self.isFrozen = frozen
    end

    function FreeCamera:IsLookLocked()
        return self.isLookLocked
    end

    function FreeCamera:SetLookLocked(locked)
        self.isLookLocked = locked
    end

    function FreeCamera:IsMoveLocked()
        return self.isMoveLocked
    end

    function FreeCamera:SetMoveLocked(locked)
        self.isMoveLocked = locked
    end

    function FreeCamera:IsSpeedLocked()
        return self.isSpeedLocked
    end

    function FreeCamera:SetSpeedLocked(locked)
        self.isSpeedLocked = locked
    end

    function FreeCamera:GetSpeed()
        return self.speed
    end

    function FreeCamera:GetCoords()
        return self.coords
    end

    function FreeCamera:SetCoords(coords)

        SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)
        LockMinimapPosition(coords.x, coords.y)

        if self.attachTo then
            SetEntityCoordsNoOffset(self.attachTo, coords.x, coords.y, coords.z, true , true , true )
        else
            SetCamCoord(self.handle, coords.x, coords.y, coords.z)
        end

        self.coords = coords
    end

    function FreeCamera:GetRotation()
        return self.rotation
    end

    function FreeCamera:SetRotation(rot)
        rot = clampCameraRotation(rot)
        local vec = eulerToMatrix(rot)

        LockMinimapAngle(math.floor(rot.z))

        if self.attachTo then
            SetEntityRotation(self.attachTo, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, true)
        end

        SetCamRot(self.handle, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ)

        self.rotation = rot
        self.vec = vec
    end

    function FreeCamera:GetForwardVector()
        local rotX = math.rad(self.rotation.x)
        local rotZ = math.rad(self.rotation.z)

        local forwardVector = {
            x = -math.sin(rotZ) * math.abs(math.cos(rotX)),
            y = math.cos(rotZ) * math.abs(math.cos(rotX)),
            z = math.sin(rotX)
        }

        local length = math.sqrt(
            forwardVector.x * forwardVector.x +
            forwardVector.y * forwardVector.y +
            forwardVector.z * forwardVector.z
        )

        if length ~= 0 then
            forwardVector.x = forwardVector.x / length
            forwardVector.y = forwardVector.y / length
            forwardVector.z = forwardVector.z / length
        end

        return vector3(forwardVector.x, forwardVector.y, forwardVector.z)
    end

    local function lerp(a, b, t)
        return a + (b - a) * t
    end

    local function lerpVec3(a, b, t)
        return vec3(lerp(a.x, b.x, t), lerp(a.y, b.y, t), lerp(a.z, b.z, t))
    end

    local function lerpAngle(a, b, t)
        local diff = b - a

        while diff > 180 do diff = diff - 360 end
        while diff < -180 do diff = diff + 360 end

        return a + diff * t
    end

    local function lerpRotation(a, b, t)
        return vec3(
            lerp(a.x, b.x, t),
            lerp(a.y, b.y, t),
            lerpAngle(a.z, b.z, t)
        )
    end

    function FreeCamera:SetSmoothing(rotationSmoothing, movementSmoothing)
        self.settings.ROTATION_SMOOTHING = rotationSmoothing or 0
        self.settings.MOVEMENT_SMOOTHING = movementSmoothing or rotationSmoothing or 0
    end

    function FreeCamera:GetSmoothing()
        return self.settings.ROTATION_SMOOTHING, self.settings.MOVEMENT_SMOOTHING
    end

    function FreeCamera:IsSmoothingEnabled()
        return self.settings.ROTATION_SMOOTHING > 0 or self.settings.MOVEMENT_SMOOTHING > 0
    end

    function FreeCamera:GetTargetCoords()
        return self.targetCoords or self.coords
    end

    function FreeCamera:SetTargetCoords(coords)
        self.targetCoords = coords
    end

    function FreeCamera:GetTargetRotation()
        return self.targetRotation or self.rotation
    end

    function FreeCamera:SetTargetRotation(rot)
        self.targetRotation = clampCameraRotation(rot)
    end

    function FreeCamera:GetPitch()
        return self:GetRotation().x
    end

    function FreeCamera:GetRoll()
        return self:GetRotation().y
    end

    function FreeCamera:GetYaw()
        return self:GetRotation().z
    end

    function FreeCamera:GetFov()
        return self.fov
    end

    function FreeCamera:SetFov(fov)
        local fovC = Utils.Math.LimitWithinRange(fov, 0.0, 90.0)
        SetCamFov(self.handle, fovC)
        self.fov = fovC
    end

    function FreeCamera:GetMatrix()
        return self.vec[1], self.vec[2], self.vec[3], self.coords
    end

    function FreeCamera:GetTarget(distance)
        return self.coords + (self.vec[2] * distance)
    end

    function FreeCamera:IsActive()
        return self.handle and IsCamActive(self.handle)
    end

    function FreeCamera:AreControlsVisible()
        return self.controlsVisible
    end

    function FreeCamera:SetControlsVisible(visible)
        if visible == self.controlsVisible then
            return
        end
        self.controlsVisible = visible
        if self.IBMgr then
            self.IBMgr:Visible(visible)
        end
    end

    function FreeCamera:AttachTo(entity, offset)
        self.attachTo = entity
        self.attachToOffset = offset
        AttachCamToEntity(self.handle, entity, offset.x, offset.y, offset.z, true)
    end

    function FreeCamera:Detach()
        self.attachTo = nil
        self.attachToOffset = nil
        DetachCam(self.handle)
    end

    function FreeCamera:SetActive(active)
        if active == self:IsActive() then
            return
        end

        if active then
            local isCamAlreadyActive = activeFreeCam

            if isCamAlreadyActive then
                activeFreeCam:SetActive(false)
            end

            do
                local rageMenu = Modules.Get('rage-menu')
                local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

                self.speedButton = instructionalButtonsMgr:Add(("%s (%.2f)"):format(SPEED_BUTTON_NAME, self.speed), self.controlMapping.MOVE_FAST, {
                    reserve = ("%s (%.2f)"):format(SPEED_BUTTON_NAME, self.speedMax)
                })

                for i = 1, #self.enabledControls do
                    local enabledControl = self.enabledControls[i]

                    if enabledControl[3] then
                        instructionalButtonsMgr:Add(enabledControl[3], enabledControl[2])
                    end
                end

                instructionalButtonsMgr:Refresh()
                instructionalButtonsMgr:Visible(self.controlsVisible)

                self.IBMgr = instructionalButtonsMgr
            end

            self.handle = SEED.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
            activeFreeCam = self

            if not isCamAlreadyActive then
                initActiveCamThread()
            end

            self:SetFov(self.settings.FOV or GetGameplayCamFov())
            self:SetCoords(self:GetInitialCoords())
            self:SetRotation(self:GetInitialRotation())

            self.targetRotation = self.rotation
            self.targetCoords = self.coords

            self:emit('enter')

            RenderScriptCams(true, self.settings.ENABLE_EASING, self.settings.EASING_DURATION, true, true)
        else
            RenderScriptCams(false, self.settings.ENABLE_EASING, self.settings.EASING_DURATION, true, false)

            if activeFreeCam then
                activeFreeCam.IBMgr:Destroy()
            end

            activeFreeCam = nil
            SEED.DestroyCam(self.handle)

            ClearFocus()
            UnlockMinimapPosition()
            UnlockMinimapAngle()

            self:emit('exit')
        end
    end

    function FreeCamera:GetKeyboardControl(key)
        return self.controlMapping[key]
    end

    function FreeCamera:GetKeyboardSetting(key)
        return self.controlSettings[key]
    end

    function FreeCamera:GetSetting(key)
        return self.settings[key]
    end

    function FreeCamera:SetKeyboardControl(key, value)
        self.controlMapping[key] = value
    end

    function FreeCamera:SetKeyboardSetting(key, value)
        self.controlSettings[key] = value
    end

    function FreeCamera:SetSetting(key, value)
        self.settings[key] = value
    end

    function FreeCamera:EnableControl(padIndex, control, instructionalButtonText)
        self.enabledControls[#self.enabledControls + 1] = { padIndex, control, instructionalButtonText }

        if instructionalButtonText and self:IsActive() then
            self.IBMgr:Add(instructionalButtonText, control)
        end
    end

    function FreeCamera:SetControlName(control, instructionalButtonText)
        for i = 1, #self.enabledControls do
            local enabledControl = self.enabledControls[i]

            if enabledControl[2] == control then
                enabledControl[3] = instructionalButtonText
            end
        end

        if not self:IsActive() then
            return
        end

        for _, button in ipairs(self.IBMgr.items) do
            if button.control == control then
                self.IBMgr:SetButtonName(button, instructionalButtonText)
            end
        end
    end

    function FreeCamera:SetSpeed(speed)
        speed = math.floor(speed * 100 + 0.5) / 100

        local oldSpeed = self.speed
        if oldSpeed == speed then
            return
        end

        self.speed = speed

        if self.IBMgr then
            self.IBMgr:SetButtonName(self.speedButton, ("%s (%.2f)"):format(SPEED_BUTTON_NAME, speed))
            self.IBMgr:Refresh()
        end
    end

    function FreeCamera:SetSpeedSettings(speedMin, speedMax, speedChangeRate)
        self.speedMin = speedMin
        self.speedMax = speedMax

        if self.IBMgr and self.speedButton then
            self.speedButton.reserve = ("%s (%.2f)"):format(SPEED_BUTTON_NAME, speedMax)
            self.IBMgr:Refresh()
        end
        self.speedChangeRate = speedChangeRate
    end

    function FreeCamera:UpdateSpeed()
        if self.isSpeedLocked then
            return
        end

        if IsDisabledControlJustPressed(0, self.controlMapping.MOVE_FAST) then
            self:StepSpeed(true)
        elseif IsDisabledControlJustPressed(0, self.controlMapping.MOVE_SLOW) then
            self:StepSpeed(false)
        end
    end

    function FreeCamera:StepSpeed(faster)
        local adjustedRate = calculateAdjustedRate(self.speed, self.speedMin, self.speedMax, self.speedChangeRate)

        if faster then
            self:SetSpeed(math.min(self.speed + adjustedRate, self.speedMax))
        else
            self:SetSpeed(math.max(self.speed - adjustedRate, self.speedMin))
        end
    end

    local controlsToKeep = {
        pause = IS_RDR3 and `INPUT_FRONTEND_PAUSE` or 199,
        pauseAlt = IS_RDR3 and `INPUT_FRONTEND_PAUSE_ALTERNATE` or 200,
        chat = IS_RDR3 and `INPUT_MP_TEXT_CHAT_ALL` or 245,
        pushToTalk = IS_RDR3 and `INPUT_PUSH_TO_TALK` or 249,
        context = IS_RDR3 and `INPUT_CONTEXT` or 51,
    }

    function FreeCamera:Tick()
        if not self:IsActive() or IsPauseMenuActive() then
            return
        end

        self:emit('beforeTick')

        DisableAllControlActions(0)
        DisableAllControlActions(1)
        DisableAllControlActions(2)

        if not HAS_CUSTOM_ESCAPE then
            EnableControlAction(0, controlsToKeep.pause, true)
            EnableControlAction(0, controlsToKeep.pauseAlt, true)
        end

        EnableControlAction(0, controlsToKeep.pushToTalk, true)
        EnableControlAction(0, controlsToKeep.context, true)

        if not IS_GTA5 or not GTA5.IsGizmoActive or not GTA5.IsGizmoActive() then
            EnableControlAction(0, controlsToKeep.chat, true)
        end

        for i = 1, #self.enabledControls do
            local enabledControl = self.enabledControls[i]
            EnableControlAction(enabledControl[1], enabledControl[2], true)
        end

        self:UpdateSpeed()

        self.IBMgr:Draw()

        if not self:IsFrozen() and not SEED.IsKeyboardInputVisible() then
            local coords = self:GetCoords()
            local rot = self:GetRotation()

            local frameMultiplier = GetFrameTime() * 60

            local speedMultiplier = self.speed * frameMultiplier

            local lookX, lookY = 0, 0
            if not self.isLookLocked then
                lookX = getSmartControlNormal(self.controlMapping.LOOK_X)
                lookY = getSmartControlNormal(self.controlMapping.LOOK_Y)
            end

            local moveX, moveY, moveZ = 0, 0, 0
            if not self.isMoveLocked then
                moveX = getSmartControlNormal(self.controlMapping.MOVE_X)
                moveY = getSmartControlNormal(self.controlMapping.MOVE_Y)
                moveZ = getSmartControlNormal(self.controlMapping.MOVE_Z)
            end

            local rotSmoothing = self.settings.ROTATION_SMOOTHING
            local moveSmoothing = self.settings.MOVEMENT_SMOOTHING

            if rotSmoothing > 0 then
                if not self.targetRotation then
                    self.targetRotation = rot
                end

                local targetRotX = self.targetRotation.x + (-lookY * self.controlSettings.LOOK_SENSITIVITY_X)
                local targetRotZ = self.targetRotation.z + (-lookX * self.controlSettings.LOOK_SENSITIVITY_Y)
                local targetRotY = self.targetRotation.y
                self.targetRotation = clampCameraRotation(vec3(targetRotX, targetRotY, targetRotZ))

                local smoothFactor = math.min(1.0, rotSmoothing * frameMultiplier)
                rot = lerpRotation(rot, self.targetRotation, smoothFactor)
            else
                local rotX = rot.x + (-lookY * self.controlSettings.LOOK_SENSITIVITY_X)
                local rotZ = rot.z + (-lookX * self.controlSettings.LOOK_SENSITIVITY_Y)
                local rotY = rot.y
                rot = vec3(rotX, rotY, rotZ)
            end

            local moveRot = rotSmoothing > 0 and self.targetRotation or rot
            local moveVec = eulerToMatrix(moveRot)
            local vecX, vecY = moveVec[1], moveVec[2]
            local vecZ = vec3(0, 0, 1)

            if moveSmoothing > 0 then
                if not self.targetCoords then
                    self.targetCoords = coords
                end

                self.targetCoords = self.targetCoords + (vecX * moveX * speedMultiplier)
                self.targetCoords = self.targetCoords + (vecY * -moveY * speedMultiplier)
                self.targetCoords = self.targetCoords + (vecZ * moveZ * speedMultiplier)

                local smoothFactor = math.min(1.0, moveSmoothing * frameMultiplier)
                coords = lerpVec3(coords, self.targetCoords, smoothFactor)
            else
                coords = coords + (vecX * moveX * speedMultiplier)
                coords = coords + (vecY * -moveY * speedMultiplier)
                coords = coords + (vecZ * moveZ * speedMultiplier)
            end

            self:SetCoords(coords)
            self:SetRotation(rot)
        end

        self:emit('tick')
    end

    setmetatable(FreeCamera, {
        __index = EventBase,
        __call = function(self, ...)
            return FreeCamera.New(...)
        end
    })

    SEED.Classes.FreeCamera = FreeCamera

    AddEventHandler('onResourceStop', function(resourceName)
        if resourceName ~= CURRENT_RESOURCE then
            return
        end

        if not activeFreeCam then
            return
        end

        activeFreeCam:SetActive(false)
    end)

    function SEED.GetActiveFreeCamera()
        return activeFreeCam
    end

    RegisterCommand('freecam_fov', function(source, args)
        if not activeFreeCam then
            return IO.Warn("No active freecam")
        end

        local fov = tonumber(args[1])
        if not fov then
            return IO.Info(("Current FOV: %.1f"):format(activeFreeCam:GetFov()))
        end

        activeFreeCam:SetFov(fov)
        IO.Info(("FOV set to %.1f"):format(activeFreeCam:GetFov()))
    end, false)

    RegisterCommand('freecam_sensitivity', function(source, args)
        if not activeFreeCam then
            return IO.Warn("No active freecam")
        end

        local sensitivity = tonumber(args[1])
        if not sensitivity then
            local sensX = activeFreeCam:GetKeyboardSetting('LOOK_SENSITIVITY_X')
            local sensY = activeFreeCam:GetKeyboardSetting('LOOK_SENSITIVITY_Y')
            return IO.Info(("Current sensitivity: X=%.2f, Y=%.2f"):format(sensX, sensY))
        end

        activeFreeCam:SetKeyboardSetting('LOOK_SENSITIVITY_X', sensitivity)
        activeFreeCam:SetKeyboardSetting('LOOK_SENSITIVITY_Y', sensitivity)
        IO.Info(("Sensitivity set to %.2f"):format(sensitivity))
    end, false)

    RegisterCommand('freecam_rotsmooth', function(source, args)
        if not activeFreeCam then
            return IO.Warn("No active freecam")
        end

        local smoothing = tonumber(args[1])
        if not smoothing then
            local rotSmooth = activeFreeCam:GetSetting('ROTATION_SMOOTHING')
            return IO.Info(("Current rotation smoothing: %.3f (0 = off, 0.05-0.1 = cinematic, 0.2+ = responsive)"):format(rotSmooth))
        end

        activeFreeCam:SetSetting('ROTATION_SMOOTHING', smoothing)

        activeFreeCam.targetRotation = activeFreeCam:GetRotation()

        IO.Info(("Rotation smoothing set to %.3f"):format(smoothing))
    end, false)

    RegisterCommand('freecam_movesmooth', function(source, args)
        if not activeFreeCam then
            return IO.Warn("No active freecam")
        end

        local smoothing = tonumber(args[1])
        if not smoothing then
            local moveSmooth = activeFreeCam:GetSetting('MOVEMENT_SMOOTHING')
            return IO.Info(("Current movement smoothing: %.3f (0 = off, 0.05-0.1 = cinematic, 0.2+ = responsive)"):format(moveSmooth))
        end

        activeFreeCam:SetSetting('MOVEMENT_SMOOTHING', smoothing)

        activeFreeCam.targetCoords = activeFreeCam:GetCoords()

        IO.Info(("Movement smoothing set to %.3f"):format(smoothing))
    end, false)
end
