--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local m = iAm('scooters-gta5')

local CFG <const> = m:CFG()

local ui <const> = Modules.Get('ui')

local WIRES_CONTROL_ID <const> = 'context_secondary'

local HAS_KEY_ATTEMPTS <const> = 2
local HAS_KEY_RETRY_DELAY <const> = 800

local HOTWIRE <const> = CFG.Hotwire

local TAKEN_CONTROLS <const> = { 71, 72, 76 }

local seat = nil

local hints = nil

local function ask(name, ...)
    local answer <const> = promise.new()

    m:EmitServerCb(name, function(err)
        answer:resolve(err or false)
    end, ...)

    return Citizen.Await(answer) or nil
end

local function getWiresKey()
    return GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(2, GAME.GetControlHashBinding(WIRES_CONTROL_ID), true))
end

local function showRing(progress)
    ui.SendHud({ action = 'hud_setHotwire', hotwire = progress and { progress = progress, label = 'Brancher les fils', key = getWiresKey() } or nil })
end

local function hotwire(current)
    if ask('hotwireStart', current.netId) then
        current.wiring = false

        return
    end

    local progress = 0.0
    local sent = -1.0
    local last = GetGameTimer()
    local wired = false

    local control <const> = GAME.GetControl('context_secondary')

    control:Flush()

    while seat == current and DoesEntityExist(current.vehicle) and not CPlayer().Dead do
        local now <const> = GetGameTimer()

        if control:JustPressed() then
            progress = math.min(1.0, progress + HOTWIRE.GainPerPress)
        end

        if progress >= 1.0 then
            wired = true
            break
        end

        progress = math.max(0.0, progress - HOTWIRE.DecayPerSecond * (now - last) / 1000.0)
        last = now

        if math.abs(progress - sent) >= 0.01 then
            sent = progress
            showRing(progress)
        end

        Wait(0)
    end

    showRing(nil)

    if wired and not ask('hotwireDone', current.netId) and seat == current then
        current.locked = false
        SetVehicleEngineOn(current.vehicle, true, false, true)
        GAME.Notification('~g~Vous avez branché les fils.')
    else
        m:EmitServer('hotwireCancel')
    end

    current.wiring = false
end

local function askKey(current, attempt)
    m:EmitServerCb('hasKey', function(hasKey)
        if seat ~= current then
            return
        end

        if hasKey == nil and attempt < HAS_KEY_ATTEMPTS then
            SEED.SetTimeout(HAS_KEY_RETRY_DELAY, function()
                askKey(current, attempt + 1)
            end)

            return
        end

        if hasKey then
            current.locked = false
            SetVehicleEngineOn(current.vehicle, true, false, true)
        end
    end, current.netId)
end

local function sit(vehicle)
    local current <const> = { vehicle = vehicle, netId = VehToNet(vehicle), locked = true, wiring = false }

    seat = current

    askKey(current, 1)
end

local checkedVehicle, checkedVehicleIsScooter = 0, false
local scooterBagHandler = nil

local function registerScooterBagHandler()
    if scooterBagHandler then
        RemoveStateBagChangeHandler(scooterBagHandler)
    end

    scooterBagHandler = AddStateBagChangeHandler('scooter', nil, function(bagName, _, value)
        if checkedVehicle ~= 0 and GetEntityFromStateBagName(bagName) == checkedVehicle then
            checkedVehicleIsScooter = value ~= nil and value ~= false
        end
    end)
end

local moduleStopped = false
local shown = nil

m:OnStart(function()
    moduleStopped = false
    shown = nil
    if hints then
        hints:Destroy()
    end
    hints = ui.Hints.New()
    registerScooterBagHandler()
end)

m:OnStop(function()
    moduleStopped = true
    shown = nil
    if scooterBagHandler then
        RemoveStateBagChangeHandler(scooterBagHandler)
        scooterBagHandler = nil
    end
    seat = nil
    checkedVehicle = 0
    checkedVehicleIsScooter = false
    showRing(nil)
    if hints then
        hints:Destroy()
        hints = nil
    end
end)

m:Thread(function()
    while true do
        if moduleStopped then
            Wait(300)
        else
            local ped <const> = PlayerPedId()
            local vehicle <const> = GetVehiclePedIsIn(ped, false)

            if vehicle ~= checkedVehicle then
                checkedVehicle = vehicle
                checkedVehicleIsScooter = vehicle ~= 0 and Entity(vehicle).state.scooter and true or false
            end

            if vehicle ~= 0 and checkedVehicleIsScooter and GetPedInVehicleSeat(vehicle, -1) == ped then
                if not seat or seat.vehicle ~= vehicle then
                    sit(vehicle)
                end
            else
                seat = nil
            end

            Wait(seat and 100 or 300)
        end
    end
end)

GAME.GetControl('context_secondary'):on('pressed', function()
    if moduleStopped then
        return
    end
    local current <const> = seat

    if not current or not current.locked or current.wiring or IsNuiFocused() or not DoesEntityExist(current.vehicle) then
        return
    end

    current.wiring = true
    hotwire(current)
end)

m:Thread(function()
    while true do
        local current <const> = not moduleStopped and seat or nil

        if current and current.locked and DoesEntityExist(current.vehicle) then
            SetVehicleEngineOn(current.vehicle, false, true, true)

            for i = 1, #TAKEN_CONTROLS do
                DisableControlAction(0, TAKEN_CONTROLS[i], true)
            end

            local label <const> = current.wiring and 'Brancher les fils' or 'Allumer'

            if hints and shown ~= label then
                shown = label
                hints:Set({ { label, 'context_secondary' } }):Show()
            end

            if hints then
                hints:Show(not IsNuiFocused())
            end

            Wait(0)
        else
            if shown then
                shown = nil
                if hints then
                    hints:Hide()
                end
            end

            Wait(150)
        end
    end
end)
