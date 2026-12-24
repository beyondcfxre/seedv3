--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')
local CFG = m:CFG()

local instance = Modules.Get('instance')

local rageMenu = Modules.Get('rage-menu')

local isTryingVehicle = false
local vehicleTrying = nil
local coordsBeforeTry = nil

instance:On('created', function(instanceData)
    if instanceData.type ~= 'tryingVehicle' then
        return
    end

    instance.EnterInstance(instanceData.id)
end)

local function tryVehicleTimerEnds()
    instance.ExitInstance()
end

local function tryVehicleTimerStart()
    local testingStartedTs = GetGameTimer()
    local expiredTs = testingStartedTs + (45 * 1000)

    local secondsLeft = math.ceil((expiredTs - testingStartedTs) / 1000)

    m:Thread(function()
        while isTryingVehicle do
            Wait(1000)

            local timeNow = GetGameTimer()
            secondsLeft = math.ceil((expiredTs - timeNow) / 1000)

            if timeNow >= expiredTs then
                tryVehicleTimerEnds()
                break
            end

            if secondsLeft == 10 then
                PlaySoundFrontend(-1, "10s", "MP_MISSION_COUNTDOWN_SOUNDSET", true)
            end
        end
    end)

    m:Thread(function()
        while secondsLeft > 0 do
            local text <const> = i18n(secondsLeft > 1 and 'shop_try_vehicle_ends_in' or 'shop_try_vehicle_ends_in_one', secondsLeft)
            GAME.DrawText(text, vec2(0.5, 0.85), 0.4, 0, m.TEXT_COLOR, true)
            Wait(0)
        end
    end)
end

function m.IsTryingVehicle()
    return isTryingVehicle
end

function m.TryVehicle(vehicleModel)
    if isTryingVehicle then return end
    isTryingVehicle = true

    if m.IsPreviewing() then
        m.ExitPreview()
    end

    if CPlayer().InVehicle then
        TaskLeaveAnyVehicle(CPlayer().Ped, 0, 16)
    end

    rageMenu.CloseAll()
    coordsBeforeTry = CPlayer().Coords

    SEED.DoScreenFadeOut(800)
    while not SEED.IsScreenFadedOut() do Wait(100) end

    GAME.RequestModel(vehicleModel)

    instance.CreateInstance('tryingVehicle')

    local function onEntered(instanceData)
        if instanceData.type ~= 'tryingVehicle' then
            return
        end

        instance:RemoveListener('entered', onEntered)

        GAME.RequestModel(vehicleModel, 0)

        local PlayerPed <const> = CPlayer().Ped

        GAME.Teleport(PlayerPed, CFG.TryVehicleCoords.xyz, { noOffset = true })

        local vehicle = GAME.SpawnVehicle(vehicleModel, CFG.TryVehicleCoords.xyz, CFG.TryVehicleCoords.w, false)
        vehicleTrying = vehicle

        GAME.TaskWarpPedIntoVehicle(PlayerPed, vehicle, -1)
        PlaySoundFrontend(-1, "CHECKPOINT_AHEAD", "HUD_MINI_GAME_SOUNDSET", true)

        SEED.DoScreenFadeIn(800)
        while not SEED.IsScreenFadedIn() do Wait(100) end

        tryVehicleTimerStart()
    end

    instance:On('entered', onEntered)

    local function onBeforeExiting(instanceData)
        if instanceData.type ~= 'tryingVehicle' then
            return
        end

        instance:RemoveListener('beforeExiting', onBeforeExiting)

        SEED.DoScreenFadeOut(800)
        while not SEED.IsScreenFadedOut() do Wait(100) end

        if vehicleTrying then
            if DoesEntityExist(vehicleTrying) then
                GAME.DeleteEntity(vehicleTrying)
            end

            vehicleTrying = nil
        end

        GAME.Teleport(CPlayer().Ped, coordsBeforeTry, { noOffset = true })
        coordsBeforeTry = nil

        isTryingVehicle = false

        SEED.DoScreenFadeIn(800)
    end

    instance:On('beforeExiting', onBeforeExiting)
end