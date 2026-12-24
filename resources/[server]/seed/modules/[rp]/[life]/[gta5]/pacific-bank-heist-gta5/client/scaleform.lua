--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pacific-bank-heist-gta5')
local CFG = m:CFG()
local ui = Modules.Get('ui')
local pauseMenu <const> = Modules.Get('pausemenu')

local countdownSoundId
local hackStopped = false

local function addComputerProgram(scaleformHandle, x, y, label)
    BeginScaleformMovieMethod(scaleformHandle, 'ADD_PROGRAM')
    ScaleformMovieMethodAddParamFloat(x)
    ScaleformMovieMethodAddParamFloat(y)
    ScaleformMovieMethodAddParamPlayerNameString(label)
    EndScaleformMovieMethod()
end

local function setLabel(label)
    BeginTextCommandScaleformString(label)
    EndTextCommandScaleformString()
end

local function setupHackingScaleform(scaleformHandle)
    BeginScaleformMovieMethod(scaleformHandle, 'SET_BACKGROUND')
    ScaleformMovieMethodAddParamInt(4)
    EndScaleformMovieMethod()

    BeginScaleformMovieMethod(scaleformHandle, 'SET_LABELS')
    setLabel('H_ICON_1')
    setLabel('H_ICON_2')
    setLabel('H_ICON_3')
    setLabel('H_ICON_4')
    setLabel('H_ICON_5')
    setLabel('H_ICON_6')
    EndScaleformMovieMethod()

    local wideScreen = GetIsWidescreen()
    addComputerProgram(scaleformHandle, wideScreen and 7.0 or 8.0, 4.0, i18n('pacific_heist_my_pc'))
end

local function getClickResult(scaleformHandle)
    BeginScaleformMovieMethod(scaleformHandle, 'SET_INPUT_EVENT_SELECT')
    local result = EndScaleformMovieMethodReturnValue()

    while not IsScaleformMovieMethodReturnValueReady(result) do
        Wait(0)
    end

    return GetScaleformMovieMethodReturnValueInt(result)
end

local function openCrackApp(scaleformHandle)
    local speed <const> = 50.0

    CallScaleformMovieMethodWithNumber(scaleformHandle, 'SET_LIVES', 5.0, -1.0, -1.0, -1.0, -1.0)

    CallScaleformMovieMethodWithNumber(scaleformHandle, 'SET_SPEED', speed, -1.0, -1.0, -1.0, -1.0)
    for i = 0, 7 do
        CallScaleformMovieMethodWithNumber(scaleformHandle, 'SET_COLUMN_SPEED', i + .0, speed, -1.0, -1.0, -1.0)
    end

    BeginScaleformMovieMethod(scaleformHandle, 'OPEN_APP')
    ScaleformMovieMethodAddParamFloat(1.0)
    EndScaleformMovieMethod()

    local passwords = CFG.PossibleHackPasswords
    BeginScaleformMovieMethod(scaleformHandle, 'SET_ROULETTE_WORD')
    ScaleformMovieMethodAddParamPlayerNameString(passwords[math.random(#passwords)])
    EndScaleformMovieMethod()

    countdownSoundId = GetSoundId()
    PlaySoundFrontend(countdownSoundId, 'HACKING_COUNTDOWN_CRACK_PASS', 0, true)
end

local function openHackingScaleform()
    local isHacking = true
    local hacked = false

    hackStopped = false

    local scaleformHandle = RequestScaleformMovieInteractive('Hacking_PC')
    RequestAdditionalText('HACK', 3)
    while not HasScaleformMovieLoaded(scaleformHandle) or not HasAdditionalTextLoaded(3) do
        Wait(100)
    end

    ui.SetHudHiddenBy('pacific-bank-heist', true, {
        [ui.HudComponent.MISSIONS] = true
    })
    setupHackingScaleform(scaleformHandle)
    GAME.MissionText(i18n('pacific_heist_open_my_pc'), 5000)

    SEED.Thread(function()
        while isHacking do
            Wait(0)

            SetScriptGfxDrawOrder(1)
            DrawScaleformMovieFullscreen(scaleformHandle, 255, 255, 255, 255, 0)
            BeginScaleformMovieMethod(scaleformHandle, 'SET_CURSOR')
            ScaleformMovieMethodAddParamFloat(GetControlNormal(0, 239))
            ScaleformMovieMethodAddParamFloat(GetControlNormal(0, 240))
            EndScaleformMovieMethod()
        end
    end)

    while true do
        Wait(0)

        DisableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
        DisableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)

        pauseMenu.CaptureMenuKeys()

        if hackStopped or IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            isHacking = false
            break
        end

        if IsDisabledControlJustPressed(0, 24) then
            PlaySoundFrontend(-1, 'HACKING_CLICK', '', true)
            local clickResult = getClickResult(scaleformHandle)

            if clickResult == 4 then
                GAME.MissionText(i18n('pacific_heist_open_external_device'), 5000)
            elseif clickResult == 81 then
                GAME.MissionText(i18n('pacific_heist_open_bruteforce'), 5000)
            elseif clickResult == 83 then
                GAME.MissionText(i18n('pacific_heist_find_password'), 10000)
                openCrackApp(scaleformHandle)
            elseif clickResult == 87 then
                PlaySoundFrontend(-1, 'HACKING_CLICK_BAD', '', false)
            elseif clickResult == 86 then
                PlaySoundFrontend(-1, 'HACKING_SUCCESS', '', false)
                CallScaleformMovieMethodWithNumberAndString(scaleformHandle, 'SET_ROULETTE_OUTCOME', 1.0, -1.0, -1.0, -1.0, -1.0, 'WINBRUTE', 0, 0, 0, 0)
                isHacking = false
                hacked = true
                break
            end
        end
    end

    if hacked then
        GAME.MissionText(i18n('pacific_heist_wait_vault'))
    else
        GAME.ClearMissionText()
    end

    ui.SetHudHiddenBy('pacific-bank-heist', false)

    if countdownSoundId then
        StopSound(countdownSoundId)
        ReleaseSoundId(countdownSoundId)
        countdownSoundId = nil
    end

    return hacked
end

m.OpenHackingScaleform = openHackingScaleform

function m.StopHacking()
    hackStopped = true
end
