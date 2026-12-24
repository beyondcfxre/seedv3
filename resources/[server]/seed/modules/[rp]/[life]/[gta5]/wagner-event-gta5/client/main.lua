--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = m:CFG()

local environment = Modules.Get('environment')

local prison = Modules.Get('prison')

local cayoPerico = Modules.Get('cayo-perico')

local phone = Modules.Get('phone-gta5')

local frame = nil

local eventSession = {}
m.EventSession = eventSession

local serverWagnerEvent = nil

local onNextVideoEnd = nil

local NUKE_COORDS <const> = vec3(-2815.708, -746.679, 8.048)
local SOUND_SPEED_MPS <const> = 343

local phoneAnims = {
    ['cellphone@'] = { 'cellphone_text_in', 'cellphone_text_out' },
    ['anim@cellphone@in_car@ps'] = { 'cellphone_text_in', 'cellphone_text_out' }
}

local phoneObject = nil
local phoneCam = nil
local phoneLastAnimDict = nil
local phoneLastAnimName = nil

local phoneBatteryDisabled = false

local CAYO_NUKE_COORDS <const> = vec3(5391.346, -5598.258, 57.342)
local CAYO_NUKE_RADIUS <const> = 1300.0

local CAYO_NUKE_NO_KILLS_ZONES = {
    { coords = vec3(6027.577, -4420.810, 9.890), radius = 300.0 },
}

local cayoNukeEnvironment = false
local cayoNukeEnvApplied = false
local cayoNukeEnvPtfx = nil

local function disablePhoneBattery()
    if phoneBatteryDisabled then
        return
    end

    phoneBatteryDisabled = true

    m:ThreadNow(function()
        local lastPhoneBatterySet = 0

        while phoneBatteryDisabled do
            if GetGameTimer() > lastPhoneBatterySet + 10000 then
                lastPhoneBatterySet = GetGameTimer()

                if phone then
                    phone.SetBattery(0)
                    IO.Debug('Set phone battery to 0')
                end
            end

            Wait(0)
        end
    end)
end

local function enablePhoneBattery()
    if not phoneBatteryDisabled then
        return
    end

    phoneBatteryDisabled = false

    if phone then
        phone.SetBattery(100)
    end
end

local function playVideo(fileName, onEnd)
    frame:SendMessage({ action = 'playVideo', fileName = fileName, playbackRate = CFG.VideoPlaybackRates[fileName] })

    if onNextVideoEnd then
        m:ThreadNow(function()
            onNextVideoEnd()
        end)
    end

    onNextVideoEnd = function()
        onNextVideoEnd = nil

        if onEnd then
            onEnd()
        end
    end
end

local function takeOutPhone()
    local animDict = "cellphone@"
    if CPlayer().InVehicle then
        animDict = "anim@cellphone@in_car@ps"
    end

    local freeAnimDict = GAME.RequestAnimDict(animDict)
    local freeModel = GAME.RequestModel(`prop_amb_phone`)

    local animName = phoneAnims[animDict][1]

    local animFlags = 50
    TaskPlayAnim(CPlayer().Ped, animDict, animName, 3.0, -1, -1, animFlags, 0.0, false, false, false)
    phoneLastAnimDict, phoneLastAnimName = animDict, animName
    freeAnimDict()

    Wait(CFG.Timings.PhoneObjectSpawnAfterAnim)

    if phoneObject then
        GAME.DeleteEntity(phoneObject)
        phoneObject = nil
    end

    phoneObject = GAME.SpawnObject(`prop_amb_phone`, CPlayer().Coords - vec3(0.0, 0.0, 10.0), false, true, true)
    freeModel()

    local boneIndex = GetPedBoneIndex(CPlayer().Ped, 28422)
    AttachEntityToEntity(phoneObject, CPlayer().Ped, boneIndex, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, false, 2, true)

    Wait(CFG.Timings.PhoneCameraZoomInAfterSpawn)

    phoneCam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", false)
    local phoneForward = GetEntityForwardVector(phoneObject)
    local camCoords = GetEntityCoords(phoneObject) + (phoneForward * -0.15)
    SetCamCoord(phoneCam, camCoords.x, camCoords.y, camCoords.z)
    local camRot = GetEntityRotation(phoneObject, 2)
    SetCamRot(phoneCam, camRot.x, camRot.y, camRot.z, 2)

    SetCamActiveWithInterp(phoneCam, nil, 2000, 1 , 1 )
    RenderScriptCams(true, true, 2000, true, false, 0)
end

local function takeInPhone()
    SetCamActive(phoneCam, false)
    RenderScriptCams(false, true, 2000, true, false, 0)

    StopAnimTask(CPlayer().Ped, phoneLastAnimDict, phoneLastAnimName, 1.0)
    Wait(700)
    GAME.DeleteEntity(phoneObject)
    Wait(CFG.Timings.PhoneObjectDeletionAfterAnim)
    GAME.DestroyCam(phoneCam, true)
end

local function playPhoneVideo(fileName, onEnd)
    SEED.PlaySoundFile("phone_ringing.ogg", E.SoundTypes.EFFECT, 0.8)
    Wait(CFG.Timings.PhoneRinging)

    local blockingControls = true

    m:ThreadNow(function()
        while blockingControls do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)

    takeOutPhone()
    Wait(CFG.Timings.PlayVideoAfterZoomIn)

    playVideo(fileName, function()
        takeInPhone()
        blockingControls = false

        if onEnd then
            onEnd()
        end
    end)
end

function m.StartEventPhaseWaterFlooding()
    local timeElapsedSincePhase = SEED.GetSvTime() - eventSession.phaseAt
    m:ThreadNow(function()
        IO.Debug('StartEventPhaseWaterFlooding', timeElapsedSincePhase)
        m.StartWaterFlooding(timeElapsedSincePhase * 1000, CFG.WaterFloodingSpeed, false)
    end)
end

function m.StartEventPhaseWaterUnflooding()
    local timeElapsedSincePhase = SEED.GetSvTime() - eventSession.phaseAt
    m:ThreadNow(function()
        IO.Debug('StartEventPhaseWaterUnflooding', timeElapsedSincePhase)
        if m.StartWaterFlooding(timeElapsedSincePhase * 1000, CFG.WaterFloodingSpeed * 4, true) then
            m.StopWaterFlooding()
            prison.PauseEscapeCheck(false)
            eventSession.unfloodingWater = nil
        end
    end)
end

local function applyWagnerEventPhase(phase)
    if phase == 1 or phase == 2 then
        if not eventSession.startedCountdown then
            eventSession.startedCountdown = true

            local timeElapsedSinceStart = SEED.GetSvTime() - eventSession.phaseAt
            frame:SendMessage({ action = 'startCountdown', seconds = CFG.CountdownDuration - timeElapsedSinceStart })
        end
    end

    if phase >= 3 then
        prison.PauseEscapeCheck(true)
        disablePhoneBattery()

        if eventSession.startedCountdown then
            frame:SendMessage({ action = 'stopCountdown' })
            eventSession.startedCountdown = nil
        end
    end

    if phase == 3 then
        if not eventSession.nuclearAmbiance then
            eventSession.nuclearAmbiance = true

            SetWindDirection(math.rad(180.0))
            SetWindSpeed(12.0)

            SetTimecycleModifier('wagner_event')

            eventSession.nuclearAmbiancePtfx = GAME.StartParticleFx('scr_bike_adversary', 'scr_adversary_judgement_ash', true, CPlayer().Ped, nil, nil, 5.0, nil)
        end

        if not eventSession.zombies then
            eventSession.zombies = true
            m.StartZombies()
        end
    end

    if phase == 4 then
        if not eventSession.floodingWater then
            eventSession.floodingWater = true
            environment.PauseAutoWeatherUpdate(true)
            SetWeatherTypeOvertimePersist('THUNDER', 39.0)

            if not m.IsInBunker() then
                m.StartEventPhaseWaterFlooding()
            end
        end
    end

    if phase == 5 then
        if eventSession.shouldBlackout then
            eventSession.shouldBlackout = nil
            SetArtificialLightsState(false)
            SetArtificialLightsStateAffectsVehicles(false)
        end

        enablePhoneBattery()

        if not eventSession.unfloodingWater then
            eventSession.unfloodingWater = true
            SetWeatherTypeOvertimePersist('EXTRASUNNY', 60.0)
            environment.PauseAutoWeatherUpdate(false)

            if not m.IsInBunker() then
                m.StartEventPhaseWaterUnflooding()
            end
        else
            prison.PauseEscapeCheck(false)
        end
    end
end

local function updatedWagnerEvent()
    if not serverWagnerEvent then
        if not eventSession.startedAt then
            return
        end

        table.wipe(eventSession)
        return
    end

    eventSession.startedAt = serverWagnerEvent.startedAt
    eventSession.phaseAt = serverWagnerEvent.phaseAt
    eventSession.phase = serverWagnerEvent.phase
    applyWagnerEventPhase(eventSession.phase)
end

local function startVisualExplosion(nukeCoords)
    m:ThreadNow(function()
        local CHAIN_COUNT <const> = 10

        local expPtfxs = {}

        for i = 1, CHAIN_COUNT do
            local stepIdx = i - 1
            local coords = vec3(nukeCoords.x, nukeCoords.y, nukeCoords.z + (stepIdx * 200.0))

            local ptfx = GAME.StartParticleFx('scr_exile1', 'scr_ex1_plane_exp_sp', true, coords, nil, nil, i % 2 == 1 and 8.0 or 9.0, nil)
            SetParticleFxLoopedFarClipDist(ptfx, 32000.0)
            local smokePtfx = GAME.StartParticleFx('core', 'exp_grd_grenade_smoke', true, coords, nil, nil, i % 2 == 1 and 80.0 or 120.0, nil)
            SetParticleFxLoopedFarClipDist(smokePtfx, 32000.0)
            expPtfxs[#expPtfxs + 1] = ptfx
            expPtfxs[#expPtfxs + 1] = smokePtfx

            Wait(200)
        end

        local finalZ = nukeCoords.z + ((CHAIN_COUNT - 1) * 200.0)

        for i = 1, 2 do
            local coords = vec3(nukeCoords.x, nukeCoords.y, finalZ)

            local ptfx = GAME.StartParticleFx('scr_exile1', 'scr_ex1_plane_exp_sp', true, coords, nil, nil, 14.0 * i, nil)
            SetParticleFxLoopedFarClipDist(ptfx, 32000.0)
            local smokePtfx = GAME.StartParticleFx('core', 'exp_grd_grenade_smoke', true, coords, nil, nil, 180.0 * i, nil)
            SetParticleFxLoopedFarClipDist(smokePtfx, 32000.0)
            expPtfxs[#expPtfxs + 1] = ptfx
            expPtfxs[#expPtfxs + 1] = smokePtfx

            Wait(250)
        end

        Wait(90000)

        for i = 1, #expPtfxs do
            StopParticleFxLooped(expPtfxs[i])
        end
    end)
end

local function startWagnerNuke(isCayo)
    local nukeCoords = isCayo and CAYO_NUKE_COORDS or NUKE_COORDS

    SEED.PlaySoundFile("nuke_siren.ogg", E.SoundTypes.EFFECT, 0.4)
    Wait(38000)

    SetTransitionTimecycleModifier('nuke_flash', 2.0)

    if isCayo then
        if cayoPerico.IsCoordsInIsland(CPlayer().Coords) then
            SetArtificialLightsState(true)
            SetArtificialLightsStateAffectsVehicles(false)
        end
    else
        if not eventSession.shouldBlackout then
            eventSession.shouldBlackout = true

            if not m.IsInBunker() then
                SetArtificialLightsState(true)
                SetArtificialLightsStateAffectsVehicles(false)
            end
        end
    end

    startVisualExplosion(nukeCoords)
    Wait(250)

    m:ThreadNow(function()
        Wait(3750)
        SetTransitionTimecycleModifier('nuke_flash_out', 4.0)
        Wait(2000)
        ClearTimecycleModifier()
    end)

    if not isCayo then
        disablePhoneBattery()
    end

    local distance = #(CPlayer().Coords - nukeCoords)
    local explosionSoundDelayMs = math.floor((distance / SOUND_SPEED_MPS) * 1000)
    Wait(explosionSoundDelayMs)
    SEED.PlaySoundFile('nuke_explosion.ogg', E.SoundTypes.EFFECT, 0.5)

    local isInCayoNukeRadius = #(CPlayer().Coords - nukeCoords) < CAYO_NUKE_RADIUS

    if isInCayoNukeRadius then
        for i = 1, #CAYO_NUKE_NO_KILLS_ZONES do
            local noKillZone = CAYO_NUKE_NO_KILLS_ZONES[i]
            if #(CPlayer().Coords - noKillZone.coords) < noKillZone.radius then
                isInCayoNukeRadius = false
                break
            end
        end

        if isInCayoNukeRadius then
            SetEntityHealth(CPlayer().Ped, 0)
        end
    end

    local shouldRagdoll = not isCayo or cayoPerico.IsCoordsInIsland(CPlayer().Coords)

    if shouldRagdoll then
        SetWeaponDamageModifier(`weapon_fall`, 0.0)
        SetEntityProofs(CPlayer().Ped, false, true, true, true, false, false, false, false)

        if CPlayer().InVehicle then
            local forceVec = GetEntityForwardVector(CPlayer().Vehicle) * 40
            ApplyForceToEntity(CPlayer().Vehicle, 3, -forceVec.x, -forceVec.y, math.random(40.0, 50.0), math.random(20, 100) / 100, math.random(20, 100) / 100, math.random(20, 100) / 100, 0, false, true, true, false, true)
        else
            local backwardVec = -(GetEntityForwardVector(CPlayer().Ped))
            SetPedToRagdollWithFall(CPlayer().Ped, 30000, 30000, 1, backwardVec.x, backwardVec.y, backwardVec.z, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
            Wait(500)
            local forceVec = GetEntityForwardVector(CPlayer().Ped) * 50
            ApplyForceToEntity(CPlayer().Ped, 3, -forceVec.x, -forceVec.y, math.random(50.0, 60.0), math.random(20, 100) / 100, math.random(20, 100) / 100, math.random(20, 100) / 100, 0, false, true, true, false, true)
        end

        m:ThreadNow(function()
            while shouldRagdoll do
                SetPedToRagdoll(CPlayer().Ped, 30000, 30000, 0, false, false)
                Wait(0)
            end
        end)
    end

    AnimpostfxPlay("RaceTurbo", 10000, false)

    m:ThreadNow(function()
        ShakeGameplayCam('VIBRATE_SHAKE', 1.0)
        Wait(500)

        for i = 1, 3 do
            ShakeGameplayCam('LARGE_EXPLOSION_SHAKE', 0.4)
            Wait(750)
        end

        ShakeGameplayCam('VIBRATE_SHAKE', 1.0)
        Wait(500)
    end)

    Wait(6000)

    if shouldRagdoll then
        SEED.DoScreenFadeOut(0)
        shouldRagdoll = false
        Wait(20000)

        SEED.DoScreenFadeIn(17500)
        SetWeaponDamageModifier(`weapon_fall`, 1.0)
        SetEntityProofs(CPlayer().Ped, false, false, false, false, false, false, false, false)
    end
end

local function updateCayoNukeEnvironment(shouldApply)
    if not cayoNukeEnvironment or not shouldApply then
        if not cayoNukeEnvApplied then
            return
        end

        ClearTimecycleModifier()

        WaterOverrideSetStrength(0.0)
        WaterOverrideSetOceanwaveminamplitude(0.0)
        WaterOverrideSetOceanwavemaxamplitude(0.0)
        WaterOverrideSetOceanwaveamplitude(0.0)
        WaterOverrideSetShorewaveminamplitude(0.0)
        WaterOverrideSetShorewavemaxamplitude(0.0)
        WaterOverrideSetShorewaveamplitude(0.0)

        SetWindSpeed(-1.0)
        SetWindDirection(-1.0)

        if cayoNukeEnvPtfx then
            StopParticleFxLooped(cayoNukeEnvPtfx)
            cayoNukeEnvPtfx = nil
        end

        cayoNukeEnvApplied = false
        return
    end

    if cayoNukeEnvApplied then
        return
    end

    cayoNukeEnvApplied = true

    SetWindDirection(math.rad(180.0))
    SetWindSpeed(12.0)

    WaterOverrideSetStrength(3.0)
    WaterOverrideSetOceanwaveminamplitude(3.0)
    WaterOverrideSetOceanwavemaxamplitude(3.0)
    WaterOverrideSetOceanwaveamplitude(3.0)
    WaterOverrideSetShorewaveminamplitude(3.0)
    WaterOverrideSetShorewavemaxamplitude(3.0)
    WaterOverrideSetShorewaveamplitude(3.0)

    SetTimecycleModifier('wagner_event')

    if not cayoNukeEnvPtfx then
        cayoNukeEnvPtfx = GAME.StartParticleFx('scr_bike_adversary', 'scr_adversary_judgement_ash', true, CPlayer().Ped, nil, nil, 5.0, nil)
    end
end

cayoPerico:On('islandLoaded', function(state)
    m.RefreshWaterFlooding()
    updateCayoNukeEnvironment(state)
end)

m:OnNet('startWagnerEvent', function()
    playPhoneVideo('wagner_first')
end)

m:OnNet('startCayoNukeEvent', function()
    startWagnerNuke(true)
end)

AddStateBagChangeHandler('CayoNukeEnvironment', 'global', function(bagName, key, value)
    cayoNukeEnvironment = value
    updateCayoNukeEnvironment(cayoPerico.IsCoordsInIsland(CPlayer().Coords))
end)

m:OnNet('wagnerEventPhaseUpdate', function(phaseId)
    if phaseId == 2 then
        playPhoneVideo('gov_talk')
    elseif phaseId == 3 then
        if eventSession.startedCountdown then
            frame:SendMessage({ action = 'stopCountdown' })
            eventSession.startedCountdown = nil
        end

        playPhoneVideo('wagner_second', function()
            startWagnerNuke(false)
            applyWagnerEventPhase(3)
        end)

    elseif phaseId == 4 then
        if eventSession.nuclearAmbiance then
            if eventSession.nuclearAmbiancePtfx then
                StopParticleFxLooped(eventSession.nuclearAmbiancePtfx)
                eventSession.nuclearAmbiancePtfx = nil
            end

            ClearTimecycleModifier()

            SetWindSpeed(-1.0)
            SetWindDirection(-1.0)

            eventSession.nuclearAmbiance = nil
        end

        if eventSession.zombies then
            m.StopZombies()
            eventSession.zombies = nil
        end

        SEED.PlaySoundFile("nuke_siren.ogg", E.SoundTypes.EFFECT, 0.8)
    elseif phaseId == 5 then
        if eventSession.floodingWater then
            eventSession.floodingWater = nil
        end

    end
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then return end

    serverWagnerEvent = GlobalState.WagnerEvent
    updatedWagnerEvent()

    cayoNukeEnvironment = GlobalState.CayoNukeEnvironment
    updateCayoNukeEnvironment()
end)

AddStateBagChangeHandler('WagnerEvent', 'global', function(bagName, key, value)
    serverWagnerEvent = value
    updatedWagnerEvent()
end)

SEED.On('nui:ready', function()
    frame = SEED.AddFrame('wagner-event', ("%s/ui/index.html"):format(m:GetCfxNuiPath()), true)
    m.Frame = frame

    frame:Top()
    frame:on('message', function(data, cb)
        if data.action == 'endedVideo' then
            if onNextVideoEnd then
                onNextVideoEnd()
            end

            cb()
            return
        end

        cb({})
    end)
end)

m:Thread(function()
    updatedWagnerEvent()

    Wait(10000)
    local timeCycleMod = 'nuke_flash'
    CreateTimecycleModifier(timeCycleMod)

    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_down_col_r', 1.0, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_down_col_g', 0.2, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_down_col_b', 0.05, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_down_intensity', 100.0, 0.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_up_col_r', 1.0, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_up_col_g', 0.2, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_up_col_b', 0.05, 1.0)
    SetTimecycleModifierVar(timeCycleMod, 'light_natural_amb_up_intensity', 100.0, 0.0)

    CreateTimecycleModifier('nuke_flash_out')
end)

m:OnNet('startPurgeVideo', function()
    playPhoneVideo('purge')
end)

local PURGE_TIMECYCLE <const> = 'REDMIST'
local PURGE_TIMECYCLE_HOLD <const> = 1500
local PURGE_TIMECYCLE_FADE_OUT <const> = 4000

local purgeEnabled = GlobalState.PurgeEvent
local purgeTransitionId = 0

local function rampPurgeTimecycle(from, to, duration, transitionId)
    local startedAt <const> = GetGameTimer()

    while true do
        if transitionId ~= purgeTransitionId then
            return false
        end

        local progress = math.min((GetGameTimer() - startedAt) / duration, 1.0)
        SetTimecycleModifierStrength(from + (to - from) * progress)

        if progress >= 1.0 then
            return true
        end

        Wait(0)
    end
end

m:OnStop(function()
    m.SetPurgeMap(false)

    if not purgeEnabled then
        return
    end

    purgeTransitionId = purgeTransitionId + 1

    ClearTimecycleModifier()
    ClearWeatherTypePersist()
    ClearOverrideWeather()
    NetworkClearClockTimeOverride()
end)

AddStateBagChangeHandler('PurgeEvent', 'global', function(_, _, enabled)
    if type(enabled) ~= 'boolean' then
        return
    end

    local previous = purgeEnabled
    purgeEnabled = enabled

    if previous == nil or previous == enabled then
        return
    end

    m.ShowPurgeKills(enabled)

    purgeTransitionId = purgeTransitionId + 1
    local transitionId = purgeTransitionId

    m:Thread(function()
        SetTimecycleModifier(PURGE_TIMECYCLE)
        SetTimecycleModifierStrength(0.0)

        if not rampPurgeTimecycle(0.0, 1.0, CFG.PurgeTransitionDuration, transitionId) then
            return
        end

        m.SetPurgeMap(enabled)
        Wait(PURGE_TIMECYCLE_HOLD)

        if rampPurgeTimecycle(1.0, 0.0, PURGE_TIMECYCLE_FADE_OUT, transitionId) then
            ClearTimecycleModifier()
        end
    end)
end)
