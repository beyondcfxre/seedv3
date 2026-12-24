--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

local CFG = m:CFG() or {}
local SAMPLE_MS <const> = 10 * 1000

local lastSample = {}

local function bucketOf(ped)
    if not GetEntityRoutingBucket then
        return 0
    end

    local ok, bucket = pcall(GetEntityRoutingBucket, ped)
    return ok and tonumber(bucket) or 0
end

CreateThread(function()
    while true do
        Wait(SAMPLE_MS)

        if CFG.Enabled ~= false and CFG.TrackMovement ~= false then
            for playerId, player in pairs(SEED.GetPlayers()) do
                if player:GetCharacter() then
                    local ped = player:GetPed()

                    if ped ~= 0 then
                        local bucket = bucketOf(ped)

                        if bucket == 0 or CFG.TrackMovementInInstances == true then
                            local coords = player:GetCoords()
                            local previous = lastSample[playerId]

                            lastSample[playerId] = { coords = coords, at = GetGameTimer() }

                            if previous then
                                local distance = #(coords - previous.coords)

                                if distance > 0.5 and distance < 1000.0 then
                                    m.RecordHeat(player, 'movement', coords)
                                    m.Metric('movement.meters', distance, 'counter')

                                    m.Record(m.EventKind.ACTION, {
                                        characterId = player:GetCharacterId(),
                                        accountId = player:GetAccountId(),
                                        source = 'movement:?',
                                        domain = 'movement',
                                        amount = distance,
                                        x = coords.x,
                                        y = coords.y,
                                        z = coords.z,
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    lastSample[source] = nil
end)
