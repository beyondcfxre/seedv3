--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.FreezePlayer(freeze, withInvincibility)
    local playerId = PlayerId()
    local playerPed = PlayerPedId()

    SetPlayerControl(playerId, not freeze, 1 << 8)

    if IsPedInAnyVehicle(playerPed, false) then
        local pedVehicle = GetVehiclePedIsIn(playerPed, false)
        TaskLeaveVehicle(playerPed, pedVehicle, rageE.EVF.WARP_PED | rageE.EVF.DONT_WAIT_FOR_VEHICLE_TO_STOP)
    end

    ClearPedTasksImmediately(playerPed)
    FreezeEntityPosition(playerPed, freeze)

    if withInvincibility or not freeze then
        SetPlayerInvincible(playerId, freeze)
    end
end
