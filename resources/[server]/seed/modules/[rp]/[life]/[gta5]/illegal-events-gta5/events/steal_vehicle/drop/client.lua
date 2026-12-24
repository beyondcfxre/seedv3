--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local function setUpDriver(driver, skin)
    SetBlockingOfNonTemporaryEvents(driver, true)
    SetEntityInvincible(driver, true)
    SetPedCanBeDraggedOut(driver, false)
    SetPedCanBeKnockedOffVehicle(driver, rageE.KnockOffVehicle.NEVER)

    if skin and skin ~= "" then
        GAME.ApplyPedSkin(driver, json.decode(skin))
    end
end

local function ownsDriverAndVehicle(driver, vehicle)
    return NetworkHasControlOfEntity(driver) and NetworkHasControlOfEntity(vehicle)
end

local DRIVE_AWAY_SPEED <const> = 12.0

local function driveBuyerAway(bagName, delivery)
    local tasked, setUp, entering = false, false, false

    while true do
        local driver <const> = GetEntityFromStateBagName(bagName)
        local delivering <const> = driver ~= 0 and Entity(driver).state.stealVehicleDelivery

        if not delivering or not NetworkDoesNetworkIdExist(delivery.vehicleNetId) then
            break
        end

        local vehicle <const> = NetToVeh(delivery.vehicleNetId)

        if not NetworkHasControlOfEntity(driver) then
            tasked, entering = false, false
        else
            if not setUp then
                setUpDriver(driver, delivery.skin)

                setUp = true
            end

            if not IsPedInVehicle(driver, vehicle, false) then
                if not entering or GetScriptTaskStatus(driver, `SCRIPT_TASK_ENTER_VEHICLE`) == rageE.ScriptTaskStatus.FINISHED_TASK then
                    TaskEnterVehicle(driver, vehicle, -1, rageE.VehicleSeat.DRIVER, 1.0, rageE.EnterExitVehicleFlags.RESUME_IF_INTERRUPTED, 0)

                    entering = true
                end

                tasked = false
            elseif not ownsDriverAndVehicle(driver, vehicle) then
                tasked = false
            elseif not tasked then
                SetVehicleEngineOn(vehicle, true, true, false)
                TaskVehicleDriveWander(driver, vehicle, DRIVE_AWAY_SPEED, rageE.DrivingMode.STOP_FOR_CARS)

                tasked = true
            end
        end

        Wait(250)
    end
end

local HAND_OVER_VEHICLE_DISTANCE <const> = 10.0

m.StealVehicleDeliveryKinds[m.StealVehicleDeliveryNodeTypes.DROP] = {
    objectiveKey = "illegal_events_steal_vehicle_drive_buyer",

    IsVehicleReady = function(_, vehicle)
        return #(GetEntityCoords(vehicle) - CPlayer().Coords) <= HAND_OVER_VEHICLE_DISTANCE
    end,
}

AddStateBagChangeHandler("stealVehicleDelivery", nil, function(bagName, _, value)
    if not value then
        return
    end

    local driver = GetEntityFromStateBagName(bagName)
    local timeout <const> = GetGameTimer() + 5000

    while (driver == 0 or not NetworkDoesNetworkIdExist(value.vehicleNetId)) and GetGameTimer() < timeout do
        Wait(0)

        driver = GetEntityFromStateBagName(bagName)
    end

    if driver == 0 or not NetworkDoesNetworkIdExist(value.vehicleNetId) then
        return
    end

    m:Thread(function()
        m.RemoveStealVehicleBuyer(value.zoneId)

        driveBuyerAway(bagName, value)
    end)
end)
