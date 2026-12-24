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

m.ERRORS = m.ERRORS or {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_perms',
    [0x3] = 'too_far_away',
    [0x4] = 'player_not_found',
}

m.Interactions = m.Interactions or {
    hostage = {},
    piggyback = {},
    requests = {},
    dragged = {},
}

local interactions = m.Interactions

m.MAX_INTERACTION_DISTANCE = 3.0

function m.AreClose(a, b, distance)
    if not a or not b then
        return false
    end

    local maxDistance = distance or m.MAX_INTERACTION_DISTANCE
    return #(a:GetCoords() - b:GetCoords()) <= maxDistance
end

function m.GetHostagePair(playerId)
    for _, pair in pairs(interactions.hostage) do
        if pair.holder == playerId or pair.target == playerId then
            return pair
        end
    end

    return nil
end

function m.GetPiggybackPair(playerId)
    for _, pair in pairs(interactions.piggyback) do
        if pair.holder == playerId or pair.target == playerId then
            return pair
        end
    end

    return nil
end

function m.ClearInteractions(playerId)
    for id, pair in pairs(interactions.hostage) do
        if pair.holder == playerId or pair.target == playerId then
            interactions.hostage[id] = nil
        end
    end

    for id, pair in pairs(interactions.piggyback) do
        if pair.holder == playerId or pair.target == playerId then
            interactions.piggyback[id] = nil
        end
    end

    for id, request in pairs(interactions.requests) do
        if request.requester == playerId or request.target == playerId then
            interactions.requests[id] = nil
        end
    end

    interactions.dragged[playerId] = nil
end

AddEventHandler('playerDropped', function()
    local src = source
    local player = SEED.GetPlayer(src)

    if player then
        for _, pair in pairs(interactions.hostage) do
            local otherId = pair.holder == src and pair.target or pair.holder == src and pair.target or nil

            if otherId then
                m:EmitClient('interaction:forceReleaseHostage', otherId)
            end
        end

        for _, pair in pairs(interactions.piggyback) do
            local otherId = pair.holder == src and pair.target or pair.target == src and pair.holder or nil

            if otherId then
                m:EmitClient('interaction:applyPiggybackStop', otherId)
            end
        end
    end

    m.ClearInteractions(src)
end)

function m.HasPermission(playerId, permission)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and player:HasPermission(permission)
end
