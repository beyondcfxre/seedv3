--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("siren")

local SIREN_KEY <const> = 'siren'
local EMERGENCY_CLASS <const> = 18
local SCAN_INTERVAL <const> = 250
local TRACK_TIMEOUT <const> = 5000
local SOUND_RANGE <const> = 160.0

local firesirenModels = {
    `firetruk`
}

local powercallModels = {
    `firetruk`,
    `ambulance`,
    `emscar2`,
    `lguard`
}

local function useFiretruckSiren(vehicle)
    local model = GetEntityModel(vehicle)

    for i = 1, #firesirenModels do
        if model == firesirenModels[i] then
            return true
        end
    end

    return false
end

local function usePowercallSiren(vehicle)
    local model = GetEntityModel(vehicle)

    for i = 1, #powercallModels do
        if model == powercallModels[i] then
            return true
        end
    end

    return false
end

local function setVehicleIndicator(vehicle, vehicleIndicator)
    if DoesEntityExist(vehicle) then
        if vehicleIndicator == 0 then
            SetVehicleIndicatorLights(vehicle, 0, false)
            SetVehicleIndicatorLights(vehicle, 1, false)
        elseif vehicleIndicator == 1 then
            SetVehicleIndicatorLights(vehicle, 0, false)
            SetVehicleIndicatorLights(vehicle, 1, true)
        elseif vehicleIndicator == 2 then
            SetVehicleIndicatorLights(vehicle, 0, true)
            SetVehicleIndicatorLights(vehicle, 1, false)
        elseif vehicleIndicator == 3 then
            SetVehicleIndicatorLights(vehicle, 0, true)
            SetVehicleIndicatorLights(vehicle, 1, true)
        end
    end
end

local sounds = {}
local scanCount = 0

local function setSound(entry, slot, audio, vehicle)
    local current = entry[slot]

    if current and current.audio == audio then
        return
    end

    if current then
        StopSound(current.id)
        ReleaseSoundId(current.id)
        entry[slot] = nil
    end

    if audio then
        local id = GetSoundId()

        if id ~= -1 then
            PlaySoundFromEntity(id, audio, vehicle, '', false, 0)
            entry[slot] = { audio = audio, id = id }
        end
    end
end

local function releaseSounds(vehicle)
    local entry = sounds[vehicle]

    if entry then
        setSound(entry, 'tone', nil, vehicle)
        setSound(entry, 'power', nil, vehicle)
        setSound(entry, 'air', nil, vehicle)
        sounds[vehicle] = nil
    end
end

local function applyState(vehicle, s, me)
    local firetruck = useFiretruckSiren(vehicle)
    local lights = s.l == true
    local tone = s.t or 0
    local air = IsVehicleSeatFree(vehicle, -1) and 0 or (s.a or 0)

    if IsVehicleSirenOn(vehicle) ~= lights then
        SetVehicleSiren(vehicle, lights)
    end

    SetVehicleHasMutedSirens(vehicle, not (firetruck and tone == 1))

    local toneAudio, powerAudio, airAudio

    if lights and not (air == 1 and not firetruck) then
        if tone == 1 then
            toneAudio = not firetruck and 'VEHICLES_HORNS_SIREN_1' or nil
        elseif tone == 2 then
            toneAudio = 'VEHICLES_HORNS_SIREN_2'
        elseif tone == 3 then
            toneAudio = firetruck and 'VEHICLES_HORNS_AMBULANCE_WARNING' or 'VEHICLES_HORNS_POLICE_WARNING'
        end
    end

    if lights and s.p == true then
        powerAudio = usePowercallSiren(vehicle) and 'VEHICLES_HORNS_AMBULANCE_WARNING' or 'VEHICLES_HORNS_SIREN_1'
    end

    if air == 1 then
        airAudio = firetruck and 'VEHICLES_HORNS_FIRETRUCK_WARNING' or 'SIRENS_AIRHORN'
    elseif air == 2 then
        airAudio = 'VEHICLES_HORNS_SIREN_1'
    elseif air == 3 then
        airAudio = 'VEHICLES_HORNS_SIREN_2'
    end

    if #(GetEntityCoords(vehicle) - me) > SOUND_RANGE then
        toneAudio, powerAudio, airAudio = nil, nil, nil
    end

    local entry = sounds[vehicle]

    if not entry and (toneAudio or powerAudio or airAudio) then
        entry = {}
        sounds[vehicle] = entry
    end

    if entry then
        entry.seen = scanCount
        setSound(entry, 'tone', toneAudio, vehicle)
        setSound(entry, 'power', powerAudio, vehicle)
        setSound(entry, 'air', airAudio, vehicle)
    end
end

local tracked = {}
local scanning = false

local function startScan()
    if scanning then
        return
    end

    scanning = true

    m:Thread(function()
        while next(tracked) do
            local now = GetGameTimer()
            local me = GetEntityCoords(PlayerPedId())

            scanCount += 1

            for bagName, t in pairs(tracked) do
                local vehicle = GetEntityFromStateBagName(bagName)

                if vehicle == 0 or not DoesEntityExist(vehicle) then
                    if now - t.seen > TRACK_TIMEOUT then
                        tracked[bagName] = nil
                    end
                else
                    t.seen = now

                    if not IsEntityDead(vehicle) then
                        applyState(vehicle, t.s, me)
                    end
                end
            end

            for vehicle, entry in pairs(sounds) do
                if entry.seen ~= scanCount then
                    releaseSounds(vehicle)
                end
            end

            Wait(SCAN_INTERVAL)
        end

        scanning = false
    end)
end

AddStateBagChangeHandler(SIREN_KEY, nil, function(bagName, _, value)
    if type(value) ~= 'table' then
        tracked[bagName] = nil
        return
    end

    tracked[bagName] = { s = value, seen = GetGameTimer() }
    startScan()
end)

local wakeDriverControls = SEED.WakeThread(function()
    local lastVehicle = 0
    local sentLights, sentTone, sentPower, sentAir = false, 0, false, 0

    while CPlayer().InVehicle do
        local vehicle = 0

        if CPlayer().InVehicle and CPlayer().IsDriver and not CPlayer().Dead then
            local candidate = CPlayer().Vehicle

            if GetVehicleClass(candidate) == EMERGENCY_CLASS then
                vehicle = candidate
            end
        end

        if vehicle ~= lastVehicle then
            lastVehicle = vehicle

            if vehicle ~= 0 then
                local s = Entity(vehicle).state[SIREN_KEY]

                sentLights, sentTone, sentPower, sentAir = s and s.l == true or false, s and s.t or 0, s and s.p == true or false, s and s.a or 0
            end
        end

        if vehicle ~= 0 then
            DisableControlAction(0, 81, true)
            DisableControlAction(0, 82, true)
            DisableControlAction(0, 85, true)
            DisableControlAction(0, 86, true)

            local lights = IsVehicleSirenOn(vehicle)

            if lights then
                DisableControlAction(0, 27, true)
            end

            local tone, power = sentTone, sentPower
            local actv_manu, actv_horn = false, false

            if not IsPauseMenuActive() and not IsNuiFocused() then
                if IsDisabledControlJustReleased(0, 81) then
                    lights = not lights
                    SetVehicleSiren(vehicle, lights)
                elseif IsDisabledControlJustReleased(0, 82) then
                    tone = (tone == 0 and lights) and 1 or 0
                elseif IsDisabledControlJustReleased(0, 172) then
                    power = not power and lights
                end

                if tone > 0 and lights and (IsDisabledControlJustReleased(0, 80) or IsDisabledControlJustReleased(0, 81)) then
                    tone = tone % 3 + 1
                end

                actv_manu = tone < 1 and (IsDisabledControlPressed(0, 80) or IsDisabledControlPressed(0, 81))
                actv_horn = IsDisabledControlPressed(0, 86)
            end

            if not lights then
                tone, power = 0, false
            end

            local air = (actv_horn and 1 or 0) + (actv_manu and 2 or 0)

            if lights ~= sentLights or tone ~= sentTone or power ~= sentPower or air ~= sentAir then
                sentLights, sentTone, sentPower, sentAir = lights, tone, power, air

                local s = { l = lights, t = tone, p = power, a = air }

                Entity(vehicle).state:set(SIREN_KEY, s, true)
                applyState(vehicle, s, GetEntityCoords(PlayerPedId()))
            end
        end

        Wait(0)
    end
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    if GetVehicleClass(vehicle) == EMERGENCY_CLASS then
        wakeDriverControls()
    end
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    for vehicle in pairs(sounds) do
        releaseSounds(vehicle)
    end
end)

AddStateBagChangeHandler('indicatorLights', '', function(bagName, key, value, reserved, replicated)
    if type(value) ~= 'number' then return end

    local entity = GetEntityFromStateBagName(bagName)
    if entity == 0 then return end

    if value ~= GetVehicleIndicatorLights(entity) then
        setVehicleIndicator(entity, value)
    end
end)
