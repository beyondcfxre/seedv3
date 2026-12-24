--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")
local CFG = m:CFG()

local wear = nil
local wearLevel = 0
local mileage = nil
local lastMileageTick = 0

function m.GetMileageMaxSpeed(vehicle)
    if not wear then
        return 0.0
    end

    local maxSpeed = GetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveMaxFlatVel") * 1.2 / 3.6

    return maxSpeed * (1.0 - wear.topSpeedLoss / 100)
end

function m.GetMileageWearLevel()
    if not mileage then
        return nil, nil
    end

    return wearLevel, #(CFG.MileageWearTiers or {})
end

function m.GetMileagePowerMultiplier()
    return wear and 1.0 - wear.powerLoss / 100 or 1.0
end

function m.TickMileage(vehicleSpeed)
    local timeNow = GetGameTimer()
    local elapsed = math.min(timeNow - lastMileageTick, 1000)

    lastMileageTick = timeNow

    if mileage then
        mileage = mileage + vehicleSpeed * elapsed / 1000000.0
    end
end

m:OnNet("mileageUpdated", function(vehicleNetId, vehicleMileage, vehicleWear)
    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if vehicle == 0 or vehicle ~= CPlayer().Vehicle then
        return
    end

    if vehicleWear and (not wear or vehicleWear.km > wear.km) then
        GAME.Notification(i18n("vehicle_needs_service"))
    end

    wear = vehicleWear
    wearLevel = 0
    mileage = vehicleMileage

    for _, tier in ipairs(vehicleWear and CFG.MileageWearTiers or {}) do
        if tier.km <= vehicleWear.km then
            wearLevel = wearLevel + 1
        end
    end

    SetVehicleMaxSpeed(vehicle, m.GetMileageMaxSpeed(vehicle))
end)

SEED.On("playerEnteredVehicle", function(vehicle)
    wear = nil
    mileage = nil

    if CPlayer().IsDriver and Entity(vehicle).state.identifier then
        m:EmitServer("requestMileage", NetworkGetNetworkIdFromEntity(vehicle))
    end
end)
