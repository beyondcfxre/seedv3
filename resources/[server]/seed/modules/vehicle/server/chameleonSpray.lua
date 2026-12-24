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

local SPRAY_NAME <const> = 'chameleon_spray'
local MAX_DISTANCE <const> = 4.0
local PAINT_DURATION_MS <const> = 13000

local pending = {}

local function sprayName(uniqueId)
    local name = type(uniqueId) == 'string' and uniqueId:gsub('%..*$', '') or SPRAY_NAME

    if name:sub(1, #SPRAY_NAME) ~= SPRAY_NAME then
        return SPRAY_NAME
    end

    return name
end

m:OnNetCb('chameleonSprayUsing', function(playerId, reply, uniqueId, netId)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not vehicle or not entity then
        return reply(0x1)
    end

    if not m.CanAccessVehicle(player, vehicle) then
        return reply(0x1)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > MAX_DISTANCE then
        return reply(0x1)
    end

    local name = sprayName(uniqueId)

    if not player:HasItem(name, 1) then
        return reply(0x2)
    end

    if pending[vehicle.id] then
        return reply(0x3)
    end

    if not player:RemoveItem(name, 1) then
        return reply(0x2)
    end

    pending[vehicle.id] = {
        playerId = playerId,
        netId = netId,
        startedAt = GetGameTimer(),
        uniqueId = uniqueId,
    }

    reply(nil)
end)

m:OnNet('chameleonSprayUsed', function(playerId, uniqueId, netId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)
    local entry = vehicle and pending[vehicle.id]

    if not vehicle or not entry or entry.playerId ~= playerId then
        return
    end

    if GetGameTimer() - entry.startedAt < PAINT_DURATION_MS - 2000 then
        return
    end

    pending[vehicle.id] = nil

    vehicle.props = vehicle.props or {}
    vehicle.props.customPaint = {
        item = entry.uniqueId,
        at = os.time(),
        by = playerId,
    }

    m.Repository.Save(vehicle)

    if entity then
        Entity(entity).state:set('chameleonPaint', entry.uniqueId, true)
    end

    SEED.Emit('vehicle:sprayUsed', vehicle, playerId)
end)

CreateThread(function()
    while true do
        Wait(30000)

        local now = GetGameTimer()

        for vehicleId, entry in pairs(pending) do
            if now - entry.startedAt > 60000 then
                pending[vehicleId] = nil
            end
        end
    end
end)
