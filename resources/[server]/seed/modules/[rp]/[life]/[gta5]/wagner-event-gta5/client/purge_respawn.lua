--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local CFG = m:CFG()
local mode = m.PurgeRespawnMode

local function findPurgeRespawnCoords(deathCoords)
    local origin = deathCoords or GetEntityCoords(PlayerPedId())
    local radius = CFG.PurgeRespawnRadius
    local targetDistance = radius - 0.5
    local minimumDistance = radius * 0.9
    local otherPlayers = {}

    for _, playerId in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(playerId)
        if ped ~= PlayerPedId() and DoesEntityExist(ped) and not IsEntityDead(ped) then
            otherPlayers[#otherPlayers + 1] = GetEntityCoords(ped)
        end
    end

    local bestCoords, bestScore = nil, -1
    local phase = math.random() * math.pi * 2

    for attempt = 1, 24 do
        if not GlobalState.PurgeEvent or not CPlayer().Dead then
            return nil
        end

        local angle = phase + attempt * math.pi / 12
        local found, coords = GetSafeCoordForPed(origin.x + math.cos(angle) * targetDistance, origin.y + math.sin(angle) * targetDistance, origin.z, false, 2 | 8)

        if found then
            local offset = #(coords - origin)
            if offset >= minimumDistance and offset <= radius
                and GAME.IsSpawnPointClear(coords, 3.0, true, nil, { [PlayerPedId()] = true }) then

                local nearestPlayer = radius * 2
                for _, playerCoords in ipairs(otherPlayers) do
                    nearestPlayer = math.min(nearestPlayer, #(coords - playerCoords))
                end

                local score = nearestPlayer + offset * 0.25
                if score > bestScore then bestCoords, bestScore = coords, score end
            end
        end

        if attempt % 3 == 0 then
            Wait(0)
        end
    end

    return bestCoords
end

function mode.prepareRespawn(action, deathCoords)
    if action == 'parachute' then return nil end
    return findPurgeRespawnCoords(deathCoords)
end

function mode.requestRespawn(action, proposedCoords, cb)
    m:TriggerServerCallback('respawnPurge', function(errorCode, respawnCoords)
        cb(respawnCoords, errorCode)

        if action == 'parachute' and not errorCode and not CPlayer().Dead then
            GiveWeaponToPed(PlayerPedId(), `GADGET_PARACHUTE`, 1, false, true)
        end
    end, action == 'parachute', proposedCoords)
end

function mode.onRespawnError(action, errorCode)
    if action == 'parachute' then
        GAME.Notification('Parachutage indisponible. Veuillez réessayer.')
    elseif errorCode == 'invalid_position' then
        GAME.Notification('Impossible de réapparaître ici. Veuillez réessayer.')
    end
end
