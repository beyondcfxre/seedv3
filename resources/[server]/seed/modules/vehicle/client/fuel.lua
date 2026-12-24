--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")
local CFG = m:CFG()

local FUEL_LEVEL_SYNC_DELAY <const> = 5000

function m.IsVehicleElectric(vehicle)
    return GetVehicleHasFlag(vehicle, 43)
end

local STATE_REFRESH_DELAY <const> = 5000
local stateVehicle, stateTakenAt, cachedState, cachedSpawnedRank = 0, 0, nil, nil
local cachedIsHandlingFuel, cachedFuelLevel, cachedLastFuelLevelSync = false, nil, nil

AddStateBagChangeHandler('spawnedRank', nil, function(bagName, _, value)
    if stateVehicle ~= 0 and GetEntityFromStateBagName(bagName) == stateVehicle then
        cachedSpawnedRank = value
    end
end)

AddStateBagChangeHandler('fuelLevel', nil, function(bagName, _, value)
    if stateVehicle ~= 0 and GetEntityFromStateBagName(bagName) == stateVehicle then
        cachedFuelLevel = value
    end
end)

AddStateBagChangeHandler('isHandlingFuel', nil, function(bagName, _, value)
    if stateVehicle ~= 0 and GetEntityFromStateBagName(bagName) == stateVehicle then
        cachedIsHandlingFuel = value == true
    end
end)

AddStateBagChangeHandler('lastFuelLevelSync', nil, function(bagName, _, value)
    if stateVehicle ~= 0 and GetEntityFromStateBagName(bagName) == stateVehicle then
        cachedLastFuelLevelSync = value
    end
end)

function m.TickFuelLevel(vehicle, vehicleSpeed)
    if not GetIsVehicleEngineRunning(vehicle) then
        return
    end

    local timeNow <const> = GetGameTimer()

    if vehicle ~= stateVehicle or timeNow - stateTakenAt > STATE_REFRESH_DELAY then
        stateVehicle, stateTakenAt, cachedState = vehicle, timeNow, Entity(vehicle).state
        cachedSpawnedRank = cachedState.spawnedRank
        cachedIsHandlingFuel = cachedState.isHandlingFuel == true
        cachedFuelLevel = cachedState.fuelLevel
        cachedLastFuelLevelSync = cachedState.lastFuelLevelSync
    end

    local vehState = cachedState
    local isHandlingFuel = cachedIsHandlingFuel
    local syncedFuelLevel = cachedFuelLevel
    local fuelLevel = nil

    if not isHandlingFuel then
        if syncedFuelLevel then
            fuelLevel = syncedFuelLevel
            SetVehicleFuelLevel(vehicle, syncedFuelLevel)
        else
            fuelLevel = m.GetVehicleMaxFuelLevel(vehicle)
        end

        cachedIsHandlingFuel = true
        vehState:set("isHandlingFuel", true, false)
    else
        fuelLevel = GetVehicleFuelLevel(vehicle)
    end

    local formattedVehSpeed = math.max(vehicleSpeed, 1.38)
    local fuelConsumption = formattedVehSpeed / 15000

    if cachedSpawnedRank then
        fuelConsumption = (fuelConsumption * (CFG.RanksFuelConsumptionMultipliers[cachedSpawnedRank] or 1.0))
    end

    fuelLevel = fuelLevel - fuelConsumption

    if fuelLevel < 0 then
        fuelLevel = 0
    end

    SetVehicleFuelLevel(vehicle, fuelLevel)

    if not syncedFuelLevel or math.abs(syncedFuelLevel - fuelLevel) > 0.2 then
        local lastFuelLevelSync = cachedLastFuelLevelSync
        if not lastFuelLevelSync or lastFuelLevelSync + FUEL_LEVEL_SYNC_DELAY < timeNow then
            cachedFuelLevel = fuelLevel
            cachedLastFuelLevelSync = timeNow
            vehState:set("fuelLevel", fuelLevel, true)
            vehState:set("lastFuelLevelSync", timeNow, false)
        end
    end
end

function m.SetVehicleFuelLevel(vehicle, fuelLevel)
    local maxFuel = m.GetVehicleMaxFuelLevel(vehicle)
    if fuelLevel < 0 then
        fuelLevel = 0
    elseif fuelLevel > maxFuel then
        fuelLevel = maxFuel
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        SetVehicleFuelLevel(vehicle, fuelLevel)
        return
    end

    if not NetworkHasControlOfEntity(vehicle) then
        return
    end

    local vehState = Entity(vehicle).state
    vehState:set("fuelLevel", fuelLevel, true)
    vehState:set("lastFuelLevelSync", GetGameTimer(), false)
    SetVehicleFuelLevel(vehicle, fuelLevel)
end

SEED.On('game:props:setFuelLevel', m.SetVehicleFuelLevel)

m:OnNet('fuelLevelSet', function(vehicleNetId, fuelLevel)
    local vehicle <const> = NetworkGetEntityFromNetworkId(vehicleNetId)

    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        m.SetVehicleFuelLevel(vehicle, fuelLevel)
    end
end)

function m.GetVehicleFuelLevel(vehicle)
    if CPlayer().Vehicle == vehicle and CPlayer().IsDriver then
        return GetVehicleFuelLevel(vehicle)
    end

    return Entity(vehicle).state.fuelLevel or GetVehicleFuelLevel(vehicle)
end

function m.GetVehicleMaxFuelLevel(vehicle)
    local vehicleFuelCapacity = GetVehicleHandlingFloat(vehicle, "CHandlingData", "fPetrolTankVolume")
    if vehicleFuelCapacity < 20.0 then
        return 20.0
    end

    return vehicleFuelCapacity
end

local FUEL_BONES <const> = { 'petrolcap', 'petroltank', 'petroltank_l', 'petroltank_r', 'wheel_lr' }

local WHEEL_LIFT <const> = vec3(0.0, 0.0, 0.15)

local HELICOPTER_CLASS <const> = 15

local HELICOPTER_FUEL_HEIGHTS <const> = { 1.2, 1.0, 1.4, 0.7 }
local HELICOPTER_FALLBACK_X <const> = -1.0

local GUNWALE_STEP <const> = 0.5
local GUNWALE_INSET <const> = 0.25
local GUNWALE_LIFT <const> = 0.3

local HULL_CLEARANCE <const> = 0.1

local helicopterLifts = {}

local gunwales = {}

local function probeVehicle(vehicle, from, to)
    local a <const> = GetOffsetFromEntityInWorldCoords(vehicle, from.x, from.y, from.z)
    local b <const> = GetOffsetFromEntityInWorldCoords(vehicle, to.x, to.y, to.z)
    local _, hit <const>, coords <const>, _, entity <const> = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, rageE.TraceFlags.IntersectVehicles, 0, rageE.TraceOptionFlags.OptionDefault))

    if not hit or hit == 0 or entity ~= vehicle then
        return nil
    end

    return GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z)
end

local function helicopterLift(vehicle, boneIndex)
    local model <const> = GetEntityModel(vehicle)
    local known <const> = helicopterLifts[model]

    if known then
        return known
    end

    local min <const> = GetModelDimensions(model)
    local boneCoords <const> = GetWorldPositionOfEntityBone(vehicle, boneIndex)
    local bone <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, boneCoords.x, boneCoords.y, boneCoords.z)

    for i = 1, #HELICOPTER_FUEL_HEIGHTS do
        local z <const> = min.z + HELICOPTER_FUEL_HEIGHTS[i]
        local hit <const> = probeVehicle(vehicle, vec3(min.x, bone.y, z), vec3(0.0, bone.y, z))

        if hit then
            local lift <const> = vec3(hit.x - HULL_CLEARANCE, bone.y, z) - bone

            helicopterLifts[model] = lift

            return lift
        end
    end

    return vec3(HELICOPTER_FALLBACK_X, bone.y, min.z + HELICOPTER_FUEL_HEIGHTS[1]) - bone
end

local function gunwaleOf(vehicle, side, min, max)
    local model <const> = GetEntityModel(vehicle)
    local byModel = gunwales[model]
    local known <const> = byModel and byModel[side]

    if known then
        return known
    end

    local x <const> = side < 0 and min.x + GUNWALE_INSET or max.x - GUNWALE_INSET
    local heights <const> = {}
    local minY, maxY = nil, nil

    for y = min.y, max.y, GUNWALE_STEP do
        local hit <const> = probeVehicle(vehicle, vec3(x, y, max.z + 0.5), vec3(x, y, min.z - 0.5))

        if hit then
            heights[#heights + 1] = hit.z
            minY, maxY = minY or y, y
        end
    end

    if #heights == 0 then
        return nil
    end

    table.sort(heights)

    local gunwale <const> = { z = heights[(#heights + 1) // 2] + GUNWALE_LIFT, minY = minY, maxY = maxY }

    byModel = byModel or {}
    byModel[side] = gunwale
    gunwales[model] = byModel

    return gunwale
end

function m.GetVehicleFuelBone(vehicle)
    for i = 1, #FUEL_BONES do
        local boneIndex <const> = GetEntityBoneIndexByName(vehicle, FUEL_BONES[i])

        if boneIndex ~= -1 then
            if FUEL_BONES[i] == 'wheel_lr' then
                return FUEL_BONES[i], WHEEL_LIFT
            end

            if GetVehicleClass(vehicle) == HELICOPTER_CLASS then
                return FUEL_BONES[i], helicopterLift(vehicle, boneIndex)
            end

            return FUEL_BONES[i], nil
        end
    end

    return nil, nil
end

function m.GetVehicleFuelPoint(vehicle, from)
    local fuelBone <const>, lift <const> = m.GetVehicleFuelBone(vehicle)

    if fuelBone then
        local coords <const> = GetWorldPositionOfEntityBone(vehicle, GetEntityBoneIndexByName(vehicle, fuelBone))

        if not lift then
            return coords
        end

        local offset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z) + lift

        return GetOffsetFromEntityInWorldCoords(vehicle, offset.x, offset.y, offset.z)
    end

    local min <const>, max <const> = GetModelDimensions(GetEntityModel(vehicle))
    local origin <const> = from or CPlayer().Coords
    local relative <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, origin.x, origin.y, origin.z)
    local side <const> = relative.x < 0.0 and -1 or 1
    local gunwale <const> = gunwaleOf(vehicle, side, min, max)

    if gunwale then
        local y <const> = math.max(gunwale.minY, math.min(gunwale.maxY, relative.y))

        return GetOffsetFromEntityInWorldCoords(vehicle, side < 0 and min.x or max.x, y, gunwale.z)
    end

    local best, bestDistance = nil, nil

    for _, x in ipairs({ min.x, max.x }) do
        for _, y in ipairs({ min.y, max.y }) do
            local corner <const> = GetOffsetFromEntityInWorldCoords(vehicle, x, y, (min.z + max.z) / 2.0)
            local distance <const> = #(corner - origin)

            if not bestDistance or distance < bestDistance then
                best, bestDistance = corner, distance
            end
        end
    end

    return best
end
