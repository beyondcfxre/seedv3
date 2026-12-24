--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

local m = iAm('vehicle')
local CFG = m:CFG()

local target = Modules.Get('target')

local adminMod = Modules.Get('admin')

local DETECTION_DISTANCE <const> = 10.0

local SELL_TARGET_LABEL <const> = i18n("vehicle_target_give")
local RESPAWN_TARGET_LABEL <const> = i18n("vehicle_target_respawn")

local ownedVehiclesWithTarget = {}
local ownedVehiclesBlips = {}
local disabledVehiclesBlips = {}

local function respawnVehicle(vehicleEntity)
    if not AreAnyVehicleSeatsFree(vehicleEntity) then
        GAME.Notification(i18n("vehicle_occupied"))
        return
    end

    local vehicleState = Entity(vehicleEntity).state
    local vehicleIdentifier = vehicleState.identifier
    if not vehicleIdentifier then
        GAME.Notification(i18n("vehicle_not_owned"))
        return
    end

    m:TriggerServerCallback('respawnPlayerVehicle', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(m.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('vehicle_successfully_respawned'))
    end, NetworkGetNetworkIdFromEntity(vehicleEntity), m.GetVehicleDamagesSyncedProps(vehicleEntity), IsVehicleOnAllWheels(vehicleEntity))
end

local function initOwnedVehiclesScan()
    local vehiclesStillValid = {}

    while true do
        Wait(1000)

        local playerCoords <const> = CPlayer().Coords
        local vehicles <const> = m.GetStreamedVehicles()

        for i = 1, #vehicles do
            local vehicle = vehicles[i]

            if not DoesEntityExist(vehicle) or #(playerCoords - GetEntityCoords(vehicle)) >= DETECTION_DISTANCE then
                goto continue
            end

            if not NetworkGetEntityIsNetworked(vehicle) or rageE.RandomPopulation[GetEntityPopulationType(vehicle)] then
                goto continue
            end

            local vehicleState = Entity(vehicle).state

            local vehicleIdentifier = vehicleState.identifier
            if not vehicleIdentifier then
                goto continue
            end

            local vehicleSocietyId = vehicleState.societyId
            local isOwnedByPlayer = CPlayer.OwnsVehicle(vehicleIdentifier) or CPlayer.IsCharacterInSociety(vehicleSocietyId)
            if not isOwnedByPlayer and not adminMod.IsInStaffMode() then
                goto continue
            end

            vehiclesStillValid[vehicle] = true

            if not ownedVehiclesWithTarget[vehicle] then
                local vehicleTarget = target.Entity(vehicle, { distance = 2.0 })

                if isOwnedByPlayer and not vehicleSocietyId then
                    vehicleTarget:AddOption(SELL_TARGET_LABEL, 'hand-helping')
                        :ShowWhen(function()
                            return CPlayer().OnFoot
                        end)
                        :on('select', function(ctx)
                            TriggerEvent(m:EventFormatter('sellVehicle'), { entity = ctx.entity, hitCoords = ctx.coords })
                        end)
                end

                vehicleTarget:AddOption(RESPAWN_TARGET_LABEL, 'rotate-cw')
                    :ShowWhen(function()
                        return CPlayer().OnFoot
                    end)
                    :on('select', function(ctx)
                        respawnVehicle(ctx.entity)
                    end)

                ownedVehiclesWithTarget[vehicle] = vehicleTarget
            end

            ::continue::
        end

        for vehicle, vehicleTarget in pairs(ownedVehiclesWithTarget) do
            if not vehiclesStillValid[vehicle] then
                vehicleTarget:Destroy()
                ownedVehiclesWithTarget[vehicle] = nil
            end
        end

        table.wipe(vehiclesStillValid)
    end
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    initOwnedVehiclesScan()
end)

local function ensureVehicleBlip(vehicleId, coords)
    while not CPlayer.GetCharacterIdentifier() do
        Wait(0)
    end

    if disabledVehiclesBlips[vehicleId] then
        return
    end

    local vehicle = CPlayer.GetCharacterOwnedVehicle(vehicleId)
    if not vehicle then
        return
    end

    local vehicleName = vehicle.name or SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or 'Inconnu'
    local previousBlip = ownedVehiclesBlips[vehicleId]

    if not previousBlip then
        local blip = GAME.RegisterBlip(coords)

        blip:SetName(('%s [%s]'):format(vehicleName, vehicle.props.plate))
        blip:SetSprite(326)
        blip:SetColour(28)
        blip:SetDisplay(3)
        blip:Init()

        ownedVehiclesBlips[vehicleId] = blip
    else
        previousBlip:SetCoords(coords)
    end
end

m:OnNet('ensureVehiclesBlips', function(data)
    for i = 1, #data do
        local vehicleData = data[i]
        local vehicleId, coords = vehicleData[1], vehicleData[2]

        ensureVehicleBlip(vehicleId, coords)
    end
end)

m:OnNet('ensureVehicleBlip', ensureVehicleBlip)

local function removeVehicleBlip(vehicleId)
    local blip = ownedVehiclesBlips[vehicleId]
    if not blip then return end

    blip:Destroy()
    ownedVehiclesBlips[vehicleId] = nil
end

m:OnNet('removeVehicleBlip', removeVehicleBlip)

function m.SetOwnedVehicleBlipDisabled(vehicleId, disabled)
    disabledVehiclesBlips[vehicleId] = disabled or nil

    if disabled then
        removeVehicleBlip(vehicleId)
    end
end