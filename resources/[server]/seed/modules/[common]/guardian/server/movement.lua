--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local SCFG = m.ServerConfig or {}

local samples = {}

m.LastMovement = samples

function m.GetMovementSample(playerId)
    return samples[playerId]
end

local function checkPlayer(playerId, player, maxSpeed)
    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return
    end

    local coords = m.GetEntityCoords(ped)

    if not coords then
        return
    end

    local now = GetGameTimer()
    local previous = samples[playerId]

    samples[playerId] = {
        coords = coords,
        at = now,
        speed = 0.0,
    }

    if not previous then
        return
    end

    local elapsed = (now - previous.at) / 1000.0

    if elapsed <= 0.0 then
        return
    end

    local delta = #(coords - previous.coords)
    local speed = delta / elapsed

    samples[playerId].speed = speed

    local ok, reason = m.ValidateMovementSample(previous, coords, elapsed, {
        maxSpeed = maxSpeed,
        skipped = m.IsDead(playerId) or m.IsBypassing(playerId),
    })

    if not ok then
        m.Report(playerId, 'movement.' .. reason, ('%.1f m in %.2fs (%.1f m/s)'):format(delta, elapsed, speed), 2)
    end
end

CreateThread(function()
    local interval = SCFG.MovementSampleMs or 1000

    while true do
        Wait(interval)

        for playerId, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                local inVehicle = player:GetVehicle() ~= nil
                checkPlayer(playerId, player, inVehicle and (SCFG.MaxVehicleSpeed or 95.0) or (SCFG.MaxFootSpeed or 14.0))
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    samples[source] = nil
end)
