--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local ui = Modules.Get('ui')

local pauseMenu <const> = Modules.Get('pausemenu')

local REFRESH_DELAY <const> = 250
local HUD_OWNER <const> = 'vehicle-management'

local DOOR_INDICES <const> = { 0, 1, 2, 3 }
local BODY_INDICES <const> = { 4, 5, 6 }
local MAX_DOOR_INDEX <const> = 6

local uiVisible = false
local cursorOn = false
local uiSession = 0
local lastSent = nil

local windowsVehicle = 0
local windowsDown = {}

local function getWindowsDown(vehicle)
    if windowsVehicle ~= vehicle then
        windowsVehicle, windowsDown = vehicle, {}
    end

    return windowsDown
end

local function isOn(value)
    return value == true or value == 1
end

local function isDoorOpen(vehicle, doorIdx)
    return GetVehicleDoorAngleRatio(vehicle, doorIdx) > 0.0
end

local function getModelLabel(vehicle)
    local name = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
    local label = GetLabelText(name)

    return label ~= 'NULL' and label or name
end

local function getDoorItems(vehicle, indices)
    local items = {}

    for i = 1, #indices do
        local doorIdx = indices[i]

        if GetIsDoorValid(vehicle, doorIdx) then
            items[#items + 1] = { id = doorIdx, active = isDoorOpen(vehicle, doorIdx) }
        end
    end

    return items
end

local function getWindowItems(vehicle)
    local down = getWindowsDown(vehicle)
    local items = {}

    for i = 1, #DOOR_INDICES do
        local windowIdx = DOOR_INDICES[i]

        if GetIsDoorValid(vehicle, windowIdx) then
            items[#items + 1] = {
                id = windowIdx,
                active = down[windowIdx] == true,
                disabled = not IsVehicleWindowIntact(vehicle, windowIdx) and not down[windowIdx],
            }
        end
    end

    return items
end

local function getSeatItems(vehicle)
    local playerPed = CPlayer().Ped
    local seats = {}

    for seatIndex = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        local ped = GetPedInVehicleSeat(vehicle, seatIndex)

        seats[#seats + 1] = { id = seatIndex, occupied = ped ~= 0, mine = ped == playerPed }
    end

    return seats
end

local function areHeadlightsOn(vehicle)
    local mode = Entity(vehicle).state.headlights
    if mode == 1 then return false end
    if mode == 2 then return true end

    local _, lightsOn = GetVehicleLightsState(vehicle)

    return isOn(lightsOn)
end

local function getAuxiliaryItems(vehicle)
    local notDriver = not CPlayer().IsDriver

    return {
        { id = 'engine', active = GetIsVehicleEngineRunning(vehicle), disabled = notDriver },
        { id = 'lights', active = areHeadlightsOn(vehicle), disabled = notDriver },
        { id = 'hazards', active = GetVehicleIndicatorLights(vehicle) == 3, disabled = notDriver },
    }
end

local function getCruise(vehicle)
    local cruise = m.GetCruiseControl(vehicle)
    if not cruise then return false end

    cruise.disabled = not CPlayer().IsDriver

    return cruise
end

local function pushData(vehicle)
    local data = {
        visible = true,
        model = getModelLabel(vehicle),
        body = getDoorItems(vehicle, BODY_INDICES),
        doors = getDoorItems(vehicle, DOOR_INDICES),
        windows = getWindowItems(vehicle),
        seats = getSeatItems(vehicle),
        auxiliary = getAuxiliaryItems(vehicle),
        cruise = getCruise(vehicle),
        mph = not ShouldUseMetricMeasurements(),
    }

    local encoded = json.encode(data)
    if encoded == lastSent then return end

    lastSent = encoded
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'vehicleManagement', data = data })
end

local function setCursor(on)
    if cursorOn == on then return end

    cursorOn = on

    if on then
        ui.vueUi:Focus(true, true)
    else
        ui.vueUi:Unfocus()
    end
end

local HINTS_SETTING <const> = 'vehicles.keyHints'

local inVehicle = false

local hints = nil

local PAD_OPEN_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_DOWN
local PAD_HOLD_MS <const> = 500

local function refreshHints()
    local shown <const> = inVehicle and not uiVisible and pauseMenu.GetSetting(HINTS_SETTING) == true

    if shown and not hints then
        hints = ui.Hints.New()
        hints:Set({ { i18n('vehicle_management'), {
            keys = { { control = rageE.Controls.INPUT_SPRINT }, { control = rageE.Controls.INPUT_VEH_EXIT } },
            pad = SEED.GetControlPadButton(PAD_OPEN_CONTROL)
        } } })
    end

    if hints then
        hints:Show(shown)
    end
end

function m.ToggleVehicleManagementUI(state)
    if state == uiVisible or not ui.vueUi then return end

    local player = CPlayer()

    if state then
        if player.Dead then return end

        if not player.InVehicle then
            GAME.Notification(i18n('not_in_vehicle'))
            return
        end
    end

    uiVisible = state
    uiSession = uiSession + 1

    refreshHints()

    if not state then
        setCursor(false)
        ui.SetHudHiddenBy(HUD_OWNER, false)
        DisplayRadar(true)
        ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'vehicleManagement', data = { visible = false } })
        return
    end

    lastSent = nil
    pushData(player.Vehicle)
    setCursor(true)

    ui.SetHudHiddenBy(HUD_OWNER, true)
    DisplayRadar(false)

    local session = uiSession

    CreateThread(function()
        while uiVisible and session == uiSession do
            pauseMenu.CaptureEscape()

            if cursorOn then
                DisableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
                DisableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)
                DisableControlAction(0, rageE.Controls.INPUT_VEH_MOUSE_CONTROL_OVERRIDE, true)
            end

            if not cursorOn and IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
                m.ToggleVehicleManagementUI(false)
                return
            end

            Wait(0)
        end
    end)

    CreateThread(function()
        while uiVisible and session == uiSession do
            Wait(REFRESH_DELAY)

            local current = CPlayer()

            if not uiVisible or session ~= uiSession then return end

            if not current.InVehicle or current.Dead then
                m.ToggleVehicleManagementUI(false)
                return
            end

            pushData(current.Vehicle)
        end
    end)
end

local function toggleDoor(vehicle, doorIdx)
    if CPlayer().IsDriver or not NetworkGetEntityIsNetworked(vehicle) then
        m.ToggleVehicleDoorPhysically(vehicle, doorIdx)
        return
    end

    m:EmitServer('setVehicleDoorOpen', NetworkGetNetworkIdFromEntity(vehicle), doorIdx, not isDoorOpen(vehicle, doorIdx))
end

local function toggleWindow(vehicle, windowIdx)
    local down = getWindowsDown(vehicle)

    if down[windowIdx] then
        RollUpWindow(vehicle, windowIdx)
        down[windowIdx] = nil
    else
        RollDownWindow(vehicle, windowIdx)
        down[windowIdx] = true
    end
end

local function toggleAuxiliary(vehicle, id)
    if not CPlayer().IsDriver then
        GAME.Notification(i18n('not_vehicle_driver'))
        return
    end

    if id == 'engine' then
        SetVehicleEngineOn(vehicle, not GetIsVehicleEngineRunning(vehicle), false, true)
    elseif id == 'lights' then
        local mode = areHeadlightsOn(vehicle) and 1 or 2

        SetVehicleLights(vehicle, mode)

        if NetworkGetEntityIsNetworked(vehicle) then
            Entity(vehicle).state:set('headlights', mode, true)
        end
    elseif id == 'hazards' then
        local on = GetVehicleIndicatorLights(vehicle) ~= 3
        SetVehicleIndicatorLights(vehicle, 0, on)
        SetVehicleIndicatorLights(vehicle, 1, on)

        if NetworkGetEntityIsNetworked(vehicle) then
            Entity(vehicle).state:set('indicatorLights', on and 3 or 0, true)
        end
    end
end

local function toggleItem(data)
    local player = CPlayer()
    if not player.InVehicle then return end

    local vehicle = player.Vehicle
    local id = data.id

    if data.category == 'auxiliary' then
        toggleAuxiliary(vehicle, id)
        return
    end

    if math.type(id) ~= 'integer' or id < 0 or id > MAX_DOOR_INDEX or not GetIsDoorValid(vehicle, id) then return end

    if data.category == 'windows' then
        toggleWindow(vehicle, id)
    elseif data.category == 'doors' or data.category == 'body' then
        toggleDoor(vehicle, id)
    end
end

local function refreshNow()
    local player = CPlayer()

    if uiVisible and player.InVehicle then
        pushData(player.Vehicle)
    end
end

local UiReceivers = {
    ['vehicleManagement_toggle'] = function(data, cb)
        toggleItem(data)
        cb({})

        Wait(100)
        refreshNow()
    end,

    ['vehicleManagement_selectSeat'] = function(data, cb)
        if CPlayer.GetFlag(E.PlayerFlags.SeatSwapInProgress) then
            GAME.Notification(i18n("vehicle_swap_seat_in_progress"))
        elseif CPlayer().InVehicle then
            m.SwapSeat(tonumber(data.seat), true)
        end

        cb({})
        refreshNow()
    end,

    ['vehicleManagement_setCruise'] = function(data, cb)
        local player = CPlayer()

        if not player.InVehicle then
            GAME.Notification(i18n('not_in_vehicle'))
        elseif not player.IsDriver then
            GAME.Notification(i18n('not_vehicle_driver'))
        else
            local active = nil
            if type(data.active) == 'boolean' then active = data.active end

            m.SetCruiseControl(player.Vehicle, tonumber(data.speed), active)
        end

        refreshNow()
        cb({})
    end,

    ['vehicleManagement_releaseCursor'] = function(_, cb)
        setCursor(false)
        cb({})
    end,

    ['vehicleManagement_hideUI'] = function(_, cb)
        m.ToggleVehicleManagementUI(false)
        cb({})
    end,
}

GAME.GetControl('focus_cursor'):on('pressed', function()
    if uiVisible then
        setCursor(not cursorOn)
    end
end)

AddStateBagChangeHandler('headlights', '', function(bagName, _, value)
    if type(value) ~= 'number' then return end

    local entity = GetEntityFromStateBagName(bagName)
    if entity == 0 then return end

    SetVehicleLights(entity, value)
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    inVehicle = true

    refreshHints()

    local padHeldSince = nil

    local function padMayOpen()
        return not uiVisible and not IsPauseMenuActive() and not SEED.IsAnyFrameFocused()
    end

    while CPlayer().Vehicle == vehicle do
        if CPlayer().Dead then
            padHeldSince = nil
        elseif IsUsingKeyboard(0) then
            padHeldSince = nil

            if IsControlPressed(0, 21 ) then
                DisableControlAction(0, 23, true)
                DisableControlAction(0, 75, true)

                if IsDisabledControlJustReleased(0, 23) or IsDisabledControlJustReleased(0, 75) then
                    m.ToggleVehicleManagementUI(not uiVisible)
                end
            end
        elseif not IsControlPressed(0, PAD_OPEN_CONTROL) then
            padHeldSince = nil
        elseif padHeldSince == nil then
            padHeldSince = padMayOpen() and GetGameTimer()
        elseif padHeldSince and GetGameTimer() - padHeldSince >= PAD_HOLD_MS then
            padHeldSince = false

            if padMayOpen() then
                m.ToggleVehicleManagementUI(true)
            end
        end

        Wait(0)
    end
end)

SEED.On('playerExitedVehicle', function()
    inVehicle = false

    m.ToggleVehicleManagementUI(false)

    refreshHints()
end)

m:OnStart(function()
    pauseMenu.RegisterSetting(HINTS_SETTING, true, refreshHints)
end)
