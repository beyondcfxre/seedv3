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

local ui <const> = Modules.Get('ui')

local pauseMenu <const> = Modules.Get('pausemenu')

local trackerBlips = {}
local isInstalling = false
local installAborted = false

local NOTIFICATION_MESSAGES <const> = {
    [m.GpsTrackerEvents.EXPIRED] = 'items_gps_tracker_expired',
    [m.GpsTrackerEvents.LOST] = 'items_gps_tracker_lost',
    [m.GpsTrackerEvents.SIGNAL_LOST] = 'items_gps_tracker_signal_lost',
    [m.GpsTrackerEvents.SIGNAL_BACK] = 'items_gps_tracker_signal_back'
}

local function removeTrackerBlip(trackerId)
    local blip = trackerBlips[trackerId]
    if not blip then
        return
    end

    trackerBlips[trackerId] = nil
    blip:Destroy()
end

local function applyTrackerUpdate(tracker)
    local blip = trackerBlips[tracker.id]

    if blip then
        blip:SetCoords(tracker.coords)
    else
        blip = GAME.RegisterBlip(tracker.coords)
            :SetSprite(CFG.GpsTracker.Blip.sprite)
            :SetColour(CFG.GpsTracker.Blip.colour)
            :SetScale(CFG.GpsTracker.Blip.scale)
            :SetName(i18n('items_gps_tracker_blip', tracker.label))
            :SetAsShortRange(false)
        :Init()

        trackerBlips[tracker.id] = blip
    end

    blip:SetFlashes(not tracker.signalLost)
end


m:OnNet('gpsTracker:sync', function(trackers, notifications)
    local syncedIds = {}

    for i = 1, #trackers do
        local tracker = trackers[i]
        syncedIds[tracker.id] = true
        applyTrackerUpdate(tracker)
    end

    for trackerId in pairs(trackerBlips) do
        if not syncedIds[trackerId] then
            removeTrackerBlip(trackerId)
        end
    end

    if not notifications then
        return
    end

    for i = 1, #notifications do
        local notification = notifications[i]
        local message = NOTIFICATION_MESSAGES[notification.kind]

        if message then
            GAME.Notification(i18n(message, notification.label))
        end
    end
end)

local PAIRING_CONTROLS <const> = {
    up = { 172, 32 },
    right = { 175, 35 },
    down = { 173, 33 },
    left = { 174, 34 }
}

local pairing = nil

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if pairing and (data.action == 'tracker_success' or data.action == 'tracker_failed') then
            local ended <const> = pairing
            pairing = nil
            ended:resolve(data.action == 'tracker_success')
            cb('ok')
        end
    end)
end)

local function playPairing(shouldStop)
    local game <const> = CFG.GpsTracker.Game
    local ended <const> = promise.new()
    pairing = ended

    ui.vueUi:Focus(false, true)
    ui.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'trackerGame',
        data = { visible = true, rounds = game.Rounds, lives = game.Lives, inputTimeoutMs = game.InputTimeout }
    })

    local hints <const> = ui.Hints.New()
    hints:Set({
        { i18n('cancel'), rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE },
        { i18n('items_gps_tracker_replay'), { keys = { { key = 'ArrowUp', pad = 'dpad_up' }, { key = 'ArrowRight', pad = 'dpad_right' }, { key = 'ArrowDown', pad = 'dpad_down' }, { key = 'ArrowLeft', pad = 'dpad_left' } }, sep = '/' } }
    }):Show()

    m:Thread(function()
        while pairing == ended do
            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            pauseMenu.CaptureMenuKeys()

            for dir, controls in pairs(PAIRING_CONTROLS) do
                for i = 1, #controls do
                    if IsDisabledControlJustPressed(0, controls[i]) then
                        ui.vueUi:SendMessage({ action = 'tracker_input', dir = dir })
                        break
                    end
                end
            end

            if IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) or shouldStop() then
                pairing = nil
                ended:resolve(nil)
            end

            Wait(0)
        end
    end)

    local won <const> = Citizen.Await(ended)

    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'trackerGame', data = { visible = false } })
    ui.vueUi:Unfocus()
    hints:Destroy()

    return won
end

local function installTracker(vehicle)
    if isInstalling then
        return false
    end

    isInstalling = true
    installAborted = false

    local playerPed = CPlayer().Ped
    local p = promise.new()

    m:EmitServerCb('gpsTracker:beginInstall', function(accepted)
        p:resolve(accepted)
    end, NetworkGetNetworkIdFromEntity(vehicle))

    if not Citizen.Await(p) then
        isInstalling = false
        return false
    end

    local toVehicle <const> = GetEntityCoords(vehicle) - GetEntityCoords(playerPed)
    local installHeading <const> = Utils.Math.GetOppositeHeading(GetHeadingFromVector_2d(toVehicle.x, toVehicle.y))

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskAchieveHeading(sequenceId, installHeading, 1000)
        TaskStartScenarioInPlace(sequenceId, CFG.GpsTracker.InstallScenario, -1, true)
    end, 1)

    local startCoords <const> = GetEntityCoords(vehicle)

    local won <const> = playPairing(function()
        return installAborted or CPlayer().Dead or not CPlayer().OnFoot or not DoesEntityExist(vehicle)
            or #(GetEntityCoords(vehicle) - startCoords) > CFG.GpsTracker.MaxInstallDistance
    end)

    ClearPedTasks(CPlayer().Ped)

    if won == nil then
        m:EmitServer('gpsTracker:cancelInstall')
        GAME.Notification(i18n('items_gps_tracker_install_interrupted'))
        isInstalling = false
        return false
    end

    if not won then
        m:EmitServer('gpsTracker:cancelInstall')
        GAME.Notification(i18n('items_gps_tracker_pair_failed'))
        isInstalling = false
        return false
    end

    m:EmitServer('gpsTracker:finishInstall')

    isInstalling = false

    return true
end

m:OnStart(function()
    inventory.RegisterHandContext('gps-tracker', function()
        return {
            label = i18n('items_gps_tracker_install'),
            targets = 'vehicle',
            distance = 2.5,
            canTarget = function(vehicle)
                return not isInstalling and NetworkGetEntityIsNetworked(vehicle)
            end,
            onInteract = installTracker,
            onCancel = function()
                installAborted = true
            end
        }
    end)
end)