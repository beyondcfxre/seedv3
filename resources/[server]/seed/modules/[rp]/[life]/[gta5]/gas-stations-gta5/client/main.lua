--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("gas-stations-gta5")
local CFG = m:CFG()

local vehicleMod = Modules.Get("vehicle")
local entityStreamer = Modules.Get('entity-streamer')

local worldEditorMod = Modules.Get('world-editor')

local spawnedPumpEntities = {}

local function refreshSpawnedPumps()
    for i = 1, #spawnedPumpEntities do
        spawnedPumpEntities[i]:Delete()
    end

    table.wipe(spawnedPumpEntities)

    for i = 1, #(CFG.SpawnedPumps or {}) do
        local spawnedPumpCfg = CFG.SpawnedPumps[i]
        local model <const> = type(spawnedPumpCfg.model) == 'string' and GetHashKey(spawnedPumpCfg.model) or spawnedPumpCfg.model
        local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, model, spawnedPumpCfg.coords)

        streamableEntity:on('streamedIn', function(object)
            PlaceObjectOnGroundProperly(object, false)
            FreezeEntityPosition(object, true)
        end)

        spawnedPumpEntities[#spawnedPumpEntities + 1] = streamableEntity
    end
end

m:On('settingsInit', function()
    refreshSpawnedPumps()
    m.RefreshPumps()
end)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'SpawnedPumps') then
        refreshSpawnedPumps()
    end

    if worldEditorMod.HasSettingChanged(changed, 'PumpModels') or worldEditorMod.HasSettingChanged(changed, 'PumpGeometries') then
        m.RefreshPumps()
    end
end)

local LOW_FUEL <const> = 0.30
local LOW_FUEL_CHECK_MS <const> = 2000

local SWITCH_RATIO <const> = 0.8

local STATION_TYPE_BY_CLASS <const> = { [14] = 'boats', [15] = 'helicopters', [16] = 'planes' }

local shownStation = nil

local function hideLowFuelStation()
    local station <const> = shownStation

    shownStation = nil

    if station and station.blip and station.blip.blip then
        station.blip.blip:SetAsShortRange(true):SetFlashes(false)
    end
end

local function showLowFuelStation(station)
    if station == shownStation then
        return
    end

    hideLowFuelStation()

    shownStation = station
    station.blip.blip:SetAsShortRange(false):SetFlashes(true)
end

local function fillsAt(station, stationType)
    local coords <const> = m.GetStations()[station]

    if coords and station.blip and station.blip.blip and (station.type or 'default') == stationType and not m.IsOutOfService(coords) then
        return coords
    end
end

local function checkLowFuel()
    local vehicle <const> = CPlayer().Vehicle

    if vehicle == 0 or not CPlayer().IsDriver or m.GetNoTankReason(vehicle)
        or vehicleMod.GetVehicleFuelLevel(vehicle) > vehicleMod.GetVehicleMaxFuelLevel(vehicle) * LOW_FUEL then
        hideLowFuelStation()
        return
    end

    local stationType <const> = STATION_TYPE_BY_CLASS[GetVehicleClass(vehicle)] or 'default'
    local playerCoords <const> = CPlayer().Coords.xy
    local nearest, nearestDistance = nil, nil

    for station in pairs(m.GetStations()) do
        local coords <const> = fillsAt(station, stationType)

        if coords then
            local distance <const> = #(coords.xy - playerCoords)

            if not nearestDistance or distance < nearestDistance then
                nearest, nearestDistance = station, distance
            end
        end
    end

    if not nearest then
        hideLowFuelStation()
        return
    end

    local shownCoords <const> = shownStation and fillsAt(shownStation, stationType)

    if shownCoords and nearestDistance >= #(shownCoords.xy - playerCoords) * SWITCH_RATIO then
        return
    end

    local wasShown <const> = shownStation ~= nil

    showLowFuelStation(nearest)

    if not wasShown then
        GAME.Notification(i18n('low_fuel_nearest_station'))
    end
end

m:Thread(function()
    while true do
        checkLowFuel()
        Wait(LOW_FUEL_CHECK_MS)
    end
end)

m:OnStop(hideLowFuelStation)
