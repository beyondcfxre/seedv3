--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("vehicle-dealer")
local CFG = s:Get("cfg")

local entityStreamer = Modules.Get("entity-streamer")

local function spawnDisplayVehicle(object, model)
    local vehicle <const> = GAME.SpawnVehicle(model, GetEntityCoords(object), GetEntityHeading(object), false, true)
    local _, turntableMax <const> = GetModelDimensions(GetEntityModel(object))
    local vehicleMin <const> = GetModelDimensions(GetEntityModel(vehicle))
    local coords <const> = GetOffsetFromEntityInWorldCoords(object, 0.0, 0.0, turntableMax.z - vehicleMin.z)

    SetEntityCoordsNoOffset(vehicle, coords.x, coords.y, coords.z, false, false, false)
    FreezeEntityPosition(vehicle, true)
    SetEntityInvincible(vehicle, true)
    SetVehicleDoorsLocked(vehicle, rageE.VehicleLockState.CANNOT_ENTER)

    return vehicle
end

function s.SpawnTurntable(turntable)
    local coords <const> = turntable.coords
    local streamable <const> = entityStreamer.StreamableEntity(rageE.EntityType.Object, CFG.TurntableModel, coords)
    local vehicle = nil

    streamable.noOffset = true

    streamable:on("streamedIn", function(object)
        FreezeEntityPosition(object, true)

        if turntable.model then
            local spawned <const> = spawnDisplayVehicle(object, turntable.model)

            if streamable:GetHandle() ~= object then
                GAME.DeleteEntity(spawned)
                return
            end

            vehicle = spawned
        end

        m:Thread(function()
            while streamable:GetHandle() == object do
                local heading <const> = coords.w + GetGameTimer() / 1000 * CFG.TurntableSpeed % 360.0

                SetEntityHeading(object, heading)

                if vehicle then
                    SetEntityHeading(vehicle, heading)
                end

                Wait(0)
            end
        end)
    end)

    streamable:on("streamedOut", function()
        if vehicle then
            GAME.DeleteEntity(vehicle)
            vehicle = nil
        end
    end)

    return streamable
end
