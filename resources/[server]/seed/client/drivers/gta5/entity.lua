--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local peds = SEED.Entities.Peds
local objects = SEED.Entities.Objects
local vehicles = SEED.Entities.Vehicles

local isNinja = MATCH_PROJECT('rp:ninja')
local ninjaModule = Modules.Get("ninja-core")

function SEED.Teleport(entity, coords, options)
    if entity == -1 then
        entity = PlayerPedId()
    end

    if not options then
        options = {}
    end
    options.ignoreWater = not not options.ignoreWater

    local screenFadeOutMs = options.screenFadeOutMs or options.screenFadeMs
    local screenFadeInMs = options.screenFadeInMs or options.screenFadeMs

    if screenFadeOutMs ~= nil then
        DoScreenFadeOut(screenFadeOutMs)

        while not IsScreenFadedOut() do
            Wait(0)
        end
    end

    local function setCoords(_coords)
        if isNinja then
            ninjaModule = ninjaModule or Modules.Get("ninja-core")

            if ninjaModule and ninjaModule.IsCombatModeActive() then
                entity = ninjaModule.GetPlayerCollider() or entity
            end
        end

        FreezeEntityPosition(entity, true)

        if options.withVehicle then
            local playerPed = PlayerPedId()
            local veh = GetVehiclePedIsIn(playerPed, false)

            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == playerPed then
                if options.noOffset then
                    SetEntityCoordsNoOffset(veh, _coords.x, _coords.y, _coords.z, true, true, true)
                else
                    SetPedCoordsKeepVehicle(entity, _coords.x, _coords.y, _coords.z)
                end
            else
                if options.noOffset then
                    SetEntityCoordsNoOffset(entity, _coords.x, _coords.y, _coords.z, true, true, true)
                else
                    SetEntityCoords(entity, _coords.x, _coords.y, _coords.z, false, true, true, true)
                end
            end
        elseif options.noOffset then
            SetEntityCoordsNoOffset(entity, _coords.x, _coords.y, _coords.z, true, true, true)
        else
            SetEntityCoords(entity, _coords.x, _coords.y, _coords.z, false, true, true, true)
        end

        if options.heading then
            SetEntityHeading(entity, options.heading)
        end
    end

    setCoords(coords)

    if not options.findGround then
        SEED.RequestCollisionAtCoords(coords, 50.0, function()
            setCoords(coords)
        end)

        if options.waitEntityCollisions then
            while not HasCollisionLoadedAroundEntity(entity) do
                Wait(0)
                setCoords(coords)
            end
        end
    else
        local zCoords = SEED.GetLowestGroundZForCoords(coords)
        setCoords(vec3(coords.x, coords.y, zCoords + 1.0))
    end

    FreezeEntityPosition(entity, false)

    if options.camRelativeHeading ~= nil and entity == PlayerPedId() then
        SetGameplayCamRelativeHeading(options.camRelativeHeading)
    end

    if screenFadeInMs ~= nil then
        DoScreenFadeIn(screenFadeInMs)
    end
end

function SEED.SpawnObjectLocal(modelName, coords)
    local model = type(modelName) == "number" and modelName or GetHashKey(modelName)

    local object = CreateObject(model, coords.x, coords.y, coords.z, false, false, false)

    SetEntityAsMissionEntity(object, false, false)

    objects[object] = true

    return object
end

function SEED.SpawnObject(modelName, coords, isNetworked, dynamic, noOffset, ignoreCollisions)
    local model = type(modelName) == "number" and modelName or GetHashKey(modelName)

    if isNetworked == nil then isNetworked = false end
    if dynamic == nil then dynamic = true end
    if noOffset == nil then noOffset = false end

    local freeModel = SEED.RequestModel(model)

    local object
    if noOffset then
        object = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, isNetworked, false, dynamic)
    else
        object = CreateObject(model, coords.x, coords.y, coords.z, isNetworked, false, dynamic)
    end

    freeModel()

    if rawtype(coords) == 'vector4' then
        SetEntityHeading(object, coords.w)
    end

    if isNetworked then
        local networkId = NetworkGetNetworkIdFromEntity(object)
        SetNetworkIdCanMigrate(networkId, true)
    end

    SetEntityAsMissionEntity(object, false, false)

    objects[object] = true

    if not ignoreCollisions then
        local failTimer = GetGameTimer() + 2000
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        while not HasCollisionLoadedAroundEntity(object) and failTimer > GetGameTimer() do
            Wait(0)
        end
    end

    return object
end

function SEED.SpawnVehicle(modelName, coords, heading, isNetworked, ignoreCollisions)
    local model = type(modelName) == "number" and modelName or GetHashKey(modelName)
    if isNetworked == nil then isNetworked = false end

    if not IsModelInCdimage(model) then
        return 0
    end

    local freeModel = SEED.RequestModel(model)
    local vehicle = CreateVehicle(model, coords.x, coords.y, coords.z, heading, isNetworked, false)
    freeModel()

    if isNetworked then
        local networkId = NetworkGetNetworkIdFromEntity(vehicle)
        SetNetworkIdCanMigrate(networkId, true)
    end

    SetEntityAsMissionEntity(vehicle, false, false)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    SetVehicleNeedsToBeHotwired(vehicle, false)
    SetVehRadioStation(vehicle, "OFF")
    SetVehicleAutoRepairDisabled(vehicle, true)

    vehicles[vehicle] = true

    if not ignoreCollisions then
        local failTimer = GetGameTimer() + 2000
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        while not HasCollisionLoadedAroundEntity(vehicle) and failTimer > GetGameTimer() do
            Wait(0)
        end
    end

    return vehicle
end

function SEED.SpawnPed(modelName, coords, heading, isNetworked, ignoreCollisions)
    local model = type(modelName) == "number" and modelName or GetHashKey(modelName)
    if isNetworked == nil then isNetworked = false end

    local freeModel = SEED.RequestModel(model)
    local ped = CreatePed(0, model, coords.x, coords.y, coords.z, heading, isNetworked, false)
    freeModel()

    peds[ped] = true

    if isNetworked then
        local networkId = NetworkGetNetworkIdFromEntity(ped)
        SetNetworkIdCanMigrate(networkId, true)
    end

    SetEntityAsMissionEntity(ped, false, false)

    if not ignoreCollisions then
        local failTimer = GetGameTimer() + 2000
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        while not HasCollisionLoadedAroundEntity(ped) and failTimer > GetGameTimer() do
            Wait(0)
        end
    end

    return ped
end

function SEED.GetEntityProperties(entity)
    local entityType = GetEntityType(entity)

    if entityType == rageE.EntityType['Vehicle'] then
        local extras = {}

        for id = 0, 12 do
            if DoesExtraExist(entity, id) then
                extras[tostring(id)] = IsVehicleExtraTurnedOn(entity, id)
            end
        end

        local primaryColor, secondaryColor = GetVehicleColours(entity)
        local pearlescentColor, wheelColor = GetVehicleExtraColours(entity)
        local vehiclesColoursNum = GTA5.GetVehiclesColoursNum()
        local mods = {}

        for modType = 0, rageE.ModTypeNUM - 1 do
            if GTA5.IsVehicleModAToggle(modType) then
                mods[tostring(modType)] = IsToggleModOn(entity, modType)
            else
                mods[tostring(modType)] = GetVehicleMod(entity, modType)
            end
        end

        return {
            model = GetEntityModel(entity),

            plate = Utils.String.Trim(GetVehicleNumberPlateText(entity)),
            plateIndex = GetVehicleNumberPlateTextIndex(entity),

            bodyHealth = Utils.Math.Round(GetVehicleBodyHealth(entity), 1),
            engineHealth = Utils.Math.Round(GetVehicleEngineHealth(entity), 1),

            fuelLevel = Utils.Math.Round(GetVehicleFuelLevel(entity), 1),
            dirtLevel = Utils.Math.Round(GetVehicleDirtLevel(entity), 1),

            color1 = primaryColor > vehiclesColoursNum and ((primaryColor - vehiclesColoursNum) + 1000) or primaryColor,
            color2 = secondaryColor > vehiclesColoursNum and ((secondaryColor - vehiclesColoursNum) + 1000) or secondaryColor,

            customColor1 = { GetVehicleCustomPrimaryColour(entity) },
            customColor2 = { GetVehicleCustomSecondaryColour(entity) },

            pearlescentColor = pearlescentColor,
            wheelColor = wheelColor,

            dashboardColor = GetVehicleDashboardColor(entity),
            interiorColor = GetVehicleInteriorColor(entity),

            wheels = GetVehicleWheelType(entity),
            windowTint = GetVehicleWindowTint(entity),
            xenonColor = GetVehicleXenonLightsColor(entity),

            neonEnabled = {
                ['0'] = IsVehicleNeonLightEnabled(entity, 0),
                ['1'] = IsVehicleNeonLightEnabled(entity, 1),
                ['2'] = IsVehicleNeonLightEnabled(entity, 2),
                ['3'] = IsVehicleNeonLightEnabled(entity, 3)
            },

            neonColor = { GetVehicleNeonLightsColour(entity) },
            extras = extras,
            tyreSmokeColor = { GetVehicleTyreSmokeColor(entity) },

            mods = mods,
            modLivery = GetVehicleLivery(entity),

            windowsIntact = {
                ['0'] = IsVehicleWindowIntact(entity, 0),
                ['1'] = IsVehicleWindowIntact(entity, 1),
                ['2'] = IsVehicleWindowIntact(entity, 2),
                ['3'] = IsVehicleWindowIntact(entity, 3),
                ['4'] = IsVehicleWindowIntact(entity, 4),
                ['5'] = IsVehicleWindowIntact(entity, 5),
                ['6'] = IsVehicleWindowIntact(entity, 6),
                ['7'] = IsVehicleWindowIntact(entity, 7)
            },

            tyresBurst = {
                ['0'] = IsVehicleTyreBurst(entity, 0, false),
                ['1'] = IsVehicleTyreBurst(entity, 1, false),
                ['2'] = IsVehicleTyreBurst(entity, 2, false),
                ['3'] = IsVehicleTyreBurst(entity, 3, false),
                ['4'] = IsVehicleTyreBurst(entity, 4, false),
                ['5'] = IsVehicleTyreBurst(entity, 5, false)
            }
        }
    end

    return nil
end

local function setEntityProperties(entity, props)
    local entityType = GetEntityType(entity)
    local metaProps = props.meta

    if entityType == rageE.EntityType['Ped'] then
        if metaProps then
            if metaProps.clearTasks then
                ClearPedTasks(entity)
            end

            if metaProps.taskFollowToOffsetOfEntity then
                local args = metaProps.taskFollowToOffsetOfEntity

                local entity2 = args[1]
                local offsetX, offsetY, offsetZ = args[2], nil, nil
                local moveBlendRatioOffset = 3

                if type(offsetX) == 'vector3' then
                    offsetX, offsetY, offsetZ = offsetX.x, offsetX.y, offsetX.z
                else
                    offsetY, offsetZ = args[3], args[4]
                    moveBlendRatioOffset = moveBlendRatioOffset + 2
                end

                TaskFollowToOffsetOfEntity(
                    entity, entity2,
                    offsetX, offsetY, offsetZ,
                    args[moveBlendRatioOffset] + 0.0,
                    args[moveBlendRatioOffset + 1],
                    args[moveBlendRatioOffset + 2] + 0.0,
                    args[moveBlendRatioOffset + 3]
                )
            end

            if metaProps.taskFollowNavMeshToCoord then
                local coords, moveBlendRatio, time, targetRadius = table.unpack(metaProps.taskFollowNavMeshToCoord)
                TaskFollowNavMeshToCoord(entity, coords.x, coords.y, coords.z, moveBlendRatio + 0.0, time, targetRadius + 0.0, 0, 40000.0)
            end

            if metaProps.defaultComponentVariation then
                SetPedDefaultComponentVariation(entity)
            end

            if metaProps.taskEnterVehicle then
                local speedOffset = 4
                metaProps.taskEnterVehicle[speedOffset] = metaProps.taskEnterVehicle[speedOffset] + .0
                SEED.TaskEnterVehicle(entity, table.unpack(metaProps.taskEnterVehicle))
            end

            if metaProps.taskWarpPedIntoVehicle then
                SEED.TaskWarpPedIntoVehicle(entity, table.unpack(metaProps.taskWarpPedIntoVehicle))
            end

            if metaProps.taskLeaveVehicle then
                TaskLeaveVehicle(entity, table.unpack(metaProps.taskLeaveVehicle))
            end

            if metaProps.relationshipGroupHash then
                SetPedRelationshipGroupHash(entity, metaProps.relationshipGroupHash)
            end
            if metaProps.setBlockingOfNonTemporaryEvents ~= nil then
                SetBlockingOfNonTemporaryEvents(entity, metaProps.setBlockingOfNonTemporaryEvents)
            end
            if metaProps.canBeDraggedOut ~= nil then
                SetPedCanBeDraggedOut(entity, metaProps.canBeDraggedOut)
            end
            if metaProps.canBeKnockedOffVehicle ~= nil then
                SetPedCanBeKnockedOffVehicle(entity, metaProps.canBeKnockedOffVehicle and rageE.KnockOffVehicle.DEFAULT or rageE.KnockOffVehicle.NEVER)
            end
            if metaProps.configFlags then
                for flagId, value in pairs(metaProps.configFlags) do
                    SetPedConfigFlag(entity, flagId, value)
                end
            end
            if metaProps.canLegIk ~= nil then
                SetPedCanLegIk(entity, metaProps.canLegIk)
            end
            if metaProps.legIkMode ~= nil then
                SetPedLegIkMode(entity, metaProps.legIkMode)
            end
            if metaProps.canAttackFriendly then
                SetCanAttackFriendly(entity, table.unpack(metaProps.canAttackFriendly))
            end
            if metaProps.combatAbility then
                SetPedCombatAbility(entity, metaProps.combatAbility)
            end
            if metaProps.combatRange then
                SetPedCombatRange(entity, metaProps.combatRange)
            end
            if metaProps.combatMovement then
                SetPedCombatMovement(entity, metaProps.combatMovement)
            end
            if metaProps.combatAttributes then
                for attributeId, value in pairs(metaProps.combatAttributes) do
                    SetPedCombatAttributes(entity, attributeId, value)
                end
            end

            if metaProps.taskCombatPed then
                TaskCombatPed(entity, table.unpack(metaProps.taskCombatPed))
            end
        end
    elseif entityType == rageE.EntityType['Vehicle'] then
        local primaryColor, secondaryColor = (props.color1 or props.color2) and GetVehicleColours(entity)
        local pearlescentColor, wheelColor = (props.pearlescentColor or props.wheelColor) and GetVehicleExtraColours(entity)

        if GetVehicleModKit(entity) ~= 0 then
            SetVehicleModKit(entity, 0)
        end

        if props.removeAllMods then
            for modType = 0, rageE.ModTypeNUM - 1 do
                RemoveVehicleMod(entity, modType)
            end
        end

        if props.plate then SetVehicleNumberPlateText(entity, props.plate) end
        if props.plateIndex then SetVehicleNumberPlateTextIndex(entity, props.plateIndex) end
        if props.fuelLevel then
            SetVehicleFuelLevel(entity, props.fuelLevel + 0.0)
            SEED.Emit('game:props:setFuelLevel', entity, props.fuelLevel + 0.0)
        end

        if props.clearCustomColor1 then ClearVehicleCustomPrimaryColour(entity) end
        if props.clearCustomColor2 then ClearVehicleCustomSecondaryColour(entity) end

        if props.color1 or props.color2 then
            local vehiclesColoursNum = GTA5.GetVehiclesColoursNum()
            local color1 = props.color1 and (props.color1 > 1000 and ((props.color1 - 1000) + vehiclesColoursNum) or props.color1) or primaryColor
            local color2 = props.color2 and (props.color2 > 1000 and ((props.color2 - 1000) + vehiclesColoursNum) or props.color2) or secondaryColor
            SetVehicleColours(entity, color1, color2)
        end

        if props.customColor1 then
            SetVehicleCustomPrimaryColour(entity, props.customColor1[1], props.customColor1[2], props.customColor1[3])
        end
        if props.customColor2 then
            SetVehicleCustomSecondaryColour(entity, props.customColor2[1], props.customColor2[2], props.customColor2[3])
        end

        if props.pearlescentColor or props.wheelColor then
            SetVehicleExtraColours(entity, props.pearlescentColor or pearlescentColor, props.wheelColor or wheelColor)
        end
        if props.dashboardColor then SetVehicleDashboardColor(entity, props.dashboardColor) end
        if props.interiorColor then SetVehicleInteriorColor(entity, props.interiorColor) end
        if props.wheels then SetVehicleWheelType(entity, props.wheels) end
        if props.windowTint then SetVehicleWindowTint(entity, props.windowTint) end
        if props.xenonColor then SetVehicleXenonLightsColor(entity, props.xenonColor) end

        if props.neonEnabled then
            SetVehicleNeonLightEnabled(entity, 0, props.neonEnabled['0'])
            SetVehicleNeonLightEnabled(entity, 1, props.neonEnabled['1'])
            SetVehicleNeonLightEnabled(entity, 2, props.neonEnabled['2'])
            SetVehicleNeonLightEnabled(entity, 3, props.neonEnabled['3'])
        end
        if props.neonColor then
            SetVehicleNeonLightsColour(entity, props.neonColor[1], props.neonColor[2], props.neonColor[3])
        end
        if props.tyreSmokeColor then
            SetVehicleTyreSmokeColor(entity, props.tyreSmokeColor[1], props.tyreSmokeColor[2], props.tyreSmokeColor[3])
        end

        if props.mods then
            for modType = 0, rageE.ModTypeNUM - 1 do
                local mod = props.mods[tostring(modType)]
                if mod ~= nil then
                    if GTA5.IsVehicleModAToggle(modType) then
                        if type(mod) == 'boolean' then
                            ToggleVehicleMod(entity, modType, mod)
                        else
                            IO.Debug('Invalid toggle mod value:', modType, mod, type(mod))
                            ToggleVehicleMod(entity, modType, mod == 1)
                        end
                    end
                end
            end

            for modType = 0, rageE.ModTypeNUM - 1 do
                local mod = props.mods[tostring(modType)]
                if mod ~= nil then
                    if not GTA5.IsVehicleModAToggle(modType) then
                        SetVehicleMod(entity, modType, mod, false)
                    end
                end
            end
        end

        if props.dirtLevel then
            SetVehicleDirtLevel(entity, props.dirtLevel + 0.0)

            if props.dirtLevel <= 0 then
                WashDecalsFromVehicle(entity, 100.0)
            end
        end

        if props.windowsIntact then
            for windowIndex, isIntact in pairs(props.windowsIntact) do
                if not isIntact then SmashVehicleWindow(entity, tonumber(windowIndex)) end
            end
        end

        if props.tyresBurst then
            for tyreIndex, isBurst in pairs(props.tyresBurst) do
                if isBurst then SetVehicleTyreBurst(entity, tonumber(tyreIndex), true, 1000) end
            end
        end

        if props.bodyHealth then SetVehicleBodyHealth(entity, props.bodyHealth + 0.0) end
        if props.engineHealth then SetVehicleEngineHealth(entity, props.engineHealth + 0.0) end

        if props.deformation then
            GTA5.SetVehicleDeformation(entity, props.deformation)
        end

        if metaProps and metaProps.autoRepairDisabled ~= nil then
            SetVehicleAutoRepairDisabled(entity, metaProps.autoRepairDisabled)
        end

        local EXTRA_ID_START, MAX_EXTRA_ID = 0, 12

        if props.allExtras then
            for id = EXTRA_ID_START, MAX_EXTRA_ID do
                SetVehicleExtra(entity, id, false)
            end
        elseif props.extras then
            local missingExtras = {}
            for id = EXTRA_ID_START, MAX_EXTRA_ID do
                if DoesExtraExist(entity, id) then
                    local enabled = props.extras[tostring(id)]
                    if type(enabled) == 'boolean' then
                        SetVehicleExtra(entity, id, not enabled)
                    else
                        missingExtras[id] = true
                    end
                end
            end
            if props.defaultExtras then
                if not IsThisModelAHeli(GetEntityModel(entity)) then
                    for id = EXTRA_ID_START, MAX_EXTRA_ID do
                        if missingExtras[id] then
                            SetVehicleExtra(entity, id, true)
                        end
                    end
                end
            end
        else
            if props.defaultExtras then
                if not IsThisModelAHeli(GetEntityModel(entity)) then
                    for id = EXTRA_ID_START, MAX_EXTRA_ID do
                        if DoesExtraExist(entity, id) then SetVehicleExtra(entity, id, true) end
                    end
                end
            end
        end

        if props.modLivery then
            SetVehicleLivery(entity, props.modLivery)
        end

        if metaProps then
            if metaProps.setOnGroundProperly then SetVehicleOnGroundProperly(entity) end
            if metaProps.radioStation then SetVehRadioStation(entity, metaProps.radioStation) end
            if metaProps.engineState then SetVehicleEngineOn(entity, table.unpack(metaProps.engineState)) end
            if metaProps.heliBladesFullSpeed then
                local vehicleClass = GetVehicleClass(entity)

                if vehicleClass == 15 or vehicleClass == 16 then
                    SetHeliBladesFullSpeed(entity)
                end
            end
            if metaProps.doorsLocked then
                SetVehicleDoorsLocked(entity, metaProps.doorsLocked)

                local unlockedDoors = metaProps.unlockedDoors

                for door = 0, 3 do
                    local locked = unlockedDoors ~= nil

                    for i = 1, unlockedDoors and #unlockedDoors or 0 do
                        if unlockedDoors[i] == door then
                            locked = false
                        end
                    end

                    SetVehicleIndividualDoorsLocked(entity, door, locked and 2 or 0)
                end

                if not unlockedDoors then
                    SetVehicleDoorsLocked(entity, metaProps.doorsLocked)
                end
            end
            if type(metaProps.doorsLockedForAllPlayers) == 'boolean' then
                SetVehicleDoorsLockedForAllPlayers(entity, metaProps.doorsLockedForAllPlayers)
            end
            if metaProps.doorsOpen then
                for i = 1, #metaProps.doorsOpen do
                    local doorData = metaProps.doorsOpen[i]
                    SetVehicleDoorOpen(entity, doorData[1], doorData[2], doorData[3])
                end
            end
            if metaProps.doorsShut then
                for i = 1, #metaProps.doorsShut do
                    local doorData = metaProps.doorsShut[i]
                    SetVehicleDoorShut(entity, doorData[1], doorData[2])
                end
            end
            if metaProps.setDeformationFixed then SetVehicleDeformationFixed(entity) end
            if metaProps.removeDecalsFromVehicle then RemoveDecalsFromVehicle(entity) end

            if metaProps.setFixed then
                SetVehicleFixed(entity)
            elseif metaProps.setFixedOnlyDecoratives then
                local vehicleEngineHealth = GetVehicleEngineHealth(entity)
                local vehicleFuelLevel = GetVehicleFuelLevel(entity)
                local tyresBurst = {}

                for tyreIndex = 0, 8 - 1 do
                    if IsVehicleTyreBurst(entity, tyreIndex, false) then
                        tyresBurst[tyreIndex] = true
                    end
                end

                SetVehicleFixed(entity)
                SetVehicleEngineHealth(entity, vehicleEngineHealth)
                SetVehicleFuelLevel(entity, vehicleFuelLevel)

                for tyreIndex = 0, 8 - 1 do
                    if tyresBurst[tyreIndex] then
                        SetVehicleTyreBurst(entity, tyreIndex, true, 1000.0)
                    end
                end
            end

            if metaProps.fixWindow then
                for i = 1, #metaProps.fixWindow do
                    FixVehicleWindow(entity, metaProps.fixWindow[i])
                end
            end

            if metaProps.setTyreFixed then
                for i = 1, #metaProps.setTyreFixed do
                    SetVehicleTyreFixed(entity, metaProps.setTyreFixed[i])
                end
            end

            if metaProps.setFixed or metaProps.setFixedOnlyDecoratives or metaProps.setTyreFixed then
                SEED.Emit('game:props:vehicleRepaired', entity)
            end

            if metaProps.taskVehicleDriveToCoord then
                local args = metaProps.taskVehicleDriveToCoord

                local entity2 = args[1]
                local x, y, z = args[2], nil, nil
                local speedOffset = 3

                if type(x) == 'vector3' then
                    x, y, z = x.x, x.y, x.z
                else
                    y, z = args[3], args[4]
                    speedOffset = speedOffset + 2
                end

                TaskVehicleDriveToCoord(
                    entity, entity2,
                    x, y, z,
                    args[speedOffset] + 0.0,
                    args[speedOffset + 1],
                    args[speedOffset + 2],
                    args[speedOffset + 3],
                    args[speedOffset + 4] + 0.0,
                    args[speedOffset + 5] + 0.0
                )
            end

            if metaProps.fixHeliAndPlanesOnSpawn then
                local vehicleClass = GetVehicleClass(entity)
                if vehicleClass == 15 then
                    SetDisableHeliExplodeFromBodyDamage(entity, true)
                    SEED.SetTimeout(3000, function()
                        if DoesEntityExist(entity) then
                            SetDisableHeliExplodeFromBodyDamage(entity, false)
                        end
                    end)
                elseif vehicleClass == 16 then
                    SetDisableHeliExplodeFromBodyDamage(entity, true)
                    SetDisableExplodeFromBodyDamageOnCollision(entity, true)
                    SEED.SetTimeout(3000, function()
                        if DoesEntityExist(entity) then
                            SetDisableHeliExplodeFromBodyDamage(entity, false)
                            SetDisableExplodeFromBodyDamageOnCollision(entity, false)
                        end
                    end)
                end
            end
        end
    end

    if metaProps then
        if metaProps.coords then
            SetEntityCoordsNoOffset(entity, metaProps.coords.x, metaProps.coords.y, metaProps.coords.z, true, true, true)
        elseif metaProps.coordsNoOffset then
            SetEntityCoords(entity, metaProps.coordsNoOffset.x, metaProps.coordsNoOffset.y, metaProps.coordsNoOffset.z, false, true, true, true)
        end

        if metaProps.heading then
            SetEntityHeading(entity, metaProps.heading + 0.0)
        end
        if metaProps.rotation then
            SetEntityRotation(entity, metaProps.rotation[1], metaProps.rotation[2], metaProps.rotation[3], metaProps.rotation[4], false)
        end
        if metaProps.scale and SEED.IsScaleModified(metaProps.scale) then
            local rotOrder = metaProps.rotation and metaProps.rotation[4] or 0
            local rotVec = metaProps.rotation
                and vector3(metaProps.rotation[1], metaProps.rotation[2], metaProps.rotation[3])
                or GetEntityRotation(entity, rotOrder)
            SEED.ApplyEntityScaleMatrix(entity, GetEntityCoords(entity), rotVec, metaProps.scale, rotOrder)
        end
        if metaProps.collision then
            SetEntityCollision(entity, table.unpack(metaProps.collision))
        end
        if metaProps.netIdCanMigrate ~= nil then
            SetNetworkIdCanMigrate(NetworkGetNetworkIdFromEntity(entity), metaProps.netIdCanMigrate)
        end

        if metaProps.attachToEntity then
            local entity2 = metaProps.attachToEntity[1]
            local boneIdx = metaProps.attachToEntity[2]

            if type(boneIdx) == 'number' then
                if boneIdx > 0 and GetEntityType(entity2) == rageE.EntityType['Ped'] then
                    boneIdx = GetPedBoneIndex(entity2, boneIdx)
                end
            elseif type(boneIdx) == 'string' then
                boneIdx = GetEntityBoneIndexByName(entity2, boneIdx)
            end

            local offset = metaProps.attachToEntity[3]
            local rotation = metaProps.attachToEntity[4]

            AttachEntityToEntity(
                entity, entity2, boneIdx,
                offset.x, offset.y, offset.z,
                rotation.x, rotation.y, rotation.z,
                metaProps.attachToEntity[5], metaProps.attachToEntity[6],
                metaProps.attachToEntity[7], metaProps.attachToEntity[8],
                metaProps.attachToEntity[9], metaProps.attachToEntity[10]
            )
        end

        if metaProps.detachEntity then
            DetachEntity(entity, table.unpack(metaProps.detachEntity))
        end
        if metaProps.freezeEntityPosition ~= nil then
            FreezeEntityPosition(entity, metaProps.freezeEntityPosition)
        end

        if metaProps.placeOnGroundProperly then
            if entityType == rageE.EntityType['Object'] then
                PlaceObjectOnGroundProperly(entity)
            elseif entityType == rageE.EntityType['Vehicle'] then
                SetVehicleOnGroundProperly(entity)
            end
        end

        if metaProps.proofs then SetEntityProofs(entity, table.unpack(metaProps.proofs)) end
        if metaProps.invincible ~= nil then SetEntityInvincible(entity, metaProps.invincible) end
    end
end

local function prepareNetEntityProperties(entity, props, toNet)
    local idConverter = toNet and NetworkGetNetworkIdFromEntity or NetworkGetEntityFromNetworkId
    local entityType = GetEntityType(entity)

    if props.meta then
        local metaProps = props.meta

        if entityType == rageE.EntityType['Ped'] then
            if metaProps.taskFollowToOffsetOfEntity then
                local entity2 = idConverter(metaProps.taskFollowToOffsetOfEntity[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskFollowToOffsetOfEntity)
                    metaProps.taskFollowToOffsetOfEntity = nil
                else
                    metaProps.taskFollowToOffsetOfEntity[1] = entity2
                end
            end

            if metaProps.taskEnterVehicle then
                local entity2 = idConverter(metaProps.taskEnterVehicle[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskEnterVehicle)
                    metaProps.taskEnterVehicle = nil
                else
                    metaProps.taskEnterVehicle[1] = entity2
                end
            end

            if metaProps.taskWarpPedIntoVehicle then
                local entity2 = idConverter(metaProps.taskWarpPedIntoVehicle[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskWarpPedIntoVehicle)
                    metaProps.taskWarpPedIntoVehicle = nil
                else
                    metaProps.taskWarpPedIntoVehicle[1] = entity2
                end
            end

            if metaProps.taskLeaveVehicle then
                local entity2 = idConverter(metaProps.taskLeaveVehicle[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskLeaveVehicle)
                    metaProps.taskLeaveVehicle = nil
                else
                    metaProps.taskLeaveVehicle[1] = entity2
                end
            end

            if metaProps.taskCombatPed then
                local entity2 = idConverter(metaProps.taskCombatPed[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskCombatPed)
                    metaProps.taskCombatPed = nil
                else
                    metaProps.taskCombatPed[1] = entity2
                end
            end
        elseif entityType == rageE.EntityType['Vehicle'] then
            if metaProps.taskVehicleDriveToCoord then
                local entity2 = idConverter(metaProps.taskVehicleDriveToCoord[1])
                if entity == entity2 then
                    table.wipe(metaProps.taskVehicleDriveToCoord)
                    metaProps.taskVehicleDriveToCoord = nil
                else
                    metaProps.taskVehicleDriveToCoord[1] = entity2
                end
            end
        end

        if metaProps.attachToEntity then
            local entity2 = idConverter(metaProps.attachToEntity[1])
            if entity == entity2 then
                table.wipe(metaProps.attachToEntity)
                metaProps.attachToEntity = nil
            else
                metaProps.attachToEntity[1] = entity2
            end
        end
    end
end

SEED.setEntityProperties = setEntityProperties
SEED.prepareNetEntityProperties = prepareNetEntityProperties

local SCALE_EPSILON <const> = 0.001

function SEED.RotationToBasis(rotX, rotY, rotZ, rotOrder)
    local radX = math.rad(rotX or 0.0)
    local radY = math.rad(rotY or 0.0)
    local radZ = math.rad(rotZ or 0.0)
    local sx, cx = math.sin(radX), math.cos(radX)
    local sy, cy = math.sin(radY), math.cos(radY)
    local sz, cz = math.sin(radZ), math.cos(radZ)

    if rotOrder == 2 then
        local right = vector3(cy * cz - sy * sx * sz, cy * sz + sy * sx * cz, -sy * cx)
        local forward = vector3(-cx * sz, cx * cz, sx)
        local up = vector3(sy * cz + cy * sx * sz, sy * sz - cy * sx * cz, cy * cx)
        return right, forward, up
    end

    local right = vector3(cy * cz, cy * sz, -sy)
    local forward = vector3(cz * sx * sy - cx * sz, cx * cz + sx * sy * sz, cy * sx)
    local up = vector3(cx * cz * sy + sx * sz, -cz * sx + cx * sy * sz, cx * cy)
    return right, forward, up
end

function SEED.IsScaleModified(scale)
    if not scale then
        return false
    end

    return math.abs((tonumber(scale.x) or 1.0) - 1.0) > SCALE_EPSILON
        or math.abs((tonumber(scale.y) or 1.0) - 1.0) > SCALE_EPSILON
        or math.abs((tonumber(scale.z) or 1.0) - 1.0) > SCALE_EPSILON
end

function SEED.GetEntityScale(entity)
    if not entity or not DoesEntityExist(entity) then
        return vector3(1.0, 1.0, 1.0)
    end

    local forward, right, up = GetEntityMatrix(entity)
    return vector3(#right, #forward, #up)
end

function SEED.ApplyEntityScaleMatrix(entity, coords, rot, scale, rotOrder)
    if not entity or not DoesEntityExist(entity) then
        return
    end

    local rx = (rot and tonumber(rot.x) or 0.0) + 0.0
    local ry = (rot and tonumber(rot.y) or 0.0) + 0.0
    local rz = (rot and tonumber(rot.z) or 0.0) + 0.0
    local cx = (tonumber(coords.x) or 0.0) + 0.0
    local cy = (tonumber(coords.y) or 0.0) + 0.0
    local cz = (tonumber(coords.z) or 0.0) + 0.0

    if not SEED.IsScaleModified(scale) then
        SetEntityCoordsNoOffset(entity, cx, cy, cz, false, false, false)
        SetEntityRotation(entity, rx, ry, rz, rotOrder or 0, false)
        return
    end

    local sx = (tonumber(scale.x) or 1.0) + 0.0
    local sy = (tonumber(scale.y) or 1.0) + 0.0
    local sz = (tonumber(scale.z) or 1.0) + 0.0
    local right, forward, up = SEED.RotationToBasis(rx, ry, rz, rotOrder)

    SetEntityMatrix(entity,
        forward.x * sy, forward.y * sy, forward.z * sy,
        right.x * sx, right.y * sx, right.z * sx,
        up.x * sz, up.y * sz, up.z * sz,
        cx, cy, cz
    )
end
