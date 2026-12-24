--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()

local vehicleMod = Modules.Get('vehicle')
local weaponsMod = Modules.Get('weapons')

local PETROL_CAN <const> = 'weapon_petrolcan'

local ERRORS <const> = {
    generic = i18n('generic_error'),
    session = i18n('generic_error'),
    busy = i18n('fuel_blocked_busy'),
    too_far = i18n('fuel_too_far'),
    disabled = i18n('fuel_out_of_service'),
    funds = i18n('not_enough_money_for_operation'),
    full = i18n('fuel_blocked_full'),
    driver = i18n('fuel_blocked_driver'),
    no_can = i18n('fuel_no_can'),
    cannot_carry = i18n('fuel_cannot_carry')
}

function m.GetFuelError(code)
    return ERRORS[code] or ERRORS.generic
end

local function stationSays(subjectKey, textKey)
    GAME.AdvancedNotification(i18n('gas_station'), i18n(subjectKey), i18n(textKey), CFG.RipNotificationIcon, 1)
end

local CAP_SCAN_RANGE <const> = 8.0
local CAP_SCAN_KEEP <const> = 12.0
local CAP_HINT_DISTANCE <const> = 5.0
local SCAN_MS <const> = 500

local HOSE_TIGHT <const> = 0.85
local TENSION_MIN_PACE <const> = 0.35

local session = nil

local capPrompts = {}

local pending = false

local slowed = false

local function releaseTension()
    if slowed then
        slowed = false
        SetPedMoveRateOverride(CPlayer().Ped, 1.0)
    end
end

local function notify(code)
    GAME.Notification(m.GetFuelError(code))
end

function m.GetFuelSession()
    return session
end

local function dropCapPrompts(keep)
    for vehicle, prompt in pairs(capPrompts) do
        if vehicle ~= keep then
            prompt:Remove()
            capPrompts[vehicle] = nil
        end
    end
end

local function clearSession()
    session = nil
    pending = false

    releaseTension()
    dropCapPrompts()
end

function m.GetNoTankReason(vehicle)
    if GetVehicleClass(vehicle) == 13 then
        return 'fuel_blocked_no_tank'
    end

    if vehicleMod.IsVehicleElectric(vehicle) then
        return 'fuel_blocked_electric'
    end
end

local function plugBlocker(vehicle)
    local noTank <const> = m.GetNoTankReason(vehicle)

    if noTank then
        return noTank
    end

    if vehicleMod.GetVehicleMaxFuelLevel(vehicle) - vehicleMod.GetVehicleFuelLevel(vehicle) < 0.5 then
        return 'fuel_blocked_full'
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= 0 then
        return 'fuel_blocked_driver'
    end

    if Entity(vehicle).state.refueling then
        return 'fuel_blocked_busy'
    end
end

local function plugInto(vehicle)
    local s <const> = session

    if not s or s.state ~= 'held' or pending then
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification(i18n('cannot_refuel_vehicle'))
        return
    end

    if GetIsVehicleEngineRunning(vehicle) then
        NetworkRequestControlOfEntity(vehicle)
        SetVehicleEngineOn(vehicle, false, true, true)
    end

    pending = true

    local level <const> = vehicleMod.GetVehicleFuelLevel(vehicle)
    local capacity <const> = vehicleMod.GetVehicleMaxFuelLevel(vehicle)
    local netId <const> = NetworkGetNetworkIdFromEntity(vehicle)

    m:TriggerServerCallback('plugNozzle', function(ok, info)
        pending = false

        if session ~= s then
            return
        end

        if not ok then
            notify(info)
            return
        end

        s.state, s.vehicle, s.vehicleNetId = 'flowing', vehicle, netId

        m.OnFuelFlow(info.flow)

        dropCapPrompts(vehicle)
    end, netId, level, capacity)
end

local function addCapPrompt(vehicle)
    local bone <const>, offset <const> = m.GetNozzlePromptAnchor(vehicle)

    local prompt

    prompt = GAME.AddPrompt3D({
        text = '',
        entity = vehicle,
        bone = bone,
        offset = offset,
        distance = CFG.PlugReach,
        hintDistance = CAP_HINT_DISTANCE,
        enabled = function()
            local s <const> = session

            if not s then
                return false
            end

            if s.kind == 'nozzle' and s.state == 'held' then
                local blocker <const> = plugBlocker(vehicle)

                prompt:SetText(blocker and i18n(blocker) or (GetIsVehicleEngineRunning(vehicle) and i18n('fuel_plug_engine') or i18n('fuel_plug')))

                return true
            end

            if s.vehicle == vehicle then
                prompt:SetText(i18n('fuel_return'))

                return true
            end

            return false
        end,
        onInteract = function()
            local s <const> = session

            if not s then
                return
            end

            if s.state == 'held' then
                local blocker <const> = plugBlocker(vehicle)

                if blocker then
                    GAME.Notification(i18n(blocker))
                else
                    plugInto(vehicle)
                end
            else
                m.ReturnNozzle()
            end
        end
    })

    capPrompts[vehicle] = prompt
end

local function scanCaps()
    local coords <const> = CPlayer().Coords
    local vehicles <const> = GAME.GetVehicles()

    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        if not capPrompts[vehicle] and #(coords - GetEntityCoords(vehicle)) <= CAP_SCAN_RANGE then
            addCapPrompt(vehicle)
        end
    end

    for vehicle, prompt in pairs(capPrompts) do
        if not DoesEntityExist(vehicle) or #(coords - GetEntityCoords(vehicle)) > CAP_SCAN_KEEP then
            prompt:Remove()
            capPrompts[vehicle] = nil
        end
    end
end

function m.ReturnNozzle()
    if not session then
        return
    end

    m:EmitServer('returnNozzle')
end

function m.TakeNozzle(pump, side)
    if session or pending then
        return
    end

    local active <const> = weaponsMod.activeWeapon

    if active then
        weaponsMod.UnequipWeapon(active.name, active.uid)
    end

    pending = true

    m:TriggerServerCallback('takeNozzle', function(ok, info)
        pending = false

        if not ok then
            notify(info)
            return
        end

        session = { kind = 'nozzle', state = 'held', pump = pump.coords, side = side }

        if info.multiplier > 1 then
            stationSays('fuel_triple_subject', 'fuel_triple')
        end

        m.RunFuelSession(session)
    end, pump.coords, side)
end

function m.FillCan(pump, side)
    local active <const> = weaponsMod.activeWeapon

    if session or pending or not active or active.name ~= PETROL_CAN then
        return
    end

    pending = true

    m:TriggerServerCallback('fillCan', function(ok, info)
        pending = false

        if not ok then
            notify(info)
            return
        end

        session = { kind = 'can', state = 'flowing', pump = pump.coords, side = side, canUid = active.uid }

        if info.multiplier > 1 then
            stationSays('fuel_triple_subject', 'fuel_triple')
        end

        m.OnFuelFlow(info.flow)
        m.RunFuelSession(session)
    end, pump.coords, side, active.uid)
end

local DISABLED_CONTROLS <const> = { 21, 22, 24, 25, 37, 140, 141, 142 }

function m.RunFuelSession(s)
    m:Thread(function()
        local nextScan = 0

        while session == s do
            local now <const> = GetGameTimer()

            if s.kind == 'can' and weaponsMod.activeWeapon?.uid ~= s.canUid then
                m.ReturnNozzle()
                Wait(250)
            elseif s.state == 'held' then
                for i = 1, #DISABLED_CONTROLS do
                    DisableControlAction(0, DISABLED_CONTROLS[i], true)
                end

                DisablePlayerFiring(CPlayer().Ped, true)

                local distance <const> = #(CPlayer().Coords - s.pump)

                if distance > CFG.HoseMaxLength then
                    releaseTension()
                    m.ReturnNozzle()
                    Wait(500)
                elseif distance > CFG.HoseMaxLength * HOSE_TIGHT then
                    local tension <const> = math.min(1.0, (distance / CFG.HoseMaxLength - HOSE_TIGHT) / (1.0 - HOSE_TIGHT))

                    SetPedMoveRateOverride(CPlayer().Ped, 1.0 - (1.0 - TENSION_MIN_PACE) * tension)
                    slowed = true

                    GAME.HelpText(i18n('fuel_hose_tight'))
                else
                    releaseTension()
                end

                if now >= nextScan then
                    nextScan = now + SCAN_MS
                    scanCaps()
                end
            else
                releaseTension()

                if s.vehicle and DoesEntityExist(s.vehicle) and #(GetEntityCoords(s.vehicle) - s.pump) > CFG.HoseMaxLength then
                    m:EmitServer('checkFuel')
                end

                Wait(100)
            end

            Wait(0)
        end
    end)
end

m:OnNet('fuelEnded', function(result)
    if not session then
        return
    end

    session.state = 'done'

    if result.reason == 'budget' then
        GAME.Notification(i18n('fuel_budget'))
    end
end)

m:OnNet('fuelRip', function(outcome)
    stationSays('fuel_rip_subject', outcome == 'paid' and 'fuel_rip_paid' or 'fuel_rip_broke')
end)

m:OnNet('fuelClosed', function()
    clearSession()
end)

SEED.On('playerDied', function()
    if session then
        m:EmitServer('abortFuel')
        clearSession()
    end
end)

SEED.On('playerEnteredVehicle', function()
    if session and (session.kind == 'can' or session.state == 'held') then
        m.ReturnNozzle()
    end
end)

SEED.On('weaponEquipped', function(_, weaponHash)
    if session and session.kind == 'nozzle' and session.state == 'held' and weaponHash ~= `WEAPON_UNARMED` then
        m.ReturnNozzle()
    end
end)

m:OnStop(function()
    dropCapPrompts()
end)
