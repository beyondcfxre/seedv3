--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    return
end

local m = iAm('introduction')
local CFG = m:CFG()

local audio = Modules.Get('audio')
local ui = Modules.Get('ui')
local environment = Modules.Get('environment')

local MUSIC_START_TIMEOUT_MS <const> = 3000
local VIDEOS_TIMEOUT_MS <const> = 60000

local VIDEOS_END_TIMEOUT_MS <const> = 70000
local END_CAM_LOAD_TIMEOUT_MS <const> = 20000

local NO_HAZE_MODIFIER <const> = "seed_introduction_no_haze"
local END_CAM_HOUR <const> = 14

local videosLoaded = nil
local videosEnded = false

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "introduction_tourLoaded" then
            videosLoaded = data.ok == true
            cb({})
        elseif data.action == "introduction_tourEnded" then
            videosEnded = true
            cb({})
        end
    end)
end)

local function startMusic()
    if not audio then
        return nil, GetGameTimer()
    end

    local url <const> = ('%s/sounds/%s'):format(m:GetCfxNuiPath(), CFG.Tour.music)
    local sound = audio.CreateSound(nil, url, E.SoundTypes.MUSIC, { volume = CFG.Tour.musicVolume })
    local startedAt = nil

    sound:once('started', function()
        startedAt = GetGameTimer()
    end)

    sound:Play(nil)

    if not m.WaitUntil(function() return startedAt ~= nil end, MUSIC_START_TIMEOUT_MS) then
        IO.Warn('introduction: the music of the tour did not start, the tour goes on without it')
    end

    return sound, startedAt or GetGameTimer()
end


function m.PlayTour(cinematic)
    local tour <const> = CFG.Tour

    local music
    local musicStartedAt = 0
    local over = false

    cinematic:OnCleanup(function()
        if music and not over then
            music:Destroy()
        end
    end)

    local function barMs(bar)
        return tour.firstBarMs + bar * tour.barMs
    end

    local function musicMs()
        return GetGameTimer() - musicStartedAt
    end

    local function show(fields)
        local cinematicData = { tour = tour.videos }

        for k, v in pairs(fields or {}) do
            cinematicData[k] = v
        end

        ui.vueUi:SendMessage({ action = 'hud_setCinematic', cinematic = cinematicData })
    end

    videosLoaded = nil
    show()

    local endCam <const> = tour.endCam

    cinematic:Shot({ coords = endCam.coords, rot = endCam.rot, fov = tour.fov })

    if GetTimecycleModifierIndexByName(NO_HAZE_MODIFIER) == -1 then
        CreateTimecycleModifier(NO_HAZE_MODIFIER)
    end

    SetTimecycleModifierVar(NO_HAZE_MODIFIER, "fog_haze_density", 0.0, 0.0)

    SetExtraTimecycleModifier(NO_HAZE_MODIFIER)
    SetExtraTimecycleModifierStrength(1.0)

    cinematic:OnCleanup(ClearExtraTimecycleModifier)

    m:Thread(function()
        while not cinematic.over do
            SetWeatherTypeOvertimePersist("EXTRASUNNY", 0.0)
            environment.OverrideClockTimeNextFrame()
            NetworkOverrideClockTime(END_CAM_HOUR, 0, 0)

            Wait(0)
        end

        environment.SyncWeather()
        environment.SyncClockTime()
    end)

    local pitch <const> = math.rad(endCam.rot.x)
    local direction <const> = m.HeadingToDirection(endCam.rot.z) * math.cos(pitch) + vec3(0.0, 0.0, math.sin(pitch))

    m.LoadView(endCam.coords, direction, END_CAM_LOAD_TIMEOUT_MS)

    if not m.WaitUntil(function() return videosLoaded ~= nil end, VIDEOS_TIMEOUT_MS) or not videosLoaded then
        IO.Warn('introduction: the videos of the tour did not load')
        return
    end

    cinematic:FadeIn(0)

    music, musicStartedAt = startMusic()

    videosEnded = false
    show({ tourPlaying = true })

    if not m.WaitUntil(function() return videosEnded end, VIDEOS_END_TIMEOUT_MS) then
        IO.Warn('introduction: the videos of the tour did not end')
    end

    ui.vueUi:SendMessage({ action = 'hud_setCinematic', cinematic = { logo = true, play = i18n('introduction_play') } })

    while not IsDisabledControlJustPressed(0, rageE.Controls.INPUT_FRONTEND_ACCEPT) do
        Wait(0)
    end

    if music and musicMs() < barMs(tour.endBar) then
        m:Thread(function()
            music:FadeOut(tour.endFadeMs)
            music:Destroy()
        end)
    end

    cinematic:FadeOut(tour.endFadeMs)

    over = true
end
