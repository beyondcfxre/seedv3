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

local REQUEST_TIMEOUT <const> = 10500

local pendingByTarget = {}

local function popForRequester(playerId)
    for targetId, request in pairs(pendingByTarget) do
        if request.requesterId == playerId then
            pendingByTarget[targetId] = nil
            return request, targetId
        end
    end

    return nil
end

m:OnNetCb('requestSeatSwap', function(playerId, reply, currentSeat, targetPlayerId, netId, seatIndex)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetPlayerId) or 0)

    if not player or not target or target.source == playerId then
        return reply('Invalid target')
    end

    local vehicle = select(2, m.GetOwnedFromNetId(netId))

    if not vehicle then
        return reply('Invalid vehicle')
    end

    if #(player:GetCoords() - GetEntityCoords(vehicle)) > 10.0 then
        return reply('Too far from the vehicle')
    end

    if type(seatIndex) ~= 'number' then
        return reply('Invalid seat')
    end

    pendingByTarget[target.source] = {
        requesterId = playerId,
        seatIndex = seatIndex,
        netId = netId,
        currentSeat = currentSeat,
        expiresAt = GetGameTimer() + REQUEST_TIMEOUT,
    }

    m:EmitClient('askForSwapSeat', target.source, seatIndex, player:GetFullName() or player:GetName())

    local answered = false

    local function finish(err)
        if answered then
            return
        end

        answered = true
        reply(err)
    end

    SEED.SetTimeout(REQUEST_TIMEOUT, function()
        local request = pendingByTarget[target.source]

        if request and request.requesterId == playerId then
            pendingByTarget[target.source] = nil
            m:EmitClient('rejectAskForSwapSeat', target.source)
            finish('No answer')
        end
    end)

    pendingByTarget[target.source].finish = finish
end)

m:OnNet('acceptSwapSeat', function(playerId)
    local request = pendingByTarget[playerId]

    if not request then
        return
    end

    pendingByTarget[playerId] = nil

    if request.finish then
        request.finish(nil)
    end

    SEED.Emit('vehicle:seatSwapAccepted', playerId, request.requesterId, request.seatIndex)
end)

m:OnNet('denySwapSeat', function(playerId)
    local request = pendingByTarget[playerId]

    if not request then
        return
    end

    pendingByTarget[playerId] = nil

    if request.finish then
        request.finish('Refused')
    end

    SEED.Emit('vehicle:seatSwapDenied', playerId, request.requesterId, request.seatIndex)
end)

SEED.On('player:dropped', function(player)
    pendingByTarget[player.source] = nil
end)
