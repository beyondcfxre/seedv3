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

local VEHICLE_LOCK_COOLDOWN_MS <const> = 500
local vehicleLockLastKeyPress = 0

function m.StartLockAnim()
    local player = CPlayer()
    local playerPed = player.Ped

    local dict <const> = 'anim@mp_player_intmenu@key_fob@'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    local keyModel <const> = `lr_prop_carkey_fob`
    local freeModel = GAME.RequestModel(keyModel)

    local object = GAME.SpawnObject(keyModel, player.Coords)

    AttachEntityToEntity(object, playerPed, GetPedBoneIndex(playerPed, 0xDEAD), 0.12, 0.04, -0.025, -100.0, 100.0, 0.0, true, true, false, true, 1, true)
    TaskPlayAnim(playerPed, dict, 'fob_click_fp', 8.0, 8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)

    freeAnimDict()
    freeModel()

    SEED.Thread(function()
        while GetEntityAnimCurrentTime(playerPed, dict, 'fob_click_fp') <= 0.7 do
            Wait(0)
        end

        GAME.DeleteEntity(object)
    end)
end

local LOCK_DISTANCE <const> = 24.0

local function getCarriedLockIds()
    local lockIds = {}
    local inventory = CPlayer.GetCharacterInventory()

    if not inventory then
        return lockIds
    end

    local keys = inventory:GetItems('key')

    for i = 1, #keys do
        local extra = keys[i].extra

        if extra and extra.lockId then
            lockIds[extra.lockId] = true
        end
    end

    return lockIds
end

local function hasVehicleKeys(vehicle, lockIds)
    if not NetworkGetEntityIsNetworked(vehicle) then
        return false
    end

    local state = Entity(vehicle).state

    if state.identifier and (CPlayer.OwnsVehicle(state.identifier) or CPlayer.IsCharacterInSociety(state.societyId)) then
        return true
    end

    if state.lockId and lockIds[state.lockId] then
        return true
    end

    return state.tempKeys ~= nil and state.tempKeys[CPlayer.GetCharacterIdentifier()] == true
end

local function getLockTarget(coords)
    local lockIds = getCarriedLockIds()

    local vehicle, distance = GAME.GetClosestVehicle(coords, nil, function(entity)
        return hasVehicleKeys(entity, lockIds)
    end)

    if vehicle == -1 or distance > LOCK_DISTANCE then
        return nil
    end

    return vehicle
end

GAME.RegisterControl('vehicle_lock', i18n("vehicle_control_lock"), 'u'):on('pressed', function()
    if CPlayer().Dead then return end

    local player = CPlayer()
    local playerVehicle = player.Vehicle
    local targetVehicle

    if playerVehicle ~= 0 then
        targetVehicle = playerVehicle
    else
        targetVehicle = getLockTarget(player.Coords)
        if not targetVehicle then return end
    end

    TriggerEvent(m:EventFormatter('useOwnedVehicleLock'), { entity = targetVehicle })
end)

AddEventHandler(m:EventFormatter('useOwnedVehicleLock'), function(data)
    local vehicle = data.entity

    if vehicleLockLastKeyPress + VEHICLE_LOCK_COOLDOWN_MS > GetGameTimer() then
        GAME.Notification(i18n("vehicle_lock_wait"))
        return
    end

    vehicleLockLastKeyPress = GetGameTimer()

    local handled = false

    m:EmitSync('hook:useOwnedVehicleLock', vehicle, function()
        handled = true
    end)

    if handled then
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification(i18n("vehicle_no_key"))
        return
    end

    m:TriggerServerCallback('toggleVehicleLock', function(success, message)
        if message then GAME.Notification(message) end
        if not success then return end

        if not CPlayer().InVehicle then
            m.StartLockAnim()
        end
    end, NetworkGetNetworkIdFromEntity(vehicle))
end)

local LOCK_SIGNAL <const> = {
    flashes = 2,
    flashMs = 450,
    maxAge = 3
}

local function setLights(vehicle, headlights, indicators)
    if not DoesEntityExist(vehicle) then
        return false
    end

    SetVehicleLights(vehicle, headlights)
    SetVehicleIndicatorLights(vehicle, 0, indicators & 2 ~= 0)
    SetVehicleIndicatorLights(vehicle, 1, indicators & 1 ~= 0)

    return true
end

AddStateBagChangeHandler('lockSignal', nil, function(bagName, _, value)
    if type(value) ~= 'table' or GetCloudTimeAsInt() - value.at > LOCK_SIGNAL.maxAge then
        return
    end

    Wait(0)

    local vehicle = GetEntityFromStateBagName(bagName)

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    PlaySoundFromEntity(-1, 'Remote_Control_Fob', vehicle, 'PI_Menu_Sounds', false, 0)

    local headlights = Entity(vehicle).state.headlights or 0
    local indicators = GetVehicleIndicatorLights(vehicle)
    for step = 1, LOCK_SIGNAL.flashes * 2 do
        local lit = step % 2 == 1

        if not setLights(vehicle, lit and 2 or headlights, lit and 3 or indicators) then
            return
        end

        Wait(LOCK_SIGNAL.flashMs)
    end
end)

local DOOR_HANDLE_BONES <const> = {
    [0] = { 'handle_dside_f', 'door_dside_f' },
    [1] = { 'handle_pside_f', 'door_pside_f' },
    [2] = { 'handle_dside_r', 'door_dside_r' },
    [3] = { 'handle_pside_r', 'door_pside_r' }
}

function m.GetVehicleDoorHandleCoords(vehicle, door)
    local bones = DOOR_HANDLE_BONES[door]

    for i = 1, #bones do
        local boneIndex = GetEntityBoneIndexByName(vehicle, bones[i])

        if boneIndex ~= -1 then
            return GetWorldPositionOfEntityBone(vehicle, boneIndex)
        end
    end

    return nil
end

local BROKEN_DOOR_SPARKS <const> = { asset = 'core', effect = 'ent_brk_sparking_wires', scale = 0.8, bursts = 3, interval = 180, maxAge = 5, distance = 50.0 }

AddStateBagChangeHandler('brokenDoorSparks', nil, function(bagName, _, value)
    if type(value) ~= 'table' or GetCloudTimeAsInt() - value.at > BROKEN_DOOR_SPARKS.maxAge then
        return
    end

    Wait(0)

    local vehicle = GetEntityFromStateBagName(bagName)
    local doors = value.doors

    if vehicle == 0 or not DoesEntityExist(vehicle) or #(GetEntityCoords(vehicle) - CPlayer().Coords) > BROKEN_DOOR_SPARKS.distance then
        return
    end

    for _ = 1, BROKEN_DOOR_SPARKS.bursts do
        if not DoesEntityExist(vehicle) then
            return
        end

        for i = 1, #doors do
            local handleCoords = m.GetVehicleDoorHandleCoords(vehicle, doors[i])

            if handleCoords then
                local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, handleCoords.x, handleCoords.y, handleCoords.z)

                GAME.StartParticleFx(BROKEN_DOOR_SPARKS.asset, BROKEN_DOOR_SPARKS.effect, false, vehicle, offset, nil, BROKEN_DOOR_SPARKS.scale)
            end
        end

        Wait(BROKEN_DOOR_SPARKS.interval)
    end
end)

AddEventHandler(m:EventFormatter('receiveVehicleKeys'), function(data)
    m:TriggerServerCallback('receiveVehicleKeys', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(m.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('received_temporary_vehicle_keys'))
    end, NetworkGetNetworkIdFromEntity(data.entity))
end)
