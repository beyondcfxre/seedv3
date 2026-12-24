--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('taxi')
local CFG = s:Get('cfg')

local target = Modules.Get('target')

local npcMission = {
    pedNetId = nil,
    ped = nil,
    pickupCoords = nil,
    inSearchState = false,
    blip = nil,
    zone = nil
}

local odometerRunning = nil

local function isJobVehicle(vehicle, job)
    local vehicleState = Entity(vehicle).state

    local vehicleIdentifier = vehicleState.identifier
    if not vehicleIdentifier then
        return false
    end

    local vehicleSocietyId = vehicleState.societyId
    if vehicleSocietyId ~= job.id then
        return false
    end

    return true
end

local function setOdometerState(enabled)
    if odometerRunning == enabled then
        return
    end

    odometerRunning = enabled

    if not enabled then
        return
    end

    local odometerTotalDistance = 0

    m:ThreadNow(function()
        local odometerLastCoords = CPlayer().Coords

        while odometerRunning do
            Wait(500)
            local playerCoords = CPlayer().Coords

            local tempDistance = CalculateTravelDistanceBetweenPoints(
                odometerLastCoords.x, odometerLastCoords.y, odometerLastCoords.z,
                playerCoords.x, playerCoords.y, playerCoords.z
            )

            odometerTotalDistance = odometerTotalDistance + tempDistance
            odometerLastCoords = playerCoords
        end
    end)

    m:ThreadNow(function()
        while odometerRunning do
            GAME.MissionText(i18n('taxi_odometer', odometerTotalDistance / 1000))
            Wait(0)
        end
    end)
end

local function requestPedControl(pedId, timeout)
    if NetworkHasControlOfEntity(pedId) then
        return true
    end

    local failTimer = GetGameTimer() + (timeout or 5000)

    repeat
        NetworkRequestControlOfEntity(pedId)
        Wait(0)

        if not DoesEntityExist(pedId) then
            return false
        end
    until NetworkHasControlOfEntity(pedId) or failTimer <= GetGameTimer()

    return NetworkHasControlOfEntity(pedId)
end

local function getCustomerPed(timeout)
    local pedNetId = npcMission.pedNetId
    if not pedNetId then
        return 0
    end

    local pedId = GAME.GetEntityFromNetworkId(pedNetId, timeout or 0)
    if pedId == 0 or not DoesEntityExist(pedId) then
        return 0
    end

    npcMission.ped = pedId

    return pedId
end

local function endMission(fromMenu)
    if not npcMission.pedNetId then
        return
    end

    m:Emit('npcMissionEnded', fromMenu)

    local pedId = npcMission.ped

    DeleteWaypoint()
    npcMission.pedNetId = nil
    npcMission.ped = nil
    npcMission.pickupCoords = nil

    if npcMission.blip then
        npcMission.blip:Remove()
    end

    npcMission.blip = nil

    if npcMission.zone then
        npcMission.zone:Destroy()
    end

    npcMission.zone = nil

    if pedId and DoesEntityExist(pedId) and requestPedControl(pedId, 1000) then
        SetBlockingOfNonTemporaryEvents(pedId, false)
        TaskWanderStandard(pedId, 10.0, 10.0)
        SetEntityAsNoLongerNeeded(pedId)
    end
end

local function analyzeNpcMissionPed()
    m:ThreadNow(function()
        while npcMission.pedNetId do
            local pedId = getCustomerPed()

            if pedId ~= 0 and IsEntityDead(pedId) then
                GAME.Notification(i18n('taxi_customer_dead'))
                m:EmitServer('taxi:missionCancel')
                endMission(false)
                break
            end

            Wait(500)
        end
    end)
end

local function makePedACustomer(pedId)
    if not requestPedControl(pedId) then
        return false
    end

    SetEntityAsMissionEntity(pedId, true, true)

    FreezeEntityPosition(pedId, false)
    ClearPedTasksImmediately(pedId)
    SetBlockingOfNonTemporaryEvents(pedId, true)
    TaskSetBlockingOfNonTemporaryEvents(pedId, true)

    return true
end

local function makePedEnterVehicle(pedId, vehicle)
    if not DoesEntityExist(vehicle) or not requestPedControl(pedId) then
        return false
    end

    FreezeEntityPosition(pedId, false)

    local function getFreePassengerSeat()
        local passengerCount = GetVehicleMaxNumberOfPassengers(vehicle)

        for seatIndex = 1, passengerCount - 1 do
            if IsVehicleSeatFree(vehicle, seatIndex) then
                return seatIndex
            end
        end

        if passengerCount > 0 and IsVehicleSeatFree(vehicle, 0) then
            return 0
        end

        return nil
    end

    if not getFreePassengerSeat() then
        return false
    end

    local timeout = CFG.NpcGetInTimeout
    local deadline = GetGameTimer() + timeout
    local nextRetryAt = 0
    local attempted = false
    local wasLocked = false
    local missionPedNetId = npcMission.pedNetId

    while npcMission.pedNetId == missionPedNetId and DoesEntityExist(pedId) and DoesEntityExist(vehicle) do
        if IsPedInVehicle(pedId, vehicle, false) then
            return true
        end

        local now = GetGameTimer()
        if now >= deadline then
            return false
        end

        local lockStatus = GetVehicleDoorLockStatus(vehicle)
        local locked = lockStatus ~= 0 and lockStatus ~= 1 and lockStatus ~= 5
        local taskFinished = attempted and GetScriptTaskStatus(pedId, `SCRIPT_TASK_ENTER_VEHICLE`) == rageE.ScriptTaskStatus.FINISHED_TASK

        if (not attempted or (wasLocked and not locked) or (taskFinished and now >= nextRetryAt)) then
            local seat = getFreePassengerSeat()
            if seat and requestPedControl(pedId, 1000) then
                if npcMission.pedNetId ~= missionPedNetId then
                    return false
                end

                GAME.TaskEnterVehicle(pedId, vehicle, math.max(1000, deadline - GetGameTimer()), seat, 1.0, 0)
                attempted = true
                nextRetryAt = GetGameTimer() + 3000
            end
        end

        wasLocked = locked
        Wait(250)
    end

    return false
end

local function showDestination(destinationCoords, blipName)
    SetNewWaypoint(destinationCoords.x, destinationCoords.y)

    npcMission.blip = GAME.RegisterBlip(destinationCoords)
        :SetSprite(198)
        :SetColour(46)
        :SetName(blipName)
        :Init()
end

local function handleMission(destinationIndex)
    local destinationCoords = CFG.CustomerDestinations[destinationIndex]
    showDestination(destinationCoords, i18n('taxi_destination'))

    local zone = target.Circle({ coords = destinationCoords, radius = 5.0 }, {
        helpText = i18n('taxi_pickup_customer'),
        marker = { type = 0, scale = vec3(2.0, 2.0, 2.0) }
    })

    npcMission.zone = zone

    zone:OnControl('context_primary', 'released', function()
        if not CPlayer().InVehicle then
            return
        end

        zone:Destroy()
        npcMission.zone = nil

        local p = promise.new()

        m:EmitServerCb('taxi:giveReward', function(rewarded)
            p:resolve(rewarded)
        end)

        if Citizen.Await(p) then
            endMission(false)
        end
    end)
end

local function showSearchMessage()
    m:ThreadNow(function()
        while not npcMission.pedNetId and npcMission.inSearchState do
            GAME.MissionText(i18n('taxi_searching_customer'))
            Wait(0)
        end
    end)
end

local function startMission(job)
    npcMission.inSearchState = true
    showSearchMessage()

    m:EmitServer('taxi:startSearch', job.id)
end

m:OnNet('taxi:customerFound', function(pedNetId, pickupCoords)
    if not npcMission.inSearchState then
        m:EmitServer('taxi:missionCancel')
        return
    end

    npcMission.pedNetId = pedNetId
    npcMission.pickupCoords = pickupCoords

    GAME.Notification(i18n('taxi_customer_found'))
    m:Emit('npcMissionFoundCustomer')
    npcMission.inSearchState = nil

    analyzeNpcMissionPed()
    showDestination(pickupCoords, i18n('taxi_customer'))

    local zone = target.Circle({ coords = pickupCoords, radius = 5.0 }, {
        helpText = i18n('taxi_pickup_customer'),
        marker = { type = 0, scale = vec3(2.0, 2.0, 2.0) }
    })

    npcMission.zone = zone

    local pickingUp = false

    local function pickUp()
        local pedId = getCustomerPed(5000)
        local destinationIndex = nil

        if pedId ~= 0 then
            local p = promise.new()

            m:EmitServerCb('taxi:customerPickedUp', function(index)
                p:resolve(index)
            end)

            destinationIndex = Citizen.Await(p)
        end

        if not npcMission.pedNetId then
            return
        end

        if not destinationIndex then
            GAME.Notification(i18n('taxi_customer_unreachable'))
            return
        end

        zone:Destroy()
        npcMission.zone = nil
        npcMission.blip:Remove()
        npcMission.blip = nil

        if not makePedACustomer(pedId) or not makePedEnterVehicle(pedId, CPlayer().Vehicle) then
            if npcMission.pedNetId then
                m:EmitServer('taxi:missionCancel')
                GAME.Notification(i18n('taxi_mission_cancelled'))
                endMission(false)
            end
            return
        end

        handleMission(destinationIndex)
    end

    zone:OnControl('context_primary', 'released', function()
        if pickingUp or not CPlayer().InVehicle then
            return
        end

        pickingUp = true
        pickUp()
        pickingUp = false
    end)
end)

m:OnNet('taxi:missionEnded', function()
    if npcMission.inSearchState then
        npcMission.inSearchState = nil
        m:Emit('npcMissionEnded', false)
        return
    end

    endMission(false)
end)

local function openJobActionsMenu(job, menu)
    local jobActionsMenu <const> = menu or SEED.Classes.xMenu("job_taxi_actions", i18nU('actions_menu'), i18n('available_actions'))

    local npcMissionButton = jobActionsMenu:AddButton(i18n('taxi_search_customer')):SetIcon('user-search')

    local function onNpcMissionFoundCustomer()
        npcMissionButton:SetText(i18n('cancel_mission'))
    end

    local function onNpcMissionEnded(fromMenu)
        if fromMenu then
            return
        end
        npcMissionButton:SetText(i18n('taxi_search_customer'))
    end

    m:On('npcMissionFoundCustomer', onNpcMissionFoundCustomer)
    m:On('npcMissionEnded', onNpcMissionEnded)

    jobActionsMenu:on('close', function()
        m:RemoveListener('npcMissionFoundCustomer', onNpcMissionFoundCustomer)
        m:RemoveListener('npcMissionEnded', onNpcMissionEnded)
    end)

    npcMissionButton:on('buttonPress', function()
        if not npcMission.pedNetId and not npcMission.inSearchState then
            if not isJobVehicle(CPlayer().Vehicle, job) then
                GAME.Notification(i18n('needs_to_be_in_taxi'))
                return
            end

            npcMissionButton:SetText(i18n('cancel_the_search'))
            startMission(job)
        elseif not npcMission.inSearchState then
            npcMissionButton:SetText(i18n('taxi_search_customer'))

            m:EmitServer('taxi:missionCancel')
            GAME.Notification(i18n('taxi_mission_cancelled'))
            endMission(true)
        elseif not npcMission.pedNetId and npcMission.inSearchState then
            npcMissionButton:SetText(i18n('taxi_search_customer'))

            npcMission.inSearchState = nil
            m:EmitServer('taxi:cancelSearch')
            GAME.Notification(i18n('taxi_search_cancelled'))
        end
    end)

    local odometerBtn = jobActionsMenu:AddCheckbox(i18n('odometer')):SetIcon('gauge')
    odometerBtn:on('checkboxChange', function(toggle)
        setOdometerState(toggle)
    end)

    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def("OpenJobActionsMenu", openJobActionsMenu)
