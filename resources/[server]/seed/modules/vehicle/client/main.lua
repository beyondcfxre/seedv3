--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")
local CFG = m:CFG()

local REAL_VEHICLE_HEALTH <const> = 300.0

local targetMod = Modules.Get("target")
local adminMod = Modules.Get("admin")
local ui = Modules.Get("ui")

if not IS_GTA5 then
    return
end

local VEHICLE_TYPE_PLANE <const> = 1
local VEHICLE_TYPE_HELICOPTER <const> = 8

local LAST_VEHICLES_REQUEST_COOLDOWN <const> = 10 * 1000
local lastVehiclesRequest = 0
local cachedVehicles = nil

local function engineSmokeThreshold()
    return 1000.0 - REAL_VEHICLE_HEALTH * (1.0 - CFG.EngineSmokePercent)
end

local function engineDeadThreshold()
    return REAL_VEHICLE_HEALTH * CFG.EngineSmokePercent
end

local VEHICLE_DOOR_PARTS <const> = {
    { bone = 'door_dside_f', doorIdx = 0, label = i18n("vehicle_door_part_front_left") },
    { bone = 'door_pside_f', doorIdx = 1, label = i18n("vehicle_door_part_front_right") },
    { bone = 'door_dside_r', doorIdx = 2, label = i18n("vehicle_door_part_rear_left") },
    { bone = 'door_pside_r', doorIdx = 3, label = i18n("vehicle_door_part_rear_right") },
    { bone = 'bonnet', doorIdx = 4, label = i18n("vehicle_door_part_bonnet") },
    { bone = 'boot', doorIdx = 5, label = i18n("vehicle_door_part_boot") },
}

local cruiseSpeedKmh = nil
local cruiseActive = false

function m.ToggleVehicleDoorPhysically(vehicle, doorIdx)
    local doorState = GetVehicleDoorAngleRatio(vehicle, doorIdx)

    if doorState > 0.0 then
        if doorIdx == 5 and Entity(vehicle).state.trunkHeldOpen then
            GAME.Notification(i18n("vehicle_trunk_occupied"))
            return
        end

        SetVehicleDoorShut(vehicle, doorIdx, false)
    else
        SetVehicleDoorOpen(vehicle, doorIdx, false, false)
    end
end

local function isVehicleDoorsUnlocked(vehicle)
    local lockStatus = GetVehicleDoorLockStatus(vehicle)
    return lockStatus == 0 or lockStatus == 1 or lockStatus == 5
end

m.IsVehicleDoorsUnlocked = isVehicleDoorsUnlocked

function m.RequestVehicleDoorOpen(vehicle, doorIdx, open)
    m:EmitServer('setVehicleDoorOpen', NetworkGetNetworkIdFromEntity(vehicle), doorIdx, open)
end

local function registerVehicleDoorTargets()
    for i = 1, #VEHICLE_DOOR_PARTS do
        local part <const> = VEHICLE_DOOR_PARTS[i]

        targetMod.Vehicle({ bones = part.bone, distance = 5.0 })
            :AddOption(function(ctx)
                local isOpen = GetVehicleDoorAngleRatio(ctx.entity, part.doorIdx) > 0.0

                return i18n(isOpen and "vehicle_door_target_close" or "vehicle_door_target_open", part.label)
            end, 'door-open')
            :ShowWhen(function()
                return not CPlayer().InVehicle
            end)
            :UnlockWhen(function(ctx)
                return isVehicleDoorsUnlocked(ctx.entity), i18n("vehicle_locked_reason")
            end)
            :on('select', function(ctx)
                local vehicleEntity = ctx.entity
                local isOpen = GetVehicleDoorAngleRatio(vehicleEntity, part.doorIdx) > 0.0
                m.RequestVehicleDoorOpen(vehicleEntity, part.doorIdx, not isOpen)
            end)
    end
end

function m.PlayVehicleCleaningAnimation(vehicle, duration, onStart)
    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_clean_burned_veh'))
        return false
    end

    if GetVehicleDirtLevel(vehicle) <= 0.0 then
        GAME.Notification(i18n('veh_already_clean'))
        return false
    end

    local progressBar = SEED.Classes.ProgressBar(i18n('cleaning_veh'), duration, { cancelable = true })
    if not progressBar then
        return false
    end

    local function onHandTaken()
        if SEED.Classes.ProgressBar.Current == progressBar then
            progressBar:Cancel()
            progressBar:emit('cancel')
        end
    end

    SEED.On('inventory:handTaken', onHandTaken)

    local playerPed = CPlayer().Ped

    if onStart then
        onStart()
    end

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskTurnPedToFaceEntity(sequenceId, vehicle, 2000)
        TaskStartScenarioInPlace(sequenceId, 'WORLD_HUMAN_MAID_CLEAN', -1, true)
    end, 1)

    local completed = progressBar:Await()

    SEED.RemoveListener('inventory:handTaken', onHandTaken)

    ClearPedTasks(playerPed)

    return completed and not IsEntityOnFire(vehicle) and not IsEntityDead(vehicle)
end

SEED.On('playerExitedVehicle', function(vehicleExited)
    if not cruiseActive then return end
    if not DoesEntityExist(vehicleExited) then return end

    SetVehicleMaxSpeed(vehicleExited, GetVehicleHandlingFloat(vehicleExited, "CHandlingData", "fInitialDriveMaxFlatVel"))
    cruiseActive = false
end)

local vehicleHudVisible = false
local vehicleHudSuppressions = 0
local vehicleHudUiMessage = {}
local vehicleHudEnvelope = { action = "hud_setVehicle", vehicle = vehicleHudUiMessage }
local lastVehicleHudUiMessageAt = 0

local VEHICLE_HUD_FIELDS <const> = { 'speed', 'fuel', 'lightsOn', 'highbeamsOn', 'engineAlert', 'engineDead', 'serviceLevel', 'serviceLevelMax', 'maxSpeed', 'mph', 'electric' }
local lastVehicleHudSent = {}
local vehicleHudSentOnce = false
local lastVehicleHudSentAt = 0

local function getVehicleMaxSpeed(vehicle)
    return math.ceil(GetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveMaxFlatVel") * 1.2)
end

local CRUISE_MIN_KMH <const> = 30
local CRUISE_STEP_KMH <const> = 10
local CRUISE_MAX_KMH <const> = 250
local CRUISE_DEFAULT_KMH <const> = 90
local CRUISE_EXCLUDED_CLASSES <const> = { [15] = true, [16] = true, [21] = true }

function m.GetCruiseControl(vehicle)
    if CRUISE_EXCLUDED_CLASSES[GetVehicleClass(vehicle)] then
        return nil
    end

    local max = math.min(CRUISE_MAX_KMH, math.floor(getVehicleMaxSpeed(vehicle) / CRUISE_STEP_KMH) * CRUISE_STEP_KMH)
    max = math.max(max, CRUISE_MIN_KMH + CRUISE_STEP_KMH)

    return {
        active = cruiseActive,
        speed = math.min(math.max(cruiseSpeedKmh or CRUISE_DEFAULT_KMH, CRUISE_MIN_KMH), max),
        min = CRUISE_MIN_KMH,
        max = max,
        step = CRUISE_STEP_KMH,
    }
end

function m.SetCruiseControl(vehicle, speedKmh, active)
    local cruise = m.GetCruiseControl(vehicle)
    if not cruise then return end

    local speed = speedKmh and math.min(math.max(math.floor(speedKmh + 0.5), cruise.min), cruise.max) or cruise.speed
    if active == nil then active = cruiseActive end

    if active then
        local currentKmh = GetEntitySpeed(vehicle) * 3.6

        if not speedKmh and not cruiseActive then
            speed = math.min(cruise.max, math.max(speed, math.ceil(currentKmh / cruise.step) * cruise.step))
        end

        if currentKmh > speed then
            GAME.Notification(i18n('in_order_to_activate_cruise_control', speed))
            return
        end

        SetVehicleMaxSpeed(vehicle, speed / 3.6)
    elseif cruiseActive then
        SetVehicleMaxSpeed(vehicle, m.GetMileageMaxSpeed(vehicle))
    end

    cruiseSpeedKmh, cruiseActive = speed, active
end

local FUEL_TICK_DELAY = 100
local lastFuelTick = 0

local disabledRagdoll = false
local wheelieFallAllowed = false
local wheelieKnockedOff = false
local wheelieTipAt = nil

local WHEELIE_TIP_ANGLE <const> = 65.0
local WHEELIE_TIP_DELAY <const> = 150

local function hideVehicleHud()
    if not vehicleHudVisible then return end

    lastVehicleHudUiMessageAt = 0
    vehicleHudVisible = false
    vehicleHudSentOnce = false

    ui.vueUi:SendMessage({ action = "hud_setVehicle" })
end

function m.SuppressHud()
    vehicleHudSuppressions = vehicleHudSuppressions + 1
    hideVehicleHud()

    local released = false
    return function()
        if released then return end
        released = true
        vehicleHudSuppressions = vehicleHudSuppressions - 1
    end
end

local function inVehicleDriverTick(vehicle)
    local timeNow = GetGameTimer()

    local vehModel = GetEntityModel(vehicle)
    local vehSpeed = GetEntitySpeed(vehicle)
    local vehSpeedKmh = math.ceil(vehSpeed * 3.6)

    local isABike = IsThisModelABike(vehModel)

    if IsThisModelACar(vehModel) or isABike or IsThisModelAQuadbike(vehModel) then
        DisableControlAction(0, 107, true)
        DisableControlAction(0, 108, true)
        DisableControlAction(0, 109, true)
        DisableControlAction(0, 110, true)
        DisableControlAction(0, 111, true)
        DisableControlAction(0, 112, true)
        DisableControlAction(0, 122, true)

        local health = GetVehicleEngineHealth(vehicle)
        if health < (1000.0 - REAL_VEHICLE_HEALTH) then
            if health < engineDeadThreshold() then
                SetVehicleEngineOn(vehicle, false, true)
            end

            if health > 300.0 then
                SetVehicleEngineHealth(vehicle, 300.0)
            end
        elseif health < engineSmokeThreshold() then
            SetVehicleEngineHealth(vehicle, 150)
        end

        if isABike then
            disabledRagdoll = true
            local ped = CPlayer().Ped
            local onAllWheels = IsVehicleOnAllWheels(vehicle)
            local tipping = not onAllWheels and vehSpeed > 3.0 and GetEntityPitch(vehicle) >= WHEELIE_TIP_ANGLE
            wheelieTipAt = tipping and (wheelieTipAt or timeNow) or nil

            wheelieFallAllowed = wheelieKnockedOff or tipping or GetVehicleWheelieState(vehicle) == 129 or (wheelieFallAllowed and not onAllWheels)
            SetPedCanRagdoll(ped, wheelieFallAllowed)

            if wheelieTipAt and timeNow - wheelieTipAt >= WHEELIE_TIP_DELAY and not wheelieKnockedOff then
                wheelieKnockedOff = true
                KnockPedOffVehicle(ped)
            end
        end
    end

    ModifyVehicleTopSpeed(vehicle, 0.0)
    SetVehicleCheatPowerIncrease(vehicle, m.GetMileagePowerMultiplier())

    if timeNow - lastFuelTick > FUEL_TICK_DELAY then
        lastFuelTick = timeNow
        m.TickFuelLevel(vehicle, vehSpeed)
        m.TickMileage(vehSpeed)
    end

    if not CPlayer().Dead and not IsPauseMenuActive() and vehicleHudSuppressions == 0 then
        local shouldUpdateHudUi = false

        if not vehicleHudVisible then
            vehicleHudVisible = true
            shouldUpdateHudUi = true
        else
            if timeNow - lastVehicleHudUiMessageAt > 50 then
                shouldUpdateHudUi = true
            end
        end

        if shouldUpdateHudUi then
            local fuel = m.GetVehicleFuelLevel(vehicle)
            local maxFuel = m.GetVehicleMaxFuelLevel(vehicle)

            local _, lightsOn, highbeamsOn = GetVehicleLightsState(vehicle)
            local engineHealth = GetVehicleEngineHealth(vehicle)

            vehicleHudUiMessage.speed = math.floor(vehSpeed * 36 + 0.5) / 10
            vehicleHudUiMessage.fuel = math.floor(fuel * (1000 / maxFuel) + 0.5) / 10
            vehicleHudUiMessage.lightsOn = lightsOn or highbeamsOn
            vehicleHudUiMessage.highbeamsOn = highbeamsOn
            vehicleHudUiMessage.engineAlert = engineHealth < engineSmokeThreshold()
            vehicleHudUiMessage.engineDead = engineHealth < engineDeadThreshold()
            vehicleHudUiMessage.serviceLevel, vehicleHudUiMessage.serviceLevelMax = m.GetMileageWearLevel()

            vehicleHudUiMessage.maxSpeed = getVehicleMaxSpeed(vehicle)
            vehicleHudUiMessage.mph = not ShouldUseMetricMeasurements()
            vehicleHudUiMessage.electric = m.IsVehicleElectric(vehicle)

            lastVehicleHudUiMessageAt = timeNow

            local changed = not vehicleHudSentOnce or timeNow - lastVehicleHudSentAt > 2000

            if not changed then
                for i = 1, #VEHICLE_HUD_FIELDS do
                    local field <const> = VEHICLE_HUD_FIELDS[i]

                    if vehicleHudUiMessage[field] ~= lastVehicleHudSent[field] then
                        changed = true
                        break
                    end
                end
            end

            if changed and ui.vueUi.loaded then
                for i = 1, #VEHICLE_HUD_FIELDS do
                    local field <const> = VEHICLE_HUD_FIELDS[i]
                    lastVehicleHudSent[field] = vehicleHudUiMessage[field]
                end

                vehicleHudSentOnce = true
                lastVehicleHudSentAt = timeNow

                ui.vueUi:SendMessage(vehicleHudEnvelope)
            end
        end
    else
        hideVehicleHud()
    end
end

function m.SpectateVehicleHudTick(ped)
    local vehicle = ped and GetVehiclePedIsIn(ped, false) or 0

    if vehicle == 0 or IsPauseMenuActive() then
        hideVehicleHud()
        return
    end

    local timeNow = GetGameTimer()

    if vehicleHudVisible and timeNow - lastVehicleHudUiMessageAt < 100 then
        return
    end

    local _, lightsOn, highbeamsOn = GetVehicleLightsState(vehicle)
    local engineHealth = GetVehicleEngineHealth(vehicle)

    vehicleHudVisible = true
    lastVehicleHudUiMessageAt = timeNow

    ui.vueUi:SendMessage({
        action = "hud_setVehicle",
        vehicle = {
            speed = math.floor(GetEntitySpeed(vehicle) * 36 + 0.5) / 10,
            fuel = m.GetVehicleFuelLevel(vehicle) * (100 / m.GetVehicleMaxFuelLevel(vehicle)),
            lightsOn = lightsOn or highbeamsOn,
            highbeamsOn = highbeamsOn,
            engineAlert = engineHealth < engineSmokeThreshold(),
            engineDead = engineHealth < engineDeadThreshold(),
            maxSpeed = getVehicleMaxSpeed(vehicle),
            mph = not ShouldUseMetricMeasurements(),
            electric = m.IsVehicleElectric(vehicle)
        }
    })
end

local HEIGHT_CHEAT_TIMEOUT <const> = 2000
local HEIGHT_THRESHOLD <const> = 2.1

local acVehicleHeights = {}

local function isVehicleManipulatedByCheater(vehicle)
    if not DoesEntityExist(vehicle) then
        return false
    end

    local vehicleType = GetVehicleTypeRaw(vehicle)
    if vehicleType == VEHICLE_TYPE_PLANE or vehicleType == VEHICLE_TYPE_HELICOPTER then
        local attachedEntity = GetEntityAttachedTo(vehicle)
        if DoesEntityExist(attachedEntity) then
            if DoesEntityExist(GetEntityAttachedTo(attachedEntity)) then
                return true
            end
        end
    end

    if CPlayer.HasPermission("access_admin_menu") and adminMod.IsInStaffMode() then
        return false
    end

    local velocity = GetEntityVelocity(vehicle)
    if velocity.z == 0 then
        local heightFromGround = GetEntityHeightAboveGround(vehicle)
        if heightFromGround > HEIGHT_THRESHOLD then
            local timeout = acVehicleHeights[vehicle]
            local gameTimer = GetGameTimer()

            if not timeout then
                acVehicleHeights[vehicle] = gameTimer + HEIGHT_CHEAT_TIMEOUT
                SEED.SetTimeout(HEIGHT_CHEAT_TIMEOUT * 2, function()
                    acVehicleHeights[vehicle] = nil
                end)
            elseif gameTimer > timeout then
                return true
            end
        end
    end

    return false
end

function m.GetAllVehicles(forceRefresh)
    local currentTimer = GetGameTimer()

    if not cachedVehicles or (currentTimer - lastVehiclesRequest) > LAST_VEHICLES_REQUEST_COOLDOWN or forceRefresh then
        lastVehiclesRequest = currentTimer

        local p = promise.new()
        m:EmitServerCb('getVehiclesSettings', function(vehiclesSettings)
            local vehiclesModels = GetAllVehicleModels()
            local vehicles = {}

            if not vehiclesSettings then
                p:resolve()
                return
            end

            for i = 1, #vehiclesModels do
                local vehicleSettings = vehiclesSettings[ujoaat(vehiclesModels[i])]

                local vehicle = {
                    model = vehiclesModels[i],
                    price = vehicleSettings and vehicleSettings.price or 0
                }

                if vehicleSettings then
                    vehicle.category = vehicleSettings.category
                end

                vehicles[#vehicles + 1] = vehicle
            end

            cachedVehicles = vehicles
            p:resolve()
        end)

        Citizen.Await(p)
    end

    return cachedVehicles
end

function m.UncacheVehicle(vehicleModel)
    for i = #cachedVehicles, 1, -1 do
        local vehicle = cachedVehicles[i]

        if vehicle.model == vehicleModel then
            table.remove(cachedVehicles, i)
            break
        end
    end
end

local vehicleNameId = 0

local function getVehicleNameLabels(vehicle)
    local modelHash <const> = GetEntityModel(vehicle)

    local make <const> = SEED.GetLabelText(GetMakeNameFromVehicleModel(modelHash), true)
    local model <const> = SEED.GetDisplayNameFromVehicleModel(modelHash, true)

    local name
    if make and model then
        name = ("%s %s"):format(make, model)
    else
        name = make or model
    end

    return name, SEED.GetLabelText(("VEH_CLASS_%d"):format(GetVehicleClass(vehicle)), true)
end

local function showVehicleName(name, class, duration)
    ui.vueUi:SendMessage({
        action = "hud_showVehicleName",
        vehicleName = {
            id = vehicleNameId,
            name = name,
            class = class,
            duration = duration
        }
    })
end

SEED.On('playerEnteredVehicle', function(vehicle)
    local name <const>, class <const> = getVehicleNameLabels(vehicle)

    if name then
        vehicleNameId = vehicleNameId + 1

        showVehicleName(name, class)
    end

    local fuelHandlingCleared = false
    local nameHeld = false

    while CPlayer().Vehicle == vehicle do
        if name and IsControlPressed(0, rageE.Controls.INPUT_HUD_SPECIAL) ~= nameHeld then
            nameHeld = not nameHeld
            showVehicleName(name, class, nameHeld and 0 or nil)
        end

        if not CPlayer().IsDriver then
            hideVehicleHud()

            if not fuelHandlingCleared then
                fuelHandlingCleared = true

                local vehState = Entity(vehicle).state
                vehState:set("isHandlingFuel", false, false)
            end

            goto continue
        end

        fuelHandlingCleared = false

        inVehicleDriverTick(vehicle)

        ::continue::
        Wait(0)
    end

    if nameHeld then
        showVehicleName(name, class)
    end
end)

SEED.On('playerExitedVehicle', function(vehicleExited, seat)
    if seat ~= -1 then
        return
    end

    hideVehicleHud()

    if disabledRagdoll then
        SetPedCanRagdoll(CPlayer().Ped, true)
        disabledRagdoll = false
    end

    wheelieFallAllowed = false
    wheelieKnockedOff = false
    wheelieTipAt = nil

    if DoesEntityExist(vehicleExited) then
        local vehState = Entity(vehicleExited).state
        vehState:set("isHandlingFuel", false, false)
    end
end)

local noCollisionEntities, noCollisionX, noCollisionY, noCollisionZ, noCollisionReach2 = {}, {}, {}, {}, {}
local noCollisionEntitiesLen = 0
local ANTI_CARKILL_ENABLED <const> = not IS_PROJECT_ATTRIBUTE('wl')

local NO_COLLISION_MARGIN <const> = 15.0
local NO_COLLISION_REACH_PER_SPEED <const> = 0.3

local streamedVehicles = {}
local streamedVehiclesLen = 0
local streamedVehiclesAt = -1000
local HAS_FIND_VEHICLE <const> = type(FindFirstVehicle) == 'function'

local function refreshStreamedVehicles(now)
    if HAS_FIND_VEHICLE then
        local count = 0
        local handle, vehicle = FindFirstVehicle()
        if handle ~= -1 then
            local ok = true
            repeat
                if vehicle and vehicle ~= 0 then
                    count = count + 1
                    streamedVehicles[count] = vehicle
                end
                ok, vehicle = FindNextVehicle(handle)
            until not ok
            EndFindVehicle(handle)
        end
        for i = count + 1, streamedVehiclesLen do
            streamedVehicles[i] = nil
        end
        streamedVehiclesLen = count
    else
        streamedVehicles = GAME.GetVehicles()
        streamedVehiclesLen = #streamedVehicles
    end

    streamedVehiclesAt = now
    return streamedVehicles
end

function m.GetStreamedVehicles()
    local now <const> = GetGameTimer()
    if now - streamedVehiclesAt >= 200 then
        return refreshStreamedVehicles(now)
    end
    return streamedVehicles
end

if ANTI_CARKILL_ENABLED then
    m:Thread(function()
        SetWeaponDamageModifier(`weapon_rammed_by_car`, 0.0)
        SetWeaponDamageModifier(`weapon_run_over_by_car`, 0.0)

        local GetPlayers = SEED.GetPlayers
        local GetPlayerPed = GetPlayerPed
        local GetEntityCoords = GetEntityCoords
        local IsPedInAnyVehicle = IsPedInAnyVehicle
        local SetEntityNoCollisionEntity = SetEntityNoCollisionEntity

        while true do
            local count <const> = noCollisionEntitiesLen

            if count > 0 then
                local activePlayers <const> = GetPlayers()

                for i = 1, #activePlayers do
                    local target = activePlayers[i]
                    local targetPed = GetPlayerPed(target)

                    if targetPed ~= 0 and not IsPedInAnyVehicle(targetPed, false) then
                        local pedCoords = GetEntityCoords(targetPed, false)
                        local px, py, pz = pedCoords.x, pedCoords.y, pedCoords.z

                        for j = 1, count do
                            local dx, dy, dz = px - noCollisionX[j], py - noCollisionY[j], pz - noCollisionZ[j]

                            if dx * dx + dy * dy + dz * dz <= noCollisionReach2[j] then
                                local vehicle = noCollisionEntities[j]

                                SetEntityNoCollisionEntity(targetPed, vehicle, true)
                                SetEntityNoCollisionEntity(vehicle, targetPed, true)
                            end
                        end
                    end
                end
            end

            Wait(0)
        end
    end)
end

m:Thread(function()
    local VEH_UNLOCKED_RATE <const> = CHECK_SERVER(eServerType.HURRICANE) and 0.0 or 0.4
    local vehUnlockedRate <const> = VEH_UNLOCKED_RATE == 0.0 and 0.0 or 1 / VEH_UNLOCKED_RATE

    local randomPop = rageE.RandomPopulation

    local lastDamageSyncAt = 0
    local lastPopulationDoorLocksAt = 0
    local lastInitLockPruneAt = 0
    local checkedInitLock = {}

    local doDamageSync = false
    local doPopulationDoorLocks = false

    local vehiclesToSyncDamages = {}
    local vehiclesToSyncDamagesLen = 0

    local _noCollisionEntities, _noCollisionX, _noCollisionY, _noCollisionZ, _noCollisionReach2 = {}, {}, {}, {}, {}
    local _noCollisionEntitiesLen = 0

    local playerPed = nil

    local NetworkGetEntityIsNetworked = NetworkGetEntityIsNetworked
    local NetworkHasControlOfEntity = NetworkHasControlOfEntity
    local NetworkGetEntityOwner = NetworkGetEntityOwner
    local Entity = Entity
    local GetEntitySpeed = GetEntitySpeed
    local SetVehicleDoorsLocked = SetVehicleDoorsLocked
    local GetEntityModel = GetEntityModel
    local IsThisModelACar = IsThisModelACar
    local IsThisModelABike = IsThisModelABike
    local IsThisModelAQuadbike = IsThisModelAQuadbike
    local SetVehicleAutoRepairDisabled = SetVehicleAutoRepairDisabled
    local NetworkGetNetworkIdFromEntity = NetworkGetNetworkIdFromEntity
    local GetEntityPopulationType = GetEntityPopulationType
    local GetVehicleDoorLockStatus = GetVehicleDoorLockStatus
    local IsVehicleSeatFree = IsVehicleSeatFree
    local GetPedInVehicleSeat = GetPedInVehicleSeat
    local GetVehiclePedIsUsing = GetVehiclePedIsUsing
    local GetEntityAttachedTo = GetEntityAttachedTo
    local GetVehiclePedIsTryingToEnter = GetVehiclePedIsTryingToEnter
    local GetHashKey = GetHashKey

    local modelRadius = {}

    local function getModelRadius(model)
        local radius = modelRadius[model]

        if not radius then
            local min, max = GetModelDimensions(model)

            radius = math.max(#min, #max)
            modelRadius[model] = radius
        end

        return radius
    end

    local function tickVehicle(vehicle, hasNetControl)

        local vehicleModel = GetEntityModel(vehicle)
        local noCollision = not IsEntityVisible(vehicle)

        if IsThisModelAHeli(vehicleModel) then
            local driverPed = not IsVehicleSeatFree(vehicle, -1) and GetPedInVehicleSeat(vehicle, -1) or 0
            if driverPed > 0 and IsPedAPlayer(driverPed) then
                local tf = Player(NetworkGetPlayerIndexFromPed(driverPed)).state.tf
                if tf and tf < 3 then
                    noCollision = true
                end
            end
        elseif GetEntitySpeed(vehicle) > 1.1 then
            if
                IsThisModelACar(vehicleModel) or
                IsThisModelABike(vehicleModel) or
                IsThisModelAQuadbike(vehicleModel)
            then
                noCollision = true
            end
        end

        if noCollision then
            local index = _noCollisionEntitiesLen + 1
            local vehicleCoords = GetEntityCoords(vehicle, false)
            local reach = NO_COLLISION_MARGIN + getModelRadius(vehicleModel) + GetEntitySpeed(vehicle) * NO_COLLISION_REACH_PER_SPEED

            _noCollisionEntitiesLen = index
            _noCollisionEntities[index] = vehicle
            _noCollisionX[index], _noCollisionY[index], _noCollisionZ[index] = vehicleCoords.x, vehicleCoords.y, vehicleCoords.z
            _noCollisionReach2[index] = reach * reach
        end

        SetVehicleAutoRepairDisabled(vehicle, true)
        if hasNetControl then
            local vehState = nil
            local popType = (doDamageSync or doPopulationDoorLocks) and GetEntityPopulationType(vehicle) or nil

            if doDamageSync then
                lastDamageSyncAt = GetGameTimer()

                if not randomPop[popType] then
                    if not vehState then
                        vehState = Entity(vehicle).state
                    end

                    if vehState.identifier then
                        vehiclesToSyncDamagesLen = vehiclesToSyncDamagesLen + 1
                        vehiclesToSyncDamages[vehiclesToSyncDamagesLen] = {
                            NetworkGetNetworkIdFromEntity(vehicle),
                            m.GetVehicleDamagesSyncedProps(vehicle)
                        }
                    end
                end
            end

            if doPopulationDoorLocks then
                lastPopulationDoorLocksAt = GetGameTimer()

                if randomPop[popType] and not checkedInitLock[vehicle] then
                    local vehDoorLockStatus = GetVehicleDoorLockStatus(vehicle)

                    if (vehDoorLockStatus == 0 or vehDoorLockStatus == 1) and not IsVehicleSeatFree(vehicle, -1) then
                        if not vehState then
                            vehState = Entity(vehicle).state
                        end

                        if vehState.initLock then
                            checkedInitLock[vehicle] = true
                        else
                            local driverPed = GetPedInVehicleSeat(vehicle, -1)

                            if driverPed > 0 then
                                vehState:set('initLock', true, true)
                                checkedInitLock[vehicle] = true

                                if driverPed ~= playerPed and randomPop[GetEntityPopulationType(driverPed)] then
                                    if vehUnlockedRate == 0 or (GetHashKey(NetworkGetNetworkIdFromEntity(vehicle)) & 0xFFFFFFFF) % vehUnlockedRate > 0 then
                                        SetVehicleDoorsLocked(vehicle, 2)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    while true do
        local timeNow = GetGameTimer()
        local vehicles = refreshStreamedVehicles(timeNow)

        local playerId = CPlayer().ID
        playerPed = CPlayer().Ped

        doDamageSync = timeNow > lastDamageSyncAt + 15000
        doPopulationDoorLocks = timeNow > lastPopulationDoorLocksAt + 1000

        _noCollisionEntitiesLen = 0

        for i = 1, #vehicles do
            local vehicle = vehicles[i]

            local wasDeleted = false
            local isNetworked = NetworkGetEntityIsNetworked(vehicle)
            local hasNetControl = isNetworked and (NetworkHasControlOfEntity(vehicle) and NetworkGetEntityOwner(vehicle) == playerId)

            if hasNetControl then
                local attachCheat = GetEntityAttachedTo(vehicle) == playerPed and GetVehiclePedIsUsing(playerPed) ~= vehicle and GetVehiclePedIsTryingToEnter(playerPed) ~= vehicle
                if attachCheat or isVehicleManipulatedByCheater(vehicle) then
                    GAME.DeleteEntity(vehicle)
                    wasDeleted = true
                end
            end

            if not wasDeleted then
                tickVehicle(vehicle, hasNetControl)
            end
        end

        noCollisionEntities, _noCollisionEntities = _noCollisionEntities, noCollisionEntities
        noCollisionX, _noCollisionX = _noCollisionX, noCollisionX
        noCollisionY, _noCollisionY = _noCollisionY, noCollisionY
        noCollisionZ, _noCollisionZ = _noCollisionZ, noCollisionZ
        noCollisionReach2, _noCollisionReach2 = _noCollisionReach2, noCollisionReach2
        noCollisionEntitiesLen = _noCollisionEntitiesLen

        if timeNow - lastInitLockPruneAt >= 15000 then
            lastInitLockPruneAt = timeNow
            for veh in next, checkedInitLock do
                if not DoesEntityExist(veh) then
                    checkedInitLock[veh] = nil
                end
            end
        end

        if vehiclesToSyncDamagesLen > 0 then
            m.SyncVehiclesDamages(vehiclesToSyncDamages)
            table.wipe(vehiclesToSyncDamages)
            vehiclesToSyncDamagesLen = 0
        end

        Wait(100)
    end
end)

m:OnStart(function()
    registerVehicleDoorTargets()

    local vehicleTarget = targetMod.Vehicle({ distance = 12.0 })

    vehicleTarget:AddOption(i18n('copy_driver_id'), 'id-card')
        :ShowWhen(function(ctx)
            return NetworkGetEntityIsNetworked(ctx.entity) and GetPedInVehicleSeat(ctx.entity, -1) > 0
        end)
        :on('select', function(ctx)
            local driverPed = GetPedInVehicleSeat(ctx.entity, -1)
            if driverPed == 0 then
                return
            end

            local player = NetworkGetPlayerIndexFromPed(driverPed)
            local playerServerId = GetPlayerServerId(player)
            if playerServerId < 1 then
                return
            end

            SEED.CopyToClipboard(tostring(playerServerId))
            GAME.Notification(i18n('player_id_copied'))
        end)

    local function getVehiclePlayerServerIds(vehicleEntity)
        local playerServerIds = {}

        for seatIdx = -1, GetVehicleMaxNumberOfPassengers(vehicleEntity) - 1 do
            local pedInSeat = GetPedInVehicleSeat(vehicleEntity, seatIdx)
            if pedInSeat > 0 and IsPedAPlayer(pedInSeat) then
                local playerServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(pedInSeat))
                if playerServerId > 0 then
                    playerServerIds[#playerServerIds + 1] = tostring(playerServerId)
                end
            end
        end

        return playerServerIds
    end

    vehicleTarget:AddOption(i18n("vehicle_copy_player_ids"), 'users')
        :ShowWhen(function(ctx)
            return NetworkGetEntityIsNetworked(ctx.entity) and GetVehicleNumberOfPassengers(ctx.entity) > 0
        end)
        :on('select', function(ctx)
            local playerServerIds = getVehiclePlayerServerIds(ctx.entity)

            if #playerServerIds == 0 then
                GAME.Notification(i18n("vehicle_no_player_inside"))
                return
            end

            SEED.CopyToClipboard(table.concat(playerServerIds, ","))
            GAME.Notification(i18n("vehicle_player_ids_copied"))
        end)
end)

local CYCLE_MODELS = {
    [`BMX`] = true,
    [`CRUISER`] = true,
    [`SCORCHER`] = true,
    [`TRIBIKE`] = true,
    [`TRIBIKE2`] = true,
    [`TRIBIKE3`] = true,
    [`FIXTER`] = true,
}

local STAT_GROUP = { LAND = 1, BOAT = 2, HELI = 3, PLANE = 4 }

local STAT_GROUP_BY_CLASS = {
    [rageE.VehicleClass.BOAT] = STAT_GROUP.BOAT,
    [rageE.VehicleClass.HELICOPTER] = STAT_GROUP.HELI,
    [rageE.VehicleClass.PLANE] = STAT_GROUP.PLANE,
}

local TOP_SPEED_MULTIPLIERS = {
    [`JESTER3`] = 0.989008363,
    [`FREECRAWLER`] = 0.978876156,
    [`SWINGER`] = 0.965055329,
    [`MENACER`] = 0.973046595,
    [`SPEEDO4`] = 0.942652330,
}

local ACCELERATION_MULTIPLIERS = {
    [`VOLTIC`] = 2.0,
    [`TEZERACT`] = 2.6753,
}

local ACCELERATION_REDUCTIONS = {
    [`T20`] = 0.05,
    [`VINDICATOR`] = 0.02,
}

local CYCLE_STAT_MULTIPLIER = 0.5

local function isVehicleACycle(model)
    return CYCLE_MODELS[model] == true
end

local function getVehicleStatGroupForClass(vehClass)
    return STAT_GROUP_BY_CLASS[vehClass] or STAT_GROUP.LAND
end

local function normalizeStat(value, maxValue)
    if maxValue <= 0.0 then
        return 0.0
    end
    return math.min((value / maxValue) * 100.0, 100.0)
end

local eVC = rageE.VehicleClass
local STAT_GROUP_CLASSES = {
    [STAT_GROUP.LAND] = {
        eVC.COMPACT, eVC.SEDAN, eVC.SUV, eVC.COUPE, eVC.MUSCLE, eVC.SPORT_CLASSIC, eVC.SPORT,
        eVC.SUPER, eVC.MOTORCYCLE, eVC.OFF_ROAD, eVC.INDUSTRIAL, eVC.UTILITY, eVC.VAN, eVC.CYCLE,
        eVC.SERVICE, eVC.EMERGENCY, eVC.MILITARY, eVC.COMMERCIAL, eVC.OPEN_WHEEL,
    },
    [STAT_GROUP.BOAT] = { eVC.BOAT },
    [STAT_GROUP.HELI] = { eVC.HELICOPTER },
    [STAT_GROUP.PLANE] = { eVC.PLANE },
}

local SUPER_CLASS_MAX_SPEED = 51.770962

local function classEstimatedMaxSpeed(class)
    if class == eVC.SUPER then
        return SUPER_CLASS_MAX_SPEED
    end
    return GetVehicleClassEstimatedMaxSpeed(class)
end

local function classTractionOrAgility(class)
    if class == eVC.HELICOPTER or class == eVC.PLANE or class == eVC.BOAT then
        return GetVehicleClassMaxAgility(class)
    end
    return GetVehicleClassMaxTraction(class)
end

local STAT_MAX_BY_GROUP

local function buildStatMaxByGroup()
    local result = {}
    for group, classes in pairs(STAT_GROUP_CLASSES) do
        local maxes = { speed = 0.0, acceleration = 0.0, braking = 0.0, traction = 0.0 }
        for i = 1, #classes do
            local class = classes[i]
            maxes.speed = math.max(maxes.speed, classEstimatedMaxSpeed(class))
            maxes.acceleration = math.max(maxes.acceleration, GetVehicleClassMaxAcceleration(class))
            maxes.braking = math.max(maxes.braking, GetVehicleClassMaxBraking(class))
            maxes.traction = math.max(maxes.traction, classTractionOrAgility(class))
        end
        result[group] = maxes
    end
    return result
end

function m.GetVehicleStats(vehID)
    if IsEntityDead(vehID) then
        return nil
    end

    STAT_MAX_BY_GROUP = STAT_MAX_BY_GROUP or buildStatMaxByGroup()

    local model = GetEntityModel(vehID)
    local class = GetVehicleClass(vehID)
    local group = getVehicleStatGroupForClass(class)
    local maxes = STAT_MAX_BY_GROUP[group]
    local mult = isVehicleACycle(model) and CYCLE_STAT_MULTIPLIER or 1.0

    local topSpeed = GetVehicleEstimatedMaxSpeed(vehID) * (TOP_SPEED_MULTIPLIERS[model] or 1.0)
    local braking = GetVehicleMaxBraking(vehID) * mult

    local accel = GetVehicleAcceleration(vehID) * (ACCELERATION_MULTIPLIERS[model] or mult)
    accel = accel - (ACCELERATION_REDUCTIONS[model] or 0.0)

    local traction
    if group == STAT_GROUP.HELI or group == STAT_GROUP.PLANE then
        traction = GetVehicleModelMaxKnots(model) * mult
    elseif group == STAT_GROUP.BOAT then
        traction = GetVehicleModelMoveResistance(model) * mult
    else
        traction = GetVehicleMaxTraction(vehID) * mult
    end

    return {
        topSpeed = normalizeStat(topSpeed, maxes.speed),
        acceleration = normalizeStat(accel, maxes.acceleration),
        braking = normalizeStat(braking, maxes.braking),
        traction = normalizeStat(traction, maxes.traction),
    }
end

function m.GetVehicleModLevels(vehicle, props)
    local mods = props?.mods or {}
    local modTypes = rageE.ModType

    local function levelOf(modType)
        return { current = (mods[tostring(modType)] or -1) + 1, max = GetNumVehicleMods(vehicle, modType) }
    end

    return {
        engine = levelOf(modTypes.ENGINE),
        brake = levelOf(modTypes.BRAKES),
        transmission = levelOf(modTypes.GEARBOX),
        suspension = levelOf(modTypes.SUSPENSION)
    }
end
