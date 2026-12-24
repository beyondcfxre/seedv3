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

local SAMPLE_MS <const> = 15 * 1000

local lastSample = {}

CreateThread(function()
    while true do
        Wait(SAMPLE_MS)

        for playerId, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                local vehicle = player:GetVehicle()

                if vehicle then
                    local coords = GetEntityCoords(vehicle)
                    local previous = lastSample[playerId]

                    lastSample[playerId] = { vehicle = vehicle, coords = coords }

                    if previous and previous.vehicle == vehicle then
                        local distance = #(coords - previous.coords)

                        if distance > 1.0 and distance < 2000.0 then
                            m.RecordAction(player, 'vehicle:drive', distance, {
                                model = GetEntityModel(vehicle),
                                plate = GetVehicleNumberPlateText(vehicle),
                            })

                            m.RecordHeat(player, 'vehicle', coords)
                        end
                    end
                else
                    lastSample[playerId] = nil
                end
            end
        end
    end
end)

local function vehicleAction(player, sourceId, amount, meta)
    if player then
        m.RecordAction(player, sourceId, amount, meta)
    end
end

SEED.On('vehicle:sprayUsed', function(vehicle, playerId)
    local player = SEED.GetPlayer(playerId)
    vehicleAction(player, 'vehicle:spray', 1)
end)

SEED.On('vehicle:cleaned', function(vehicle, player)
    vehicleAction(player, 'vehicle:clean', 1)
end)

SEED.On('vehicle:flipped', function(player)
    vehicleAction(player, 'vehicle:flip', 1)
end)

AddEventHandler('playerDropped', function()
    lastSample[source] = nil
end)
