--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")

local areasCleared = {}

if CHECK_SERVER_ID("unity") then
    table.insert(areasCleared, { coords = vec3(2047.101, 1492.319, 73.416), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(1293.149, 1252.802, 107.615), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(1233.936, 1271.142, 142.589), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(169.942, 1465.311, 238.763), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(-806.903, 1386.891, 247.889), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(-1478.148, 1547.778, 111.863), radius = 50.0 })
    table.insert(areasCleared, { coords = vec3(-3041.749, 1740.444, 35.809), radius = 50.0 })
end

m:OnStart(function()

    m:Thread(function()
        SetRandomBoats(false)

        SetRandomTrains(false)

        if IS_GTA5 then
            SetGarbageTrucks(false)
            SetCreateRandomCops(false)
            SetCreateRandomCopsNotOnScenarios(false)
            SetCreateRandomCopsOnScenarios(false)

            SetRelationshipBetweenGroups(1, `COP`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `MEDIC`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `FIREMAN`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `GANG_1`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `GANG_2`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `GANG_9`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `GANG_10`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_LOST`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_MEXICAN`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_FAMILY`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_BALLAS`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_MARABUNTE`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_CULT`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_SALVA`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_WEICHENG`, `PLAYER`)
            SetRelationshipBetweenGroups(1, `AMBIENT_GANG_HILLBILLY`, `PLAYER`)

            for i = 1, 16 do
                EnableDispatchService(i, false)
            end
        end
    end)

    if IS_GTA5 then
        while GlobalState.PopulationDisabled == nil do
            Wait(0)
        end

        local populationDisabled = GlobalState.PopulationDisabled

        if populationDisabled then
            SetPedPopulationBudget(0)
            SetVehiclePopulationBudget(0)
            SetNumberOfParkedVehicles(0)

            m:Thread(function()
                while true do
                    local PlayerCoords = CPlayer().Coords
                    local startCoords = PlayerCoords - 5000.0
                    local endCoords = PlayerCoords + 5000.0
                    RemoveVehiclesFromGeneratorsInArea(startCoords.x, startCoords.y, startCoords.z, endCoords.x, endCoords.y, endCoords.z)
                    Wait(0)
                end
            end)
        else
            SetNumberOfParkedVehicles(0)

            m:Thread(function()
                local pedPopulationDisabled = false
                local lastPedPopulationDisabled = 0
                local vehiclePopulationDisabled = false
                local lastVehiclePopulationDisabled = 0
                local DURATION_BEFORE_POPULATION_ENABLED_BACK <const> = 30000
                local MAX_LOCAL_PLAYERS_FOR_VEHICLE_POPULATION <const> = 10
                local MAX_SPEED_FOR_VEHICLE_POPULATION <const> = 41.66

                local forcePopulationDisabled = false

                local function applyPedPopulationState()
                    local disabled = forcePopulationDisabled or pedPopulationDisabled
                    SetPedPopulationBudget(disabled and 0 or 3)
                end

                local function applyVehiclePopulationState()
                    local disabled = forcePopulationDisabled or vehiclePopulationDisabled
                    SetVehiclePopulationBudget(disabled and 0 or 3)
                    SetDistantCarsEnabled(not disabled)
                end

                m:On('forceDisablePopulation', function(disabled)
                    forcePopulationDisabled = disabled == true
                    applyPedPopulationState()
                    applyVehiclePopulationState()
                end)

                local function shouldDisablePedPopulationTemporarily()
                    return m.IsAboveMaxPlayersForPopulation() or m.purgeEvent
                end

                local function shouldDisableVehiclePopulationTemporarily(disableAll)
                    if disableAll then
                        return true
                    end

                    local player = CPlayer()
                    if player.InVehicle and GetEntitySpeed(player.Vehicle) > MAX_SPEED_FOR_VEHICLE_POPULATION then
                        return true
                    end

                    return #SEED.GetPlayers() > MAX_LOCAL_PLAYERS_FOR_VEHICLE_POPULATION
                end

                while true do
                    if forcePopulationDisabled then
                        SetPedPopulationBudget(0)
                        SetVehiclePopulationBudget(0)
                    else
                        local now = GetGameTimer()
                        local disableAll = shouldDisablePedPopulationTemporarily()

                        if not pedPopulationDisabled then
                            if disableAll then
                                pedPopulationDisabled = true
                                lastPedPopulationDisabled = now
                                applyPedPopulationState()
                            end
                        elseif now - lastPedPopulationDisabled > DURATION_BEFORE_POPULATION_ENABLED_BACK and not disableAll then
                            pedPopulationDisabled = false
                            applyPedPopulationState()
                        end

                        if not vehiclePopulationDisabled then
                            if shouldDisableVehiclePopulationTemporarily(disableAll) then
                                vehiclePopulationDisabled = true
                                lastVehiclePopulationDisabled = now
                                applyVehiclePopulationState()
                            end
                        elseif now - lastVehiclePopulationDisabled > DURATION_BEFORE_POPULATION_ENABLED_BACK and not shouldDisableVehiclePopulationTemporarily(disableAll) then
                            vehiclePopulationDisabled = false
                            applyVehiclePopulationState()
                        end
                    end

                    Wait(500)
                end
            end)

            m:Thread(function()
                local offsetCoords = vec3(750.0, 750.0, 750.0)

                while true do
                    local PlayerCoords = CPlayer().Coords

                    for i = 1, #areasCleared do
                        if #(PlayerCoords - areasCleared[i].coords) < 100.0 then
                            local areaCleared <const> = areasCleared[i]
                            local coords = areaCleared.coords
                            ClearAreaOfVehicles(coords.x, coords.y, coords.z, areaCleared.radius, false, false, false, false, false, false, false)
                            ClearAreaOfPeds(coords.x, coords.y, coords.z, areaCleared.radius, false)
                        end
                    end

                    ClearAreaOfCops(PlayerCoords.x, PlayerCoords.y, PlayerCoords.z, 500.0, false)

                    local startCoords = PlayerCoords - offsetCoords
                    local endCoords = PlayerCoords + offsetCoords
                    RemoveVehiclesFromGeneratorsInArea(startCoords.x, startCoords.y, startCoords.z, endCoords.x, endCoords.y, endCoords.z)

                    Wait(0)
                end
            end)
        end
    elseif IS_RDR3 then
        while true do
            local PlayerCoords = CPlayer().Coords

            if disablePopulation then
                SetAmbientAnimalDensityMultiplierThisFrame(0.0)
                SetAmbientHumanDensityMultiplierThisFrame(0.0)
                SetAmbientPedDensityMultiplierThisFrame(0.0)
                SetScenarioAnimalDensityMultiplierThisFrame(0.0)
                SetScenarioHumanDensityMultiplierThisFrame(0.0)
                SetScenarioPedDensityMultiplierThisFrame(0.0)
                SetParkedVehicleDensityMultiplierThisFrame(0.0)
                SetRandomVehicleDensityMultiplierThisFrame(0.0)
                SetVehicleDensityMultiplierThisFrame(0.0)
            else

                for i = 1, #areasCleared, 1 do
                    local areaCleared <const> = areasCleared[i]

                    if #(PlayerCoords - areaCleared.coords) < 100 then
                        local coords = areaCleared.coords
                        ClearArea(coords.x, coords.y, coords.z, areaCleared.radius, 1048576 )
                    end
                end
            end

            Wait(0)
        end
    end

    m:Thread(function()
        local scanPedClothes <const>, endClothesScan <const> = m.ScanPedClothes, m.EndClothesScan
        local hasFindPed <const> = IS_GTA5 and type(FindFirstPed) == 'function'

        local function processPed(ped, localPlayerId)
            scanPedClothes(ped)

            if
                not IsPedAPlayer(ped) and
                (not NetworkGetEntityIsNetworked(ped) or (NetworkHasControlOfEntity(ped) and NetworkGetEntityOwner(ped) == localPlayerId))
            then
                if not IsEntityDead(ped) then
                    SetPedDropsWeaponsWhenDead(ped, false)
                end
            end
        end

        while true do
            local localPlayerId <const> = PlayerId()

            if hasFindPed then
                local handle, ped = FindFirstPed()
                if handle ~= -1 then
                    local ok = true
                    repeat
                        if ped and ped ~= 0 then
                            processPed(ped, localPlayerId)
                        end
                        ok, ped = FindNextPed(handle)
                    until not ok
                    EndFindPed(handle)
                end
            else
                local peds = GAME.GetPeds()
                for i = 1, #peds do
                    processPed(peds[i], localPlayerId)
                end
            end

            endClothesScan()

            Wait(500)
        end
    end)

end)
