--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local CFG = m:CFG()

local pauseMenu = Modules.Get("pausemenu")

local ui = Modules.Get("ui")

m.isOpen = false
m.onTripod = false
m.itemUniqueId = nil

local selfTimerRunning = false
local hints = nil
local pendingShotCb = nil
local pendingShotFlash = true
local shotPending = false
local shotThroughTripod = false
local camera = 0
local aimAt = nil
local aiming = false
local raised = false
local targetFov = CFG.DefaultFov
local lensPitch = 0.0
local lensHeading = 0.0
local lookSensitivity = 0
local sentZoom = 0
local shotFrames = 0
local shotReadyAt = 0

local SETTINGS_KVP <const> = "camera_settings"

local function loadSettings()
    return json.decode(GetResourceKvpString(SETTINGS_KVP) or "null")
end

local TIPS_KVP <const> = "camera_tips_seen"

local function hasSeenTips()
    return GetResourceKvpInt(TIPS_KVP) == 1
end

local PITCH_LIMIT <const> = 60.0
local AIM_EASE_MS <const> = 250

local FOG_MODIFIER <const> = "seed_camera_fog"

local function setAim(on)
    aiming = on

    if on then
        local rotation <const> = GetGameplayCamRot(rageE.EulerRotOrder.YXZ)

        lensHeading = m.onTripod and m.tripod.heading or rotation.z
        lensPitch = m.onTripod and m.tripod.pitch or Utils.Math.LimitWithinRange(rotation.x, -PITCH_LIMIT, PITCH_LIMIT)

        m.SetCursor(false)

        SetCamFov(camera, targetFov)
        SetCamActive(camera, true)
    end

    m.SetHudHidden(on, true)

    RenderScriptCams(on, true, AIM_EASE_MS, true, true)

    if m.onTripod then
        m.SetTripodStance(on, m.tripod)
    end

    if on then
        SetExtraTimecycleModifier(FOG_MODIFIER)
    elseif not selfTimerRunning then
        ClearExtraTimecycleModifier()
    end

    hints:Destroy()
    hints = m.CreateHints(on, selfTimerRunning)

    m.SendToUi("camera_aim", { on = on })
end

local AIM_DELAY_MS <const> = 400

local function setRaised(on)
    raised = on

    if not m.onTripod then
        m.PlayHoldAnim(on)
    end

    if on then
        aimAt = GetGameTimer() + (m.onTripod and 0 or AIM_DELAY_MS)
    else
        aimAt = nil

        if aiming then
            setAim(false)
        end
    end
end

local MOUSE_SCALE_OFFSET <const> = 10

local tilt = 0
local portrait = false

local LENS_NEAR_CLIP <const> = 0.05

local function startSession(photos)
    local openData <const> = {
        photos = photos,
        maxPhotos = CFG.MaxPhotos,
        settings = loadSettings(),
        tipsSeen = hasSeenTips(),
        tripod = m.onTripod
    }

    m.page = m.Pages.VIEWFINDER

    if m.onTripod then
        m.StartTripodPose()
    else
        m.StartHoldingCamera(m.itemUniqueId)
    end

    camera = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    hints = m.CreateHints(false, false)
    selfTimerRunning = false
    raised = false
    aiming = false
    aimAt = nil
    targetFov = CFG.DefaultFov
    lensPitch = 0.0
    lensHeading = 0.0
    tilt = 0
    portrait = false
    lookSensitivity = GetProfileSetting(rageE.ProfileSettings.MOUSE_ON_FOOT_SCALE) + MOUSE_SCALE_OFFSET
    sentZoom = 0
    shotPending = false
    shotFrames = 0
    shotReadyAt = 0
    shotThroughTripod = false

    m.ResetFocus()

    SetCamNearClip(camera, LENS_NEAR_CLIP)
    SetCamUseShallowDofMode(camera, true)
    SetCamDofStrength(camera, 1.0)

    m.SendToUi("camera_open", openData)

    if m.onTripod then
        setRaised(true)
    end
end

local PORTRAIT_ROLL <const> = 90.0

local function getRoll()
    return tilt + (portrait and PORTRAIT_ROLL or 0.0)
end

local function renderThroughTripod(tripod)
    SetCamCoord(camera, tripod.lens.x, tripod.lens.y, tripod.lens.z)
    SetCamRot(camera, tripod.pitch, getRoll(), tripod.heading, rageE.EulerRotOrder.YXZ)
    SetCamFov(camera, targetFov)
    SetCamActive(camera, true)
    RenderScriptCams(true, false, 0, true, true)

    m.SetHudHidden(true, true)

    shotThroughTripod = true
end

local CAPTURE_HUD_OWNER <const> = "camera-gta5-capture"
local CAPTURE_HUD_KEPT <const> = { [ui.HudComponent.HELP_CONTROLS] = true }

local SHOT_FRAMES <const> = 2
local HUD_HIDE_MS <const> = 100

local function startShot(now)
    if pendingShotFlash then
        m.Flash(m.onTripod and m.tripod.lens or m.GetHeadCoords())
    end

    ui.SetHudHiddenBy(CAPTURE_HUD_OWNER, true, CAPTURE_HUD_KEPT)
    ui.CutMinimapFade()

    shotPending = true
    shotFrames = SHOT_FRAMES
    shotReadyAt = now + HUD_HIDE_MS

    if m.onTripod and not aiming then
        renderThroughTripod(m.tripod)
    end
end

local function stepShot(now, cb)
    shotFrames = shotFrames - 1

    if shotFrames <= 0 and now >= shotReadyAt then
        shotPending = false

        cb({})
        pendingShotCb = nil
    end
end

local function toggleRaised()
    if m.page ~= m.Pages.VIEWFINDER or selfTimerRunning then
        return
    end

    if m.onTripod and raised then
        m.isOpen = false
    else
        setRaised(not raised)
    end
end

m.ToggleRaised = toggleRaised

local FOV_SETTLED <const> = 0.05
local FOV_EASE <const> = 0.1

local function easeFov()
    local currentFov <const> = GetCamFov(camera)

    if math.abs(currentFov - targetFov) > FOV_SETTLED then
        SetCamFov(camera, currentFov + (targetFov - currentFov) * FOV_EASE)
    end
end

local LOOK_SPEED_DIVISOR <const> = 5

local function readLook()
    local speed <const> = lookSensitivity * (targetFov / CFG.MaxFov) / LOOK_SPEED_DIVISOR

    lensHeading = (lensHeading - GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_LR) * speed) % 360.0
    lensPitch = Utils.Math.LimitWithinRange(lensPitch - GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_UD) * speed, -PITCH_LIMIT, PITCH_LIMIT)

    if m.onTripod then
        lensHeading, lensPitch = m.LimitTripodAim(lensHeading, lensPitch)
    end
end

local function readZoomKeys()
    if IsDisabledControlPressed(0, m.Keys.ZOOM_IN) then
        targetFov = math.max(CFG.MinFov, targetFov / (1.0 + CFG.ZoomStep))
    elseif IsDisabledControlPressed(0, m.Keys.ZOOM_OUT) then
        targetFov = math.min(CFG.MaxFov, targetFov * (1.0 + CFG.ZoomStep))
    end
end

local function updateAim()
    DisableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
    DisableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
    DisableControlAction(0, rageE.Controls.INPUT_SPRINT, true)

    if m.onTripod then
        m.UpdateTripodAim(camera, lensHeading, lensPitch, m.tripod)
    else
        m.UpdateHandAim(camera, lensHeading)
    end

    SetCamRot(camera, lensPitch, getRoll(), lensHeading, rageE.EulerRotOrder.YXZ)
    easeFov()

    m.EaseFocus(camera, m.onTripod and 0 or CPlayer().Ped)
    m.LoadAimedArea(camera)

    readLook()
    readZoomKeys()
end

local function sendZoom()
    local zoom <const> = math.floor(m.FovToZoom(aiming and GetCamFov(camera) or targetFov) * 10 + 0.5) / 10

    if zoom ~= sentZoom then
        sentZoom = zoom

        m.SendToUi("camera_zoom", { zoom = zoom })
    end
end

function m.PressClose()
    if selfTimerRunning or m.onTripod then
        m.isOpen = false
    elseif m.page ~= m.Pages.VIEWFINDER then
        m.SendToUi("camera_back")
    elseif raised then
        setRaised(false)
    else
        m.isOpen = false
    end
end

local function setTilt(value, isPortrait)
    tilt = (value + 180) % 360 - 180
    portrait = isPortrait

    m.SendToUi("camera_tilt", { tilt = tilt, portrait = portrait })
end

local TILT_REPEAT_DELAY_MS <const> = 400
local TILT_REPEAT_MS <const> = 30

local tiltRepeatAt = 0

local function readTiltKeys()
    local now <const> = GetGameTimer()
    local direction <const> = (m.IsPhoneKeyPressed(m.PhoneKeys.TILT_RIGHT) and 1 or 0) - (m.IsPhoneKeyPressed(m.PhoneKeys.TILT_LEFT) and 1 or 0)

    if m.IsPhoneKeyJustPressed(m.PhoneKeys.TILT_LEFT) or m.IsPhoneKeyJustPressed(m.PhoneKeys.TILT_RIGHT) then
        tiltRepeatAt = now + TILT_REPEAT_DELAY_MS

        setTilt(tilt + direction, portrait)
    elseif direction ~= 0 and now >= tiltRepeatAt then
        tiltRepeatAt = now + TILT_REPEAT_MS

        setTilt(tilt + direction, portrait)
    end

    if IsDisabledControlJustPressed(0, m.Keys.PORTRAIT) then
        setTilt(tilt, not portrait)
    elseif m.IsPhoneKeyJustPressed(m.PhoneKeys.LEVEL) then
        setTilt(0, portrait)
    end
end

local function handleKeys()
    local onViewfinder <const> = m.page == m.Pages.VIEWFINDER and not selfTimerRunning

    if onViewfinder and aiming and IsDisabledControlJustPressed(0, m.Keys.CAPTURE) then
        m.SendToUi("camera_capture")
    end

    if onViewfinder and aiming and m.IsPhoneKeyJustPressed(m.PhoneKeys.FLASH) then
        m.SendToUi("camera_toggleFlash")
    end

    if onViewfinder and aiming then
        readTiltKeys()
    end

    if m.page == m.Pages.PHOTO or m.page == m.Pages.VIEWER then
        if IsDisabledControlJustPressed(0, m.Keys.PREVIOUS_PHOTO) then
            m.SendToUi("camera_browse", { delta = -1 })
        elseif IsDisabledControlJustPressed(0, m.Keys.NEXT_PHOTO) then
            m.SendToUi("camera_browse", { delta = 1 })
        end
    end

    if IsDisabledControlJustReleased(0, m.Keys.CLOSE) or IsControlJustReleased(0, m.Keys.CLOSE) then
        m.PressClose()
    end
end

local pendingTripodUniqueId = nil

local function closeSession()
    m.SetCursor(false)
    m.SetHudHidden(false, false)
    m.SendToUi("camera_close")

    hints:Destroy()

    RenderScriptCams(false, false, 0, true, true)
    ClearExtraTimecycleModifier()

    GAME.DestroyCam(camera)
    m.StopLoadingAimedArea()

    if m.onTripod then
        m.onTripod = false

        m.StopTripodPose()
    end

    if pendingShotCb then
        pendingShotCb({})

        pendingShotCb = nil
    end

    m.StopHoldingCamera()
    m.itemUniqueId = nil

    if pendingTripodUniqueId then
        m.PlaceTripod(pendingTripodUniqueId)

        pendingTripodUniqueId = nil
    end
end

function m.OpenCamera(uniqueId, photos, onTripod)
    m.isOpen = true
    m.onTripod = onTripod
    m.itemUniqueId = uniqueId

    startSession(photos)

    while m.isOpen do
        local now <const> = GetGameTimer()

        if not selfTimerRunning then
            m.DisableControls()
        end

        pauseMenu.CaptureEscape()

        hints:Draw()

        if pendingShotCb and not shotPending then
            startShot(now)
        end

        if shotThroughTripod then
            m.SnapFocus(camera, 0)
            m.HideTripod()
        end

        if pendingShotCb then
            stepShot(now, pendingShotCb)
        end

        if not IsNuiFocused() and IsDisabledControlJustPressed(0, m.Keys.AIM) then
            toggleRaised()
        end

        if aimAt and now >= aimAt then
            aimAt = nil

            setAim(true)
        end

        if aiming then
            updateAim()
        elseif selfTimerRunning then
            m.LoadAimedArea(camera)
        else
            m.StopLoadingAimedArea()
        end

        sendZoom()

        if not IsNuiFocused() then
            handleKeys()
        end

        if not m.onTripod then
            m.KeepHoldAnim(raised)
        end

        Wait(0)
    end

    closeSession()
end

SEED.On("playerDied", function()
    m.isOpen = false
end)

SEED.On("playerEnteredVehicle", function()
    if m.onTripod then
        m.isOpen = false
    end
end)

SEED.On("cinventory:init", function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on("itemRemoved", function(invItem)
        if invItem.name == "camera" and invItem.uniqueId == m.itemUniqueId then
            m.isOpen = false
        end
    end)
end)

function m.CloseThenPlaceTripod(uniqueId)
    pendingTripodUniqueId = uniqueId

    m.isOpen = false
end

function m.UiReceivers.camera_setZoom(data, cb)
    targetFov = math.max(CFG.MinFov, math.min(CFG.MaxFov, m.ZoomToFov(data.zoom)))

    cb({})
end

function m.UiReceivers.camera_setTilt(data, cb)
    setTilt(data.tilt, data.portrait)

    cb({})
end

function m.UiReceivers.camera_toggleFocus(_, cb)
    if m.isOpen then
        toggleRaised()
    end

    cb({})
end

local function applyPage()
    hints:Destroy()
    hints = m.CreateHints(aiming, selfTimerRunning)

    m.SetHudHidden(aiming or m.page == m.Pages.VIEWER, true)
end

function m.UiReceivers.camera_setView(data, cb)
    if data.view ~= m.page then
        m.page = data.view

        if m.isOpen then
            applyPage()
        end
    end

    cb({})
end

function m.UiReceivers.camera_startSelfTimer(_, cb)
    if m.isOpen and m.onTripod and aiming then
        selfTimerRunning = true

        setRaised(false)
        renderThroughTripod(m.tripod)
    end

    cb({})
end

function m.UiReceivers.camera_endSelfTimer(_, cb)
    if m.onTripod then
        m.isOpen = false
    end

    cb({})
end

function m.UiReceivers.camera_shotStart(data, cb)
    if not m.isOpen then
        return cb({})
    end

    pendingShotFlash = data.flash ~= false
    pendingShotCb = cb
end

local function endShotThroughTripod()
    shotThroughTripod = false

    RenderScriptCams(aiming, false, 0, true, true)
    m.SetHudHidden(aiming, true)
end

function m.UiReceivers.camera_shotEnd(_, cb)
    if shotThroughTripod then
        endShotThroughTripod()
    end

    ui.SetHudHiddenBy(CAPTURE_HUD_OWNER, false)

    cb({})
end

function m.UiReceivers.camera_saveSettings(data, cb)
    SetResourceKvp(SETTINGS_KVP, json.encode(data.settings))

    cb({})
end

function m.UiReceivers.camera_tipsSeen(_, cb)
    SetResourceKvpInt(TIPS_KVP, 1)

    cb({})
end
