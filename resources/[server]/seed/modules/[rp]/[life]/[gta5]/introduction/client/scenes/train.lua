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

local MIN_SPEED <const> = 0.6
local MAX_SPEED <const> = 25.0

local LEAD_DISTANCE <const> = 100.0

local MIN_STOP_AT_MS <const> = 10000

local EXIT_MS <const> = 6000

local INTERIOR_AT <const> = 0.35
local PLATFORM_AT <const> = 0.7

local STANDING_ABOVE_SEAT <const> = 0.55

local WAITING_DICT <const> = 'amb@world_human_stand_impatient@male@no_sign@base'
local WAITING_ANIM <const> = 'base'

local METRO_CONFIG_BY_BUILD <const> = {
    [2372] = 25,
    [2545] = 25,
    [2612] = 25,
    [2699] = 25,
    [2802] = 26,
    [2944] = 26,
    [3095] = 27,
    [3258] = 27,
    [3407] = 28,
    [3570] = 28,
    [3717] = 28,
    [3751] = 28,
    [3788] = 28,
    [3889] = 28
}

local function metroConfig()
    return METRO_CONFIG_BY_BUILD[GAME.GetGameBuildNumber()] or 26
end

local function metroSeat(carriage, bone)
    local index = GetEntityBoneIndexByName(carriage, bone)
    if index == -1 then
        return nil
    end

    local world = GetWorldPositionOfEntityBone(carriage, index)

    return {
        offset = GetOffsetFromEntityGivenWorldCoords(carriage, world.x, world.y, world.z),
        facing = 0.0,
        sit = function(ped, car)
            AttachEntityToEntity(ped, car, index, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
            TaskStartScenarioInPlace(ped, ped == PlayerPedId() and 'PROP_HUMAN_SEAT_CHAIR_MP_PLAYER' or 'PROP_HUMAN_SEAT_CHAIR', 0, false)
        end
    }
end

local METRO <const> = {
    models = { `metrotrain` },
    firstModel = `metrotrain`,
    config = metroConfig,
    coach = 0,
    seats = function(carriage)
        return { metroSeat(carriage, 'seat_pside_f') }
    end,
    seat = metroSeat,
    door = function() return { y = 3.55, inside = 0.7, outside = 2.4 } end,
    interiorCamera = function(seat)
        local s = seat.offset
        return vec3(s.x * 0.1, s.y + (s.y > 0.0 and -2.2 or 2.2), s.z + 0.75)
    end,
    driverModel = `s_m_m_lsmetro_01`,
    passengers = {
        { model = `a_m_m_indian_01`, carriage = 0, seat = 'seat_dside_r' },
        { model = `a_f_y_hipster_02`, carriage = 0, seat = 'seat_dside_f' },
        { model = `a_m_m_paparazzi_01`, carriage = 1, seat = 'seat_pside_r' },
        { model = `a_m_m_prolhost_01`, carriage = 1, seat = 'seat_dside_r' },
        { model = `a_f_m_bevhills_02`, carriage = 1, seat = 'seat_pside_f' }
    }
}

local POLAR_LIT_MODELS <const> = { [`scab`] = true, [`rest`] = true }

local POLAR_SMOKE <const> = { asset = 'core', name = 'ent_amb_smoke_foundry', offset = vec3(0.02, 0.6, 4.3), scale = 2.0 }

local POLAR_LAMP_Y <const> = { -8.434996, -4.058472, 0.31805134, 4.694575, 9.071098 }
local POLAR_LAMP_X <const> = -0.21318968
local POLAR_LAMP_Z <const> = 3.475968
local POLAR_LAMP_RANGE <const> = 3.7

local POLAR_DOOR_MODEL <const> = `prompt_trainscript_slidingdoor1`
local POLAR_DOORS <const> = {
    [1] = vec3(0.464667, 9.53, 1.323326),
    [-1] = vec3(0.464188, -9.71, 1.322113)
}
local POLAR_DOOR_SLIDE <const> = 0.88
local POLAR_DOOR_MS <const> = 900

local POLAR_SEATS <const> = {
    vec4(-1.07, 6.13, 1.88, 0.0), vec4(-1.07, 8.44, 1.88, 180.0), vec4(1.07, 8.3, 1.88, 180.0),
    vec4(1.07, 6.27, 1.88, 0.0), vec4(1.07, 4.84, 1.88, 180.0), vec4(-1.07, 5.05, 1.88, 180.0),
    vec4(-1.07, 2.7, 1.88, 0.0), vec4(1.07, 2.76, 1.88, 0.0), vec4(1.07, 1.34, 1.88, 180.0),
    vec4(-1.07, 1.48, 1.88, 180.0), vec4(1.07, -1.46, 1.88, 0.0), vec4(-1.07, -1.36, 1.88, 180.0),
    vec4(1.07, -3.52, 1.88, 0.0), vec4(-1.07, -3.7, 1.88, 0.0), vec4(1.07, -5.01, 1.88, 180.0),
    vec4(-1.07, -4.8, 1.88, 180.0), vec4(1.07, -7.06, 1.88, 0.0), vec4(-1.07, -7.22, 1.88, 0.0)
}
local POLAR_PLAYER_SEATS <const> = { 2, 3, 17, 18 }

local POLAR_SIT_DICT <const> = 'timetable@ron@ig_5_p3'
local POLAR_SIT_ANIM <const> = 'ig_5_p3_base'
local POLAR_SIT_OFFSET <const> = vec3(0.0, 0.5, 0.47)

local polarDoors = {}

local function polarSeat(_, index)
    local seat = POLAR_SEATS[index]
    if not seat then
        return nil
    end

    local facing = seat.w == 180.0 and -1.0 or 1.0

    return {
        offset = seat.xyz,
        facing = facing,
        sit = function(ped, car)
            local offset = seat.xyz + vec3(POLAR_SIT_OFFSET.x, POLAR_SIT_OFFSET.y * facing, POLAR_SIT_OFFSET.z)

            ClearPedTasksImmediately(ped)
            AttachEntityToEntity(ped, car, -1, offset.x, offset.y, offset.z, 0.0, 0.0, seat.w, true, true, true, false, 2, true)

            GAME.RequestAnimDict(POLAR_SIT_DICT)
            TaskPlayAnim(ped, POLAR_SIT_DICT, POLAR_SIT_ANIM, 8.0, -8.0, -1, 1, 0.0, false, false, false)
        end
    }
end

local function placePolarDoor(panel, car, base, ratio)
    local offset = base + vec3(POLAR_DOOR_SLIDE * ratio, 0.0, 0.0)
    AttachEntityToEntity(panel, car, -1, offset.x, offset.y, offset.z, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
end

local function dressPolar(cinematic, train)
    local cars = {}

    for i = 0, 16 do
        local car = i == 0 and train or GetTrainCarriage(train, i)
        if not car or car == 0 then
            break
        end

        if POLAR_LIT_MODELS[GetEntityModel(car)] then
            cars[#cars + 1] = car
        end
    end

    RequestNamedPtfxAsset(POLAR_SMOKE.asset)

    if m.WaitUntil(function() return HasNamedPtfxAssetLoaded(POLAR_SMOKE.asset) end, 3000) then
        local o = POLAR_SMOKE.offset

        UseParticleFxAsset(POLAR_SMOKE.asset)
        local smoke = StartNetworkedParticleFxLoopedOnEntityBone(POLAR_SMOKE.name, train, o.x, o.y, o.z, 0.0, 0.0, 0.0, -1, POLAR_SMOKE.scale, false, false, false)
        SetParticleFxLoopedColour(smoke, 0.0, 0.0, 0.0, false)

        cinematic:OnCleanup(function()
            StopParticleFxLooped(smoke, false)
            RemoveNamedPtfxAsset(POLAR_SMOKE.asset)
        end)
    end

    m:Thread(function()
        while not cinematic.over and DoesEntityExist(train) do
            for i = 1, #cars do
                local car = cars[i]

                for j = 1, #POLAR_LAMP_Y do
                    local lamp = GetOffsetFromEntityInWorldCoords(car, POLAR_LAMP_X, POLAR_LAMP_Y[j], POLAR_LAMP_Z)
                    DrawLightWithRange(lamp.x, lamp.y, lamp.z, 255, 116, 24, POLAR_LAMP_RANGE, 1.0)
                end
            end

            Wait(0)
        end
    end)

    table.wipe(polarDoors)

    if not IsModelInCdimage(POLAR_DOOR_MODEL) then
        IO.Warn('introduction: the sliding door of prompt_train_polar_express is not streamed, the polar express has no doors')
        return
    end

    local freeModel = GAME.RequestModel(POLAR_DOOR_MODEL)
    local trainCoords = GetEntityCoords(train)
    local playerPed = PlayerPedId()

    for i = 1, #cars do
        local car = cars[i]
        polarDoors[car] = {}

        for side, base in pairs(POLAR_DOORS) do
            local panel = cinematic:Track(CreateObject(POLAR_DOOR_MODEL, trainCoords.x, trainCoords.y, trainCoords.z, false, false, true))

            SetEntityInvincible(panel, true)
            SetEntityCollision(panel, false, false)
            SetEntityNoCollisionEntity(panel, playerPed, false)
            placePolarDoor(panel, car, base, 0.0)

            polarDoors[car][side] = panel
        end
    end

    freeModel()
end

local function openPolarDoor(car, door)
    local panel = polarDoors[car] and polarDoors[car][door.endSide]
    if not panel or not DoesEntityExist(panel) then
        return
    end

    local base = POLAR_DOORS[door.endSide]
    local startTime = GetGameTimer()

    repeat
        local ratio = math.min((GetGameTimer() - startTime) / POLAR_DOOR_MS, 1.0)
        placePolarDoor(panel, car, base, ratio)
        Wait(0)
    until ratio >= 1.0
end

local POLAR <const> = {
    models = { `sloco`, `scab`, `rest`, `coal` },
    firstModel = `sloco`,
    config = function() return metroConfig() + 1 end,
    coach = 1,
    seats = function(carriage)
        local seats = {}

        for i = 1, #POLAR_PLAYER_SEATS do
            seats[#seats + 1] = polarSeat(carriage, POLAR_PLAYER_SEATS[i])
        end

        return seats
    end,
    seat = polarSeat,
    door = function(_, front)
        local rear = -front

        return {
            y = rear > 0.0 and 10.1 or -10.3,
            inside = 0.0,
            outside = 2.6,
            standZ = 2.25,
            wait = vec3(0.0, rear > 0.0 and 8.6 or -9.1, 2.35),
            endSide = rear
        }
    end,
    dress = dressPolar,
    openDoor = openPolarDoor,
    interiorCamera = function(seat)
        local s = seat.offset
        return vec3(-s.x * 0.1, s.y + 1.45 * seat.facing, s.z + 0.7)
    end,
    passengers = {
        { model = `a_m_m_indian_01`, carriage = 1, seat = 6 },
        { model = `a_f_y_hipster_02`, carriage = 1, seat = 9 },
        { model = `a_m_m_paparazzi_01`, carriage = 1, seat = 13 },
        { model = `a_m_m_prolhost_01`, carriage = 1, seat = 16 },
        { model = `a_f_m_bevhills_02`, carriage = 2, seat = 8 }
    }
}

local function carriageOf(train, index)
    return index == 0 and train or GetTrainCarriage(train, index)
end

local function populateTrain(cinematic, profile, train)
    local trainCoords <const> = GetEntityCoords(train)

    if profile.driverModel then
        local driver = cinematic:Track(GAME.SpawnPed(profile.driverModel, trainCoords, 0.0, false, true))
        SetPedIntoVehicle(driver, train, -1)
    end

    for i = 1, #profile.passengers do
        local passenger = profile.passengers[i]
        local carriage = carriageOf(train, passenger.carriage)
        local seat = carriage ~= 0 and profile.seat(carriage, passenger.seat)

        if seat then
            local ped = cinematic:Track(GAME.SpawnPed(passenger.model, trainCoords, 0.0, false, true))
            seat.sit(ped, carriage)
        end
    end
end

local function animateDoors(train, open)
    local target <const> = open and 1.0 or 0.0
    local doorCount <const> = GetTrainDoorCount(train)
    local ratio = open and 0.0 or 1.0

    while math.abs(ratio - target) > 0.01 do
        ratio = ratio + (open and 0.02 or -0.02)

        for i = 0, doorCount - 1 do
            SetTrainDoorOpenRatio(train, i, ratio)
        end

        Wait(0)
    end
end

local function setSpeed(train, speed)
    SetTrainSpeed(train, speed)
    SetTrainCruiseSpeed(train, speed)
end

local function createTrain(profile, start, stop)
    local config <const> = profile.config()
    local freeModels = {}

    for i = 1, #profile.models do
        freeModels[i] = GAME.RequestModel(profile.models[i])
    end

    local train = nil

    for attempt, direction in ipairs({ true, false, true }) do
        train = CreateMissionTrain(config, start.x, start.y, start.z, direction, true, true)

        if not train or train == 0 or GetEntityModel(train) ~= profile.firstModel then
            if train and train ~= 0 then
                m.DeleteTrain(train)
            end

            train = nil
            break
        end

        if attempt == 3 then
            break
        end

        local origin = GetEntityCoords(train)
        local before = #(origin.xy - stop.xy)

        setSpeed(train, 4.0)
        m.WaitUntil(function()
            setSpeed(train, 4.0)
            return #(GetEntityCoords(train).xy - origin.xy) > 1.0
        end, 3000)

        local after = #(GetEntityCoords(train).xy - stop.xy)
        setSpeed(train, 0.0)

        if after < before then
            break
        end

        m.DeleteTrain(train)
        train = nil
    end

    for i = 1, #freeModels do
        freeModels[i]()
    end

    return train
end

local function createSceneTrain(start, stop)
    if GetResourceState('prompt_train_polar_express') == 'started' and IsModelInCdimage(`sloco`) then
        local train = createTrain(POLAR, start, stop)
        if train then
            return train, POLAR
        end

        IO.Warn('introduction: the polar express is not at the expected train config index, the metro runs instead')
    end

    local train = createTrain(METRO, start, stop) or CreateMissionTrain(metroConfig(), start.x, start.y, start.z, true, true, true)
    return train, METRO
end

function m.PlayTrainScene(cinematic, scene, spawn)
    local playerPed <const> = CPlayer().Ped
    local stop <const> = scene.stop
    local stopAtMs <const> = math.max(m.VoiceEndMs(scene) - 300, MIN_STOP_AT_MS)
    local durationMs <const> = stopAtMs + EXIT_MS

    local toStart <const> = m.FlatDirection(stop, scene.approach)
    local platformSide <const> = m.FlatDirection(stop, spawn.xyz)
    local platformZ <const> = spawn.z

    GAME.Teleport(playerPed, stop + vec3(0.0, 0.0, 2.0))
    cinematic:LoadArea(stop, 150.0)

    local start = stop + toStart * LEAD_DISTANCE
    local train, profile = createSceneTrain(vec3(start.x, start.y, stop.z), stop)
    cinematic:Track(train)

    local coach <const> = carriageOf(train, profile.coach)

    SetTrainsForceDoorsOpen(false)

    for i = 0, GetTrainDoorCount(coach) - 1 do
        SetTrainDoorOpenRatio(coach, i, 0.0)
    end

    populateTrain(cinematic, profile, train)

    if profile.dress then
        profile.dress(cinematic, train)
    end

    setSpeed(train, 4.0)
    Wait(300)
    local coachFront <const> = GetEntitySpeedVector(coach, true).y >= 0.0 and 1.0 or -1.0
    setSpeed(train, 0.0)

    local coachRightThere = m.RightOf(-toStart) * coachFront
    local doorSide <const> = (coachRightThere.x * platformSide.x + coachRightThere.y * platformSide.y) >= 0.0 and 1.0 or -1.0
    local door <const> = profile.door(coach, coachFront)

    local seats = profile.seats(coach)
    local seat = nil

    for i = 1, #seats do
        local candidate = seats[i]
        local onPlatformSide = candidate.offset.x * doorSide >= 0.0

        if onPlatformSide and (not seat or math.abs(candidate.offset.y - door.y) < math.abs(seat.offset.y - door.y)) then
            seat = candidate
        end
    end

    seat = seat or seats[1]
    ClearPedTasksImmediately(playerPed)
    seat.sit(playerPed, coach)

    local function doorDistance()
        local doorOnTrack = GetOffsetFromEntityInWorldCoords(coach, 0.0, door.y, 0.0)
        return #(doorOnTrack.xy - stop.xy)
    end

    local distance = doorDistance()
    local stopped = false

    local function speedFor(elapsedMs)
        local remaining = (stopAtMs - elapsedMs) / 1000.0
        if remaining <= 0.3 then
            return MIN_SPEED
        end

        return math.max(math.min(2.0 * distance / remaining, MAX_SPEED), MIN_SPEED)
    end

    setSpeed(train, speedFor(0))

    cinematic:Shot({
        coords = scene.openingCamera,
        lookAt = scene.openingLookAt,
        fov = 50.0
    })
    cinematic:Bars(scene.caption)
    cinematic:FadeIn(800)

    local startedAt <const> = GetGameTimer()

    m:Thread(function()
        local closest = distance

        while DoesEntityExist(train) and not stopped and not cinematic.over do
            distance = doorDistance()
            closest = math.min(closest, distance)

            if distance < 0.4 or (distance < 4.0 and distance > closest + 0.05) then
                setSpeed(train, 0.0)
                stopped = true
                break
            end

            setSpeed(train, speedFor(GetGameTimer() - startedAt))
            Wait(0)
        end
    end)

    cinematic:WaitUntilElapsed(math.floor(stopAtMs * INTERIOR_AT))
    cinematic:Shot({
        attachTo = coach,
        offset = profile.interiorCamera(seat),
        lookAtEntity = playerPed,
        lookOffset = vec3(0.0, 0.0, 0.45),
        fov = 50.0,
        shake = 0.15
    })
    cinematic:Bars()

    cinematic:WaitUntilElapsed(math.floor(stopAtMs * PLATFORM_AT))

    ClearPedTasksImmediately(playerPed)

    local standZ = door.standZ or seat.offset.z + STANDING_ABOVE_SEAT
    local waiting = door.wait and vec3(door.wait.x * doorSide, door.wait.y, door.wait.z) or vec3(doorSide * door.inside, door.y, standZ)
    local waitingHeading = door.wait and (door.y > 0.0 and 0.0 or 180.0) or -90.0 * doorSide

    AttachEntityToEntity(playerPed, coach, -1, waiting.x, waiting.y, waiting.z, 0.0, 0.0, waitingHeading, false, false, false, true, 2, true)

    GAME.RequestAnimDict(WAITING_DICT)
    TaskPlayAnim(playerPed, WAITING_DICT, WAITING_ANIM, 4.0, -4.0, -1, 1, 0.0, false, false, false)

    local travel = -toStart
    local outsideDoorAtStop = stop + platformSide * door.outside
    local platformCamera = stop + travel * 8.0 + platformSide * (door.outside + 2.2)
    local framed = (outsideDoorAtStop + spawn.xyz) * 0.5

    cinematic:Shot({
        coords = vec3(platformCamera.x, platformCamera.y, platformZ + 3.4),
        lookAt = vec3(framed.x, framed.y, platformZ + 0.9),
        fov = 48.0
    })

    if not m.WaitUntil(function() return stopped end, math.max(stopAtMs - (GetGameTimer() - startedAt), 0) + 4000) then
        stopped = true
        setSpeed(train, 0.0)
    end

    Wait(300)

    if profile.openDoor then
        profile.openDoor(coach, door)
    else
        animateDoors(coach, true)
    end

    Wait(400)
    DetachEntity(playerPed, true, false)
    StopAnimTask(playerPed, WAITING_DICT, WAITING_ANIM, 2.0)

    local exitHeading = m.DirectionToHeading(platformSide)

    if door.wait then
        local alongHeading = GetEntityHeading(coach) + (door.y > 0.0 and 0.0 or 180.0)
        local atDoor = GetOffsetFromEntityInWorldCoords(coach, doorSide * door.inside, door.y, standZ)
        m.WalkTo(playerPed, vec4(atDoor.x, atDoor.y, atDoor.z, alongHeading), 2500)
    end

    local outsideDoor = GetOffsetFromEntityInWorldCoords(coach, doorSide * door.outside, door.y, 0.0)
    m.WalkTo(playerPed, vec4(outsideDoor.x, outsideDoor.y, platformZ, exitHeading), 3000)

    TaskGoStraightToCoord(playerPed, spawn.x, spawn.y, spawn.z, 1.0, -1, spawn.w, 0.0)

    cinematic:WaitUntilElapsed(durationMs - 1000)
    cinematic:FadeOut(1000)
end
