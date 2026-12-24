--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("guardian")
local CFG = m:CFG()

local weaponsMod = Modules.Get("weapons")

local TriggerServerEvent = TriggerServerEvent

local seedOn = SEED.On
local mThread = m.Thread
local CPlayer = CPlayer
local cpHasPermission = CPlayer.HasPermission
local cpGetPedComponentVariation = CPlayer.GetPedComponentVariation
local cpSetPedComponentVariation = CPlayer.SetPedComponentVariation
local cpGetPedPropIndex = CPlayer.GetPedPropIndex
local cpSetPedPropIndex = CPlayer.SetPedPropIndex
local Wait = Wait
local ujoaat = ujoaat

local ePedPropNUM = rageE.PedPropNUM
local ePedPropHead = rageE.PedProp.Head
local ePedPropEyes = rageE.PedProp.Eyes
local ePedComponentNUM = rageE.PedComponentNUM
local ePCF_DontDragMeOutCar = rageE.PedConfigFlags.DontDragMeOutCar
local ePCF_KilledByStealth = rageE.PedConfigFlags.KilledByStealth
local ePCF_KilledByTakedown = rageE.PedConfigFlags.KilledByTakedown

local SetVehicleModelIsSuppressed = SetVehicleModelIsSuppressed
local NetworkGetEntityIsNetworked = NetworkGetEntityIsNetworked
local NetworkHasControlOfEntity = NetworkHasControlOfEntity
local GetVehicleDoorLockStatus = GetVehicleDoorLockStatus
local NetworkGetNetworkIdFromEntity = NetworkGetNetworkIdFromEntity
local IsPedInAnyVehicle = IsPedInAnyVehicle
local GetVehiclePedIsEntering = GetVehiclePedIsEntering
local GetVehiclePedIsIn = GetVehiclePedIsIn
local GetWeaponTimeBetweenShots = GetWeaponTimeBetweenShots
local SetPedCanRagdoll = SetPedCanRagdoll
local GetScriptTaskStatus = GetScriptTaskStatus
local SetVehicleDoorsLockedForAllPlayers = SetVehicleDoorsLockedForAllPlayers
local SetVehicleDoorsLockedForNonScriptPlayers = SetVehicleDoorsLockedForNonScriptPlayers
local SetVehicleDoorsLockedForUnk = SetVehicleDoorsLockedForUnk
local GetWorldCoordFromScreenCoord = GetWorldCoordFromScreenCoord
local GetFinalRenderedCamCoord = GetFinalRenderedCamCoord
local GetRenderingCam = GetRenderingCam
local IsPedDeadOrDying = IsPedDeadOrDying
local IsPedFalling = IsPedFalling
local IsPlayerDead = IsPlayerDead
local GetMeleeTargetForPed = GetMeleeTargetForPed
local GetSelectedPedWeapon = GetSelectedPedWeapon
local GetEntityHealth = GetEntityHealth
local SetEntityHealth = SetEntityHealth
local OnesyncEnableRemoteAttachmentSanitization = OnesyncEnableRemoteAttachmentSanitization
local GetPedConfigFlag = GetPedConfigFlag
local SetPedConfigFlag = SetPedConfigFlag
local ClearPedTasksImmediately = ClearPedTasksImmediately
local GetFrameCount = GetFrameCount
local GetGameTimer = GetGameTimer

local function detectedFatalMeleeAttack(victimPed, fatalType)
    local attackerPed = GetMeleeTargetForPed(victimPed)
    if attackerPed <= 0 then
        return
    end

    local attackerWeaponHash = ujoaat(GetSelectedPedWeapon(attackerPed))
    local weapon = weaponsMod.GetWeapon(attackerWeaponHash)
    if weapon and weapon.meleeBlade then
        return
    end

    local healthToSet = GetEntityHealth(victimPed)

    SetPedConfigFlag(victimPed, fatalType == 1 and ePCF_KilledByStealth or ePCF_KilledByTakedown, false)
    ClearPedTasksImmediately(victimPed)

    SetEntityHealth(victimPed, healthToSet)
end

mThread(m, function()
    local cfgBlockedPopulationVehicles <const> = CFG.BlockedPopulationVehicles
    for i = 1, #cfgBlockedPopulationVehicles do
        SetVehicleModelIsSuppressed(cfgBlockedPopulationVehicles[i], true)
        SetVehicleModelIsSuppressed(ujoaat(cfgBlockedPopulationVehicles[i]), true)
    end

    OnesyncEnableRemoteAttachmentSanitization(true)
end)

local resetRemoteThread = false
local allowRemoteTick = 0

function m.AllowRemoteAttachment()
    OnesyncEnableRemoteAttachmentSanitization(false)
    allowRemoteTick = GetFrameCount()

    if not resetRemoteThread then
        resetRemoteThread = true
        mThread(m, function()
            while allowRemoteTick == GetFrameCount() do
                Wait(0)
            end

            OnesyncEnableRemoteAttachmentSanitization(true)
            resetRemoteThread = false
        end)
    end
end

mThread(m, function()
    local menuStateKeys = {
        'ayznnnMenu',
        'tonperelechauveMenu',
        'assignedChannel'
    }

    while true do
        local playerState = LocalPlayer.state

        for i = 1, #menuStateKeys do
            if playerState[menuStateKeys[i]] then
                TriggerServerEvent('st')
            end
        end

        Wait(5000)
    end
end)

mThread(m, function()
    while true do
        TriggerServerEvent('hb')
        Wait(60 * 1000)
    end
end)

local lastVehicleEnteredThroughTaskValid = 0

seedOn('playerEnteredVehicleNow', function(vehicle)
    if lastVehicleEnteredThroughTaskValid == vehicle then
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) or NetworkHasControlOfEntity(vehicle) or GetVehicleDoorLockStatus(vehicle) ~= 2 then
        return
    end

    TriggerServerEvent('iven', NetworkGetNetworkIdFromEntity(vehicle))
end)

seedOn('player:init:done', function()
    mThread(m, function()
        local lastWeaponsShootTime = {}
        local lastFreeCamCheckAt = 0
        local freeCamMismatches = 0

        local validateTasksUntilReset = {
            [`SCRIPT_TASK_WARP_PED_INTO_VEHICLE`] = false,
            [`SCRIPT_TASK_ENTER_VEHICLE`] = false
        }

        local tasksReadableNames = {
            [`SCRIPT_TASK_WARP_PED_INTO_VEHICLE`] = 'WarpPedIntoVehicle',
            [`SCRIPT_TASK_ENTER_VEHICLE`] = 'EnterVehicle'
        }

        local lastTaskReportAt = 0

        local function validateTaskOnTick(ped, task, timeNow)
            if GetScriptTaskStatus(ped, task) ~= 7 then
                if not validateTasksUntilReset[task] then
                    if GAME.WasTaskPlayed(task, ped, timeNow - 2000) then
                        validateTasksUntilReset[task] = true
                    else
                        if lastTaskReportAt == 0 or timeNow - lastTaskReportAt > 3000 then
                            lastTaskReportAt = timeNow
                            TriggerServerEvent('it', tasksReadableNames[task])
                        end
                    end
                end
            else
                if validateTasksUntilReset[task] then
                    validateTasksUntilReset[task] = false
                end
            end
        end

        local stateVehicle, stateTakenAt, vehicleNoclip = 0, 0, nil
        local configFlagsPed, nextConfigFlagsAt = 0, 0

        AddStateBagChangeHandler('noclip', '', function(bagName, _, value)
            if stateVehicle ~= 0 and GetEntityFromStateBagName(bagName) == stateVehicle then
                vehicleNoclip = value
            end
        end)

        while true do
            local timeNow = GetGameTimer()
            local playerPed = CPlayer().Ped

            if IsPedInAnyVehicle(playerPed, true) then
                local vehEntering = GetVehiclePedIsEntering(playerPed)

                if vehEntering ~= 0 then
                    if vehEntering ~= lastVehicleEnteredThroughTaskValid then
                        if GetVehicleDoorLockStatus(vehEntering) ~= 2 then
                            lastVehicleEnteredThroughTaskValid = vehEntering
                        end
                    end
                else
                    local vehIsIn = GetVehiclePedIsIn(playerPed, false)
                    if vehIsIn ~= 0 and vehIsIn == lastVehicleEnteredThroughTaskValid then
                        lastVehicleEnteredThroughTaskValid = 0
                    end
                end
            else
                if lastVehicleEnteredThroughTaskValid ~= 0 then
                    lastVehicleEnteredThroughTaskValid = 0
                end
            end

            local vehIsIn = GetVehiclePedIsIn(playerPed, false)
            if vehIsIn ~= 0 then
                SetVehicleDoorsLockedForAllPlayers(vehIsIn, false)
                SetVehicleDoorsLockedForNonScriptPlayers(vehIsIn, false)
                SetVehicleDoorsLockedForUnk(vehIsIn, false)

                if vehIsIn ~= stateVehicle or timeNow - stateTakenAt > 1000 then
                    stateVehicle, stateTakenAt, vehicleNoclip = vehIsIn, timeNow, Entity(vehIsIn).state.noclip
                end

                if not vehicleNoclip then
                    SetEntityVisible(playerPed, true, false)
                    SetEntityVisible(vehIsIn, true, false)

                    local maxPassengers = GetVehicleMaxNumberOfPassengers(vehIsIn)
                    for i = -1, maxPassengers - 2 do
                        local passengerPed = GetPedInVehicleSeat(vehIsIn, i)
                        if passengerPed ~= 0 and passengerPed ~= playerPed and IsPedAPlayer(passengerPed) then
                            SetEntityLocallyVisible(passengerPed)
                        end
                    end
                end
            end

            if playerPed ~= configFlagsPed or timeNow >= nextConfigFlagsAt then
                configFlagsPed, nextConfigFlagsAt = playerPed, timeNow + 250

                if GetPedConfigFlag(playerPed, rageE.PedConfigFlags.DontDragMeOutCar) then
                    SetPedConfigFlag(playerPed, rageE.PedConfigFlags.DontDragMeOutCar, false)
                end

                SetPedConfigFlag(playerPed, rageE.PedConfigFlags.PlayersDontDragMeOutOfCar, true)
            end

            validateTaskOnTick(playerPed, `SCRIPT_TASK_WARP_PED_INTO_VEHICLE`, timeNow)
            validateTaskOnTick(playerPed, `SCRIPT_TASK_ENTER_VEHICLE`, timeNow)

            if lastFreeCamCheckAt == 0 or timeNow - lastFreeCamCheckAt > 1000 then
                lastFreeCamCheckAt = timeNow

                local finalCamCoords = GetFinalRenderedCamCoord()
                local mismatch = false

                if finalCamCoords.z < 10000.0 then
                    local worldCoords = GetWorldCoordFromScreenCoord(0.5, 0.5)

                    local nearClip = GetFinalRenderedCamNearClip()
                    local allowed = (nearClip < 10.0 and nearClip or 10.0) + 3.0
                    local delta = finalCamCoords - worldCoords

                    mismatch = delta.x * delta.x + delta.y * delta.y + delta.z * delta.z > allowed * allowed

                    if mismatch then
                        freeCamMismatches = freeCamMismatches + 1

                        if freeCamMismatches >= 2 then
                            TriggerServerEvent('fc', finalCamCoords, worldCoords)
                        end
                    end
                end

                if not mismatch then
                    freeCamMismatches = 0
                end

                local renderingCam = GetRenderingCam()

                if renderingCam ~= -1 and not GAME.DoesCamExist(renderingCam) then
                    TriggerServerEvent('rcm', renderingCam)
                end
            end


            if not IsPedDeadOrDying(playerPed) and GetEntityHealth(playerPed) > 0.0 then
                local fatalType = (GetPedConfigFlag(playerPed, rageE.PedConfigFlags.KilledByStealth) and 1) or
                    (GetPedConfigFlag(playerPed, rageE.PedConfigFlags.KilledByTakedown) and 2) or
                    0

                if fatalType ~= 0 then
                    detectedFatalMeleeAttack(playerPed, fatalType)
                end
            end

            Wait(0)
        end
    end)
end)

local ANTI_RAGDOLL <const> = false

if ANTI_RAGDOLL then
    m.lastRagdoll = 0

    function m.AllowPlayerPedRagdoll(time)
        m.lastRagdoll = GetGameTimer()
        SetPedCanRagdoll(CPlayer().Ped, true)
    end

    seedOn('playerTookDamage', function(data)
        if data.weaponUsed == `weapon_stungun` or data.weaponUsed == `weapon_stungun_mp` then
            m.lastRagdoll = GetGameTimer()
        elseif data.weaponUsed == `weapon_rammed_by_car` or data.weaponUsed == `weapon_run_over_by_car` then
            m.lastRagdoll = GetGameTimer()
        end
    end)

    mThread(m, function()
        while true do
            local playerPed = CPlayer().Ped
            local timeNow = GetGameTimer()

            if
                IsPedFalling(playerPed) or
                IsPlayerDead(CPlayer().ID) or
                timeNow - m.lastRagdoll < 10000
            then
                SetPedCanRagdoll(playerPed, true)
            else
                SetPedCanRagdoll(playerPed, false)
            end

            Wait(0)
        end
    end)
else
    function m.AllowPlayerPedRagdoll(time)
    end
end

local lastClothesDiffReport = 0

local function reportClothesDiff(apparelType, apparelId, mismatchType, complementaryInformations)
    if lastClothesDiffReport ~= 0 and GetGameTimer() - lastClothesDiffReport < 10000 then
        return
    end

    lastClothesDiffReport = GetGameTimer()
    TriggerServerEvent("sm", apparelType, apparelId, mismatchType, complementaryInformations)
end

local function shouldIgnoreClothesDiff(apparelType, apparelId, current)
    if apparelType == 1 then
        if apparelId == ePedPropHead or apparelId == ePedPropEyes then
            if current.drawable == -1 then
                return true
            end
        end
    end

    return false
end

local function checkClothesDiff()
    for componentId = 0, (ePedComponentNUM - 1) do
        local skinComponent = cpGetPedComponentVariation(componentId, false)

        local currentComponent = cpGetPedComponentVariation(componentId, true)

        if shouldIgnoreClothesDiff(0, componentId, currentComponent) then
            goto continue
        end

        local skinDrawable = skinComponent.drawable or 0
        local skinTexture = skinComponent.texture or 0
        local skinPalette = skinComponent.palette or 0

        local currentDrawable = currentComponent.drawable or 0
        local currentTexture = currentComponent.texture or 0

        if skinDrawable ~= currentDrawable then
            cpSetPedComponentVariation(componentId, skinDrawable, skinTexture, skinPalette, true)
            reportClothesDiff(0, componentId, 0, {
                skinDrawable = skinDrawable,
                skinTexture = skinTexture,
                currentDrawable = currentDrawable,
                currentTexture = currentTexture,
            })
        elseif skinTexture ~= currentTexture then
            cpSetPedComponentVariation(componentId, skinDrawable, skinTexture, skinPalette, true)
            reportClothesDiff(0, componentId, 1, {
                skinDrawable = skinDrawable,
                skinTexture = skinTexture,
                currentDrawable = currentDrawable,
                currentTexture = currentTexture,
            })
        end

        ::continue::
    end

    for propId = 0, (ePedPropNUM - 1) do
        local skinProp = cpGetPedPropIndex(propId, false)

        local currentProp = cpGetPedPropIndex(propId, true)

        if shouldIgnoreClothesDiff(1, propId, currentProp) then
            goto continue
        end

        local skinDrawable = skinProp.drawable or 0
        local skinTexture = skinProp.texture or 0

        local currentDrawable = currentProp.drawable or -1
        local currentTexture = currentProp.texture or -1

        if skinDrawable ~= currentDrawable then
            cpSetPedPropIndex(propId, skinDrawable, skinTexture, skinProp.attach, true)
            reportClothesDiff(1, propId, 0, {
                skinDrawable = skinDrawable,
                skinTexture = skinTexture,
                currentDrawable = currentDrawable,
                currentTexture = currentTexture,
            })
        elseif skinTexture ~= currentTexture then
            cpSetPedPropIndex(propId, skinDrawable, skinTexture, skinProp.attach, true)
            reportClothesDiff(1, propId, 1, {
                skinDrawable = skinDrawable,
                skinTexture = skinTexture,
                currentDrawable = currentDrawable,
                currentTexture = currentTexture,
            })
        end

        ::continue::
    end
end

do
    local function onPlayerSpawned(spawn, firstSpawn)
        if not firstSpawn then return end
        SEED.RemoveListener('playerSpawned', onPlayerSpawned)

        mThread(m, function()
            Wait(10 * 1000)

            while true do
                Wait(1000)

                if not cpHasPermission('change_appearance') and not cpHasPermission('guardian_bypass') then
                    checkClothesDiff()
                end
            end
        end)
    end

    seedOn('playerSpawned', onPlayerSpawned)
end