--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local CFG = m:CFG()

local ENTER_DISTANCE <const> = 5.0
local MAX_OCCUPANTS <const> = 4

local function getOccupants(entity)
    local occupants = Entity(entity).state.trunkOccupants

    if type(occupants) ~= 'table' then
        occupants = {}
    end

    return occupants
end

local function setOccupants(entity, occupants)
    Entity(entity).state:set('trunkOccupants', occupants, true)
end

local function getPlaceCount(model)
    local count = m.GetTrunkPlacesCount(model)

    if count <= 0 then
        return 1
    end

    return math.min(count, MAX_OCCUPANTS)
end

local function getTrunkSession(player)
    return player:GetSession('trunk')
end

m:OnNetCb('enterInTrunk', function(playerId, reply, netId, forced)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not entity then
        return reply(0x1)
    end

    if not vehicle or getTrunkSession(player) then
        return reply(0x2)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > ENTER_DISTANCE then
        return reply(0x2)
    end

    local model = GetEntityModel(entity)

    if not m.IsTrunkUsable(model) then
        return reply(0x3)
    end

    local placeCount = getPlaceCount(model)
    local occupants = getOccupants(entity)
    local characterId = player:GetCharacterId()
    local freePlace = nil

    for index = 1, placeCount do
        if not occupants[index] then
            freePlace = index
            break
        end
    end

    if not freePlace then
        return reply(0x3)
    end

    occupants[freePlace] = characterId
    setOccupants(entity, occupants)

    player:SetSession('trunk', {
        netId = netId,
        vehicleId = vehicle.id,
        placeIndex = freePlace,
        forced = forced == true,
        enteredAt = os.time(),
    })
    player:SetSession('trunkNetId', netId)

    Entity(entity).state:set('trunkHeldOpen', true, true)

    reply(nil, freePlace)
end)

m:OnNet('enteredTrunk', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local session = getTrunkSession(player)

    if not session then
        return
    end

    local entity = m.GetEntityFromNetId(session.netId)

    if entity then
        Entity(entity).state:set('trunkHeldOpen', true, true)
    end

    SEED.Emit('vehicle:trunkEntered', player, session)
end)

m:OnNet('exitTrunk', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local session = getTrunkSession(player)

    if not session then
        return
    end

    local entity = m.GetEntityFromNetId(session.netId)

    if entity then
        local occupants = getOccupants(entity)
        occupants[session.placeIndex] = nil
        setOccupants(entity, occupants)
    end

    SEED.Emit('vehicle:trunkExiting', player, session)
end)

m:OnNet('exitedTrunk', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local session = getTrunkSession(player)

    if session then
        local entity = m.GetEntityFromNetId(session.netId)

        if entity then
            local occupants = getOccupants(entity)
            occupants[session.placeIndex] = nil
            setOccupants(entity, occupants)
        end
    end

    player:ClearSession('trunk')
    player:ClearSession('trunkNetId')

    SEED.Emit('vehicle:trunkExited', player, session)
end)

function m.ClearTrunkOccupancy(player)
    local session = getTrunkSession(player)

    if not session then
        return
    end

    local entity = m.GetEntityFromNetId(session.netId)

    if entity then
        local occupants = getOccupants(entity)
        occupants[session.placeIndex] = nil
        setOccupants(entity, occupants)
    end

    player:ClearSession('trunk')
    player:ClearSession('trunkNetId')
end

function m.StartTrunkTransit(player, destination)
    local session = getTrunkSession(player)

    if not session or type(destination) ~= 'table' then
        return false
    end

    local transitId = ('%s:%d:%d'):format(player:GetCharacterId() or '', os.time(), math.random(1, 99999))

    player:SetSession('trunkTransit', {
        id = transitId,
        destination = destination,
        startedAt = os.time(),
        ready = false,
        arrived = false,
    })

    m:EmitClient('trunkTransitBegin', player.source, transitId, destination)

    return true
end

m:OnNet('trunkTransitReady', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local transit = player:GetSession('trunkTransit')

    if not transit then
        return
    end

    transit.ready = true

    local destination = transit.destination
    local ped = player:GetPed()

    if ped ~= 0 then
        SetEntityCoords(ped, destination.x, destination.y, destination.z, false, false, false, false)

        if destination.heading and SetEntityHeading then
            SetEntityHeading(ped, destination.heading)
        end
    end

    m:EmitClient('trunkTransitEnd', playerId, transit.id, true)
end)

m:OnNet('trunkTransitArrived', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local transit = player:GetSession('trunkTransit')

    if transit then
        transit.arrived = true
    end

    player:ClearSession('trunkTransit')
end)

SEED.On('player:dropped', function(player)
    m.ClearTrunkOccupancy(player)
end)
