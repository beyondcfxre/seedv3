--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local target = Modules.Get('target')

local rageMenu = Modules.Get('rage-menu')

local insideZones = 0

local function isDriving()
    local player = CPlayer()

    return player.InVehicle and GetPedInVehicleSeat(player.Vehicle, -1) == player.Ped
end

function m.CreateParkingZone(points, label, onPress, controlId)
    controlId = controlId or 'context_primary'

    local placed = m.GetParkingPoints(points)
    if #placed < 3 then
        return nil
    end

    local zone = target.Polygon({ points = placed })
    local control <const> = GAME.GetControl(controlId)

    zone:ShowWhen(isDriving)

    zone:on('entered', function()
        local hint = rageMenu.InstructionalButton.New()
        hint:Add(label, controlId)
        hint:Visible(true)
        insideZones = insideZones + 1

        local claim <const> = control:Claim()

        while zone:IsIn() do
            if claim:JustReleased() then
                onPress()
            end

            hint:Draw()
            Wait(0)
        end

        claim:Release()
        insideZones = insideZones - 1
        hint:Destroy()
    end)

    return zone
end

function m.IsInParkingZone()
    return insideZones > 0
end
