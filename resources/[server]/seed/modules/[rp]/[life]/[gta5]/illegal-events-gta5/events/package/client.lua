--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local target = Modules.Get("target")
local colours = Modules.Get("colours")

local event = m.GetEventFactory(m.AutoEventType.PACKAGE)

local missionVehicleNet = nil

local playerEnteredVehicleEventRegistered = false

local function playerEnteredVehicle(vehicle)
    if not CPlayer().IsDriver or not NetworkGetEntityIsNetworked(vehicle) then
        return
    end

    if missionVehicleNet == NetworkGetNetworkIdFromEntity(vehicle) then
        Wait(2000)

        if CPlayer().InVehicle and CPlayer().Vehicle == vehicle and CPlayer().IsDriver then
            event:EmitServer("vehicleHasBeenRecovered")
        end
    end
end

local STEPS <const> = {
    i18n("illegal_events_package_step_get"),
    i18n("illegal_events_package_step_deliver"),
}

local RIVAL_STEPS <const> = {
    i18n("illegal_events_package_step_get"),
    i18n("illegal_events_package_step_stop"),
}

event:on("started", function()
    local data <const> = event:GetCurrentEventData()
    m.SetObjectiveBlip(data.coords, 326, 1, i18n("vehicle"), true)
    m.SetMissionText(i18n("illegal_events_package_get_vehicle"), false, STEPS, 1)

    local zone = target.Circle({ coords = data.coords.xyz, radius = 2.0 }, { helpText = i18n("illegal_events_press_collect_vehicle"), marker = {} })
    m.SetMissionZone(1, zone, function()
        event:EmitServer("requestVehicle")
    end)
end)

event:OnClient("vehicleClaimed", function(vehicleNet, recruiterCoords, displayData)
    if playerEnteredVehicleEventRegistered then
        SEED.RemoveListener("playerEnteredVehicle", playerEnteredVehicle)
        playerEnteredVehicleEventRegistered = false
    end

    local colour <const> = colours.GetColour(displayData.colourId)
    local vehicle = GAME.GetEntityFromNetworkId(vehicleNet)
    GAME.TaskWarpPedIntoVehicle(CPlayer().Ped, vehicle, -1)
    m.SetMissionText(i18n("illegal_events_package_drive_hq", colour.rageFormat, displayData.label), false, STEPS, 2)
    m.SetObjectiveBlip(recruiterCoords.xyz, 438, colour.blipColour, "QG", true)
    m.ClearMissionZone(1)

    local zone = target.Circle({ coords = recruiterCoords.xyz, radius = 10.0 }, { helpText = i18n("illegal_events_press_deliver_vehicle") })
    m.SetMissionZone(1, zone, function()
        if CPlayer().InVehicle and CPlayer().IsDriver then
            event:EmitServer("vehicleDelivered", NetworkGetNetworkIdFromEntity(CPlayer().Vehicle))
        end
    end)
end)

event:OnClient("vehicleHasBeenTaken", function(isAlly, vehicleNet)
    missionVehicleNet = vehicleNet

    if isAlly then
        m.SetMissionText(i18n("illegal_events_package_escort"), false, STEPS, 2)
    else
        m.SetMissionText(i18n("illegal_events_package_stop"), false, RIVAL_STEPS, 2)
    end

    m.ClearAllMissionBlips()
    m.ClearAllMissionZones()

    if CPlayer().InVehicle then
        playerEnteredVehicle(CPlayer().Vehicle)
    end

    if not playerEnteredVehicleEventRegistered then
        SEED.On("playerEnteredVehicle", playerEnteredVehicle)
        playerEnteredVehicleEventRegistered = true
    end
end)

event:on('stopped', function()
    playerEnteredVehicleEventRegistered = false
    SEED.RemoveListener("playerEnteredVehicle", playerEnteredVehicle)
end)

event:OnClient("vehiclePosition", function(coords)
    local blip, pulseBlip = m.GetMissionBlip(2), m.GetMissionBlip(3)
    if not blip then
        m.SetMissionBlip(2, GAME.RegisterBlip(coords)
            :SetSprite(616)
            :SetColour(1)
            :SetName(i18n("illegal_events_target_vehicle"))
            :SetFlashes(true)
            :SetAsShortRange(false)
            :Init())

        m.SetMissionBlip(3, GAME.RegisterBlip(coords)
            :SetSprite(161)
            :SetScale(0.75)
            :Pulse()
            :Init())

        return
    end

    blip:SetCoords(coords)
    pulseBlip:SetCoords(coords)
end)