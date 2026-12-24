--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")

if not IS_GTA5 then return end

local rageMenu = Modules.Get('rage-menu')

local pauseMenu <const> = Modules.Get('pausemenu')

local ANCHOR_STATE_KEY <const> = 'boatAnchored'

local ANCHOR_ENTITY_WAIT_TIMEOUT <const> = 5000
local ANCHOR_ENTITY_WAIT_INTERVAL <const> = 100
local ANCHOR_SYNC_INTERVAL <const> = 500
local ANCHOR_MAX_SPEED_KMH <const> = 20.0
local ANCHOR_MIN_SUBMERGED_LEVEL <const> = 0.05

local anchoredBoats = {}
local anchorSyncRunning = false

local function isBoat(vehicle)
    local vehModel = GetEntityModel(vehicle)
    return IsThisModelABoat(vehModel) or IsThisModelAJetski(vehModel)
end

local function isAnchored(vehicle)
    return Entity(vehicle).state[ANCHOR_STATE_KEY] == true
end

local function canAnchorHere(vehicle)
    if CanAnchorBoatHereIgnorePlayers(vehicle) then
        return true
    end

    return IsEntityInWater(vehicle) and GetEntitySubmergedLevel(vehicle) >= ANCHOR_MIN_SUBMERGED_LEVEL
end

local function getAnchorDownError(vehicle)
    if (GetEntitySpeed(vehicle) * 3.6) > ANCHOR_MAX_SPEED_KMH then
        return i18n('anchor_must_be_stopped')
    end

    if not canAnchorHere(vehicle) then
        return i18n('anchor_cannot_drop_here')
    end

    return nil
end

local function applyAnchor(vehicle, anchored)
    SetBoatFrozenWhenAnchored(vehicle, anchored)
    SetBoatRemainsAnchoredWhilePlayerIsDriver(vehicle, anchored)
    SetBoatAnchor(vehicle, anchored)
end

local function startAnchorSync()
    if anchorSyncRunning then
        return
    end

    anchorSyncRunning = true

    m:Thread(function()
        while next(anchoredBoats) do
            for vehicle in pairs(anchoredBoats) do
                if not DoesEntityExist(vehicle) then
                    anchoredBoats[vehicle] = nil
                elseif not IsBoatAnchoredAndFrozen(vehicle) then
                    applyAnchor(vehicle, true)
                end
            end
            Wait(ANCHOR_SYNC_INTERVAL)
        end

        anchorSyncRunning = false
    end)
end

local function setAnchorState(vehicle, anchored)
    applyAnchor(vehicle, anchored)

    if not anchored then
        anchoredBoats[vehicle] = nil
        return
    end

    anchoredBoats[vehicle] = true
    startAnchorSync()
end

local function onAnchorToggled(vehicle, anchored)
    setAnchorState(vehicle, anchored)
    SetVehicleEngineOn(vehicle, not anchored, not anchored, anchored)
end

function m.PutAnchor(vehicle)
    if not isBoat(vehicle) then
        return
    end

    local anchored = not isAnchored(vehicle)

    if anchored then
        local errorMessage = getAnchorDownError(vehicle)
        if errorMessage then
            GAME.Notification(errorMessage)
            return
        end
    end

    m:EmitServerCb('setBoatAnchor', function(success)
        if not success then
            GAME.Notification(i18n('anchor_unavailable'))
            return
        end

        onAnchorToggled(vehicle, anchored)
    end, NetworkGetNetworkIdFromEntity(vehicle), anchored)
end

local function drawAnchorInstructions(vehicle)
    local player = CPlayer()
    local buttons <const> = rageMenu.InstructionalButton.New()
    local anchorButton <const> = buttons:Add(i18n('anchor_down'), 'context_secondary')
    local displayedState = nil

    buttons:Refresh()

    while player.Vehicle == vehicle do
        if player.IsDriver and not m.IsInParkingZone() and pauseMenu.GetSetting('vehicles.keyHints') then
            local anchored = isAnchored(vehicle)

            if anchored ~= displayedState then
                displayedState = anchored
                buttons:SetButtonName(anchorButton, i18n(anchored and 'anchor_up' or 'anchor_down'))
                buttons:Refresh()
            end

            buttons:Visible(true)
            buttons:Draw()
        else
            buttons:Visible(false)
        end

        Wait(0)
    end

    buttons:Visible(false)
end

local function waitForStateBagEntity(bagName)
    local entity = GetEntityFromStateBagName(bagName)
    local deadline = GetGameTimer() + ANCHOR_ENTITY_WAIT_TIMEOUT

    while entity == 0 and GetGameTimer() < deadline do
        Wait(ANCHOR_ENTITY_WAIT_INTERVAL)
        entity = GetEntityFromStateBagName(bagName)
    end

    return entity
end

GAME.GetControl('context_secondary'):on('pressed', function()
    local player = CPlayer()
    if player.Dead or not player.InVehicle or not player.IsDriver then
        return
    end

    if m.IsInParkingZone() then
        return
    end

    m.PutAnchor(player.Vehicle)
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    if not isBoat(vehicle) then
        return
    end

    if isAnchored(vehicle) then
        setAnchorState(vehicle, true)
    end

    drawAnchorInstructions(vehicle)
end)

AddStateBagChangeHandler(ANCHOR_STATE_KEY, nil, function(bagName, _, value)
    local anchored = value == true

    m:ThreadNow(function()
        local vehicle = waitForStateBagEntity(bagName)
        if vehicle == 0 then
            return
        end

        setAnchorState(vehicle, anchored)
    end)
end)
