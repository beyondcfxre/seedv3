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

function m.ResolvePair(playerId, targetId, maxDistance)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not player or not player:GetCharacter() then
        return nil, nil, 0x1
    end

    if not target or not target:GetCharacter() then
        return nil, nil, 0x4
    end

    if target.source == playerId then
        return nil, nil, 0x1
    end

    if not m.AreClose(player, target, maxDistance) then
        return nil, nil, 0x3
    end

    return player, target
end

function m:RelayToPair(playerId, eventName, ...)
    local pair = m.GetHostagePair(playerId) or m.GetPiggybackPair(playerId)

    if not pair then
        return
    end

    self:EmitClient(eventName, pair.holder, ...)
    self:EmitClient(eventName, pair.target, ...)
end

m:OnNet('drag:start', function(playerId, targetId)
    local player, target = m.ResolvePair(playerId, targetId, 2.5)

    if not player or not target then
        return
    end

    interactions.dragged[target.source] = player.source
    m:EmitClient('getDragged', target.source, player.source)
end)

m:OnNet('drag:stop', function(playerId, targetId)
    local target = SEED.GetPlayer(tonumber(targetId))

    if target then
        interactions.dragged[target.source] = nil
        m:EmitClient('getDragged', target.source, nil)
    end
end)

local FORCE_OUT_EVENTS <const> = {
    'forceOut:smash',
    'forceOut:reach',
    'forceOut:pull',
    'forceOut:end',
}

for _, eventName in ipairs(FORCE_OUT_EVENTS) do
    m:OnNet(eventName, function(playerId, ...)
        local player = SEED.GetPlayer(playerId)

        if not player or not player:GetCharacter() then
            return
        end

        SEED.Emit('peds:forceOut', eventName, playerId, ...)
    end)
end

local revolvers = {}

local function getRevolver(playerId, uid)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uid) ~= 'string' or not player:HasItem('revolver', 1) then
        return nil
    end

    local entry = revolvers[playerId]

    if not entry then
        entry = { bullets = 0, chamber = 0, lastActionAt = 0 }
        revolvers[playerId] = entry
    end

    return entry
end

m:OnNet('revolver:rollBarrel', function(playerId, uid)
    local revolver = getRevolver(playerId, uid)

    if not revolver then
        return
    end

    local now = GetGameTimer()

    if now - revolver.lastActionAt < 400 then
        return
    end

    revolver.lastActionAt = now
    revolver.chamber = math.random(1, 6)
end)

m:OnNet('revolver:putBulletInRevolver', function(playerId, uid)
    local revolver = getRevolver(playerId, uid)

    if not revolver then
        return
    end

    revolver.bullets = math.min(6, revolver.bullets + 1)
end)

m:OnNet('revolver:trigger', function(playerId, uid, shotKilled)
    local revolver = getRevolver(playerId, uid)

    if not revolver then
        return
    end

    if revolver.bullets > 0 then
        revolver.bullets = revolver.bullets - 1
    end

    SEED.Emit('peds:revolverTrigger', playerId, shotKilled == true)
end)

AddEventHandler('playerDropped', function()
    revolvers[source] = nil
end)
