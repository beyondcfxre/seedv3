--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    return
end

local m = iAm('introduction')

local audio = Modules.Get('audio')

local LANDING_SOUND_ID <const> = 'introduction:planeLanding'
local LANDING_SOUND_TOUCHDOWN_S <const> = 1.1
local FRAMED_WIDTH <const> = 0.6

local ARRIVAL_MS <const> = 4000
local PASSENGER_WALK_MS <const> = 2500

local APPROACH_PITCH <const> = 2.5
local FLARE_PITCH <const> = 5.5

local ENGINE_SPIN_UP_MS <const> = 2500
local GROUND_TIMEOUT_MS <const> = 5000
local LOAD_VIEW_TIMEOUT_MS <const> = 8000
local HIGH_DETAIL_TIMEOUT_MS <const> = 1000
local LOD_MULTIPLIER <const> = 30.0

local function newFlightPath(runway, approach)
    local direction <const> = m.HeadingToDirection(runway.heading)
    local touchdown <const> = runway.touchdown

    local flareLength <const> = approach.speed * 2.0
    local slope <const> = approach.height / (approach.distance - flareLength * 0.5)

    local touchdownSpeed <const> = approach.speed
    local braking <const> = touchdownSpeed * touchdownSpeed / (2.0 * (runway.stop - touchdown))

    local path = {
        direction = direction,
        right = m.RightOf(direction),
        start = touchdown - approach.distance,
        touchdown = touchdown,
        stop = runway.stop
    }

    function path.Height(s)
        local remaining = touchdown - s

        if remaining <= 0.0 then
            return 0.0
        elseif remaining < flareLength then
            return slope * remaining * remaining / (2.0 * flareLength)
        end

        return slope * (remaining - flareLength * 0.5)
    end

    function path.Speed(s)
        if s < touchdown then
            return approach.speed
        end

        local squared = touchdownSpeed * touchdownSpeed - 2.0 * braking * (s - touchdown)
        return math.max(math.sqrt(math.max(squared, 0.0)), approach.rollSpeed or 0.8)
    end

    function path.Pitch(s)
        local remaining = touchdown - s

        if remaining >= flareLength then
            return APPROACH_PITCH
        elseif remaining > 0.0 then
            return APPROACH_PITCH + (FLARE_PITCH - APPROACH_PITCH) * (1.0 - remaining / flareLength)
        end

        return FLARE_PITCH * math.max(0.0, 1.0 - (s - touchdown) / (approach.speed * 2.0))
    end

    function path.AxisPoint(s)
        return runway.origin + direction * s
    end

    return path
end

local function spawnLocalPed(cinematic, model, coords, heading)
    return cinematic:Track(GAME.SpawnPed(model, coords, heading, false, true))
end

local function waitForGround(coords, fallbackZ)
    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)

    local groundZ = nil

    m.WaitUntil(function()
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)

        local found, z = GetGroundZFor_3dCoord(coords.x, coords.y, fallbackZ + 50.0, false)
        groundZ = found and z or nil

        return groundZ ~= nil
    end, GROUND_TIMEOUT_MS)

    return groundZ or fallbackZ
end

local function firstAvailableModel(models)
    for i = 1, #models do
        if IsModelInCdimage(GetHashKey(models[i])) then
            return models[i]
        end
    end

    return models[#models]
end

local function playLandingSound()
    local cayoPerico = Modules.Get('cayo-perico')
    if not audio or not cayoPerico then
        return nil
    end

    local url <const> = ('%s/client/sounds/plane-landing.ogg'):format(cayoPerico:GetCfxNuiPath())
    return audio.PlaySound(LANDING_SOUND_ID, url, E.SoundTypes.EFFECT, nil, { volume = 0.6, loop = false, rate = 1.0 })
end

function m.PlayPlaneScene(cinematic, scene, spawn)
    local playerPed <const> = CPlayer().Ped
    local voiceEndMs <const> = m.VoiceEndMs(scene)
    local runway <const> = scene.runway
    local path <const> = newFlightPath(runway, scene.approach)

    local waitCoords <const> = scene.arrival and scene.arrival.from or spawn
    GAME.Teleport(playerPed, waitCoords.xyz, { heading = waitCoords.w })
    FreezeEntityPosition(playerPed, true)
    SetEntityVisible(playerPed, false, false)

    local modelHash <const> = GetHashKey(scene.model)
    local freeModel = GAME.RequestModel(modelHash)
    local dimMin, dimMax = GetModelDimensions(modelHash)
    local size <const> = dimMax - dimMin

    local endCamera <const> = path.AxisPoint(path.stop + math.max(60.0, size.y * 2.0)) + path.right * (runway.cameraSide * 3.0)
    local lookDownRunway <const> = -path.direction

    cinematic:Shot({
        coords = vec3(endCamera.x, endCamera.y, runway.origin.z + 1.4),
        rot = vec3(0.0, 0.0, m.DirectionToHeading(lookDownRunway)),
        fov = 50.0
    })

    local touchdownPoint = path.AxisPoint(path.touchdown)
    m.WaitForIsland(touchdownPoint)
    local groundZ <const> = waitForGround(touchdownPoint, runway.origin.z)
    local endCameraCoords <const> = vec3(endCamera.x, endCamera.y, groundZ + 1.4)

    local plane = cinematic:Track(GAME.SpawnVehicle(modelHash, vec3(touchdownPoint.x, touchdownPoint.y, groundZ - dimMin.z + 0.2), runway.heading, false, true))
    freeModel()

    local onGround <const> = SetVehicleOnGroundProperly(plane)
    Wait(100)

    local wheelsBelow <const> = onGround and GetEntityCoords(plane).z - groundZ or -dimMin.z
    local groundPitch <const> = onGround and GetEntityRotation(plane, 2).x or 0.0

    SetEntityInvincible(plane, true)
    SetEntityCollision(plane, false, false)
    SetVehicleGravity(plane, false)
    ControlLandingGear(plane, 2)

    SetVehicleLodMultiplier(plane, LOD_MULTIPLIER)
    RequestVehicleHighDetailModel(plane)

    local startPoint = path.AxisPoint(path.start)
    SetEntityCoordsNoOffset(plane, startPoint.x, startPoint.y, groundZ + scene.approach.height + wheelsBelow, false, false, false)

    SetVehicleEngineOn(plane, true, true, false)
    if scene.propellers then
        SetHeliBladesFullSpeed(plane)
    end

    if scene.pilotModel then
        local pilot = spawnLocalPed(cinematic, firstAvailableModel({ scene.pilotModel, 's_m_m_pilot_02' }), startPoint, runway.heading)
        SetPedIntoVehicle(pilot, plane, -1)
        SetBlockingOfNonTemporaryEvents(pilot, true)
        SetPedLodMultiplier(pilot, LOD_MULTIPLIER)
    end

    local passenger = nil
    if scene.playerOnBoard then
        passenger = cinematic:Track(ClonePed(playerPed, false, false, true))
        SetEntityVisible(passenger, true, false)
        SetPedIntoVehicle(passenger, plane, 0)
        SetBlockingOfNonTemporaryEvents(passenger, true)
        SetPedLodMultiplier(passenger, LOD_MULTIPLIER)
    end

    local engineStart = GetGameTimer()

    local s = path.start
    local flying = true
    local rolling = false

    local function flyFrame()
        local frameTime = GetFrameTime()
        local speed = path.Speed(s)
        local height = path.Height(s)

        s = math.min(s + speed * frameTime, path.stop)

        local point = path.AxisPoint(s)
        local climb = frameTime > 0.0 and (path.Height(s) - height) / frameTime or 0.0

        SetEntityCoordsNoOffset(plane, point.x, point.y, groundZ + path.Height(s) + wheelsBelow, false, false, false)
        SetEntityRotation(plane, groundPitch + path.Pitch(s), 0.0, runway.heading, 2, true)

        local velocity = path.direction * speed
        SetEntityVelocity(plane, velocity.x, velocity.y, climb)
    end

    local function rollFrame()
        local offset = GetEntityCoords(plane) - runway.origin
        s = offset.x * path.direction.x + offset.y * path.direction.y

        local pitch = path.Pitch(s)
        if pitch > 0.0 then
            SetEntityRotation(plane, groundPitch + pitch, 0.0, runway.heading, 2, true)
        else
            SetEntityHeading(plane, runway.heading)
        end

        local speed = (s < path.stop or scene.approach.rollSpeed) and path.Speed(s) or 0.0
        local velocity = path.direction * speed
        SetEntityVelocity(plane, velocity.x, velocity.y, math.min(GetEntityVelocity(plane).z, 0.0))
    end

    local APPROACH_RPM <const>, TAXI_RPM <const> = 0.8, 0.25

    local function engineRpm()
        if not rolling then
            return APPROACH_RPM
        end

        local brakingFor = math.max(path.stop - path.touchdown, 1.0)
        local progress = math.min(math.max((s - path.touchdown) / brakingFor, 0.0), 1.0)
        return APPROACH_RPM + (TAXI_RPM - APPROACH_RPM) * progress
    end

    local spinningUp = true

    m:Thread(function()
        while spinningUp and DoesEntityExist(plane) do
            if scene.propellers then
                SetVehicleCurrentRpm(plane, APPROACH_RPM)
            end

            Wait(0)
        end
    end)

    m.LoadView(endCameraCoords, lookDownRunway, LOAD_VIEW_TIMEOUT_MS)
    m.WaitUntil(function()
        RequestVehicleHighDetailModel(plane)
        return IsVehicleHighDetail(plane)
    end, HIGH_DETAIL_TIMEOUT_MS)
    m.WaitUntil(function() return GetGameTimer() - engineStart > ENGINE_SPIN_UP_MS end, ENGINE_SPIN_UP_MS)

    spinningUp = false

    m:Thread(function()
        while flying and DoesEntityExist(plane) do
            if not rolling and s >= path.touchdown then
                rolling = true
                SetEntityCollision(plane, true, true)
                SetVehicleGravity(plane, true)
            end

            if rolling then
                rollFrame()
            else
                flyFrame()
            end

            if scene.propellers then
                SetVehicleCurrentRpm(plane, engineRpm())
            end

            Wait(0)
        end
    end)

    local landingSound = nil
    m:Thread(function()
        local soundAt <const> = path.touchdown - scene.approach.speed * LANDING_SOUND_TOUCHDOWN_S
        if m.WaitUntil(function() return s >= soundAt or not flying end, 30000) and flying then
            landingSound = playLandingSound()
        end
    end)

    local span <const> = math.max(size.x, size.y)
    local aspect <const> = GetAspectRatio(false)

    local function framingFov()
        local distance = math.max(#(GetEntityCoords(plane) - endCameraCoords), 1.0)
        local halfWidth = math.atan(span * 0.5 / FRAMED_WIDTH, distance)
        local halfHeight = math.atan(math.tan(halfWidth) / aspect)
        return math.max(3.0, math.min(math.deg(2.0 * halfHeight), 60.0))
    end

    local headOnCam = cinematic:Shot({
        coords = endCameraCoords,
        lookAtEntity = plane,
        lookOffset = vec3(0.0, 0.0, -wheelsBelow * 0.3),
        fov = framingFov(),
        shake = 0.1
    })
    cinematic:Bars(scene.caption)
    cinematic:FadeIn(1500)

    m:Thread(function()
        while cinematic.cam == headOnCam and DoesEntityExist(plane) do
            SetCamFov(headOnCam, framingFov())
            Wait(0)
        end
    end)

    m.WaitUntil(function() return s >= path.touchdown end, 30000)
    cinematic:Bars()

    if not scene.playerOnBoard then
        m.WaitUntil(function() return s >= path.touchdown + scene.approach.speed * 1.5 end, 25000)

        cinematic:Shot({
            attachTo = plane,
            offset = vec3(runway.cameraSide * math.max(size.x * 0.5 + 6.0, size.y * 0.9), size.y * 0.3, 2.5 - wheelsBelow),
            lookAtEntity = plane,
            lookOffset = vec3(0.0, -size.y * 0.1, 0.0),
            fov = 45.0,
            shake = 0.15
        })

        Wait(2500)
        cinematic:WaitUntilElapsed(voiceEndMs)
        cinematic:FadeOut(1000)

        flying = false
        SetEntityVelocity(plane, 0.0, 0.0, 0.0)
    else
        m.WaitUntil(function() return s >= path.stop - 0.5 or (rolling and GetEntitySpeed(plane) < 0.3) end, 30000)

        flying = false
        SetEntityVelocity(plane, 0.0, 0.0, 0.0)
        SetVehicleEngineOn(plane, false, false, false)

        local parkedCoords = GetEntityCoords(plane)

        local function around(side, along, height)
            local point = parkedCoords + path.right * side + path.direction * along
            return vec3(point.x, point.y, groundZ + height)
        end

        Wait(300)

        cinematic:Shot({
            coords = around(12.0, 7.0, 2.0),
            lookAtEntity = plane,
            lookOffset = vec3(2.5, -1.0, 0.0),
            fov = 50.0,
            blendMs = 2500
        })

        Wait(500)
        cinematic:WaitUntilElapsed(voiceEndMs)
        SetVehicleDoorOpen(plane, 1, false, false)
        Wait(400)

        TaskLeaveVehicle(passenger, plane, 0)
        m.WaitUntil(function() return not IsPedInVehicle(passenger, plane, false) end, 5000)

        local offWing = around(5.0, -3.0, 0.0)
        local walkTo = around(10.0, -1.0, 0.0)

        m.WalkTo(passenger, vec4(offWing.x, offWing.y, offWing.z, m.DirectionToHeading(m.FlatDirection(offWing, walkTo))), 3000)

        cinematic:Shot({
            coords = around(12.0, 7.0, 2.0),
            lookAtEntity = passenger,
            lookOffset = vec3(0.0, 0.0, 0.3),
            fov = 45.0,
            blendMs = 1800
        })

        TaskGoStraightToCoord(passenger, walkTo.x, walkTo.y, walkTo.z, 1.0, -1, m.DirectionToHeading(m.FlatDirection(offWing, walkTo)), 0.0)

        Wait(PASSENGER_WALK_MS)
        cinematic:FadeOut(1200)
    end

    if landingSound and audio.soundsById[LANDING_SOUND_ID] == landingSound then
        landingSound:Destroy()
    end

    if scene.arrival then
        local from <const>, to <const> = scene.arrival.from, scene.arrival.to

        cinematic:LoadArea(to.xyz, 60.0)

        GAME.Teleport(playerPed, from.xyz, { heading = from.w })
        SetEntityVisible(playerPed, true, false)
        FreezeEntityPosition(playerPed, false)

        local forward = m.HeadingToDirection(to.w)
        local camera = to.xyz + forward * 6.5 + m.RightOf(forward) * 1.8

        cinematic:Shot({
            coords = vec3(camera.x, camera.y, to.z + 0.7),
            lookAtEntity = playerPed,
            lookOffset = vec3(0.0, 0.0, 0.3),
            fov = 45.0
        })
        cinematic:FadeIn(1200)

        TaskGoStraightToCoord(playerPed, to.x, to.y, to.z, 1.0, -1, to.w, 0.0)

        Wait(ARRIVAL_MS)
        cinematic:FadeOut(1000)
    end

    SetEntityVisible(playerPed, true, false)
end
