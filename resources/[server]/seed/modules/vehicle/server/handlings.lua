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

local MAX_VALUE <const> = 1.0e9

local function canManage(player)
    return player:HasPermission('manage_vehicles') or player:HasPermission('admin')
end

local function sanitizeHandling(values)
    if type(values) ~= 'table' then
        return nil
    end

    local clean = {}

    for key, value in pairs(values) do
        if type(key) == 'string' and type(value) == 'number' and value == value and math.abs(value) <= MAX_VALUE then
            clean[key] = value
        end
    end

    return clean
end

m:OnNetCb('admin:saveVehicleHandling', function(playerId, reply, model, values, targets)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    if type(model) ~= 'string' or model == '' then
        return reply(0x1)
    end

    local clean = sanitizeHandling(values)

    if not clean then
        return reply(0x1)
    end

    m.Repository.SetHandling(model, clean)

    reply(nil)
end)

m:OnNetCb('admin:resetAllVehicleHandlings', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    m.Repository.ResetHandlings()

    reply(nil)
end)

local testVehicles = {}

m:OnNetCb('admin:driveVehicleHandling', function(playerId, reply, model)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    reply(nil)
end)

m:OnNet('admin:stopVehicleHandlingDrive', function(playerId)
    local netId = testVehicles[playerId]

    if not netId then
        return
    end

    testVehicles[playerId] = nil

    local entity = m.GetEntityFromNetId(netId)

    if entity then
        DeleteEntity(entity)
    end
end)

function m.RegisterHandlingTestVehicle(playerId, netId)
    testVehicles[playerId] = netId
end

SEED.On('player:dropped', function(player)
    local netId = testVehicles[player.source]

    if netId then
        testVehicles[player.source] = nil

        local entity = m.GetEntityFromNetId(netId)

        if entity then
            DeleteEntity(entity)
        end
    end
end)

local pendingStock = {}

function m.RequestVehicleHandlingStock(playerId, model)
    local requestId = ('%d:%s'):format(playerId, tostring(os.time()))

    pendingStock[requestId] = {
        playerId = playerId,
        expiresAt = GetGameTimer() + 5000,
    }

    m:EmitClient('vehicleHandlingStockForAi', playerId, requestId, model)

    return requestId
end

m:OnNet('vehicleHandlingStockForAi', function(playerId, requestId, data)
    local request = pendingStock[requestId]

    if not request or request.playerId ~= playerId then
        return
    end

    pendingStock[requestId] = nil

    SEED.Emit('vehicle:handlingStock', playerId, data)
end)

CreateThread(function()
    while true do
        Wait(10000)

        local now = GetGameTimer()

        for requestId, request in pairs(pendingStock) do
            if request.expiresAt < now then
                pendingStock[requestId] = nil
            end
        end
    end
end)
