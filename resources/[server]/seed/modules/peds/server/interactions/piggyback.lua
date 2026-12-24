--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('peds')
if not m then
    return
end

local interactions = m.Interactions
local MAX_REQUEST_DISTANCE <const> = 3.0

local function startPair(pair)
    if not SEED.GetPlayer(pair.holder) or not SEED.GetPlayer(pair.target) then
        return
    end

    interactions.piggyback[('%d:%d'):format(pair.holder, pair.target)] = {
        holder = pair.holder,
        target = pair.target,
        emoteId = pair.emoteId,
        startedAt = os.time(),
    }

    m:EmitClient('interaction:startPiggyback', pair.holder, pair.target, pair.emoteId)
    m:EmitClient('interaction:getPiggybacked', pair.target, pair.holder, pair.emoteId)
end

m:OnNetCb('interaction:startPiggyback', function(playerId, reply, targetId, emoteId)
    local player, target, errorCode = m.ResolvePair(playerId, targetId, MAX_REQUEST_DISTANCE)

    if not player or not target then
        return reply(errorCode)
    end

    if m.GetPiggybackPair(playerId) or m.GetPiggybackPair(target.source) then
        return reply(0x1)
    end

    interactions.requests[target.source] = {
        requester = playerId,
        target = target.source,
        emoteId = type(emoteId) == 'string' and emoteId or nil,
        expiresAt = GetGameTimer() + 10000,
    }

    m:EmitClient('interaction:requestPiggyback', target.source, playerId)
    reply(nil)
end)

m:OnNet('interaction:acceptPiggyback', function(playerId, requesterId)
    local request = interactions.requests[playerId]

    if not request or request.requester ~= tonumber(requesterId) then
        return
    end

    interactions.requests[playerId] = nil
    startPair(request)
end)

m:OnNet('interaction:declinePiggyback', function(playerId, requesterId)
    local request = interactions.requests[playerId]

    if not request or request.requester ~= tonumber(requesterId) then
        return
    end

    interactions.requests[playerId] = nil
    m:EmitClient('interaction:piggybackError', request.requester, 0x1)
end)

m:OnNet('interaction:stopPiggyback', function(playerId, pairId)
    local pair = m.GetPiggybackPair(playerId)

    if not pair then
        return
    end

    interactions.piggyback[('%d:%d'):format(pair.holder, pair.target)] = nil

    m:EmitClient('interaction:applyPiggybackStop', pair.holder)
    m:EmitClient('interaction:applyPiggybackStop', pair.target)
end)

CreateThread(function()
    while true do
        Wait(5000)
        local now = GetGameTimer()

        for targetId, request in pairs(interactions.requests) do
            if request.expiresAt <= now then
                interactions.requests[targetId] = nil
            end
        end
    end
end)
