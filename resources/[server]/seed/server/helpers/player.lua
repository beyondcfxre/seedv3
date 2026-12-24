--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ServerPlayer = {}

function ServerPlayer.GetNearby(coords, radius, exceptSource)
    local nearby = {}
    local radiusSquared = radius * radius

    for source, player in pairs(SEED.GetPlayers()) do
        if source ~= exceptSource then
            local playerCoords = player:GetCoords()
            local dx, dy, dz = coords.x - playerCoords.x, coords.y - playerCoords.y, coords.z - playerCoords.z

            if dx * dx + dy * dy + dz * dz <= radiusSquared then
                nearby[#nearby + 1] = player
            end
        end
    end

    return nearby
end

function ServerPlayer.GetClosest(coords, exceptSource)
    local closest, closestDistance = nil, math.huge

    for source, player in pairs(SEED.GetPlayers()) do
        if source ~= exceptSource then
            local distance = #(player:GetCoords() - coords)

            if distance < closestDistance then
                closest, closestDistance = player, distance
            end
        end
    end

    return closest, closestDistance
end

function ServerPlayer.Resolve(needle)
    if type(needle) == 'number' then
        return SEED.GetPlayer(needle)
    end

    if type(needle) ~= 'string' or needle == '' then
        return nil
    end

    local asNumber = tonumber(needle)

    if asNumber then
        return SEED.GetPlayer(math.tointeger(asNumber))
    end

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacterId() == needle or player:GetAccountId() == needle then
            return player
        end
    end

    local lowered = needle:lower()

    for _, player in pairs(SEED.GetPlayers()) do
        local name = (player:GetFullName() or player:GetName()):lower()

        if name:sub(1, #lowered) == lowered then
            return player
        end
    end

    return nil
end

function ServerPlayer.IsLoaded(playerId)
    return SEED.GetPlayer(playerId) ~= nil
end

function ServerPlayer.HasPermission(playerId, permission)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and player:HasPermission(permission)
end
