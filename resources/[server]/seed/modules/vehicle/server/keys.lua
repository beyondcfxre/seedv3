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

local LOCK_DISTANCE <const> = 8.0
local DOOR_DISTANCE <const> = 6.0
local MAX_DOOR <const> = 5

local function hasKey(player, vehicle)
    local characterId = player:GetCharacterId()

    if not characterId then
        return false
    end

    if m.CanAccessVehicle(player, vehicle) then
        return true
    end

    local items = player:GetInventoryItems()

    for i = 1, #items do
        local item = items[i]

        if item.extra and item.extra.lockId then
            if item.extra.lockId == (vehicle.GetLockId and vehicle:GetLockId() or vehicle.id) then
                return true
            end
        end

        if item.container and item.inventory then
        end
    end

    return false
end

m.HasVehicleKey = hasKey

m:OnNetCb('toggleVehicleLock', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not vehicle or not entity then
        return reply(false)
    end

    if not hasKey(player, vehicle) then
        return reply(false, i18n('vehicle_no_key'))
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > LOCK_DISTANCE then
        return reply(false)
    end

    vehicle.locked = not (vehicle.locked == true)
    m.Repository.Save(vehicle)

    Entity(entity).state:set('locked', vehicle.locked, true)

    local nearby = {}

    for id, candidate in pairs(SEED.GetPlayers()) do
        if #(candidate:GetCoords() - GetEntityCoords(entity)) <= 50.0 then
            nearby[#nearby + 1] = id
        end
    end

    m:EmitClients('vehicleLockToggled', nearby, netId, vehicle.locked)

    reply(true)
end)

m:OnNet('setVehicleDoorOpen', function(playerId, netId, doorIdx, open)
    local player = SEED.GetPlayer(playerId)
    local _, entity = m.GetOwnedFromNetId(netId)

    doorIdx = tonumber(doorIdx)

    if not player or not entity or not doorIdx or doorIdx < 0 or doorIdx > MAX_DOOR then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > DOOR_DISTANCE then
        return
    end

    local state = Entity(entity).state
    local doors = state.doors or {}
    doors[doorIdx] = open == true
    state:set('doors', doors, true)

    if doorIdx == 5 and open == true then
        state:set('trunkHeldOpen', true, true)
    end

    m:EmitClients('setVehicleDoorState', { playerId }, netId, doorIdx, open == true)
end)

m:OnNet('holdTrunkOpen', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local session = player and player:GetSession('trunk')

    if not session then
        return
    end

    local entity = m.GetEntityFromNetId(session.netId)

    if entity then
        Entity(entity).state:set('trunkHeldOpen', true, true)
    end
end)

function m.IsVehicleLocked(entity)
    local state = Entity(entity).state
    return state.locked == true
end
