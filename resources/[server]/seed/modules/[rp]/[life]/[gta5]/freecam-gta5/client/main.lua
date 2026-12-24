--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('freecam-gta5')

local CFG = m:CFG()

local pauseMenu = Modules.Get('pausemenu')

local items = Modules.Get('items')

local inventory = Modules.Get('inventory')

local ui = Modules.Get('ui')

local worldEditorMod = Modules.Get('world-editor')

local TOGGLE_KEY <const> = 'j'
local SHOTS_KVP <const> = 'freecam:shots:%s'
local SMOOTHING_KVP <const> = 'freecam:smoothing'
local BLUR_KVP <const> = 'freecam:blur'
local SOUNDSET <const> = 'HUD_FRONTEND_DEFAULT_SOUNDSET'

local FOCUS <const> = rageE.Controls.INPUT_ATTACK
local TOGGLE_PLAYER_CONTROL <const> = rageE.Controls.INPUT_LOOK_BEHIND
local TOGGLE_SMOOTHING <const> = rageE.Controls.INPUT_VEH_DUCK
local TOGGLE_BLUR <const> = rageE.Controls.INPUT_NEXT_CAMERA
local CLOSE <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE
local SPEED_UP <const> = rageE.Controls.INPUT_CELLPHONE_UP
local SPEED_DOWN <const> = rageE.Controls.INPUT_CELLPHONE_DOWN
local ZOOM_IN <const> = rageE.Controls.INPUT_WEAPON_WHEEL_PREV
local ZOOM_OUT <const> = rageE.Controls.INPUT_WEAPON_WHEEL_NEXT

local ON_FOOT_CONTROLS <const> = {
    rageE.Controls.INPUT_MOVE_LR,
    rageE.Controls.INPUT_MOVE_UD,
    rageE.Controls.INPUT_MOVE_UP_ONLY,
    rageE.Controls.INPUT_MOVE_DOWN_ONLY,
    rageE.Controls.INPUT_MOVE_LEFT_ONLY,
    rageE.Controls.INPUT_MOVE_RIGHT_ONLY,
    rageE.Controls.INPUT_SPRINT,
    rageE.Controls.INPUT_JUMP
}

local VEHICLE_CONTROLS <const> = {
    rageE.Controls.INPUT_VEH_MOVE_LR,
    rageE.Controls.INPUT_VEH_ACCELERATE,
    rageE.Controls.INPUT_VEH_BRAKE,
    rageE.Controls.INPUT_VEH_HANDBRAKE,
    rageE.Controls.INPUT_VEH_HORN,
}

local SIGHT_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectVehicles | rageE.TraceFlags.IntersectObjects
local COLLISION_FLAGS <const> = SIGHT_FLAGS | rageE.TraceFlags.IntersectGlass

local WALL_MARGIN <const> = 0.3
local COLLISION_RADIUS <const> = 0.2
local SLIDE_PUSH <const> = 0.01
local FOCUS_DURATION <const> = 300
local BLUR_FOCUS_DEPTH <const> = 2.0

local SPEED_LEVELS <const> = 10
local SPEED_REPEAT_DELAY <const> = 400
local SPEED_REPEAT_INTERVAL <const> = 200

local ZOOM_RATE <const> = 12.0
local SENSITIVITY_REFERENCE_FOV <const> = 50.0

local SHOT_SLOTS <const> = 9
local HOLD_FEEDBACK_DELAY <const> = 150

local freeCam = SEED.Classes.FreeCamera()
freeCam:SetKeyboardControl('MOVE_FAST', SPEED_UP)
freeCam:SetKeyboardControl('MOVE_SLOW', SPEED_DOWN)
freeCam:SetSpeedLocked(true)

local baseSensitivity <const> = freeCam:GetKeyboardSetting('LOOK_SENSITIVITY_X')
local speedLevel = nil
local inComa = false

local session = nil

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function angleDelta(from, to)
    return (to - from + 180.0) % 360.0 - 180.0
end

local function easeInOut(t)
    if t < 0.5 then
        return 4.0 * t * t * t
    end

    return 1.0 - (-2.0 * t + 2.0) ^ 3 / 2.0
end

local function rotateZ(v, degrees)
    local rad <const> = math.rad(degrees)
    local cos <const>, sin <const> = math.cos(rad), math.sin(rad)
    return vec3(v.x * cos - v.y * sin, v.x * sin + v.y * cos, v.z)
end

local function lookRotation(from, to)
    local dir <const> = to - from
    return vec3(math.deg(math.atan(dir.z, #vec2(dir.x, dir.y))), 0.0, math.deg(math.atan(-dir.x, dir.y)))
end

local function headCoords(ped)
    return GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
end

local function subjectOf(player)
    if player.Vehicle ~= 0 then
        return player.Vehicle, 'vehicle'
    end

    return player.Ped, 'onFoot'
end

local function poseOf(entity)
    return { entity = entity, coords = GetEntityCoords(entity), heading = GetEntityHeading(entity) }
end

local function toWorld(pose, offset)
    return pose.coords + rotateZ(offset, pose.heading)
end

local function toLocal(pose, coords)
    return rotateZ(coords - pose.coords, -pose.heading)
end

local function sweepHit(from, to, ignored)
    local status, hit, _, normal = GetShapeTestResult(StartShapeTestSweptSphere(from.x, from.y, from.z, to.x, to.y, to.z, COLLISION_RADIUS, COLLISION_FLAGS, ignored, rageE.TraceOptionFlags.OptionIgnoreNoCollision))

    if status == 2 and hit and hit ~= 0 then
        return normal
    end
end

local function moveAgainstWalls(from, to, ignored)
    local move <const> = to - from
    local normal <const> = #move > 0.0001 and sweepHit(from, to, ignored)
    if not normal then
        return to
    end

    local into <const> = move.x * normal.x + move.y * normal.y + move.z * normal.z
    if into > 0.0 then
        return to
    end

    local slideTo <const> = from + move - normal * into + normal * SLIDE_PUSH
    return sweepHit(from, slideTo, ignored) and from or slideTo
end

local function constrain(player, to, solid)
    local anchor <const> = headCoords(player.Ped)
    local offset = vec3(to.x, to.y, math.min(to.z, anchor.z + CFG.MaxHeight)) - anchor
    local dist = #offset
    if dist > CFG.MaxDistance then
        offset = offset * (CFG.MaxDistance / dist)
        dist = CFG.MaxDistance
    end

    if dist < 0.01 then
        return anchor + offset
    end

    local dir <const> = offset / dist
    local probeTo <const> = anchor + dir * (dist + WALL_MARGIN)
    local flags <const> = solid and COLLISION_FLAGS or SIGHT_FLAGS
    local options <const> = solid and rageE.TraceOptionFlags.OptionIgnoreNoCollision or rageE.TraceOptionFlags.OptionDefault
    local status, hit, hitCoords = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(anchor.x, anchor.y, anchor.z, probeTo.x, probeTo.y, probeTo.z, flags, subjectOf(player), options))

    if status == 2 and hit and hit ~= 0 then
        return anchor + dir * math.max(0.0, #(hitCoords - anchor) - WALL_MARGIN)
    end

    return anchor + offset
end

local function setFov(fov)
    local sensitivity <const> = baseSensitivity * math.min(1.0, fov / SENSITIVITY_REFERENCE_FOV)

    freeCam:SetFov(fov)
    freeCam:SetKeyboardSetting('LOOK_SENSITIVITY_X', sensitivity)
    freeCam:SetKeyboardSetting('LOOK_SENSITIVITY_Y', sensitivity)
end

local function captureShot(pose)
    local offset <const> = toLocal(pose, freeCam:GetCoords())
    local rot <const> = freeCam:GetRotation()
    return { x = offset.x, y = offset.y, z = offset.z, pitch = rot.x, yaw = angleDelta(pose.heading, rot.z), fov = session.fov }
end

local function blendShots(from, to, t)
    return {
        x = lerp(from.x, to.x, t),
        y = lerp(from.y, to.y, t),
        z = lerp(from.z, to.z, t),
        pitch = lerp(from.pitch, to.pitch, t),
        yaw = from.yaw + angleDelta(from.yaw, to.yaw) * t,
        fov = lerp(from.fov, to.fov, t),
    }
end

local function defaultShot(player, pose)
    local offset = CFG.DefaultOffset
    if pose.entity ~= player.Ped then
        local min <const>, max <const> = GetModelDimensions(GetEntityModel(pose.entity))
        offset = vec3(0.0, min.y - CFG.VehicleChaseDistance, max.z + CFG.VehicleChaseHeight)
    end

    local rot <const> = lookRotation(toWorld(pose, offset), headCoords(player.Ped))
    local fov <const> = Utils.Math.LimitWithinRange(freeCam:GetFov(), CFG.FovMin, CFG.FovMax)
    return { x = offset.x, y = offset.y, z = offset.z, pitch = rot.x, yaw = angleDelta(pose.heading, rot.z), fov = fov }
end

local function applyShot(player, pose, shot)
    local coords <const> = constrain(player, toWorld(pose, vec3(shot.x, shot.y, shot.z)), true)
    local rot <const> = vec3(shot.pitch, 0.0, pose.heading + shot.yaw)

    freeCam:SetCoords(coords)
    freeCam:SetTargetCoords(coords)
    freeCam:SetRotation(rot)
    freeCam:SetTargetRotation(rot)
    setFov(shot.fov)

    session.coords = coords
    session.fov = shot.fov
end

local function storageKey(key)
    return CPlayer.GetCharacterExclusiveKvpKey(key) or key
end

local function loadShots(context)
    local stored <const> = GetResourceKvpString(storageKey(SHOTS_KVP:format(context)))
    local decoded <const> = stored and json.decode(stored) or {}
    return { last = decoded.last, shots = decoded.shots or {} }
end

local function writeShots()
    SetResourceKvp(storageKey(SHOTS_KVP:format(session.context)), json.encode(session.storage))
end

local function refreshHints()
    local buttons <const> = freeCam.IBMgr

    for _, button in ipairs(session.hints) do
        buttons:Remove(button.name, button.control)
    end

    session.hints = {}

    for _, hint in ipairs({
        { i18nU('freecam_speed', speedLevel, SPEED_LEVELS), { SPEED_UP, SPEED_DOWN } },
        { i18nU('zoom'), { mouse = 'wheel' } },
        { i18nU('freecam_smoothing', session.smoothing and 'On' or 'Off'), TOGGLE_SMOOTHING },
        { i18nU('freecam_blur', session.blur and 'On' or 'Off'), TOGGLE_BLUR },
        { i18nU('freecam_focus'), FOCUS },
        { i18nU('freecam_player_control', session.playerControl and 'On' or 'Off'), TOGGLE_PLAYER_CONTROL },
        { i18nU('freecam_shots'), { key = 'Num 1-9' } },
        { i18nU('close'), CLOSE },
    }) do
        session.hints[#session.hints + 1] = buttons:Add(hint[1], hint[2])
    end

    buttons:Refresh()
end

local function levelForSpeed(speed)
    if CFG.SpeedMax <= CFG.SpeedMin then
        return 1
    end

    local progress <const> = math.log(speed / CFG.SpeedMin) / math.log(CFG.SpeedMax / CFG.SpeedMin)
    return Utils.Math.LimitWithinRange(math.floor(progress * (SPEED_LEVELS - 1) + 1.5), 1, SPEED_LEVELS)
end

local function setSpeedLevel(level)
    speedLevel = level
    freeCam:SetSpeed(CFG.SpeedMin * (CFG.SpeedMax / CFG.SpeedMin) ^ ((level - 1) / (SPEED_LEVELS - 1)))

    if session then
        refreshHints()
    end
end

local function setSmoothing(enabled)
    local strength <const> = enabled and CFG.Smoothing or 0

    session.smoothing = enabled
    freeCam:SetSmoothing(strength, strength)
    freeCam:SetTargetCoords(freeCam:GetCoords())
    freeCam:SetTargetRotation(freeCam:GetRotation())

    refreshHints()
end

local function setBlur(enabled)
    session.blur = enabled

    refreshHints()
end

local function applyBlur(ped)
    local cam <const> = freeCam.handle
    if not cam or not DoesCamExist(cam) then
        return
    end

    SetCamUseShallowDofMode(cam, session.blur)

    if not session.blur then
        return
    end

    local distance <const> = #(freeCam:GetCoords() - headCoords(ped))

    SetCamNearDof(cam, math.max(0.1, distance - BLUR_FOCUS_DEPTH))
    SetCamFarDof(cam, distance + BLUR_FOCUS_DEPTH)
    SetCamDofStrength(cam, 1.0)
    SetUseHiDof()
end

local function saveShot(slot)
    session.storage.shots[tostring(slot)] = captureShot(session.pose)
    session.transition = nil
    writeShots()

    GAME.Notification(i18nU('freecam_shot_saved', slot))
end

local function goToShot(slot)
    local shot <const> = session.storage.shots[tostring(slot)]

    if not shot then
        PlaySoundFrontend(-1, 'ERROR', SOUNDSET, true)
        GAME.Notification(i18nU('freecam_shot_empty', slot))
        return
    end

    session.focusUntil = 0
    session.transition = { from = captureShot(session.pose), to = shot, startedAt = GetGameTimer() }

    PlaySoundFrontend(-1, 'NAV_LEFT_RIGHT', SOUNDSET, true)
end

local function releaseHeld()
    local held <const> = session and session.held

    if held then
        if held.bar then
            held.bar:Cancel()
        end

        session.held = nil
    end

    return held
end

local function updateHeld()
    local held <const> = session.held
    if not held or held.saved then
        return
    end

    local elapsed <const> = GetGameTimer() - held.since
    if elapsed >= CFG.ShotHoldDuration then
        held.saved = true
        saveShot(held.slot)

        if held.bar then
            held.bar:Cancel()
        end
    elseif elapsed >= HOLD_FEEDBACK_DELAY and held.bar == nil then
        held.bar = SEED.Classes.ProgressBar.New(i18nU('freecam_shot_saving', held.slot), CFG.ShotHoldDuration - elapsed) or false
    end
end

local function rideAlong(pose)
    local from <const> = session.pose
    if session.context ~= 'vehicle' or from.entity ~= pose.entity then
        return
    end

    local turn <const> = angleDelta(from.heading, pose.heading)
    local function carry(coords)
        return toWorld(pose, toLocal(from, coords))
    end

    local function rotate(rot)
        return vec3(rot.x, rot.y, rot.z + turn)
    end

    session.coords = carry(session.coords)
    freeCam:SetCoords(carry(freeCam:GetCoords()))
    freeCam:SetRotation(rotate(freeCam:GetRotation()))

    if session.smoothing then
        freeCam:SetTargetCoords(carry(freeCam:GetTargetCoords()))
        freeCam:SetTargetRotation(rotate(freeCam:GetTargetRotation()))
    end
end

local function updateSpeed()
    local faster <const> = IsDisabledControlPressed(0, SPEED_UP)
    if faster == IsDisabledControlPressed(0, SPEED_DOWN) then
        session.speedRepeatAt = nil
        return
    end

    local now <const> = GetGameTimer()
    if session.speedRepeatAt and now < session.speedRepeatAt then
        return
    end

    local level <const> = Utils.Math.LimitWithinRange(speedLevel + (faster and 1 or -1), 1, SPEED_LEVELS)
    if level ~= speedLevel then
        setSpeedLevel(level)
    end

    session.speedRepeatAt = now + (session.speedRepeatAt and SPEED_REPEAT_INTERVAL or SPEED_REPEAT_DELAY)
end

local function updateZoom()
    if IsDisabledControlJustPressed(0, ZOOM_IN) then
        session.fov = math.max(CFG.FovMin, session.fov - CFG.ZoomStep)
    elseif IsDisabledControlJustPressed(0, ZOOM_OUT) then
        session.fov = math.min(CFG.FovMax, session.fov + CFG.ZoomStep)
    end

    local fov <const> = freeCam:GetFov()
    if math.abs(session.fov - fov) > 0.01 then
        setFov(lerp(fov, session.fov, math.min(1.0, GetFrameTime() * ZOOM_RATE)))
    end
end

local function updateFocus(ped)
    local remaining <const> = session.focusUntil - GetGameTimer()
    if remaining <= 0 then
        return
    end

    local rot <const> = freeCam:GetRotation()
    local target <const> = lookRotation(freeCam:GetCoords(), headCoords(ped))
    local progress <const> = math.min(1.0, GetFrameTime() * 1000.0 / remaining)
    local focused <const> = vec3(lerp(rot.x, target.x, progress), rot.y, rot.z + angleDelta(rot.z, target.z) * progress)

    freeCam:SetRotation(focused)
    freeCam:SetTargetRotation(focused)
end

local function drivePlayer(player)
    local controls <const> = player.Vehicle ~= 0 and VEHICLE_CONTROLS or ON_FOOT_CONTROLS

    for i = 1, #controls do
        EnableControlAction(0, controls[i], true)
    end

    if player.Vehicle == 0 then
        SetGameplayCamRelativeHeading(angleDelta(GetEntityHeading(player.Ped), freeCam:GetYaw()))
    end
end

local function blockingError()
    local player <const> = CPlayer()
    if player.Dead or inComa then
        return m.ERRORS.DEAD
    end

    if items.IsPlayerCuffed() then
        return m.ERRORS.CUFFED
    end
end

local function toggle()
    if freeCam:IsActive() then
        freeCam:SetActive(false)
        return
    end

    local err <const> = GetRenderingCam() ~= -1 and m.ERRORS.CAMERA_BUSY or blockingError()
    if err then
        GAME.Notification(i18nU(m.ErrorsMessage[err]))
        return
    end

    freeCam:SetActive(true)
end

freeCam:on('enter', function()
    local player <const> = CPlayer()
    local subject <const>, context <const> = subjectOf(player)
    local pose <const> = poseOf(subject)

    session = {
        inventoryOpenable = inventory.isOpenable,
        context = context,
        storage = loadShots(context),
        pose = pose,
        coords = pose.coords,
        fov = freeCam:GetFov(),
        playerControl = player.IsDriver,
        smoothing = false,
        blur = GetResourceKvpInt(storageKey(BLUR_KVP)) == 1,
        focusUntil = 0,
        hints = {},
    }

    inventory.SetInventoryOpenable(false)

    freeCam.IBMgr:Remove(nil, SPEED_UP)
    freeCam:SetMoveLocked(session.playerControl)
    setSpeedLevel(speedLevel or levelForSpeed(CFG.Speed))

    applyShot(player, pose, session.storage.last or defaultShot(player, pose))
    setSmoothing(GetResourceKvpInt(storageKey(SMOOTHING_KVP)) == 1)
end)

freeCam:on('tick', function()
    local player <const> = CPlayer()

    pauseMenu.CaptureEscape()

    if IsDisabledControlJustReleased(0, CLOSE) or pauseMenu.IsMenuOpen() or blockingError() then
        freeCam:SetActive(false)
        return
    end

    local subject <const>, context <const> = subjectOf(player)
    local pose <const> = poseOf(subject)

    if context ~= session.context then
        releaseHeld()
        session.context = context
        session.storage = loadShots(context)
        session.transition = nil
    end

    rideAlong(pose)
    session.pose = pose

    if IsDisabledControlJustPressed(0, TOGGLE_PLAYER_CONTROL) then
        session.playerControl = not session.playerControl
        freeCam:SetMoveLocked(session.playerControl)
        refreshHints()
    end

    if IsDisabledControlJustPressed(0, TOGGLE_SMOOTHING) then
        setSmoothing(not session.smoothing)
        SetResourceKvpInt(storageKey(SMOOTHING_KVP), session.smoothing and 1 or 0)
    end

    if IsDisabledControlJustPressed(0, TOGGLE_BLUR) then
        setBlur(not session.blur)
        SetResourceKvpInt(storageKey(BLUR_KVP), session.blur and 1 or 0)
    end

    if IsDisabledControlJustPressed(0, FOCUS) then
        session.transition = nil
        session.focusUntil = GetGameTimer() + FOCUS_DURATION
    end

    freeCam:SetControlsVisible(ui.hudVisible ~= false)

    updateSpeed()
    updateZoom()
    updateHeld()
    applyBlur(player.Ped)

    if session.playerControl then
        drivePlayer(player)
    end

    local transition <const> = session.transition
    if transition then
        local progress <const> = math.min(1.0, (GetGameTimer() - transition.startedAt) / CFG.ShotTransitionDuration)

        applyShot(player, pose, blendShots(transition.from, transition.to, easeInOut(progress)))

        if progress >= 1.0 then
            session.transition = nil
        end

        return
    end

    session.coords = constrain(player, moveAgainstWalls(session.coords, freeCam:GetCoords(), subject))

    if session.coords ~= freeCam:GetCoords() then
        freeCam:SetCoords(session.coords)
    end

    if session.smoothing then
        freeCam:SetTargetCoords(constrain(player, freeCam:GetTargetCoords()))
    end

    updateFocus(player.Ped)
end)

freeCam:on('exit', function()
    releaseHeld()

    session.storage.last = captureShot(poseOf(subjectOf(CPlayer())))
    writeShots()

    inventory.SetInventoryOpenable(session.inventoryOpenable)

    if freeCam.handle and DoesCamExist(freeCam.handle) then
        SetCamUseShallowDofMode(freeCam.handle, false)
    end

    session = nil
end)

m:On('settingsInit', function()
    setSpeedLevel(levelForSpeed(CFG.Speed))
end)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Speed') then
        setSpeedLevel(levelForSpeed(CFG.Speed))
    elseif speedLevel and worldEditorMod.HasSettingChanged(changed, 'SpeedMin', 'SpeedMax') then
        setSpeedLevel(speedLevel)
    end

    if session and session.smoothing and worldEditorMod.HasSettingChanged(changed, 'Smoothing') then
        setSmoothing(true)
    end
end)

SEED.On('ambulanceDeathStarted', function()
    inComa = true
end)

SEED.On('ambulanceDeathEnded', function()
    inComa = false
end)

SEED.On('playerTookDamage', function()
    if freeCam:IsActive() then
        freeCam:SetActive(false)
    end
end)

for slot = 1, SHOT_SLOTS do
    GAME.RegisterControl(('freecam_shot_%d'):format(slot), i18nU('freecam_shot_slot', slot), ('NUMPAD%d'):format(slot)):on('pressed', function()
        if session then
            releaseHeld()
            session.held = { slot = slot, since = GetGameTimer() }
        end
    end):on('released', function()
        if not session or not session.held or session.held.slot ~= slot then
            return
        end

        if not releaseHeld().saved then
            goToShot(slot)
        end
    end)
end

GAME.RegisterControl('freecam_toggle', i18nU('layouts.words.free_camera'), TOGGLE_KEY):on('pressed', toggle)