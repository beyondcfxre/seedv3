--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("laboratories-gta5")

local utils = {}

function utils.CanInteractWithEntity(player, entity)
    return DoesEntityExist(entity) and NetworkGetEntityOwner(entity) == player
end

function utils.WaitPedHeading(ped, desiredHeading, tolerance)
    local timeout = GetGameTimer() + 3000
    tolerance = tolerance or 2.0

    while GetGameTimer() < timeout do
        Wait(100)

        local currentHeading = GetEntityHeading(ped)
        local diff = (currentHeading - desiredHeading + 180) % 360 - 180
        if math.abs(diff) < tolerance then
            return
        end
    end
end

function utils.EnsurePedHeading(ped, desiredHeading, tolerance)
    SetPedDesiredHeading(ped, desiredHeading)
    utils.WaitPedHeading(ped, desiredHeading, tolerance)
end

function utils.PlayPedAnim(ped, dict, name, duration)
    local free = GAME.RequestAnimDict(dict)
    TaskPlayAnim(ped, dict, name, 8.0, -8.0, duration or -1, 1, 0, false, false, false)
    free()
end

m.utils = utils
