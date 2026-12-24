--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('taxi')

local SCHEMA <const> = 'taxi'

local function cfg()
    return s:Get('cfg') or {}
end

local missions = {}

local function deletePed(ped)
    if ped and DoesEntityExist(ped) then
        DeleteEntity(ped)
    end
end

local function endMission(playerId, notify)
    local mission = missions[playerId]
    missions[playerId] = nil

    if not mission then
        return
    end

    local ped = mission.ped

    SetTimeout(30000, function()
        deletePed(ped)
    end)

    if notify and SEED.GetPlayer(playerId) then
        m:EmitClient('taxi:missionEnded', playerId)
    end
end

local function pickPoint(destinations, from, minDistance)
    local candidates = {}

    for i, point in ipairs(destinations) do
        if #(point - from) >= minDistance then
            candidates[#candidates + 1] = i
        end
    end

    if #candidates == 0 then
        return nil
    end

    return candidates[math.random(1, #candidates)]
end

m:OnNet('taxi:startSearch', function(playerId, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.CheckJob(player, jobId, SCHEMA, true) or missions[playerId] then
        return
    end

    local c = cfg()
    local search = c.CustomerSearch or {}
    local token = math.random(1, 1e9)

    missions[playerId] = { societyId = jobId, state = 'search', token = token }

    local delay = math.random(search.DelayMin or 20000, math.max(search.DelayMin or 20000, search.DelayMax or 60000))

    SetTimeout(delay, function()
        local mission = missions[playerId]

        if not mission or mission.token ~= token or mission.state ~= 'search' or not SEED.GetPlayer(playerId) then
            return
        end

        local destinations = c.CustomerDestinations or {}
        local pickupIndex = pickPoint(destinations, m.PlayerCoords(playerId), search.MinDistanceFromDriver or 100.0)
        local pickup = pickupIndex and destinations[pickupIndex]
        local models = c.CustomerModels or {}

        if not pickup or #models == 0 then
            endMission(playerId, true)
            return
        end

        local model = models[math.random(1, #models)]
        model = type(model) == 'string' and joaat(model) or model
        local ped = CreatePed(4, model, pickup.x, pickup.y, pickup.z, math.random(0, 359) + 0.0, true, true)

        local timeout = GetGameTimer() + 5000
        while not DoesEntityExist(ped) and GetGameTimer() < timeout do
            Wait(0)
        end

        if not DoesEntityExist(ped) or missions[playerId] ~= mission then
            deletePed(ped)
            return
        end

        FreezeEntityPosition(ped, true)

        mission.state = 'pickup'
        mission.ped = ped
        mission.pickup = pickup
        mission.pickupAt = os.time()

        m:EmitClient('taxi:customerFound', playerId, NetworkGetNetworkIdFromEntity(ped), pickup)

        SetTimeout(search.PickupTimeout or (15 * 60 * 1000), function()
            if missions[playerId] == mission and mission.state == 'pickup' then
                endMission(playerId, true)
            end
        end)
    end)
end)

m:OnNet('taxi:cancelSearch', function(playerId)
    local mission = missions[playerId]

    if mission and mission.state == 'search' then
        missions[playerId] = nil
    end
end)

m:OnNet('taxi:missionCancel', function(playerId)
    endMission(playerId, false)
end)

m:OnNetCb('taxi:customerPickedUp', function(playerId, reply)
    local mission = missions[playerId]
    local search = cfg().CustomerSearch or {}

    if not mission or mission.state ~= 'pickup' then
        return reply(nil)
    end

    if #(m.PlayerCoords(playerId) - mission.pickup) > (search.PickupRadius or 15.0) + 10.0 then
        return reply(nil)
    end

    local destinations = cfg().CustomerDestinations or {}
    local index = pickPoint(destinations, mission.pickup, search.MinRideDistance or 500.0)

    if not index then
        endMission(playerId, true)
        return reply(nil)
    end

    if mission.ped and DoesEntityExist(mission.ped) then
        FreezeEntityPosition(mission.ped, false)
    end

    mission.state = 'ride'
    mission.destination = destinations[index]
    mission.rideStartedAt = os.time()

    reply(index)
end)

m:OnNetCb('taxi:giveReward', function(playerId, reply)
    local mission = missions[playerId]
    local player = SEED.GetPlayer(playerId)

    if not mission or mission.state ~= 'ride' or not player then
        return reply(false)
    end

    if #(m.PlayerCoords(playerId) - mission.destination) > 20.0 then
        player:Notify('Vous n\'êtes pas à la destination du client.')
        return reply(false)
    end

    if os.time() - (mission.rideStartedAt or 0) < 20 then
        endMission(playerId, true)
        return reply(false)
    end

    local reward = cfg().Reward or {}
    local amount = math.random(reward.Min or 1000, math.max(reward.Min or 1000, reward.Max or 1500))

    player:AddCurrency('cash', amount, 'taxi_ride')
    player:Notify(('Course terminée : +%d$'):format(amount))

    endMission(playerId, false)
    reply(true)
end)

SEED.On('player:dropped', function(player)
    if player then
        endMission(player.source, false)
    end
end)

IO.Info('jobsbuilder: taxi server ready')
