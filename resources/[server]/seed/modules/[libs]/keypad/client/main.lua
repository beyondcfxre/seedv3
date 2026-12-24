--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('keypad')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local items = Modules.Get('items')

local HUD_OWNER <const> = 'keypad'

local SEARCH_RADIUS <const> = 1.0
local WALK_TIMEOUT <const> = 3000
local WALK_ARRIVED <const> = 0.08
local HEADING_ARRIVED <const> = 4.0
local VERIFY_TIMEOUT <const> = 8000
local SUCCESS_HOLD <const> = 450
local FLASH_DURATION <const> = 700
local DAMAGE_TOLERANCE <const> = 5

local FOLLOW_RATE <const> = 22.0
local PRESS_FOLLOW_RATE <const> = 45.0
local HOVER_GAP <const> = 0.015
local PUSH_DEPTH <const> = 0.002
local PRESS_DOWN <const> = 70
local PRESS_HOLD <const> = 50
local PRESS_UP <const> = 100
local KEY_TOLERANCE <const> = 0.003

local PIVOT_GAIN <const> = 1.5
local ARC_LIFT <const> = 0.018
local ARC_RISE <const> = 0.6
local ARC_SPEED <const> = 0.35
local ARC_RATE <const> = 14.0

local CAMERA_DISTANCE <const> = 0.50
local CAMERA_ELEVATION <const> = 12.0
local CAMERA_FOV <const> = 42.0
local CAMERA_EASE <const> = 600
local CAMERA_NEAR_CLIP <const> = 0.02

local SCREEN_TEXT_FONT <const> = 0
local SCREEN_TEXT_INSET <const> = 0.007
local SCREEN_TEXT_COLOR <const> = { 40, 150, 95 }
local SCREEN_ERROR_COLOR <const> = { 255, 80, 70 }

local SOUND_KEY <const> = { 'PIN_BUTTON', 'ATM_SOUNDS' }
local SOUND_ERROR <const> = { 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS' }
local SOUND_SUCCESS <const> = { 'Beep_Green', 'DLC_HEIST_HACKING_SNAKE_SOUNDS' }

m.Sounds = { key = SOUND_KEY, error = SOUND_ERROR, success = SOUND_SUCCESS }

local CONTROL_PUSH_TO_TALK <const> = rageE.Controls.INPUT_PUSH_TO_TALK
local CONTROL_ATTACK <const> = rageE.Controls.INPUT_ATTACK
local CONTROL_AIM <const> = rageE.Controls.INPUT_AIM
local CONTROL_CURSOR_ACCEPT <const> = rageE.Controls.INPUT_CURSOR_ACCEPT
local CONTROL_CURSOR_CANCEL <const> = rageE.Controls.INPUT_CURSOR_CANCEL
local CONTROL_CURSOR_X <const> = rageE.Controls.INPUT_CURSOR_X
local CONTROL_CURSOR_Y <const> = rageE.Controls.INPUT_CURSOR_Y
local CONTROL_ESCAPE <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE

local BONE_FINGER_MIDDLE <const> = rageE.PedBoneTag.SKEL_R_Finger11
local BONE_FINGER_LAST <const> = rageE.PedBoneTag.SKEL_R_Finger12
local BONE_SHOULDER <const> = rageE.PedBoneTag.SKEL_R_UpperArm

local REMOTE_ANIM_FLAGS <const> = rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY | rageE.AnimationFlags.LOOPING
local REMOTE_RETRY <const> = 1000
local STATE_TYPING <const> = 'keypadTyping'

local session = nil

local function clamp(value, min, max)
    return value < min and min or (value > max and max or value)
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function easeInOut(t)
    return -(math.cos(math.pi * t) - 1.0) * 0.5
end

local function easeOut(t)
    return 1.0 - (1.0 - t) * (1.0 - t)
end

local function playSound(sound)
    PlaySoundFrontend(-1, sound[1], sound[2], true)
end

local function rotationTowards(direction)
    local length = #direction
    return vector3(math.deg(math.asin(direction.z / length)), 0.0, math.deg(math.atan(-direction.x, direction.y)))
end

local function fingertip(ped)
    local middle = GetWorldPositionOfEntityBone(ped, GetPedBoneIndex(ped, BONE_FINGER_MIDDLE))
    local last = GetWorldPositionOfEntityBone(ped, GetPedBoneIndex(ped, BONE_FINGER_LAST))
    local direction = last - middle
    local length = #direction

    if length < 0.0001 then
        return last
    end

    return last + direction / length * m.Pose.tipReach
end

local function solveHomography(from, to)
    local rows = {}

    for i = 1, 4 do
        local x, y = from[i][1], from[i][2]
        local u, v = to[i][1], to[i][2]

        rows[#rows + 1] = { x, y, 1.0, 0.0, 0.0, 0.0, -u * x, -u * y, u }
        rows[#rows + 1] = { 0.0, 0.0, 0.0, x, y, 1.0, -v * x, -v * y, v }
    end

    for column = 1, 8 do
        local pivot = column

        for row = column + 1, 8 do
            if math.abs(rows[row][column]) > math.abs(rows[pivot][column]) then
                pivot = row
            end
        end

        if math.abs(rows[pivot][column]) < 1e-12 then
            return nil
        end

        rows[column], rows[pivot] = rows[pivot], rows[column]

        for row = 1, 8 do
            if row ~= column then
                local factor = rows[row][column] / rows[column][column]

                if factor ~= 0.0 then
                    for k = column, 9 do
                        rows[row][k] = rows[row][k] - factor * rows[column][k]
                    end
                end
            end
        end
    end

    local h = {}

    for i = 1, 8 do
        h[i] = rows[i][9] / rows[i][i]
    end

    return h
end

local function applyHomography(h, x, y)
    local w = h[7] * x + h[8] * y + 1.0
    return (h[1] * x + h[2] * y + h[3]) / w, (h[4] * x + h[5] * y + h[6]) / w
end

local function keyAt(device, x, z)
    local reach <const> = device.keySize * 0.5 + KEY_TOLERANCE
    local best, bestDistance = nil, math.huge

    for i = 1, #device.keys do
        local key = device.keys[i]
        local dx, dz = math.abs(x - key.x), math.abs(z - key.z)

        if dx <= reach and dz <= reach then
            local distance = dx * dx + dz * dz

            if distance < bestDistance then
                best, bestDistance = key, distance
            end
        end
    end

    return best
end

local function devicePoint(s, x, z)
    return GetOffsetFromEntityInWorldCoords(s.entity, x, s.device.face, z)
end

local function projectPoint(s, x, z)
    local point = devicePoint(s, x, z)
    return GetScreenCoordFromWorldCoord(point.x, point.y, point.z)
end

local function screenText(count, cursor)
    local parts = {}

    for i = 1, count do
        parts[i] = '*'
    end

    if cursor then
        parts[#parts + 1] = '_'
    end

    return table.concat(parts, ' ')
end

local function screenTextWidth(text, scale)
    SetTextFont(SCREEN_TEXT_FONT)
    SetTextScale(0.0, scale)
    BeginTextCommandGetWidth('STRING')
    AddTextComponentSubstringPlayerName(text)
    return EndTextCommandGetWidth(true)
end

local function setPhase(s, phase)
    s.phase = phase
    SetEntityAnimCurrentTime(s.clone, m.Pose.dict, m.Pose.clip, phase)
end

local function turned(s, v, yaw)
    local heading = math.rad(s.heading + yaw)
    local c, n = math.cos(heading), math.sin(heading)

    return vector3(v.x * c - v.y * n, v.x * n + v.y * c, v.z)
end

local function placeClone(s, root, yaw)
    s.rootNow, s.yawNow = root, yaw
    SetEntityHeading(s.clone, s.heading + yaw)
    SetEntityCoordsNoOffset(s.clone, root.x, root.y, root.z, false, false, false)
end

local function yawFor(s, x)
    return math.deg(math.atan(s.device.center.x - x, s.armLength)) * PIVOT_GAIN
end

local function rootFor(s, x, z, gap, lift, yaw)
    local point = devicePoint(s, x, z)
    local ray = point - s.camPos
    ray = ray / #ray

    local facing = math.max(-(ray.x * s.normal.x + ray.y * s.normal.y + ray.z * s.normal.z), 0.2)
    local tip = point - ray * (gap / facing) + (s.normal + s.up * ARC_RISE) * lift

    return tip - turned(s, s.reach, yaw)
end

local function prepare(s)
    local pose = m.Pose
    local ped = s.ped

    if not DoesAnimDictExist(pose.dict) then
        error(('missing anim dict %s'):format(pose.dict))
    end

    s.freeDict = GAME.RequestAnimDict(pose.dict)

    local deviceCoords = GetEntityCoords(s.entity)
    local normal = GetOffsetFromEntityInWorldCoords(s.entity, 0.0, -1.0, 0.0) - deviceCoords
    local up = GetOffsetFromEntityInWorldCoords(s.entity, 0.0, 0.0, 1.0) - deviceCoords

    s.normal = normal / #normal
    s.up = up / #up
    s.heading = GetEntityHeading(s.entity)

    local clone = ClonePed(ped, false, false, true)
    if not clone or clone == 0 then
        error('could not clone the ped')
    end

    s.clone = clone

    SetEntityAsMissionEntity(clone, true, true)
    SetEntityVisible(clone, false, false)
    SetEntityCollision(clone, false, false)
    SetEntityInvincible(clone, true)
    SetBlockingOfNonTemporaryEvents(clone, true)
    SetPedCanRagdoll(clone, false)
    RemoveAllPedWeapons(clone, true)
    FreezeEntityPosition(clone, true)

    local pedCoords = GetEntityCoords(ped)
    SetEntityCoordsNoOffset(clone, pedCoords.x, pedCoords.y, pedCoords.z, false, false, false)
    SetEntityHeading(clone, s.heading)

    TaskPlayAnim(clone, pose.dict, pose.clip, 1000.0, 1000.0, -1, rageE.AnimationFlags.LOOPING, pose.holdPhase, false, 0, false)

    local timeout = GetGameTimer() + 2000

    while not IsEntityPlayingAnim(clone, pose.dict, pose.clip, 3) do
        if GetGameTimer() > timeout then
            error('the clone did not take the pose')
        end

        Wait(0)
    end

    SetEntityAnimSpeed(clone, pose.dict, pose.clip, 0.0)
    setPhase(s, pose.holdPhase)

    Wait(0)
    Wait(0)

    local tip = fingertip(clone)
    local shoulder = GetWorldPositionOfEntityBone(clone, GetPedBoneIndex(clone, BONE_SHOULDER))
    local tipLocal = GetOffsetFromEntityGivenWorldCoords(clone, tip.x, tip.y, tip.z)
    local shoulderLocal = GetOffsetFromEntityGivenWorldCoords(clone, shoulder.x, shoulder.y, shoulder.z)

    s.reach = tipLocal - pose.tipShift
    s.armLength = math.max(#(vector2(s.reach.x, s.reach.y) - vector2(shoulderLocal.x, shoulderLocal.y)), 0.2)

    setPhase(s, pose.restPhase)

    local center = s.device.center
    s.finger = { x = center.x, z = center.z }
    s.aim = { x = center.x, z = center.z }
    s.lift = 0.0

    local hover = devicePoint(s, center.x, center.z) + s.normal * HOVER_GAP
    s.root = hover - turned(s, s.reach, 0.0)
    s.stand = vector3(s.root.x, s.root.y, pedCoords.z)

    local view = s.device.view
    local viewPoint = devicePoint(s, view.x, view.z)
    local elevation = math.rad(CAMERA_ELEVATION)

    s.camPos = viewPoint + (s.normal * math.cos(elevation) + s.up * math.sin(elevation)) * CAMERA_DISTANCE
    s.camRot = rotationTowards(viewPoint - s.camPos)
end

local function shareTyping(presses)
    LocalPlayer.state:set(STATE_TYPING, presses, true)
end

local function startRemote(s)
    s.remoteActive = true
    s.remoteAt = 0
    s.presses = 0
    shareTyping(0)
end

local function tickRemote(s, now)
    if not s.remoteActive then
        return
    end

    local pose = m.Pose

    if IsEntityPlayingAnim(s.ped, pose.dict, pose.clip, 3) then
        SetEntityAnimSpeed(s.ped, pose.dict, pose.clip, 0.0)
        SetEntityAnimCurrentTime(s.ped, pose.dict, pose.clip, pose.restPhase)
    elseif now >= s.remoteAt then
        s.remoteAt = now + REMOTE_RETRY
        TaskPlayAnim(s.ped, pose.dict, pose.clip, 8.0, 2.0, -1, REMOTE_ANIM_FLAGS, 0.0, false, 0, false)
    end
end

local function leaveRemote(s)
    if s.remoteActive and not s.remoteLeft then
        s.remoteLeft = true
        shareTyping(nil)
    end
end

local function stopRemote(s)
    if not s.remoteActive then
        return
    end

    leaveRemote(s)
    s.remoteActive = false
    StopAnimTask(s.ped, m.Pose.dict, m.Pose.clip, 2.0)
end

local function arrived(s)
    local ped = s.ped
    local coords = GetEntityCoords(ped)
    local turn = (GetEntityHeading(ped) - s.heading + 180.0) % 360.0 - 180.0

    return #(vector2(coords.x, coords.y) - vector2(s.stand.x, s.stand.y)) <= WALK_ARRIVED
        and math.abs(turn) <= HEADING_ARRIVED
        and GetEntitySpeed(ped) < 0.1
end

local function startApproach(s, now)
    s.state = 'approach'
    s.stateAt = now

    if not arrived(s) then
        s.walking = true
        TaskGoStraightToCoord(s.ped, s.stand.x, s.stand.y, GetEntityCoords(s.ped).z, 1.0, WALK_TIMEOUT, s.heading, 0.05)
    end
end

local function startRaise(s, now)
    s.state = 'raise'
    s.stateAt = now

    local ped = s.ped
    local there = arrived(s)

    if s.walking then
        s.walking = false
        ClearPedTasks(ped)
    end

    if not there then
        SetEntityCoordsNoOffset(ped, s.stand.x, s.stand.y, GetEntityCoords(ped).z, false, false, false)
        SetEntityHeading(ped, s.heading)
    end

    placeClone(s, s.root, 0.0)
    setPhase(s, m.Pose.restPhase)
    SetEntityVisible(s.clone, true, false)
    s.swapped = true

    startRemote(s)

    s.cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', s.camPos.x, s.camPos.y, s.camPos.z, s.camRot.x, s.camRot.y, s.camRot.z, CAMERA_FOV, false, 2)
    SetCamNearClip(s.cam, CAMERA_NEAR_CLIP)
    SetCamActive(s.cam, true)
    RenderScriptCams(true, true, CAMERA_EASE, true, false)
end

local function mapScreen(s)
    local area = s.device.area
    local corners = {
        { area.minX, area.maxZ }, { area.maxX, area.maxZ }, { area.maxX, area.minZ }, { area.minX, area.minZ },
    }
    local screen = {}

    for i = 1, 4 do
        local onScreen, x, y = projectPoint(s, corners[i][1], corners[i][2])

        if not onScreen then
            return false
        end

        screen[i] = { x, y }
    end

    s.toFace = solveHomography(screen, corners)

    local display = s.device.screen
    local _, leftX = projectPoint(s, display.x - display.width * 0.5 + SCREEN_TEXT_INSET, display.z)
    local _, rightX = projectPoint(s, display.x + display.width * 0.5 - SCREEN_TEXT_INSET, display.z)
    local _, _, topY = projectPoint(s, display.x, display.z + display.height * 0.5)
    local _, _, bottomY = projectPoint(s, display.x, display.z - display.height * 0.5)

    local scale = math.abs(bottomY - topY) * 9.0
    local room = rightX - leftX
    local longest = math.max(screenTextWidth(screenText(s.maxDigits, false), scale), screenTextWidth(screenText(s.maxDigits - 1, true), scale))

    if longest > room and longest > 0.0 then
        scale = scale * room / longest
    end

    s.textScale = scale
    s.textX = leftX
    s.textY = (topY + bottomY) * 0.5 - scale * 0.025

    return s.toFace ~= nil
end

local function startInput(s, now)
    s.state = 'input'
    s.stateAt = now

    local onScreen, x, y = projectPoint(s, s.finger.x, s.finger.z)

    if onScreen then
        SetCursorLocation(x, y)
    end
end

local function startLower(s, result, now)
    if s.state == 'lower' or s.state == 'done' then
        return
    end

    s.result = result
    s.state = 'lower'
    s.stateAt = now
    s.press = nil
    s.lowerFromPhase = s.phase or m.Pose.holdPhase
    s.lowerFromRoot = s.rootNow or s.root
    s.lowerFromYaw = s.yawNow or 0.0
    s.lowerToRoot = GetEntityCoords(s.ped)
    s.lowerToYaw = (GetEntityHeading(s.ped) - s.heading + 180.0) % 360.0 - 180.0

    leaveRemote(s)

    if s.cam then
        RenderScriptCams(false, true, CAMERA_EASE, true, false)
        s.camReleased = true
    end
end

local function abort(s, result)
    s.result = result
    s.state = 'done'
    s.interrupted = true

    if s.cam and not s.camReleased then
        RenderScriptCams(false, true, 300, true, false)
        s.camReleased = true
    end
end

local function flash(s, kind, now, length)
    s.flash = { kind = kind, at = now, length = length }
end

local function startVerify(s, now)
    s.state = 'verify'
    s.stateAt = now
    s.reply = nil
    s.press.holding = true

    local token = {}
    s.verifyToken = token

    local ok, err = pcall(s.options.verify, s.code, function(accepted)
        if session == s and s.verifyToken == token and s.reply == nil then
            s.reply = accepted == true
        end
    end)

    if not ok then
        IO.Warn(('keypad: verify failed (%s)'):format(tostring(err)))
        s.reply = false
    end
end

local function fireKey(s, key, now)
    playSound(SOUND_KEY)

    if s.remoteActive and not s.remoteLeft then
        s.presses = s.presses + 1
        shareTyping(s.presses)
    end

    if not key then
        return
    end

    local action = key.action

    if action == 'digit' then
        if #s.code < s.maxDigits then
            s.code = s.code .. key.id
        end
    elseif action == 'erase' then
        s.code = s.code:sub(1, -2)
    elseif action == 'clear' then
        s.code = ''
    elseif action == 'submit' then
        if #s.code < s.minDigits then
            playSound(SOUND_ERROR)
            flash(s, 'error', now, #s.code)
            return
        end

        startVerify(s, now)
    end
end

local function pressDepth(press, now)
    if press.holding then
        return 1.0
    end

    local t = now - press.at

    if t < PRESS_DOWN then
        return easeOut(t / PRESS_DOWN)
    elseif t < PRESS_DOWN + PRESS_HOLD then
        return 1.0
    elseif t < PRESS_DOWN + PRESS_HOLD + PRESS_UP then
        return 1.0 - easeInOut((t - PRESS_DOWN - PRESS_HOLD) / PRESS_UP)
    end

    return nil
end

local function releasePress(s, now)
    if s.press then
        s.press.holding = nil
        s.press.at = now - PRESS_DOWN - PRESS_HOLD
    end
end

local function tickFinger(s, now, dt)
    local depth = 0.0

    if s.press then
        local d = pressDepth(s.press, now)

        if d == nil then
            s.press = nil
        else
            depth = d

            if not s.press.fired and now - s.press.at >= PRESS_DOWN then
                s.press.fired = true
                fireKey(s, keyAt(s.device, s.press.x, s.press.z), now)
            end
        end
    end

    local target = s.press or s.aim
    local k = 1.0 - math.exp(-dt * (s.press and PRESS_FOLLOW_RATE or FOLLOW_RATE))
    local dx, dz = (target.x - s.finger.x) * k, (target.z - s.finger.z) * k

    s.finger.x = s.finger.x + dx
    s.finger.z = s.finger.z + dz

    local speed = dt > 0.0 and math.sqrt(dx * dx + dz * dz) / dt or 0.0
    local lift = ARC_LIFT * clamp(speed / ARC_SPEED, 0.0, 1.0)
    s.lift = s.lift + (lift - s.lift) * (1.0 - math.exp(-dt * ARC_RATE))

    local yaw = yawFor(s, s.finger.x)
    placeClone(s, rootFor(s, s.finger.x, s.finger.z, lerp(HOVER_GAP, -PUSH_DEPTH, depth), s.lift * (1.0 - depth), yaw), yaw)
end

local function tickInput(s, now, dt)
    local x, z = applyHomography(s.toFace, GetDisabledControlNormal(0, CONTROL_CURSOR_X), GetDisabledControlNormal(0, CONTROL_CURSOR_Y))
    local area = s.device.area

    s.aim.x = clamp(x, area.minX, area.maxX)
    s.aim.z = clamp(z, area.minZ, area.maxZ)

    if s.aim.x ~= x or s.aim.z ~= z then
        local onScreen, screenX, screenY = projectPoint(s, s.aim.x, s.aim.z)

        if onScreen then
            SetCursorLocation(screenX, screenY)
        end
    end

    if s.state == 'input' and not s.press
        and (IsDisabledControlJustPressed(0, CONTROL_ATTACK) or IsDisabledControlJustPressed(0, CONTROL_CURSOR_ACCEPT)) then
        s.press = { at = now, x = s.aim.x, z = s.aim.z }
    end

    tickFinger(s, now, dt)
end

local function tickVerify(s, now, dt)
    if s.reply == nil and now - s.stateAt > VERIFY_TIMEOUT then
        IO.Warn('keypad: no answer for the code')
        s.reply = false
    end

    if s.reply ~= nil then
        s.verifyToken = nil

        if s.reply then
            playSound(SOUND_SUCCESS)
            flash(s, 'success', now, #s.code)
            releasePress(s, now)
            s.state = 'accepted'
            s.stateAt = now
        else
            playSound(SOUND_ERROR)
            flash(s, 'error', now, #s.code)
            s.code = ''
            releasePress(s, now)
            s.state = 'input'
            s.stateAt = now
        end
    end

    tickInput(s, now, dt)
end

local function tickLower(s, now)
    local t = clamp((now - s.stateAt) / m.Pose.lowerDuration, 0.0, 1.0)
    local eased = easeInOut(t)

    setPhase(s, lerp(s.lowerFromPhase, m.Pose.restPhase, eased))
    placeClone(s, s.lowerFromRoot + (s.lowerToRoot - s.lowerFromRoot) * eased, lerp(s.lowerFromYaw, s.lowerToYaw, eased))

    if t >= 1.0 and now - s.stateAt >= CAMERA_EASE then
        s.state = 'done'
    end
end

local function drawScreen(s, now)
    if not s.textScale or (s.state ~= 'input' and s.state ~= 'verify' and s.state ~= 'accepted') then
        return
    end

    local color = SCREEN_TEXT_COLOR
    local count = #s.code
    local cursor = s.state == 'input' and count < s.maxDigits and (now // 500) % 2 == 0

    if s.flash and now - s.flash.at < FLASH_DURATION then
        count = s.flash.length
        cursor = false

        if s.flash.kind == 'error' then
            color = SCREEN_ERROR_COLOR
        end
    else
        s.flash = nil
    end

    if count == 0 and not cursor then
        return
    end

    SetTextFont(SCREEN_TEXT_FONT)
    SetTextScale(0.0, s.textScale)
    SetTextColour(color[1], color[2], color[3], 255)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(screenText(count, cursor))
    EndTextCommandDisplayText(s.textX, s.textY)
end

local function interruption(s)
    local ped = s.ped

    if not DoesEntityExist(s.entity) then
        return 'device'
    end

    if IsEntityDead(ped) or IsPedFatallyInjured(ped) then
        return 'dead'
    end

    if IsPedRagdoll(ped) or IsPedFalling(ped) then
        return 'ragdoll'
    end

    if IsPedInAnyVehicle(ped, true) then
        return 'vehicle'
    end

    local health, armour = GetEntityHealth(ped), GetPedArmour(ped)

    if health < s.health - DAMAGE_TOLERANCE or armour < s.armour then
        return 'damage'
    end

    s.health, s.armour = math.max(s.health, health), math.max(s.armour, armour)

    if items and items.IsPlayerCuffed and items.IsPlayerCuffed() then
        return 'cuffed'
    end

    if CPlayer().KnockedOut then
        return 'knocked out'
    end

    return nil
end

local function wantsOut()
    if IsDisabledControlJustPressed(0, CONTROL_ESCAPE) then
        pauseMenu.SwallowEscape()
        return true
    end

    return IsDisabledControlJustPressed(0, CONTROL_AIM) or IsDisabledControlJustPressed(0, CONTROL_CURSOR_CANCEL)
end

local function loop(s)
    startApproach(s, GetGameTimer())

    while s.state ~= 'done' do
        local now = GetGameTimer()
        local dt = GetFrameTime()

        DisableAllControlActions(0)
        EnableControlAction(0, CONTROL_PUSH_TO_TALK, true)
        pauseMenu.CaptureMenuKeys()
        HideHudAndRadarThisFrame()
        HideHudComponentThisFrame(14)

        if s.swapped then
            SetEntityLocallyInvisible(s.ped)
        end

        local reason = s.state ~= 'lower' and interruption(s)

        if reason then
            IO.Debug('keypad: interrupted', reason)
            abort(s, 'interrupted')
            break
        end

        local state = s.state

        if (state == 'approach' or state == 'raise' or state == 'input') and wantsOut() then
            startLower(s, 'cancel', now)
            state = s.state
        end

        if state == 'approach' then
            if arrived(s) or now - s.stateAt >= WALK_TIMEOUT then
                startRaise(s, now)
            end
        elseif state == 'raise' then
            local t = clamp((now - s.stateAt) / m.Pose.raiseDuration, 0.0, 1.0)
            setPhase(s, lerp(m.Pose.restPhase, m.Pose.holdPhase, easeInOut(t)))

            if t >= 1.0 and now - s.stateAt >= CAMERA_EASE + 50 then
                if mapScreen(s) then
                    startInput(s, now)
                else
                    IO.Warn('keypad: the device is not on screen')
                    startLower(s, 'failed', now)
                end
            end
        elseif state == 'input' then
            tickInput(s, now, dt)
        elseif state == 'verify' then
            tickVerify(s, now, dt)
        elseif state == 'accepted' then
            tickFinger(s, now, dt)

            if now - s.stateAt >= SUCCESS_HOLD then
                startLower(s, 'success', now)
            end
        elseif state == 'lower' then
            tickLower(s, now)
        end

        drawScreen(s, now)
        tickRemote(s, now)

        Wait(0)
    end
end

local function cleanup(s)
    if s.cleaned then
        return
    end

    s.cleaned = true

    if s.cam then
        if not s.camReleased then
            RenderScriptCams(false, false, 0, true, false)
        end

        SetCamActive(s.cam, false)
        DestroyCam(s.cam, false)
    end

    if s.clone and DoesEntityExist(s.clone) then
        DeleteEntity(s.clone)
    end

    stopRemote(s)

    if s.walking and not s.interrupted then
        ClearPedTasks(s.ped)
    end

    if s.freeDict then
        s.freeDict()
    end

    ui.SetHudHiddenBy(HUD_OWNER, false)

    if session == s then
        session = nil
    end

    if s.options.onClose then
        local ok, err = pcall(s.options.onClose, s.result or 'cancel')

        if not ok then
            IO.Warn(('keypad: onClose failed (%s)'):format(tostring(err)))
        end
    end
end

local function run(s)
    local ok, err = pcall(prepare, s)

    if ok then
        ui.SetHudHiddenBy(HUD_OWNER, true)
        ok, err = pcall(loop, s)
    end

    if not ok then
        IO.Error(('keypad: %s'):format(tostring(err)))
        s.result = 'failed'
    end

    cleanup(s)
end

function m.FindDevice(coords, radius)
    local best, bestDevice, bestDistance = nil, nil, math.huge

    for name, device in pairs(m.Devices) do
        local entity = GetClosestObjectOfType(coords.x, coords.y, coords.z, radius or SEARCH_RADIUS, GetHashKey(name), false, false, false)

        if entity ~= 0 then
            local distance = #(GetEntityCoords(entity) - coords)

            if distance < bestDistance then
                best, bestDevice, bestDistance = entity, device, distance
            end
        end
    end

    return best, bestDevice
end

function m.Open(options)
    if session or m.IsPanelOpen() or type(options) ~= 'table' or type(options.verify) ~= 'function' then
        return false
    end

    local entity = options.entity
    if not entity then
        return m.OpenPanel(options)
    end

    if not DoesEntityExist(entity) then
        return false
    end

    local device = m.DevicesByModel[GetEntityModel(entity) & 0xFFFFFFFF]
    if not device then
        return false
    end

    local player = CPlayer()
    if player.Dead or player.InVehicle then
        return false
    end

    local ped = player.Ped

    session = {
        options = options,
        entity = entity,
        device = device,
        ped = ped,
        minDigits = options.minDigits or 1,
        maxDigits = options.maxDigits or 6,
        code = '',
        state = 'prepare',
        health = GetEntityHealth(ped),
        armour = GetPedArmour(ped),
    }

    local s = session
    m:Thread(function()
        run(s)
    end)

    return true
end

function m.IsOpen()
    return session ~= nil or m.IsPanelOpen()
end

function m.Close()
    if session and session.state ~= 'prepare' then
        startLower(session, 'cancel', GetGameTimer())
    end

    m.ClosePanel()
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not session then
        return
    end

    RenderScriptCams(false, false, 0, true, false)
    shareTyping(nil)

    if session.clone and DoesEntityExist(session.clone) then
        DeleteEntity(session.clone)
    end
end)

local SETTLE_STILL <const> = 120
local SETTLE_FROM <const> = 0.008
local SETTLE_TO <const> = 0.003
local SETTLE_LIMIT <const> = 0.25
local SETTLE_RATE <const> = 10.0

local typists = {}
local holdingTypists = false

local function settleTypist(typist, ped, dt)
    local tip = fingertip(ped)

    if typist.entity == nil then
        typist.entity = m.FindDevice(tip, SEARCH_RADIUS) or false
    end

    local entity = typist.entity

    if not entity or not DoesEntityExist(entity) then
        return
    end

    local pose = m.Pose
    local device = m.DevicesByModel[GetEntityModel(entity) & 0xFFFFFFFF]
    local at = GetOffsetFromEntityGivenWorldCoords(entity, tip.x, tip.y, tip.z)
    local side = device.center.x + pose.watchHoverSide - at.x
    local depth = device.face - pose.watchHoverGap - at.y
    local off = math.sqrt(side * side + depth * depth)

    if off > SETTLE_LIMIT or off < (typist.settling and SETTLE_TO or SETTLE_FROM) then
        typist.settling = false
        return
    end

    typist.settling = true

    local k = 1.0 - math.exp(-dt * SETTLE_RATE)
    local move = GetOffsetFromEntityInWorldCoords(entity, side * k, depth * k, 0.0) - GetEntityCoords(entity)
    local coords = GetEntityCoords(ped)

    SetEntityCoordsNoOffset(ped, coords.x + move.x, coords.y + move.y, coords.z, false, false, false)
end

local function typistPhase(typist, now)
    local pose = m.Pose

    if typist.leftAt then
        local t = clamp((now - typist.leftAt) / pose.lowerDuration, 0.0, 1.0)
        return lerp(typist.leftPhase, pose.restPhase, easeInOut(t)), t >= 1.0
    end

    local raised = easeInOut(clamp((now - typist.since) / pose.raiseDuration, 0.0, 1.0))
    local depth = typist.press and pressDepth(typist.press, now)

    if not depth then
        typist.press = nil
        depth = 0.0
    end

    return lerp(pose.restPhase, lerp(pose.watchHoverPhase, pose.watchPressPhase, depth), raised), false
end

local function holdTypists()
    if holdingTypists then
        return
    end

    holdingTypists = true

    m:Thread(function()
        local pose = m.Pose

        while next(typists) do
            local now = GetGameTimer()
            local dt = GetFrameTime()

            for serverId, typist in pairs(typists) do
                local player = GetPlayerFromServerId(serverId)
                local ped = player ~= -1 and GetPlayerPed(player) or 0

                if ped == 0 then
                    typists[serverId] = nil
                elseif IsEntityPlayingAnim(ped, pose.dict, pose.clip, 3) then
                    typist.since = typist.since or now

                    local phase, over = typistPhase(typist, now)

                    SetEntityAnimSpeed(ped, pose.dict, pose.clip, 0.0)
                    SetEntityAnimCurrentTime(ped, pose.dict, pose.clip, phase)

                    if phase ~= typist.phase then
                        typist.phase = phase
                        typist.stillSince = now
                    elseif not typist.leftAt and now - typist.stillSince >= SETTLE_STILL then
                        settleTypist(typist, ped, dt)
                    end

                    if over then
                        typists[serverId] = nil
                    end
                elseif typist.leftAt then
                    typists[serverId] = nil
                else
                    typist.since = nil
                end
            end

            Wait(0)
        end

        holdingTypists = false
    end)
end

AddStateBagChangeHandler(STATE_TYPING, nil, function(bagName, _, value)
    local player = GetPlayerFromStateBagName(bagName)

    if player == 0 or player == PlayerId() then
        return
    end

    local serverId = GetPlayerServerId(player)
    local typist = typists[serverId]
    local now = GetGameTimer()

    if type(value) ~= 'number' then
        if typist and not typist.leftAt then
            typist.leftAt = now
            typist.leftPhase = typist.phase or m.Pose.restPhase
        end

        return
    end

    if not typist or typist.leftAt then
        typists[serverId] = { presses = value }
        holdTypists()
        return
    end

    if value > typist.presses then
        typist.press = { at = now }
    end

    typist.presses = value
end)
