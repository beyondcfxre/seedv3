--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local denySwapSeat = false

local function getPlayerSeatIndex(playerPed, vehicle)
    for i = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if GetPedInVehicleSeat(vehicle, i) == playerPed then
            return i
        end
    end

    return nil
end

local function swapSeat(seatIndex, requestSwap)
    local playerPed = CPlayer().Ped
    local vehicle = CPlayer().Vehicle

    local currentSeat = getPlayerSeatIndex(playerPed, vehicle)
    if currentSeat == seatIndex or CPlayer().Dead then
        return
    end

    if not requestSwap then
        CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, true)
        SetEntityVisible(playerPed, false, false)
        ClearPedTasks(playerPed, true)
        TaskLeaveVehicle(playerPed, vehicle, rageE.EVF.WARP_PED | rageE.EVF.DONT_WAIT_FOR_VEHICLE_TO_STOP)
    end

    local pedInSeat = GetPedInVehicleSeat(vehicle, seatIndex)
    if pedInSeat ~= 0 then
        if pedInSeat == playerPed then
            return
        end

        denySwapSeat = false

        if requestSwap then
            local targetPlayer = NetworkGetPlayerIndexFromPed(pedInSeat)
            local targetPlayerServerId = GetPlayerServerId(targetPlayer)

            m:EmitServerCb('requestSeatSwap', function(err)
                if err then
                    GAME.Notification(type(err) == "string" and err or i18n("vehicle_swap_seat_failed"))
                    denySwapSeat = true
                end
            end, currentSeat, targetPlayerServerId, NetworkGetNetworkIdFromEntity(vehicle), seatIndex)
        end

        local expiryTime = GetGameTimer() + 10500
        local timedOut = false
        while not denySwapSeat do
            if GetPedInVehicleSeat(vehicle, seatIndex) == 0 then
                break
            end
            if expiryTime < GetGameTimer() then
                timedOut = true
                break
            end
            Wait(0)
        end

        if denySwapSeat then
            return
        end

        if timedOut then
            SetEntityVisible(playerPed, true, false)
            GAME.Notification(i18n("vehicle_swap_seat_failed"))

            Wait(0)
            CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, false)

            return
        end
    end

    SetEntityVisible(playerPed, true, false)
    SetPedIntoVehicle(playerPed, vehicle, seatIndex)

    Wait(0)
    CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, false)
end

m.SwapSeat = swapSeat

m:OnNet('askForSwapSeat', function(seatIndex, name)
    GAME.ChoiceNotification(i18nU("car"), i18n("vehicle_swap_seat_subtitle"), i18n("vehicle_swap_seat_request", name), nil, nil, function()
        if CPlayer().Dead then
            m:EmitServer('denySwapSeat')
            return
        end

        swapSeat(seatIndex, false)
        m:EmitServer('acceptSwapSeat')
    end, function()
        m:EmitServer('denySwapSeat')
    end)
end)

m:OnNet('rejectAskForSwapSeat', function()
    denySwapSeat = true
    GAME.Notification(i18n("vehicle_swap_seat_refused"))
end)
