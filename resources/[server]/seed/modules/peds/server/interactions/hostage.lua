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

local function setHostage(holderId, targetId)
    local pairId = ('%d:%d'):format(holderId, targetId)

    interactions.hostage[pairId] = {
        holder = holderId,
        target = targetId,
        startedAt = os.time(),
    }

    return pairId
end

local function clearHostage(holderId, targetId)
    interactions.hostage[('%d:%d'):format(holderId, targetId)] = nil
end

m:OnNetCb('interaction:takeHostage', function(playerId, reply, targetId)
    local player, target, errorCode = m.ResolvePair(playerId, targetId)

    if not player or not target then
        return reply(errorCode)
    end

    if m.GetHostagePair(playerId) or m.GetHostagePair(target.source) then
        return reply(0x1)
    end

    if (m:CFG() or {}).HostageInteraction == false then
        return reply(0x1)
    end

    setHostage(playerId, target.source)

    m:EmitClient('interaction:getTakenInHostage', target.source, playerId)
    reply(nil)
end)

m:OnNetCb('interaction:releaseHostage', function(playerId, reply, targetId)
    local player, target, errorCode = m.ResolvePair(playerId, targetId)

    if not player or not target then
        return reply(errorCode)
    end

    clearHostage(playerId, target.source)

    m:EmitClient('interaction:getReleasedHostage', target.source)
    m:EmitClient('interaction:forceReleaseHostage', playerId)

    reply(nil)
end)

m:OnNetCb('interaction:killHostage', function(playerId, reply, targetId)
    local player, target, errorCode = m.ResolvePair(playerId, targetId)

    if not player or not target then
        return reply(errorCode)
    end

    clearHostage(playerId, target.source)

    m:EmitClient('interaction:getKilledHostage', target.source)
    m:EmitClient('interaction:forceReleaseHostage', playerId)

    reply(nil)
end)
