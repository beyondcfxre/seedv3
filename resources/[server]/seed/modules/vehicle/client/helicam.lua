--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")

if not IS_GTA5 then
    return
end

local CFG = m:CFG()

local ui = Modules.Get("ui")

local rageMenu = Modules.Get("rage-menu")

RegisterFontFile("BarlowCondensed-SemiBold")
local TEXT_FONT <const> = 4

local FOV_MAX <const> = 80.0
local FOV_MIN <const> = 10.0
local ZOOM_SPEED <const> = 2.0
local ROT_SPEED <const> = 3.0
local PITCH_MIN <const> = -89.5
local PITCH_MAX <const> = 20.0
local START_PITCH <const> = -30.0

local PROBE_RANGE <const> = 600.0
local PROBE_INTERVAL <const> = 100
local PROBE_FLAGS <const> = 31
local INFO_INTERVAL <const> = 200
local LOCK_LOST_DELAY <const> = 1500
local LOCK_MAX_DISTANCE <const> = 1500.0

local SPOT_KEY <const> = 'helicamSpot'
local SPOT_SYNC_INTERVAL <const> = 350
local SPOT_ENTITY_TIMEOUT <const> = 5000
local SPOT_DISTANCE <const>, SPOT_BRIGHTNESS <const>, SPOT_HARDNESS <const>, SPOT_RADIUS <const>, SPOT_FALLOFF <const> = 350.0, 40.0, 0.6, 12.0, 1.0

local CONTROL_ROT_LOCK <const> = 45
local CONTROL_SPOT <const> = 74
local CONTROL_RAPPEL <const> = 154
local CONTROL_LOCK_TARGET <const> = 24
local CONTROL_VISION <const> = 25
local CONTROL_ZOOM_IN <const> = 241
local CONTROL_ZOOM_OUT <const> = 242

local DISABLED_CONTROLS <const> = { 24, 25, 68, 69, 70, 91, 92, 114, 257 }

local THERMAL_VISION <const> = not CHECK_SERVER(eServerType.HURRICANE)

local visionState = 0

local spotVehicle
local aimPitch, aimHeading
local sentPitch, sentHeading
local nextSpotSync = 0

local function wrap180(angle)
    return (angle + 180.0) % 360.0 - 180.0
end

local function round1(value)
    return math.floor(value * 10.0 + 0.5) / 10.0
end

local function changeVision()
    if visionState == 0 then
        SetNightvision(true)
        SetSeethrough(false)
        visionState = 1
        return
    end

    if visionState == 1 and THERMAL_VISION then
        SetNightvision(false)
        SetSeethrough(true)
        visionState = 2
        return
    end

    SetNightvision(false)
    SetSeethrough(false)
    visionState = 0
end

local function hideHudElementsThisFrame()
    HideHelpTextThisFrame()
    HideHudAndRadarThisFrame()
    HideHudComponentThisFrame(19)
    HideHudComponentThisFrame(1)
    HideHudComponentThisFrame(2)
    HideHudComponentThisFrame(3)
    HideHudComponentThisFrame(4)
    HideHudComponentThisFrame(13)
    HideHudComponentThisFrame(11)
    HideHudComponentThisFrame(12)
    HideHudComponentThisFrame(15)
    HideHudComponentThisFrame(18)
end

local function aimOf(forward)
    return math.deg(math.asin(math.max(-1.0, math.min(1.0, forward.z)))), math.deg(math.atan(-forward.x, forward.y)) % 360.0
end

local function getLockable(entity, helicopter)
    if entity == 0 then
        return nil
    end

    if IsEntityAPed(entity) and IsPedInAnyVehicle(entity, false) then
        entity = GetVehiclePedIsIn(entity, false)
    end

    if entity == helicopter or not (IsEntityAVehicle(entity) or IsEntityAPed(entity)) then
        return nil
    end

    return entity
end

local spots = {}
local drawingSpots = false

local function currentAim(spot, now)
    local t = math.min((now - spot.at) / SPOT_SYNC_INTERVAL, 1.0)

    return spot.fromP + (spot.toP - spot.fromP) * t, spot.fromH + wrap180(spot.toH - spot.fromH) * t
end

local function drawSpots()
    if drawingSpots then
        return
    end

    drawingSpots = true

    m:Thread(function()
        while next(spots) do
            local now = GetGameTimer()

            for bagName, spot in pairs(spots) do
                local vehicle = GetEntityFromStateBagName(bagName)

                if vehicle == 0 or not DoesEntityExist(vehicle) then
                    if now - spot.seen > SPOT_ENTITY_TIMEOUT then
                        spots[bagName] = nil
                    end
                else
                    spot.seen = now

                    if not IsVehicleSeatFree(vehicle, -1) then
                        local pitch, heading
                        if vehicle == spotVehicle and aimPitch then
                            pitch, heading = aimPitch, aimHeading
                        else
                            pitch, heading = currentAim(spot, now)
                        end

                        local origin = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, 1.5, -1.3)
                        local p, h = math.rad(pitch), math.rad(heading)
                        local cosPitch = math.cos(p)

                        DrawSpotLight(origin.x, origin.y, origin.z, -math.sin(h) * cosPitch, math.cos(h) * cosPitch, math.sin(p),
                            255, 255, 255, SPOT_DISTANCE, SPOT_BRIGHTNESS, SPOT_HARDNESS, SPOT_RADIUS, SPOT_FALLOFF)
                    end
                end
            end

            Wait(0)
        end

        drawingSpots = false
    end)
end

AddStateBagChangeHandler(SPOT_KEY, nil, function(bagName, _, value)
    if type(value) ~= 'table' then
        spots[bagName] = nil
        return
    end

    local now = GetGameTimer()
    local previous = spots[bagName]
    local fromP, fromH = value.p, value.y

    if previous then
        fromP, fromH = currentAim(previous, now)
    end

    spots[bagName] = { fromP = fromP, fromH = fromH, toP = value.p, toH = value.y, at = now, seen = now }
    drawSpots()
end)

local function publishSpot(vehicle)
    local pitch, heading = round1(aimPitch), round1(aimHeading)

    nextSpotSync = GetGameTimer() + SPOT_SYNC_INTERVAL

    if pitch == sentPitch and heading == sentHeading then
        return
    end

    sentPitch, sentHeading = pitch, heading
    Entity(vehicle).state:set(SPOT_KEY, { p = pitch, y = heading }, true)
end

local function releaseSpot()
    aimPitch, aimHeading = nil, nil

    if not spotVehicle then
        return
    end

    if DoesEntityExist(spotVehicle) then
        Entity(spotVehicle).state:set(SPOT_KEY, nil, true)
    end

    spotVehicle = nil
end

local function tickSpot(vehicle)
    DisableControlAction(0, CONTROL_SPOT, true)
    if IsVehicleSearchlightOn(vehicle) then
        SetVehicleSearchlight(vehicle, false, false)
    end

    if not CPlayer().IsDriver then
        releaseSpot()
        return
    end

    local rot = GetFinalRenderedCamRot(2)
    aimPitch, aimHeading = rot.x, rot.z % 360.0

    local isOn = Entity(vehicle).state[SPOT_KEY] ~= nil

    if IsDisabledControlJustPressed(0, CONTROL_SPOT) then
        PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
        isOn = not isOn

        if isOn then
            sentPitch, nextSpotSync = nil, 0
        else
            Entity(vehicle).state:set(SPOT_KEY, nil, true)
        end
    end

    spotVehicle = isOn and vehicle or nil

    if isOn and GetGameTimer() >= nextSpotSync then
        publishSpot(vehicle)
    end
end

local TEXT_SCALE <const> = 0.93
local SMALL_SCALE <const> = 0.72
local ROW <const> = 50
local GROUP_GAP <const> = 34
local CARDINALS <const> = { [0] = 'N', [90] = 'E', [180] = 'S', [270] = 'W' }

local RETICLE_HALF <const> = 164
local GAUGE_X <const> = RETICLE_HALF + 34

local TAPE_Y <const> = 361
local TAPE_WIDTH <const> = 341
local TAPE_SPAN <const> = 60.0
local TAPE_STEP <const> = 2

local LEFT_LABEL_X <const>, LEFT_VALUE_X <const> = -599, -431
local RIGHT_LABEL_X <const>, RIGHT_VALUE_X <const> = 433, 601

local HUD_SCALE <const> = 0.5
local MIN_SIZE <const> = 2.0 / HUD_SCALE

local screenRatio = 16.0 / 9.0

local function nx(pixels)
    return pixels * HUD_SCALE / (1080.0 * screenRatio)
end

local function ny(pixels)
    return pixels * HUD_SCALE / 1080.0
end

local function rect(x, y, w, h, alpha)
    DrawRect(0.5 + nx(x), 0.5 + ny(y), nx(math.max(w, MIN_SIZE)), ny(math.max(h, MIN_SIZE)), 255, 255, 255, alpha or 255)
end

local function text(str, x, y, align, scale)
    scale = (scale or TEXT_SCALE) * HUD_SCALE

    SetTextFont(TEXT_FONT)
    SetTextScale(0.0, scale)
    SetTextColour(255, 255, 255, 255)
    SetTextDropshadow(2, 0, 0, 0, 220)
    SetTextDropShadow()

    local screenX = 0.5 + nx(x)
    local top = 0.5 + ny(y) - GetRenderedCharacterHeight(scale, TEXT_FONT) * 0.55

    if align == 'right' then
        SetTextRightJustify(true)
        SetTextWrap(0.0, screenX)
        screenX = 0.0
    elseif align == 'center' then
        SetTextCentre(true)
    end

    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(str)
    EndTextCommandDisplayText(screenX, top)
end

local function triangle(x, y, size, up)
    local steps = 8

    for i = 0, steps - 1 do
        local along = (i + 0.5) / steps * size
        local across = (i + 0.5) / steps * size * 1.1

        if up then
            rect(x, y + along, across, size / steps)
        else
            rect(x + along, y, size / steps, across)
        end
    end
end

local function onOff(value)
    return value and 'ON' or 'OFF'
end

local SIGNS <const> = { -1, 1 }
local BRACKETS <const> = { { 0, 70 }, { 52, 40 } }

local function drawReticle(pitch)
    for _, sx in ipairs(SIGNS) do
        for _, sy in ipairs(SIGNS) do
            for _, bracket in ipairs(BRACKETS) do
                local cx, cy = sx * (RETICLE_HALF - bracket[1]), sy * (RETICLE_HALF - bracket[1])
                local arm = bracket[2]

                rect(cx - sx * arm / 2, cy, arm, 3)
                rect(cx, cy - sy * arm / 2, 3, arm)
            end
        end
    end

    rect(0, 0, 40, 3)
    rect(0, 0, 3, 40)

    rect(GAUGE_X, 0, 3, RETICLE_HALF * 2)
    rect(GAUGE_X + 9, -RETICLE_HALF, 19, 3)
    rect(GAUGE_X + 9, RETICLE_HALF, 19, 3)

    local percent = math.max(0.0, math.min(1.0, (PITCH_MAX - pitch) / (PITCH_MAX - PITCH_MIN)))
    triangle(GAUGE_X + 14, -RETICLE_HALF + percent * RETICLE_HALF * 2, 34, false)
end

local function drawTape(bearing)
    local base = math.floor(bearing / TAPE_STEP + 0.5) * TAPE_STEP

    for i = -TAPE_SPAN / 2 / TAPE_STEP, TAPE_SPAN / 2 / TAPE_STEP do
        local value = base + i * TAPE_STEP
        local degrees = math.floor(value) % 360
        local major = degrees % 10 == 0
        local x = (value - bearing) / TAPE_SPAN * TAPE_WIDTH

        rect(x, TAPE_Y, major and 3 or 2, major and 44 or 26)

        if CARDINALS[degrees] then
            text(CARDINALS[degrees], x, TAPE_Y - 48, 'center', SMALL_SCALE)
        end
    end

    triangle(0, TAPE_Y + 36, 26, true)
end

local function drawHud(v, info)
    screenRatio = GetAspectRatio(false)

    local y = -143

    local function leftRow(label, value)
        text(label, LEFT_LABEL_X, y, 'right')
        text(value, LEFT_VALUE_X, y, 'right')
        y = y + ROW
    end

    leftRow('NV', onOff(v.vision == 1))
    leftRow('THRML', onOff(v.vision == 2))
    leftRow('SPOT', onOff(v.spot))
    y = y + GROUP_GAP
    leftRow('TRGT', info.trgt)
    leftRow('ELV', info.elv)
    leftRow('SPD', info.spd)

    if v.locked then
        local width, height = LEFT_VALUE_X - (LEFT_LABEL_X - 163), 102
        local centerX, centerY = LEFT_VALUE_X - width / 2, y + 6 + height / 2

        DrawRect(0.5 + nx(centerX), 0.5 + ny(centerY), nx(width), ny(height), 0, 0, 0, 140)
        rect(centerX, centerY - height / 2, width, 3)
        rect(centerX, centerY + height / 2, width, 3)
        rect(centerX - width / 2, centerY, 3, height)
        rect(centerX + width / 2, centerY, 3, height)
        text('LOCKED', centerX, centerY, 'center')
    end

    local function rightRow(label, value, rowY)
        text(label, RIGHT_LABEL_X, rowY)
        text(value, RIGHT_VALUE_X, rowY)
    end

    rightRow('PITCH', ('%d°'):format(math.floor(v.pitch + 0.5)), -141)
    rightRow('YAW', ('%d°'):format(math.floor(v.yaw + 0.5)), -91)
    rightRow('ALT', info.alt, -7)
    rightRow('GRND', info.grnd, 43)
    text(info.street, RIGHT_LABEL_X, 126)
    text('Area: ' .. info.area, RIGHT_LABEL_X, 176)

    drawReticle(v.pitch)
    drawTape(v.bearing)
end

local function feet(meters)
    return ('%d ft'):format(math.floor(meters * 3.28084 + 0.5))
end

local function runCamera(vehicle, canVision)
    local player = CPlayer()
    local fov = (FOV_MAX + FOV_MIN) * 0.5
    local pitch, yaw = START_PITCH, GetEntityHeading(vehicle)
    local relYaw = 0.0
    local rotLocked = false
    local locked
    local probe, hovered, hitCoords
    local lostSince
    local nextProbe, nextInfo = 0, 0
    local view = { vision = 0, spot = false, locked = false, pitch = 0.0, bearing = 0.0, yaw = 0.0 }

    local buttons = rageMenu.InstructionalButton.New()
    buttons:Add(i18n("vehicle_helicam_aim"), 1)
    buttons:Add(i18n("zoom"), CONTROL_ZOOM_IN)
    buttons:Add(i18n("vehicle_helicam_lock_target"), CONTROL_LOCK_TARGET)
    if canVision then
        buttons:Add(i18n("vision"), CONTROL_VISION)
    end
    buttons:Add(i18n("vehicle_helicam_lock_rotation"), CONTROL_ROT_LOCK)
    if player.IsDriver then
        buttons:Add(i18n("spotlight"), CONTROL_SPOT)
    end
    buttons:Add(i18n("vehicle_helicam_exit"), 'context_primary')
    buttons:Refresh()
    buttons:Visible(true)
    local info = { trgt = '---', elv = '---', spd = '---', alt = '', grnd = '', street = '', area = '' }

    SetTimecycleModifier("heliGunCam")
    SetTimecycleModifierStrength(0.3)

    local cam = GAME.CreateCam("DEFAULT_SCRIPTED_FLY_CAMERA", true)

    AttachCamToEntity(cam, vehicle, 0.0, 0.0, -1.5, true)
    SetCamRot(cam, pitch, 0.0, yaw, rageE.EulerRotOrder.YXZ)
    SetCamFov(cam, fov)
    RenderScriptCams(true, false, 0, true, false)

    ui.ChangeRoleplayHudVisibility(false)

    local function refreshInfo()
        local coords = GetEntityCoords(vehicle)
        local targetEntity = locked or hovered
        local targetCoords = locked and GetEntityCoords(locked) or hitCoords

        if targetCoords then
            info.trgt = feet(#(targetCoords - GetCamCoord(cam)))
            info.elv = feet(targetCoords.z)
            info.spd = ('%d MPH'):format(math.floor((targetEntity and GetEntitySpeed(targetEntity) or 0.0) * 2.23694 + 0.5))
        else
            info.trgt, info.elv, info.spd = '---', '---', '---'
        end

        local streetHash, crossingHash = GAME.GetStreetNameAtCoord(coords)
        local street = GAME.GetStreetNameFromHashKey(streetHash)

        if crossingHash and crossingHash ~= 0 then
            street = ('%s - %s'):format(street, GAME.GetStreetNameFromHashKey(crossingHash))
        end

        info.street = street
        info.area = GAME.GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or ''
        info.alt = feet(coords.z)
        info.grnd = feet(GetEntityHeightAboveGround(vehicle))
    end

    local function unlock()
        StopCamPointing(cam)
        locked = nil
        PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
    end

    PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)

    Wait(0)

    local closeControl <const> = GAME.GetControl('context_primary')

    while not player.Dead and player.Vehicle == vehicle and GetEntityHeightAboveGround(vehicle) > 1.5 do
        if closeControl:JustPressed() then
            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
            break
        end

        for i = 1, #DISABLED_CONTROLS do
            DisableControlAction(0, DISABLED_CONTROLS[i], true)
        end

        hideHudElementsThisFrame()

        local now = GetGameTimer()
        local heading = GetEntityHeading(vehicle)
        local zoom = (fov - FOV_MIN) / (FOV_MAX - FOV_MIN)

        if canVision and IsDisabledControlJustPressed(0, CONTROL_VISION) then
            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
            changeVision()
        end

        if IsControlJustPressed(0, CONTROL_ROT_LOCK) then
            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
            rotLocked = not rotLocked
        end

        if IsDisabledControlJustPressed(0, CONTROL_LOCK_TARGET) then
            if locked then
                unlock()
            elseif hovered then
                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                locked, lostSince = hovered, nil
            end
        end

        if locked and not DoesEntityExist(locked) then
            unlock()
        end

        if locked then
            PointCamAtEntity(cam, locked, 0.0, 0.0, 0.0, true)

            local rot = GetCamRot(cam, rageE.EulerRotOrder.YXZ)
            pitch, yaw = rot.x, rot.z
        else
            if rotLocked then
                yaw = heading + relYaw
            end

            local axisX = GetDisabledControlNormal(0, 220)
            local axisY = GetDisabledControlNormal(0, 221)

            if axisX ~= 0.0 or axisY ~= 0.0 then
                local step = ROT_SPEED * (zoom + 0.1)

                yaw = yaw - axisX * step
                pitch = math.max(math.min(pitch - axisY * step, PITCH_MAX), PITCH_MIN)
            end

            SetCamRot(cam, pitch, 0.0, yaw, rageE.EulerRotOrder.YXZ)
        end

        relYaw = wrap180(yaw - heading)

        if IsControlJustPressed(0, CONTROL_ZOOM_IN) then
            fov = math.max(fov - ZOOM_SPEED, FOV_MIN)
        elseif IsControlJustPressed(0, CONTROL_ZOOM_OUT) then
            fov = math.min(fov + ZOOM_SPEED, FOV_MAX)
        end

        local currentFov = GetCamFov(cam)
        SetCamFov(cam, math.abs(fov - currentFov) < 0.1 and fov or currentFov + (fov - currentFov) * 0.05)

        local _, forward = GetCamMatrix(cam)
        local camPitch, camHeading = aimOf(forward)

        if probe then
            local status, hit, coords, _, entity = GetShapeTestResult(probe)

            if status ~= 1 then
                probe = nil

                if status == 2 and hit then
                    hitCoords, hovered = coords, getLockable(entity, vehicle)
                else
                    hitCoords, hovered = nil, nil
                end
            end
        elseif now >= nextProbe then
            nextProbe = now + PROBE_INTERVAL

            local from = GetCamCoord(cam)
            local to = from + forward * PROBE_RANGE

            probe = StartShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, PROBE_FLAGS, vehicle, 0)
        end

        tickSpot(vehicle)

        if now >= nextInfo then
            nextInfo = now + INFO_INTERVAL

            if locked then
                local seen = HasEntityClearLosToEntity(vehicle, locked, 17)
                    and #(GetEntityCoords(locked) - GetCamCoord(cam)) <= LOCK_MAX_DISTANCE

                if seen then
                    lostSince = nil
                else
                    lostSince = lostSince or now

                    if now - lostSince > LOCK_LOST_DELAY then
                        unlock()
                        lostSince = nil
                    end
                end
            end

            refreshInfo()
        end

        view.vision, view.locked = visionState, locked ~= nil
        view.spot = Entity(vehicle).state[SPOT_KEY] ~= nil
        view.pitch = camPitch
        view.bearing = (360.0 - camHeading) % 360.0
        view.yaw = wrap180(heading - camHeading)
        drawHud(view, info)
        buttons:Draw()

        Wait(0)
    end

    buttons:Destroy()
    visionState = 0
    ClearTimecycleModifier()
    RenderScriptCams(false, false, 0, true, false)
    GAME.DestroyCam(cam, false)
    SetNightvision(false)
    SetSeethrough(false)
    ui.ChangeRoleplayHudVisibility(true)
end

local worldEditorMod = Modules.Get("world-editor")

local helicamVehicles = {}

local CFG = m:CFG()

local function indexHelicamVehicles()
    table.wipe(helicamVehicles)

    for _, entry in ipairs(CFG.HelicamVehicles or {}) do
        helicamVehicles[GetHashKey(entry.model)] = entry
    end
end

m:On("settingsInit", indexHelicamVehicles)
m:On("settingsChanged", function(changed)
    if worldEditorMod.HasSettingChanged(changed, "HelicamVehicles") then
        indexHelicamVehicles()
    end
end)

m:OnStart(function()
    local openControl <const> = GAME.GetControl('context_primary')

    m:Thread(function()
        while true do
            local player = CPlayer()
            local vehicle = player.InVehicle and player.Vehicle
            local helicopter = vehicle and helicamVehicles[GetEntityModel(vehicle)]

            if not helicopter then
                releaseSpot()
                Wait(500)
            else
                local openPressed <const> = openControl:JustPressed()

                if GetEntityHeightAboveGround(vehicle) > 1.5 then
                    if openPressed then
                        runCamera(vehicle, helicopter.vision == true)
                    end

                    if IsControlJustPressed(0, CONTROL_RAPPEL) then
                        local playerPed = player.Ped

                        if GetPedInVehicleSeat(vehicle, 1) == playerPed or GetPedInVehicleSeat(vehicle, 2) == playerPed then
                            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                            TaskRappelFromHeli(playerPed, 10.0)
                        else
                            GAME.Notification(i18n("vehicle_helicam_rappel_seat"))
                            PlaySoundFrontend(-1, "5_Second_Timer", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", false)
                        end
                    end
                end

                tickSpot(vehicle)

                Wait(0)
            end
        end
    end)
end)
