--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')
local CFG = m:CFG()

m:OnNet('startDrivingSession', function(licenseType, vehicleNet, instructorNet)
    local school = m.GetNearestSchool()
    local license = school and school:GetLicense(licenseType)
    if not license then
        IO.Warn('Cannot resolve driving license for session', licenseType)
        return
    end

    local vehicle = GAME.GetEntityFromNetworkId(vehicleNet)
    local instructor = GAME.GetEntityFromNetworkId(instructorNet)

    if CPlayer().Dead then
        m:EmitServer('cancelDrivingTest')
        return
    end

    m.SetupDrivingVehicle(vehicle)
    GAME.Notification(i18n('wait_for_instructor_to_get_in'))

    m.drivingSession = {
        type = licenseType,
        license = license,
        instructor = instructor,
        vehicle = vehicle,
        checkpoint = 0,
        errors = 0,
        stalled = false
    }
    local session = m.drivingSession

    m:Emit('drivingSessionInitialized')
    m.SetupLocalInstructor(instructor)

    local started = GetGameTimer()
    local instructorSetupFailed = false
    while m.drivingSession == session and not IsPedInVehicle(instructor, vehicle, false) do
        if (GetGameTimer() - started) > 15000 then
            instructorSetupFailed = true
            break
        end

        IO.Debug('Waiting for the instructor to get in the car ...')
        Wait(1000)
    end

    if m.drivingSession ~= session then return end

    if instructorSetupFailed then
        m:EmitServer('deleteInstructor')
    end

    m.PushInstructorNotification(i18n('you_can_make_driving_mistakes', CFG.MaxErrors))
    Wait(3000)

    if m.drivingSession ~= session then return end

    SetVehicleUndriveable(vehicle, false)
    m.CreateNextCheckpoint()
    m:Emit('testStarted')
end)

AddStateBagChangeHandler('leave', nil, function(bagName, key, value, reserved, replicated)
    if value == nil then return end

    local ped = GetEntityFromStateBagName(bagName)
    if ped == 0 or not NetworkHasControlOfEntity(ped) then return end

    local pedVehicle = GetVehiclePedIsIn(ped, false)

    SetDriverAbility(ped, 1.0)
    SetDriverAggressiveness(ped, 0.0)

    GAME.StartPedSequenceTask(ped, function(sequenceId)
        TaskShuffleToNextVehicleSeat(sequenceId, pedVehicle)
        TaskVehicleDriveWander(sequenceId, pedVehicle, 30.0, 191)
    end)

    SetEntityAsNoLongerNeeded(ped)
    SetEntityAsNoLongerNeeded(pedVehicle)

    IO.Debug('Instructor leave', ped)
    Entity(ped).state:set('leave', nil, true)
end)

local function clearTest()
    if m.drivingSession.headshot then
        UnregisterPedheadshot(m.drivingSession.headshot.handle)
    end

    if m.drivingSession.instructorBlip then
        m.drivingSession.instructorBlip:Remove()
    end

    if m.drivingSession.checkpointHandle then
        DeleteCheckpoint(m.drivingSession.checkpointHandle)
    end

    SetPedCanBeDraggedOut(CPlayer().Ped, true)

    GAME.ClearGpsMultiRoute()

    m.drivingSession = nil
end

m:On('testDone', function()
    local session = m.drivingSession
    if not session then return end

    local playerVehicle = CPlayer().Vehicle

    local playerPed = CPlayer().Ped
    TaskLeaveVehicle(playerPed, playerVehicle, 0)
    while m.drivingSession == session and not IsVehicleSeatFree(playerVehicle, -1) do
        Wait(1000)
    end

    if m.drivingSession ~= session then return end

    m:EmitServer('testDone')
    clearTest()
end)

m:On('speedExceeded', function()
    m.drivingSession.errors = (m.drivingSession.errors + 1)
    m.PushInstructorNotification(i18n('driving_speed_exceeded'))

    if m.drivingSession.errors == CFG.MaxErrors then
        m:EmitServer('setTestAsFailed')
    end
end)

local function getKmPerHourVehicleSpeed(vehicle)
    return GetEntitySpeed(vehicle) * 3.6
end

m:On('testStarted', function()
    local STOPPED_DRIVING_SPEED <const> = 1.0

    SEED.Thread(function()
        while m.drivingSession do
            local playerVehicle = CPlayer().Vehicle
            local vehicleSpeedKmPerH = getKmPerHourVehicleSpeed(playerVehicle)

            local checkpointData = m.drivingSession.license.path[m.drivingSession.checkpoint]

            if vehicleSpeedKmPerH > (checkpointData.maxSpeed + CFG.SpeedTolerance) then
                m:Emit('speedExceeded')
                Wait(2000)
            end

            if vehicleSpeedKmPerH < STOPPED_DRIVING_SPEED then
                local stopStarted = GetGameTimer()

                while getKmPerHourVehicleSpeed(playerVehicle) < STOPPED_DRIVING_SPEED do
                    if (GetGameTimer() - stopStarted) > 10000 then
                        m.PushInstructorNotification(i18n('are_you_going_to_stay_here_for_long'), i18nU('annoyance'))
                        break
                    end

                    Wait(500)
                end
            end

            Wait(500)
        end
    end)

    SEED.Thread(function()
        Wait(15000)

        while m.drivingSession do
            local stallingChance = math.random(15)

            if stallingChance <= CFG.StallingChance then
                m.drivingSession.stalled = true

                local playerVehicle = CPlayer().Vehicle

                SetVehicleEngineOn(playerVehicle, false, true, true)
                SetVehicleUndriveable(playerVehicle, true)

                m.PushInstructorNotification(i18n('your_vehicle_stalled'))

                local restart <const> = GAME.GetControl('context_secondary')
                local heldSince

                while m.drivingSession and m.drivingSession.stalled do
                    GAME.HelpText(i18n('press_to_restart_veh', CFG.TimeToRestart), nil, true)

                    if restart:JustPressed() then
                        heldSince = GetGameTimer()
                    elseif not restart:IsPressed() then
                        heldSince = nil
                    end

                    if heldSince and (GetGameTimer() - heldSince) >= CFG.TimeToRestart * 1000 then
                        SetVehicleEngineOn(playerVehicle, true, true, false)
                        SetVehicleUndriveable(playerVehicle, false)

                        m.drivingSession.stalled = false
                        m.PushInstructorNotification(i18n('congrats_lets_continue'))
                    end

                    Wait(0)
                end
            end

            Wait(20000)
        end
    end)
end)

m:On('drivingSessionInitialized', function()
    SEED.Thread(function()
        while m.drivingSession do
            Wait(0)

            DisableControlAction(0, 75, true)
        end
    end)
end)

local function goBackToSchool()
    m.CreateNextCheckpoint(#m.drivingSession.license.path)
    m.PushInstructorNotification(i18n('lets_go_back_to_school'))
end

AddEventHandler('entityDamaged', function(victim, culprit)
    if not m.drivingSession then return end

    local playerVehicle = CPlayer().Vehicle
    if culprit ~= playerVehicle then return end
    if getKmPerHourVehicleSpeed(playerVehicle) <= 20.0 then return end

    m.PushInstructorNotification(i18n('your_driving_sucks'), i18nU('new_info'))

    if m.drivingSession.errors < CFG.MaxErrors then
        m.drivingSession.errors = CFG.MaxErrors
        m:EmitServer('setTestAsFailed')
    end

    goBackToSchool()
end)

AddEventHandler('gameEventTriggered', function(name, data)
    if name ~= 'CEventNetworkEntityDamage' or not m.drivingSession then return end

    local culprit = data[2]
    if culprit ~= CPlayer().Ped then return end
    if getKmPerHourVehicleSpeed(CPlayer().Vehicle) <= 20.0 then return end

    local victim = data[1]
    if IsEntityAPed(victim) then
        m.PushInstructorNotification(i18n('you_hit_an_npc'), i18nU('new_info'))
    elseif IsEntityAVehicle(victim) then
        m.PushInstructorNotification(i18n('you_hit_a_veh'), i18nU('new_info'))
    end

    if m.drivingSession.errors < CFG.MaxErrors then
        m.drivingSession.errors = CFG.MaxErrors
        m:EmitServer('setTestAsFailed')
    end

    goBackToSchool()
end)

SEED.On('playerDied', function()
    if not m.drivingSession then return end

    clearTest()
    m:EmitServer('cancelDrivingTest')
end)

m:OnStart(function()
    m.CreateDrivingMenu()
end)
