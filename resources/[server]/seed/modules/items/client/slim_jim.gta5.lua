--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local vehicleMod = Modules.Get('vehicle')

local DOOR_DISTANCE <const> = 2.0

local isWorking = false
local workAborted = false

local function doorTargets(coords, reach, distance)
    local illegalCore <const> = Modules.Get('illegal-core-gta5')
    if not illegalCore then
        return {}
    end

    return illegalCore.GetLockpickDoorTargets(coords, reach, distance, true)
end

local function work(data)
    local vehicle <const>, door <const> = data.vehicle, data.door

    if isWorking then
        return false
    end

    isWorking = true
    workAborted = false

    local playerPed = CPlayer().Ped
    local p = promise.new()

    m:EmitServerCb('slimJim:begin', function(accepted)
        p:resolve(accepted)
    end, NetworkGetNetworkIdFromEntity(vehicle), door)

    if not Citizen.Await(p) then
        isWorking = false
        return false
    end

    local startCoords <const> = GetEntityCoords(vehicle)
    local handle <const> = vehicleMod.GetVehicleDoorHandleCoords(vehicle, door) or startCoords
    local toHandle <const> = handle - GetEntityCoords(playerPed)
    local heading <const> = Utils.Math.GetOppositeHeading(GetHeadingFromVector_2d(toHandle.x, toHandle.y))

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskAchieveHeading(sequenceId, heading, 1000)
        TaskStartScenarioInPlace(sequenceId, CFG.SlimJim.Scenario, -1, true)
    end, 1)

    local progressBar = SEED.Classes.ProgressBar(i18n('items_slim_jim_unlocking'), CFG.SlimJim.Duration, { cancelable = true })

    if progressBar then
        progressBar:on('cancel', function()
            workAborted = true
        end)
    end

    local finishAt <const> = GetGameTimer() + CFG.SlimJim.Duration
    local interrupted = false

    while GetGameTimer() < finishAt do
        Wait(100)

        if CPlayer().Dead or not CPlayer().OnFoot or not DoesEntityExist(vehicle) or workAborted
            or #(GetEntityCoords(vehicle) - startCoords) > CFG.SlimJim.MaxVehicleDrift then
            interrupted = true
            break
        end
    end

    ClearPedTasks(CPlayer().Ped)

    if interrupted then
        if progressBar then
            progressBar:Cancel()
        end

        m:EmitServer('slimJim:cancel')
        GAME.Notification(i18n('items_slim_jim_interrupted'))
    else
        m:EmitServer('slimJim:finish')
    end

    isWorking = false

    inventory.RestoreHand()

    return false
end

m:OnStart(function()
    inventory.RegisterHandContext('slim-jim', function()
        return {
            label = i18n('unlock'),
            targets = doorTargets,
            distance = DOOR_DISTANCE,
            canTarget = function()
                return not isWorking
            end,
            onInteract = work,
            onCancel = function()
                workAborted = true
            end
        }
    end)
end)
