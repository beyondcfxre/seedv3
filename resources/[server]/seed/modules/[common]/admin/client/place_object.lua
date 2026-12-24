--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local target = Modules.Get('target')

local targetPaused = false

local function setTargetPaused(paused)
    if paused == targetPaused then
        return
    end
    targetPaused = paused

    if not target then
        target = Modules.Get('target')
    end
    if not target then
        return
    end

    if paused then
        if target.IsActive and target.IsActive() and target.Close then
            target.Close()
        end
        if target.Pause then
            target.Pause('adminObjectPlacer')
        end
    else
        if target.Resume then
            target.Resume('adminObjectPlacer')
        end
    end
end

local CONTROL_ACTIONS_COUNT <const> = 400

local function disableAllGameControls()
    if not (IS_GTA5 and IsRecording()) then
        DisableAllControlActions(0)
        return
    end
    for action = 0, CONTROL_ACTIONS_COUNT do
        DisableControlAction(0, action, true)
    end
end

local function swallowEscape()
    if pauseMenu and pauseMenu.SwallowEscape then
        pauseMenu.SwallowEscape()
    end
end

local PlaceObjectTool = {}

local CONTROL_VALIDATE <const> = 201
local CONTROL_CANCEL <const> = 202
local CONTROL_FREEZE <const> = 29
local CONTROL_PLACE_ON_GROUND <const> = 105
local CONTROL_GIZMO_MODE <const> = 104
local CONTROL_COPY_COORDS <const> = 26
local CONTROL_SHIFT <const> = 21

local PREVIEW_FOLLOW_MAX_REACH <const> = 24.0

local activeTool = nil

local function clampScaleAxis(value)
    local n = tonumber(value) or 1.0
    if n < 0.25 then return 0.25 end
    if n > 4.0 then return 4.0 end
    return n + 0.0
end

local function readCameraPayload()
    local pos = GetFinalRenderedCamCoord()
    local rot = GetFinalRenderedCamRot(2)
    return {
        x = pos.x,
        y = pos.y,
        z = pos.z,
        pitch = rot.x,
        roll = rot.y,
        yaw = rot.z,
        fov = GetFinalRenderedCamFov(),
        aspect = GetAspectRatio(false),
    }
end

local function readEntityBounds(entity)
    if not entity or not DoesEntityExist(entity) then
        return {
            min = { x = -0.45, y = -0.45, z = -0.45 },
            max = { x = 0.45, y = 0.45, z = 0.45 },
        }
    end
    local mn, mx = GetModelDimensions(GetEntityModel(entity))
    return {
        min = { x = mn.x, y = mn.y, z = mn.z },
        max = { x = mx.x, y = mx.y, z = mx.z },
    }
end

local function extractRotationXYZ(entity)
    local forward, right, up = GetEntityMatrix(entity)
    local rl, fl, ul = #right, #forward, #up
    if rl < 1e-5 or fl < 1e-5 or ul < 1e-5 then
        return GetEntityRotation(entity, 0)
    end
    right = right / rl
    forward = forward / fl
    up = up / ul

    local roll = math.asin(math.max(-1.0, math.min(1.0, -right.z)))
    local pitch, yaw
    if math.abs(math.cos(roll)) > 1e-6 then
        yaw = math.atan(right.y, right.x)
        pitch = math.atan(forward.z, up.z)
    else
        yaw = 0.0
        pitch = math.atan(-up.y, forward.y)
    end
    return vector3(math.deg(pitch), math.deg(roll), math.deg(yaw))
end

local function pushInterfaceData(data)
    if not ui or not ui.vueUi then
        return
    end
    ui.vueUi:SendMessage({
        action = 'adminObjectPlacer_setInterfaceData',
        interfaceId = 'adminObjectPlacer',
        data = data,
    })
end

function PlaceObjectTool.New(objectId)
    local self = setmetatable({}, { __index = PlaceObjectTool })
    self.objectId = objectId
    self.runAnalysis = false
    self.sessionId = 0
    self.needFreezeAfter = true
    self.gizmoActive = false
    self.isLooking = false
    self.restoreOnCancel = false
    self.hasPreviewMenu = false
    self.gizmoChangedAt = 0
    self.modelName = ''
    self.currentPos = vector3(0.0, 0.0, 0.0)
    self.currentRot = vector3(0.0, 0.0, 0.0)
    self.currentScale = vector3(1.0, 1.0, 1.0)
    self.cachedBounds = nil
    self.followPinned = false
    self.pinnedCamPos = nil
    self.pinnedCamYaw = nil
    self.pinnedCamPitch = nil
    self.initialTransform = nil
    return self
end

function PlaceObjectTool:SetObject(objectId, forceFreezeState, opts)
    self.objectId = objectId
    if forceFreezeState ~= nil then
        self.needFreezeAfter = forceFreezeState == true
    end
    self.restoreOnCancel = opts and opts.restoreOnCancel == true or false
    self.hasPreviewMenu = opts and opts.hasPreviewMenu == true or false
    self.modelName = (opts and opts.modelName) or ''

    if objectId and DoesEntityExist(objectId) then
        self.currentPos = GetEntityCoords(objectId)
        self.currentRot = (opts and opts.rotation) or extractRotationXYZ(objectId)
        self.currentScale = (opts and opts.scale) or SEED.GetEntityScale(objectId)
        self.cachedBounds = readEntityBounds(objectId)
        self.followPinned = false
        self.pinnedCamPos = nil
        self.pinnedCamYaw = nil
        self.pinnedCamPitch = nil
        self.initialTransform = {
            pos = self.currentPos,
            rot = self.currentRot,
            scale = self.currentScale,
        }

        DisableCamCollisionForObject(objectId)
        FreezeEntityPosition(objectId, true)
        SetEntityNoCollisionEntity(objectId, CPlayer().Ped, false)
        SetEntityAlpha(objectId, 210, false)
        if opts and (opts.rotation or opts.scale) then
            SEED.ApplyEntityScaleMatrix(objectId, self.currentPos, self.currentRot, self.currentScale, 0)
        end

        if self.runAnalysis then
            self:PushFullState()
        end
    end
end

function PlaceObjectTool:OnValidate(cb)
    self.onValidateCallback = cb
end

function PlaceObjectTool:OnStop(cb)
    self.onStopCallback = cb
end

function PlaceObjectTool:PushFullState()
    if not self.runAnalysis or not self.objectId or not DoesEntityExist(self.objectId) then
        return
    end
    local pos = self.currentPos
    local rot = self.currentRot
    local scale = self.currentScale
    pushInterfaceData({
        visible = true,
        gizmoActive = self.gizmoActive,
        looking = self.isLooking,
        frozen = self.needFreezeAfter,
        hasPreviewMenu = self.hasPreviewMenu,
        isDev = DEV == true,
        modelName = self.modelName,
        pos = { x = pos.x, y = pos.y, z = pos.z },
        rot = { x = rot.x, y = rot.y, z = rot.z },
        scale = { x = scale.x, y = scale.y, z = scale.z },
        bounds = readEntityBounds(self.objectId),
        camera = readCameraPayload(),
    })
end

function PlaceObjectTool:SetGizmo(forceState)
    local nextState = forceState
    if nextState == nil then
        nextState = not self.gizmoActive
    end
    nextState = nextState == true

    if nextState == self.gizmoActive then
        return
    end

    self.gizmoActive = nextState
    self.isLooking = false
    self.gizmoChangedAt = GetGameTimer()
    if not nextState then
        local cam = readCameraPayload()
        self.followPinned = true
        self.pinnedCamPos = vector3(cam.x, cam.y, cam.z)
        self.pinnedCamYaw = cam.yaw
        self.pinnedCamPitch = cam.pitch
    end

    if ui and ui.vueUi then
        if nextState then
            ui.vueUi:Focus(true, true, 'adminObjectPlacer')
        else
            ui.vueUi:Unfocus('adminObjectPlacer')
        end
    end

    if self.runAnalysis then
        self:PushFullState()
    end
end

function PlaceObjectTool:StartLook()
    if not self.runAnalysis or not self.gizmoActive or self.isLooking then
        return
    end

    self.isLooking = true
    local lookStartedAt = GetGameTimer()
    if ui and ui.vueUi then
        ui.vueUi:Focus(false, true, 'adminObjectPlacer')
    end
    pushInterfaceData({ looking = true })

    m:Thread(function()
        while self.runAnalysis and self.gizmoActive and self.isLooking do
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 68, true)
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 257, true)
            if GAME.DisableAllAddonControlActions then
                GAME.DisableAllAddonControlActions()
            end

            local elapsed = GetGameTimer() - lookStartedAt
            local rightHeld = IsDisabledControlPressed(0, 25) or IsControlPressed(0, 25)
                or IsDisabledControlPressed(0, 68) or IsControlPressed(0, 68)
                or IsDisabledControlPressed(0, 238) or IsControlPressed(0, 238)
            if elapsed >= 150 and not rightHeld then
                break
            end
            Wait(0)
        end

        if not self.isLooking then
            return
        end

        self.isLooking = false
        if self.runAnalysis and self.gizmoActive then
            if ui and ui.vueUi then
                ui.vueUi:Focus(true, true, 'adminObjectPlacer')
            end
            pushInterfaceData({
                looking = false,
                camera = readCameraPayload(),
            })
        end
    end)
end

function PlaceObjectTool:ApplyTransform(data)
    if not self.runAnalysis or not self.objectId or not DoesEntityExist(self.objectId) then
        return
    end

    if data.pos then
        self.currentPos = vector3(
            (tonumber(data.pos.x) or self.currentPos.x) + 0.0,
            (tonumber(data.pos.y) or self.currentPos.y) + 0.0,
            (tonumber(data.pos.z) or self.currentPos.z) + 0.0
        )
    end
    if data.rot then
        self.currentRot = vector3(
            (tonumber(data.rot.x) or self.currentRot.x) + 0.0,
            (tonumber(data.rot.y) or self.currentRot.y) + 0.0,
            (tonumber(data.rot.z) or self.currentRot.z) + 0.0
        )
    end
    if data.scale then
        self.currentScale = vector3(
            clampScaleAxis(data.scale.x),
            clampScaleAxis(data.scale.y),
            clampScaleAxis(data.scale.z)
        )
    end

    SEED.ApplyEntityScaleMatrix(self.objectId, self.currentPos, self.currentRot, self.currentScale, 0)
end

function PlaceObjectTool:RotateYaw(deltaDeg)
    local entity = self.objectId
    if not self.runAnalysis or self.gizmoActive or not entity or not DoesEntityExist(entity) then
        return
    end
    local delta = tonumber(deltaDeg) or 0.0
    if delta == 0.0 then
        return
    end

    local nextYaw = (self.currentRot.z + delta) % 360.0
    if nextYaw > 180.0 then
        nextYaw = nextYaw - 360.0
    end
    self.currentRot = vector3(self.currentRot.x, self.currentRot.y, nextYaw)
    SEED.ApplyEntityScaleMatrix(entity, self.currentPos, self.currentRot, self.currentScale, 0)

    if ui and ui.vueUi then
        ui.vueUi:SendMessage({
            action = 'adminObjectPlacer_previewTransform',
            pos = { x = self.currentPos.x, y = self.currentPos.y, z = self.currentPos.z },
            rot = { x = self.currentRot.x, y = self.currentRot.y, z = self.currentRot.z },
        })
    end
end

function PlaceObjectTool:UpdatePreviewFollow(cam)
    local entity = self.objectId
    if not entity or not DoesEntityExist(entity) then
        return false
    end

    if IsControlPressed(0, CONTROL_SHIFT) or IsDisabledControlPressed(0, CONTROL_SHIFT) then
        DisableControlAction(0, 14, true)
        DisableControlAction(0, 15, true)
        DisableControlAction(0, 16, true)
        DisableControlAction(0, 17, true)
        DisableControlAction(0, 261, true)
        DisableControlAction(0, 262, true)
    end

    local changed = false

    if self.followPinned and self.pinnedCamPos then
        local camPos = vector3(cam.x, cam.y, cam.z)
        local yawDiff = math.abs(((cam.yaw - (self.pinnedCamYaw or cam.yaw) + 180.0) % 360.0) - 180.0)
        local pitchDiff = math.abs(cam.pitch - (self.pinnedCamPitch or cam.pitch))
        if #(camPos - self.pinnedCamPos) > 0.08 or yawDiff > 0.8 or pitchDiff > 0.8 then
            self.followPinned = false
        end
    end

    if not self.followPinned then
        local origin, normal = GetWorldCoordFromScreenCoord(0.5, 0.5)
        if not origin or not normal then
            origin = vector3(cam.x, cam.y, cam.z)
            local _, camForward = SEED.RotationToBasis(cam.pitch, cam.roll, cam.yaw, 2)
            normal = camForward
        end

        local bounds = self.cachedBounds or readEntityBounds(entity)
        local scale = self.currentScale
        local dimX = (bounds.max.x - bounds.min.x) * scale.x
        local dimY = (bounds.max.y - bounds.min.y) * scale.y
        local dimZ = (bounds.max.z - bounds.min.z) * scale.z
        local maxDimAxis = math.max(dimX, dimY, dimZ)
        local defaultDist = 6.0 + (maxDimAxis * 0.5)
        local minDist = math.max(1.5, maxDimAxis * 0.6)
        local maxReach = math.max(PREVIEW_FOLLOW_MAX_REACH, defaultDist + 8.0)

        local dest = origin + normal * maxReach
        local traceFlags = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects
        local ped = CPlayer().Ped

        local handle = StartExpensiveSynchronousShapeTestLosProbe(
            origin.x, origin.y, origin.z,
            dest.x, dest.y, dest.z,
            traceFlags,
            entity,
            rageE.TraceOptionFlags.OptionIgnoreNoCollision
        )
        local _, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(handle)

        if (hit == true or hit == 1) and entityHit == ped then
            local pastPed = endCoords + normal * 0.6
            local handle2 = StartExpensiveSynchronousShapeTestLosProbe(
                pastPed.x, pastPed.y, pastPed.z,
                dest.x, dest.y, dest.z,
                traceFlags,
                entity,
                rageE.TraceOptionFlags.OptionIgnoreNoCollision
            )
            _, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(handle2)
        end

        local right, forward, up = SEED.RotationToBasis(self.currentRot.x, self.currentRot.y, self.currentRot.z, 0)
        local nextPos
        if (hit == true or hit == 1) and entityHit ~= ped then
            if #(endCoords - origin) < minDist then
                endCoords = origin + normal * minDist
            end

            if surfaceNormal and surfaceNormal.z > 0.5 then
                local rx, fy, uz = right.z * scale.x, forward.z * scale.y, up.z * scale.z
                local minOffsetZ = math.min(rx * bounds.min.x, rx * bounds.max.x)
                    + math.min(fy * bounds.min.y, fy * bounds.max.y)
                    + math.min(uz * bounds.min.z, uz * bounds.max.z)
                nextPos = vector3(endCoords.x, endCoords.y, endCoords.z - minOffsetZ)
            elseif surfaceNormal and #surfaceNormal > 0.5 then
                local nx, ny, nz = surfaceNormal.x, surfaceNormal.y, surfaceNormal.z
                local rn = (right.x * nx + right.y * ny + right.z * nz) * scale.x
                local fn = (forward.x * nx + forward.y * ny + forward.z * nz) * scale.y
                local un = (up.x * nx + up.y * ny + up.z * nz) * scale.z
                local minProj = math.min(rn * bounds.min.x, rn * bounds.max.x)
                    + math.min(fn * bounds.min.y, fn * bounds.max.y)
                    + math.min(un * bounds.min.z, un * bounds.max.z)
                nextPos = endCoords - surfaceNormal * minProj
            else
                nextPos = endCoords
            end
        else
            nextPos = origin + normal * defaultDist
        end

        if #(nextPos - self.currentPos) > 0.002 then
            self.currentPos = nextPos
            changed = true
        end
    end

    if changed then
        SEED.ApplyEntityScaleMatrix(entity, self.currentPos, self.currentRot, self.currentScale, 0)
    end

    return changed
end

function PlaceObjectTool:PlaceOnGround()
    local entity = self.objectId
    if not entity or not DoesEntityExist(entity) then
        return
    end

    local coords = self.currentPos
    local bounds = readEntityBounds(entity)
    local scale = self.currentScale
    local right, forward, up = SEED.RotationToBasis(self.currentRot.x, self.currentRot.y, self.currentRot.z, 0)
    local rx, fy, uz = right.z * scale.x, forward.z * scale.y, up.z * scale.z
    local minOffsetZ = math.min(rx * bounds.min.x, rx * bounds.max.x)
        + math.min(fy * bounds.min.y, fy * bounds.max.y)
        + math.min(uz * bounds.min.z, uz * bounds.max.z)
    local maxOffsetZ = math.max(rx * bounds.min.x, rx * bounds.max.x)
        + math.max(fy * bounds.min.y, fy * bounds.max.y)
        + math.max(uz * bounds.min.z, uz * bounds.max.z)
    local probeStartZ = coords.z + math.max(0.25, maxOffsetZ)

    local handle = StartExpensiveSynchronousShapeTestLosProbe(
        coords.x, coords.y, probeStartZ,
        coords.x, coords.y, coords.z - 50.0,
        rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
        entity,
        rageE.TraceOptionFlags.OptionIgnoreNoCollision
    )

    local _, hit, endCoords = GetShapeTestResult(handle)
    if hit == true or hit == 1 then
        self.currentPos = vector3(coords.x, coords.y, endCoords.z - minOffsetZ)
        SEED.ApplyEntityScaleMatrix(entity, self.currentPos, self.currentRot, self.currentScale, 0)
    else
        PlaceObjectOnGroundProperly(entity)
        self.currentPos = GetEntityCoords(entity)
        if SEED.IsScaleModified(self.currentScale) then
            SEED.ApplyEntityScaleMatrix(entity, self.currentPos, self.currentRot, self.currentScale, 0)
        else
            self.currentRot = extractRotationXYZ(entity)
        end
    end

    if not self.gizmoActive and self.hasPreviewMenu then
        local cam = readCameraPayload()
        self.followPinned = true
        self.pinnedCamPos = vector3(cam.x, cam.y, cam.z)
        self.pinnedCamYaw = cam.yaw
        self.pinnedCamPitch = cam.pitch
    end

    pushInterfaceData({
        pos = { x = self.currentPos.x, y = self.currentPos.y, z = self.currentPos.z },
        rot = { x = self.currentRot.x, y = self.currentRot.y, z = self.currentRot.z },
        scale = { x = self.currentScale.x, y = self.currentScale.y, z = self.currentScale.z },
    })
end

function PlaceObjectTool:ToggleFreeze()
    self.needFreezeAfter = not self.needFreezeAfter
    pushInterfaceData({ frozen = self.needFreezeAfter })
end

function PlaceObjectTool:CopyCoords()
    if not DEV or not self.objectId or not DoesEntityExist(self.objectId) then
        return
    end
    local coords = self.currentPos
    SEED.CopyToClipboard(("vec3(%.3f, %.3f, %.3f)"):format(coords.x, coords.y, coords.z))
    GAME.Notification(i18n("admin_coords_copied"))
end

function PlaceObjectTool:Confirm()
    if not self.runAnalysis or not self.objectId or not DoesEntityExist(self.objectId) then
        return
    end

    local coords = self.currentPos
    local rotation = self.currentRot
    local scale = SEED.IsScaleModified(self.currentScale) and self.currentScale or nil
    local needFreeze = self.needFreezeAfter

    self:StopPlaceObject()
    self:ValidateObject(coords, rotation, needFreeze, scale)
end

function PlaceObjectTool:StartPlaceObject(forceGizmo)
    if activeTool and activeTool ~= self and activeTool:IsRunning() then
        activeTool:Cancel()
    end
    if self.runAnalysis then
        self:Cancel()
    end

    activeTool = self
    self.sessionId = (self.sessionId or 0) + 1
    local sessionId = self.sessionId
    self.runAnalysis = true
    self.gizmoActive = false
    self.isLooking = false
    self.waitValidateRelease = true
    self.gizmoChangedAt = GetGameTimer()
    setTargetPaused(true)

    if forceGizmo then
        self:SetGizmo(true)
    else
        self:PushFullState()
    end

    m:Thread(function()
        local lastCamX, lastCamY, lastCamZ = nil, nil, nil
        local lastPitch, lastRoll, lastYaw, lastFov = nil, nil, nil, nil

        while self.runAnalysis and self.sessionId == sessionId do
            Wait(0)

            if not self.runAnalysis or self.sessionId ~= sessionId then
                break
            end

            if self.objectId then
                if not DoesEntityExist(self.objectId) then
                    self:StopPlaceObject()
                    break
                end

                local cam = readCameraPayload()
                if cam.x ~= lastCamX or cam.y ~= lastCamY or cam.z ~= lastCamZ
                    or cam.pitch ~= lastPitch or cam.roll ~= lastRoll or cam.yaw ~= lastYaw or cam.fov ~= lastFov then
                    lastCamX, lastCamY, lastCamZ = cam.x, cam.y, cam.z
                    lastPitch, lastRoll, lastYaw, lastFov = cam.pitch, cam.roll, cam.yaw, cam.fov
                    if ui and ui.vueUi then
                        ui.vueUi:SendMessage({
                            action = 'adminObjectPlacer_camera',
                            camera = cam,
                        })
                    end
                end

                if self.gizmoActive then
                    if not self.isLooking then
                        disableAllGameControls()
                        if GAME.DisableAllAddonControlActions then
                            GAME.DisableAllAddonControlActions()
                        end
                    end

                    if IS_GTA5 and IsDisabledControlJustPressed(0, 200) then
                        swallowEscape()
                    end
                end

                if not self.gizmoActive then
                    if self.hasPreviewMenu then
                        local previewMoved = self:UpdatePreviewFollow(cam)
                        if previewMoved and ui and ui.vueUi then
                            ui.vueUi:SendMessage({
                                action = 'adminObjectPlacer_previewTransform',
                                pos = { x = self.currentPos.x, y = self.currentPos.y, z = self.currentPos.z },
                                rot = { x = self.currentRot.x, y = self.currentRot.y, z = self.currentRot.z },
                            })
                        end
                    end

                    if self.waitValidateRelease then
                        if not IsControlPressed(0, CONTROL_VALIDATE) and not IsDisabledControlPressed(0, CONTROL_VALIDATE) then
                            self.waitValidateRelease = false
                        end
                    end
                end

                if not self.gizmoActive and (GetGameTimer() - self.gizmoChangedAt) > 300 then
                    DisableControlAction(0, CONTROL_COPY_COORDS, true)

                    if not self.waitValidateRelease and IsControlJustReleased(0, CONTROL_VALIDATE) then
                        self:Confirm()
                        break
                    end

                    if IsDisabledControlJustReleased(0, CONTROL_COPY_COORDS) and DEV then
                        self:CopyCoords()
                    end

                    if not self.hasPreviewMenu and IsControlJustReleased(0, CONTROL_CANCEL) then
                        self:Cancel()
                        break
                    end

                    if IsControlJustReleased(0, CONTROL_FREEZE) then
                        self:ToggleFreeze()
                    end

                    if IsControlJustReleased(0, CONTROL_GIZMO_MODE) then
                        self:SetGizmo(true)
                    end

                    if IsControlJustPressed(0, CONTROL_PLACE_ON_GROUND) then
                        self:PlaceOnGround()
                    end
                end
            end
        end
    end)
end

function PlaceObjectTool:IsRunning()
    return self.runAnalysis
end

function PlaceObjectTool:Cancel()
    local entity = self.objectId
    local restore = self.restoreOnCancel and self.initialTransform
    self:StopPlaceObject()

    if entity and DoesEntityExist(entity) then
        if restore then
            SEED.ApplyEntityScaleMatrix(entity, restore.pos, restore.rot, restore.scale, 0)
        else
            GAME.DeleteEntity(entity)
        end
    end
end

function PlaceObjectTool:StopPlaceObject()
    local wasRunning = self.runAnalysis
    self.sessionId = (self.sessionId or 0) + 1
    self.runAnalysis = false
    self.isLooking = false
    self.gizmoChangedAt = GetGameTimer()

    if activeTool == self then
        activeTool = nil
    end

    if self.objectId and DoesEntityExist(self.objectId) then
        SetEntityNoCollisionEntity(self.objectId, CPlayer().Ped, true)
        if self.restoreOnCancel then
            ResetEntityAlpha(self.objectId)
        end
    end

    self.gizmoActive = false
    setTargetPaused(false)
    if ui and ui.vueUi then
        ui.vueUi:Unfocus('adminObjectPlacer')
    end
    pushInterfaceData({ visible = false, gizmoActive = false, looking = false })

    if wasRunning and self.onStopCallback then
        self.onStopCallback()
    end
end

function PlaceObjectTool:ValidateObject(coords, rotation, needFreeze, scale)
    if self.onValidateCallback then
        self.onValidateCallback(coords, rotation, needFreeze, scale)
    end
end

setmetatable(PlaceObjectTool, {
    __call = function(self, ...)
        return PlaceObjectTool.New(...)
    end
})

m.PlaceObjectTool = PlaceObjectTool

if ui then
    ui:On('ready', function()
        if not ui.vueUi then
            return
        end

        ui.vueUi:on('message', function(data, cb)
            local action = data and data.action
            if not action or not action:find('^adminObjectPlacer_') then
                return
            end

            if not activeTool or not activeTool:IsRunning() then
                cb({ ok = false })
                return
            end

            if action == 'adminObjectPlacer_transform' then
                activeTool:ApplyTransform(data)
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_validate' then
                activeTool:Confirm()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_cancel' or action == 'adminObjectPlacer_hideUI' then
                swallowEscape()
                activeTool:Cancel()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_toggleFreeze' then
                activeTool:ToggleFreeze()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_placeOnGround' then
                activeTool:PlaceOnGround()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_copyCoords' then
                activeTool:CopyCoords()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_startLook' then
                activeTool:StartLook()
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_exitGizmo' then
                swallowEscape()
                activeTool:SetGizmo(false)
                cb({ ok = true })
            elseif action == 'adminObjectPlacer_rotateYaw' then
                activeTool:RotateYaw(data.delta)
                cb({ ok = true })
            end
        end)
    end)
end

m:OnStop(function()
    if activeTool and activeTool:IsRunning() then
        activeTool:StopPlaceObject()
    end
    setTargetPaused(false)
end)
