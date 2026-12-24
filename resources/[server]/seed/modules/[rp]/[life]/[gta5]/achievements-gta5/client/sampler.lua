--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("achievements-gta5")

local CFG = m:CFG()

local pauseMenu = Modules.Get("pausemenu")

local worldEditorMod = Modules.Get("world-editor")

local SAMPLE_DELAY <const> = 10 * 1000
local RETRY_DELAY <const> = 5 * 60 * 1000
local MAX_SAMPLE_DISTANCE <const> = 1000.0
local SPEED_SAMPLES <const> = 3
local COLLISION_DAMAGE <const> = 25.0
local DESTROYED_ENGINE_HEALTH <const> = -3900.0
local DESTROYED_CHECK_DELAY <const> = 60 * 1000
local ROOF_RADIUS <const> = 25.0
local ROOF_LEAVE_DELAY <const> = 120 * 1000
local SCENE_SAMPLES <const> = CFG.SceneDuration * 60 * 1000 // SAMPLE_DELAY

local OFF_ROAD_CLASSES <const> = { [14] = true, [15] = true, [16] = true, [21] = true }

local ROAD_SPEED_STAT <const> = "achievements:roadSpeed"
local CLEAN_DISTANCE_STAT <const> = "achievements:cleanDistance"
local TRUCK_DISTANCE_STAT <const> = "achievements:truckDistance"
local ALIVE_TIME_STAT <const> = "achievements:aliveTime"
local STREAK_KEY <const> = "achievements:streak"
local STREAK_MINUTES <const> = 30
local STREAK_GRACE_DAYS <const> = 14
local DAY_SECONDS <const> = 24 * 60 * 60
local HOUR <const> = 60 * 60 * 1000

local function sumKm(...)
    local ids = { ... }

    return function()
        local meters = 0.0

        for i = 1, #ids do
            meters = meters + pauseMenu.GetStat(ids[i])
        end

        return meters / 1000
    end
end

local playTime = 0
local loadedAt = 0
local streak = { days = 0 }

local function countStreak()
    local day = GetCloudTimeAsInt() // DAY_SECONDS

    if streak.playedDay ~= day then
        streak.playedDay = day
        streak.minutes = 0
        streak.counted = false
    end

    streak.minutes = streak.minutes + SAMPLE_DELAY / 60000

    if streak.counted or streak.minutes < STREAK_MINUTES then
        return
    end

    local daysSinceLast = streak.lastDay and day - streak.lastDay

    streak.counted = true
    streak.lastDay = day

    if daysSinceLast == 1 then
        streak.days = streak.days + 1
    elseif daysSinceLast == 2 and streak.days - (streak.graceUsedAt or -STREAK_GRACE_DAYS) >= STREAK_GRACE_DAYS then
        streak.graceUsedAt = streak.days
        streak.days = streak.days + 1
    else
        streak.days = 1
        streak.graceUsedAt = nil
    end

    SetResourceKvp(STREAK_KEY, json.encode(streak))
end

local VALUE_OF <const> = {
    ["par:seniority"] = function() return (playTime + GetGameTimer() - loadedAt) / HOUR end,
    ["par:survivor"] = function() return pauseMenu.GetStat(ALIVE_TIME_STAT) / HOUR end,
    ["par:loyal"] = function() return streak.days end,
    ["exp:hiker"] = sumKm("distanceWalking", "distanceRunning"),
    ["veh:mileage"] = sumKm("distanceCar", "distanceBike"),
    ["veh:trucker"] = sumKm(TRUCK_DISTANCE_STAT),
    ["veh:cleanDriving"] = sumKm(CLEAN_DISTANCE_STAT),
    ["veh:speed"] = function() return pauseMenu.GetStat(ROAD_SPEED_STAT) end
}

local SESSION <const> = { ["veh:carpool"] = true, ["veh:daredevil"] = true, ["soc:bigScene"] = true, ["srv:bigOperation"] = true }
local CROWD_IDS <const> = { "soc:bigScene", "srv:bigOperation" }

local tracked = {}
local truckNetId
local visitedPoints = {}
local alertCoords
local lastCoords
local drive
local lastDriven
local destroyedVehicle
local lastOnRoofAt
local sceneCounts = {}

local function getValue(id, counter)
    local getter = VALUE_OF[id]

    return getter and getter() or counter.value
end

local function check(id)
    local counter = tracked[id]
    if not counter or not counter.goal then
        return
    end

    local value, now = getValue(id, counter), GetGameTimer()

    if value >= counter.goal and (not counter.retryAt or now >= counter.retryAt) then
        counter.retryAt = now + RETRY_DELAY

        m:EmitServer("reached", id, value, id == "veh:trucker" and truckNetId or nil)
    end
end

local function reach(id, value)
    local counter = tracked[id]

    if counter and value > counter.value then
        counter.value = value

        check(id)
    end
end

function m.StartTracking(entries, serverPlayTime)
    tracked = {}
    playTime, loadedAt = serverPlayTime or 0, GetGameTimer()

    local stored = GetResourceKvpString(STREAK_KEY) or GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(STREAK_KEY) or "")

    streak = stored and json.decode(stored) or { days = 0 }

    for i = 1, #entries do
        local entry = entries[i]
        local getter = VALUE_OF[entry.id]

        if getter or SESSION[entry.id] then
            local counter = { value = 0.0, goal = entry.tier < entry.tiers and entry.goal or nil }

            tracked[entry.id] = counter

            if getter and counter.goal then
                entry.current = math.floor(math.min(getValue(entry.id, counter), entry.goal))
            end
        end
    end
end

function m.OnUnlocked(entry)
    local counter = tracked[entry.id]

    if counter then
        counter.goal = entry.tier < entry.tiers and entry.goal or nil
        counter.retryAt = nil

        check(entry.id)
    end
end

m:OnNet("alert", function(coords)
    alertCoords = vector3(coords.x, coords.y, coords.z)
end)

local function checkDestroyed(vehicle)
    if GetVehicleEngineHealth(vehicle) <= DESTROYED_ENGINE_HEALTH and destroyedVehicle ~= vehicle then
        destroyedVehicle = vehicle

        reach("veh:daredevil", 1)
    end
end

local function countPlayersIn(vehicle)
    local occupants = 0

    for seat = -1, GetVehicleModelNumberOfSeats(GetEntityModel(vehicle)) - 2 do
        local occupant = GetPedInVehicleSeat(vehicle, seat)

        if occupant ~= 0 and IsPedAPlayer(occupant) then
            occupants = occupants + 1
        end
    end

    return occupants
end

local function sampleDriver(vehicle, meters)
    if OFF_ROAD_CLASSES[GetVehicleClass(vehicle)] then
        drive = nil
        return
    end

    local isSameVehicle = drive and drive.vehicle == vehicle
    local speeds = isSameVehicle and drive.speeds or {}
    local bodyHealth = GetVehicleBodyHealth(vehicle)

    table.insert(speeds, 1, GetEntitySpeed(vehicle) * 3.6)
    speeds[SPEED_SAMPLES + 1] = nil

    if #speeds == SPEED_SAMPLES then
        local heldSpeed = math.min(speeds[1], speeds[2], speeds[3])

        if heldSpeed > pauseMenu.GetStat(ROAD_SPEED_STAT) then
            pauseMenu.SetStat(ROAD_SPEED_STAT, heldSpeed)
        end
    end

    if isSameVehicle and drive.bodyHealth - bodyHealth > COLLISION_DAMAGE then
        pauseMenu.SetStat(CLEAN_DISTANCE_STAT, 0.0)
    elseif meters > 0.0 then
        pauseMenu.AddStat(CLEAN_DISTANCE_STAT, meters)
    end

    if meters > 0.0 and CFG.TruckerModels[GetEntityModel(vehicle)] and NetworkGetEntityIsNetworked(vehicle) then
        truckNetId = NetworkGetNetworkIdFromEntity(vehicle)

        pauseMenu.AddStat(TRUCK_DISTANCE_STAT, meters)
    end

    drive = { vehicle = vehicle, speeds = speeds, bodyHealth = bodyHealth }
end

local function sampleVehicle(vehicle, isDriver, meters, now)
    reach("veh:carpool", countPlayersIn(vehicle))

    if not isDriver then
        drive = nil
        return
    end

    lastDriven = { vehicle = vehicle, at = now }

    checkDestroyed(vehicle)
    sampleDriver(vehicle, meters)
end

local function sampleSpots(ped, coords, isOnFoot, now)
    for id, point in pairs(worldEditorMod.GetNodeManager("achievement-points-of-interest"):GetAllNodes()) do
        if not visitedPoints[id] and #(coords - point.coords) <= CFG.PointOfInterestRadius then
            visitedPoints[id] = true
            m:EmitServer("visitedPoint", id)
        end
    end

    if not isOnFoot then
        lastOnRoofAt = nil
    elseif #(coords - CFG.MazeBankRoof) <= ROOF_RADIUS then
        lastOnRoofAt = now
    elseif lastOnRoofAt and now - lastOnRoofAt <= ROOF_LEAVE_DELAY and GetEntityHealth(ped) > 0 then
        for id, zone in pairs(worldEditorMod.GetNodeManager("achievement-rooftop-zones"):GetAllNodes()) do
            if #(coords - zone.coords) <= zone.radius then
                lastOnRoofAt = nil
                m:EmitServer("landedOnRooftop", id)
                break
            end
        end
    end

    if alertCoords and #(coords - alertCoords) <= CFG.AlertRadius then
        alertCoords = nil
        m:EmitServer("answeredAlert")
    end
end

local function sampleScene(coords, now)
    local me = PlayerId()
    local selfServerId = GetPlayerServerId(me)
    local counts, crowd = { [selfServerId] = (sceneCounts[selfServerId] or 0) + 1 }, {}
    local players = GetActivePlayers()

    for i = 1, #players do
        local player = players[i]
        local ped = player ~= me and GetPlayerPed(player)

        if ped and DoesEntityExist(ped) then
            local otherCoords = GetEntityCoords(ped)

            if #(coords - otherCoords) <= CFG.SceneRadius then
                local serverId = GetPlayerServerId(player)

                counts[serverId] = (sceneCounts[serverId] or 0) + 1

                if counts[serverId] > SCENE_SAMPLES and #crowd < CFG.MaxCrowd then
                    crowd[#crowd + 1] = serverId
                end
            end
        end
    end

    sceneCounts = counts

    if counts[selfServerId] <= SCENE_SAMPLES then
        return
    end

    local isClaiming = false

    for i = 1, #CROWD_IDS do
        local counter = tracked[CROWD_IDS[i]]

        if counter and counter.goal and #crowd + 1 >= counter.goal and (not counter.retryAt or now >= counter.retryAt) then
            counter.retryAt = now + RETRY_DELAY
            isClaiming = true
        end
    end

    if isClaiming then
        m:EmitServer("reachedCrowd", crowd)
    end
end

local function sample()
    if CPlayer().Dead then
        pauseMenu.SetStat(ALIVE_TIME_STAT, 0.0)
    else
        pauseMenu.AddStat(ALIVE_TIME_STAT, SAMPLE_DELAY)
    end

    countStreak()

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local now = GetGameTimer()
    local distance = #(coords - (lastCoords or coords))
    local vehicle = GetVehiclePedIsIn(ped, false)

    lastCoords = coords

    if vehicle ~= 0 then
        sampleVehicle(vehicle, GetPedInVehicleSeat(vehicle, -1) == ped, distance > MAX_SAMPLE_DISTANCE and 0.0 or distance, now)
    else
        drive = nil

        if lastDriven and now - lastDriven.at <= DESTROYED_CHECK_DELAY and DoesEntityExist(lastDriven.vehicle) then
            checkDestroyed(lastDriven.vehicle)
        end
    end

    sampleSpots(ped, coords, vehicle == 0, now)
    sampleScene(coords, now)

    for id in pairs(tracked) do
        check(id)
    end
end

m:Thread(function()
    while true do
        Wait(SAMPLE_DELAY)

        if next(tracked) then
            sample()
        end
    end
end)
