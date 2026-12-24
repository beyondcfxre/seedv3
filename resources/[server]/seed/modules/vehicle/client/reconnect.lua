--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local CFG <const> = m:CFG().ReconnectInVehicle

if not CFG or not CFG.Enabled then
    return
end

local RETRY_INTERVAL <const> = 250
local BIGMAP_GUARD_DURATION <const> = 3000

local canStart = nil

m:OnNet('reconnectInVehicle:start', function(answer)
    canStart = answer
end)

local function pickSeat(vehicle, wantedSeat, cuffed)
    if IsVehicleSeatFree(vehicle, wantedSeat) then
        return wantedSeat
    end

    local lastSeat <const> = GetVehicleMaxNumberOfPassengers(vehicle) - 1

    if cuffed then
        for seat = lastSeat, 0, -1 do
            if IsVehicleSeatFree(vehicle, seat) then
                return seat
            end
        end

        return nil
    end

    for seat = 0, lastSeat do
        if IsVehicleSeatFree(vehicle, seat) then
            return seat
        end
    end

    return IsVehicleSeatFree(vehicle, -1) and -1 or nil
end

local function takeSeat(data)
    local deadline <const> = GetGameTimer() + CFG.SeatTimeout

    while canStart == nil do
        if GetGameTimer() >= deadline then
            return false
        end

        Wait(RETRY_INTERVAL)
    end

    while canStart == true and GetGameTimer() < deadline do
        local ped <const> = CPlayer().Ped
        local vehicle <const> = NetworkDoesNetworkIdExist(data.netId) and NetworkGetEntityFromNetworkId(data.netId) or 0

        if vehicle ~= 0 and DoesEntityExist(vehicle) then
            if IsEntityDead(vehicle) then
                return false
            end

            if data.trunk then
                FreezeEntityPosition(ped, false)
                return m.EnterVehicleTrunk(vehicle, data.trunkForced == true, true)
            end

            if GetVehiclePedIsIn(ped, false) == vehicle then
                return true
            end

            local seat <const> = pickSeat(vehicle, data.seat, data.cuffed)

            if not seat then
                return false
            end

            FreezeEntityPosition(ped, false)
            GAME.TaskWarpPedIntoVehicle(ped, vehicle, seat)
        end

        Wait(RETRY_INTERVAL)
    end

    return false
end

local function keepBigmapClosed()
    m:Thread(function()
        local deadline <const> = GetGameTimer() + BIGMAP_GUARD_DURATION

        while GetGameTimer() < deadline do
            if IsBigmapActive() then
                SetRadarBigmapEnabled(false, false)
            end

            Wait(0)
        end
    end)
end

SEED.On('playerSpawning', function(spawnInfo, firstSpawn)
    if not firstSpawn then
        return
    end

    local character <const> = CPlayer.Get('GM').character
    local data <const> = character and character.vehicleReturn

    if not data then
        return
    end

    character.vehicleReturn = nil

    spawnInfo.coords = data.coords
    spawnInfo.heading = data.heading

    spawnInfo.beforeFadeIn = function()
        local ped <const> = CPlayer().Ped

        FreezeEntityPosition(ped, true)

        local success <const>, result <const> = pcall(takeSeat, data)
        local isSeated <const> = success and result == true

        if not success then
            IO.Warn(('Failed to take a seat back in the vehicle: %s'):format(result))
        end

        FreezeEntityPosition(CPlayer().Ped, false)
        keepBigmapClosed()
        m:EmitServer('reconnectInVehicle:result', isSeated)

        if not isSeated then
            Wait(1000)
        end
    end
end)
