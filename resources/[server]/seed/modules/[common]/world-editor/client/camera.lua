--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local AttachPoint = m.AttachPoint
local Camera = m.Camera
local Editor = m.Editor
local Markers = m.Markers
local Placement = m.Placement
local PropPlacer = m.PropPlacer

local ui = Modules.Get('ui')

m.EditorFreeCam = SEED.Classes.FreeCamera()
m.EditorFreeCam:SetFov(90.0)

local freeCam = m.EditorFreeCam

local PED_DROP_OFFSET <const> = 1.0

local FOCUS_DISTANCE <const> = 4.0
local FOCUS_HEIGHT <const> = 2.5
local FOCUS_MAX_DISTANCE <const> = 60.0

local DOLLY_STEP <const> = 8.0
local DOLLY_MAX_NOTCHES <const> = 3.0
local DOLLY_RATE <const> = 12.0
local DOLLY_EPSILON <const> = 0.01

local flying = false
local flyRequestedAt = nil
local dollyPending = 0.0

local pedFollowAt = nil
local pedOrigin = nil

local focusMode = nil
local focusKeepInput = nil

local function needsGameInput()
    return Placement.IsMoveSessionActive() or AttachPoint.IsActive() or PropPlacer.IsModeActive()
        or Placement.IsEntitySelectionActive() or Placement.IsNodePickingActive() or PropPlacer.IsBoneSelectActive()
end

local function setEditorFocus(mode)
    local keepInput = mode ~= 'edit' or needsGameInput()
    if mode == focusMode and keepInput == focusKeepInput then
        return
    end

    focusMode = mode
    focusKeepInput = keepInput

    ui.vueUi:Focus(mode ~= 'fly', keepInput, 'worldEditor')
end

local function setPedDetached(ped, state)
    SetEntityVisible(ped, not state, false)
    SetEntityCollision(ped, not state, not state)
    FreezeEntityPosition(ped, state)
    SetEntityInvincible(ped, state)
    SetPedCanRagdoll(ped, not state)
end

local function followCamWithPed()
    local now = GetGameTimer()
    if not pedOrigin or (pedFollowAt and now - pedFollowAt < 250) then
        return
    end

    pedFollowAt = now

    local camCoords = freeCam:GetCoords()
    local ped = CPlayer().Ped

    if #(GetEntityCoords(ped) - camCoords) < 15 then
        return
    end

    SetEntityCoordsNoOffset(ped, camCoords.x, camCoords.y, camCoords.z - PED_DROP_OFFSET, false, false, false)
end

local function capturePedOrigin()
    local player = CPlayer()
    local ped = player.Ped

    if not ped or ped == 0 or IsPedInAnyVehicle(ped, true) then
        pedOrigin = nil
        return
    end

    pedOrigin = { coords = player.Coords, heading = player.Heading }
    setPedDetached(ped, true)
end

local function restorePedToOrigin()
    local ped = CPlayer().Ped

    if pedOrigin and ped and ped ~= 0 then
        SetEntityCoordsNoOffset(ped, pedOrigin.coords.x, pedOrigin.coords.y, pedOrigin.coords.z, false, false, false)
        SetEntityHeading(ped, pedOrigin.heading)
        setPedDetached(ped, false)
    end

    pedOrigin = nil
    pedFollowAt = nil
end

local function frameFreeCamOn(target, facing)
    local yaw = facing and (facing + 180.0) % 360 or freeCam:GetYaw()
    local yawRad = math.rad(yaw)

    freeCam:SetCoords(target + vec3(math.sin(yawRad) * FOCUS_DISTANCE, -math.cos(yawRad) * FOCUS_DISTANCE, FOCUS_HEIGHT))
    freeCam:SetRotation(vec3(-math.deg(math.atan(FOCUS_HEIGHT / FOCUS_DISTANCE)), 0.0, yaw))
end

function Camera.FocusOn(coords, heading)
    if not Editor.IsOpen() or not coords then
        return
    end

    local target = vec3(coords.x, coords.y, coords.z)

    if #(freeCam:GetCoords() - target) <= FOCUS_MAX_DISTANCE and IsSphereVisible(target.x, target.y, target.z, 1.0) then
        return
    end

    frameFreeCamOn(target, heading or coords.w)
end

function Camera.MoveTo(coords, heading)
    if not Editor.IsOpen() or not coords then
        return
    end

    frameFreeCamOn(vec3(coords.x, coords.y, coords.z), heading)
end

local function setFlying(state)
    if state == flying then
        return
    end

    flying = state

    if state then
        dollyPending = 0.0
    end

    Editor.SetInterfaceData({ cameraModeActive = state })
end

local function isCameraTakenOver()
    return Placement.IsModalEntitySelectionActive() or PropPlacer.IsBoneSelectActive()
end

local function applyDolly()
    if dollyPending == 0.0 then
        return
    end

    local step = dollyPending * math.min(1.0, GetFrameTime() * DOLLY_RATE)
    if math.abs(dollyPending) < DOLLY_EPSILON then
        step = dollyPending
    end

    dollyPending = dollyPending - step
    freeCam:SetCoords(freeCam:GetCoords() + freeCam:GetForwardVector() * step)
end

freeCam:on('tick', function()
    SetPauseMenuActive(false)
    DisableControlAction(0, 199, true)
    DisableControlAction(0, 200, true)

    GAME.DisableAllAddonControlActions()

    applyDolly()
    followCamWithPed()
    Markers.PushCamera()

    local rightHeld = IsDisabledControlPressed(0, 25)
    if isCameraTakenOver() then
        local looking
        if flying then
            looking = rightHeld or (flyRequestedAt ~= nil and GetGameTimer() - flyRequestedAt < 200)
        else
            looking = flyRequestedAt ~= nil or rightHeld
        end

        if not looking then
            flyRequestedAt = nil
        end

        freeCam:SetFrozen(not looking)
        freeCam:SetLookLocked(false)
        freeCam:SetMoveLocked(false)
        freeCam:SetSpeedLocked(true)
        setEditorFocus(looking and 'fly' or 'placement')
        setFlying(looking)
        return
    end

    local shouldFly
    if flying then
        shouldFly = rightHeld or (flyRequestedAt ~= nil and GetGameTimer() - flyRequestedAt < 200)
    else
        shouldFly = flyRequestedAt ~= nil
    end

    if shouldFly then
        freeCam:SetFrozen(false)
        freeCam:SetLookLocked(false)
        freeCam:SetMoveLocked(false)
        setEditorFocus('fly')
    else
        flyRequestedAt = nil
        DisableAllControlActions(0)
        freeCam:SetFrozen(true)
        setEditorFocus('edit')
    end

    freeCam:SetSpeedLocked(true)
    setFlying(shouldFly)
end)

function Camera.Attach()
    setEditorFocus('edit')

    capturePedOrigin()

    freeCam:SetActive(true)
    freeCam:SetFrozen(true)
end

function Camera.Detach()
    ui.vueUi:Unfocus('worldEditor')

    flying = false
    flyRequestedAt = nil
    dollyPending = 0.0
    freeCam:SetLookLocked(false)
    freeCam:SetMoveLocked(false)
    freeCam:SetSpeedLocked(false)
    focusMode = nil
    focusKeepInput = nil
    restorePedToOrigin()
    freeCam:SetActive(false)
end

function Camera.RequestFly()
    if Editor.IsOpen() then
        flyRequestedAt = GetGameTimer()
    end
end

function Camera.Dolly(notches)
    if not Editor.IsOpen() or not notches or notches ~= notches or notches == 0 then
        return
    end

    if flying then
        freeCam:StepSpeed(notches > 0)
        return
    end

    notches = math.max(-DOLLY_MAX_NOTCHES, math.min(DOLLY_MAX_NOTCHES, notches))
    dollyPending = dollyPending + notches * DOLLY_STEP * freeCam:GetSpeed()
end

function Camera.SetReturnPoint(coords, heading)
    if not pedOrigin then
        return
    end

    pedOrigin = {
        coords = vec3(coords.x, coords.y, coords.z),
        heading = heading or pedOrigin.heading,
    }
end