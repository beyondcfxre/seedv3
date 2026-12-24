--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local targetMod = Modules.Get('target')

local netEvent = Modules.Get('net-event')

local ui = Modules.Get('ui')

local SCREEN_TEXTURE_DICT <const> = 'Prop_Screen_VW_InsideTrack'
local CASINO_AUDIO_BANK <const> = 'DLC_VINEWOOD/CASINO_GENERAL'
local SCALEFORM_SCREENS_IDS = {
    MAIN = 0,
    HORSE_SELECTION = 1,
    GLOBAL_HORSE_SELECTION = 2,
    BET = 3,
    GLOBAL_BET = 4,
    GLOBAL_RESULTS = 4,
    RESULTS = 7,
    RULES = 9
}

local screensVisible = false
local targets = {}

local screenScaleformHandle, bigScreenScaleformHandle = nil, nil
local usedHorsesNames, usedHorsesPresets = {}, {}
local lastClick = nil
local betData = nil
local raceSoundId = nil
local insideTrackCoordsIndex = nil
local currentScreensIds = {}
local isInsideTrackVisible = false
local currentCasinoId = nil

local function clearLittleScreens()
    for i = 1, #targets do
        local target = targets[i]
        IO.Debug(('Release render target: %s'):format(target.name))
        ReleaseNamedRendertarget(target.name)
    end

    SetStreamedTextureDictAsNoLongerNeeded(SCREEN_TEXTURE_DICT)
    table.wipe(targets)
end

local function setupBigScreen()
    local renderTargetName <const> = 'casinoscreen_02'

    RegisterNamedRendertarget(renderTargetName, false)
    LinkNamedRendertarget(`vw_vwint01_betting_screen`)

    bigScreenScaleformHandle = RequestScaleformMovieWithIgnoreSuperWidescreen('HORSE_RACING_WALL')
    while not HasScaleformMovieLoaded(bigScreenScaleformHandle) do
        Wait(0)
    end

    SetScaleformFitRendertarget(bigScreenScaleformHandle, true)
    BeginScaleformMovieMethod(bigScreenScaleformHandle, 'SHOW_SCREEN')
    ScaleformMovieMethodAddParamInt(0)
    EndScaleformMovieMethod()

    local renderId = GetNamedRendertargetRenderId(renderTargetName)

    return function()
        SetTextRenderId(renderId)
        SetScriptGfxDrawOrder(4)
        SetScriptGfxDrawBehindPausemenu(true)
        DrawScaleformMovieFullscreen(bigScreenScaleformHandle, 255, 255, 255, 255)
        SetTextRenderId(GetDefaultScriptRendertargetRenderId())
    end, function()
        ReleaseNamedRendertarget(renderTargetName)
        SetScaleformMovieAsNoLongerNeeded(bigScreenScaleformHandle)
    end
end

local function setupLittleScreens()
    RequestStreamedTextureDict(SCREEN_TEXTURE_DICT)
    while not HasStreamedTextureDictLoaded(SCREEN_TEXTURE_DICT) do
        Wait(0)
    end

    for i = 1, 16 do
        local screenIndex = i + 2
        local screenName = screenIndex < 10 and 'casinoscreen_0' .. screenIndex or 'casinoscreen_' .. screenIndex
        local modelName = i < 10 and ('vw_vwint01_betting_sreen_0' .. i) or ('vw_vwint01_betting_sreen_' .. i)

        RegisterNamedRendertarget(screenName, false)
        LinkNamedRendertarget(GetHashKey(modelName))

        targets[#targets + 1] = {
            id = GetNamedRendertargetRenderId(screenName),
            name = screenName
        }
    end

    return function()
        for i = 1, #targets do
            SetTextRenderId(targets[i].id)
            SetScriptGfxAlign(73, 73)
            SetScriptGfxDrawOrder(4)
            SetScriptGfxDrawBehindPausemenu(true)
            DrawInteractiveSprite(SCREEN_TEXTURE_DICT, 'BETTING', 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255, 0)
            ResetScriptGfxAlign()
            SetTextRenderId(GetDefaultScriptRendertargetRenderId())
        end
    end
end

local function drawScreens()
    screensVisible = true

    local drawBigScreen, clearBigScreen = setupBigScreen()
    local drawLittleScreens = setupLittleScreens()

    m:Thread(function()
        while screensVisible do
            Wait(0)

            drawLittleScreens()
            drawBigScreen()
        end

        clearLittleScreens()
        clearBigScreen()
    end)
end

local function sitOnNearestChair(screenCoords)
    local chairObject = GetClosestObjectOfType(screenCoords.x, screenCoords.y, screenCoords.z, 10.0, `vw_prop_casino_track_chair_01`, false, false, false)
    if chairObject == 0 then
        IO.Debug('Cannot get chair object')
        return
    end

    local chairCoords = GetEntityCoords(chairObject)
    local chairOffset <const> = vec3(0.15, -0.7, 1.0)
    local chairHeading = GetEntityHeading(chairObject) - 150.0
    local animCoords = GetOffsetFromCoordAndHeadingInWorldCoords(chairCoords.x, chairCoords.y, chairCoords.z, chairHeading, chairOffset.x, chairOffset.y, chairOffset.z)

    local playerPed = CPlayer().Ped
    local dict <const> = 'anim_casino_a@amb@casino@games@insidetrack@'
    local freeAnimDict = m.RequestAnimDict(dict)

    local animName <const> = 'enter_right_readyidle'
    TaskPlayAnimAdvanced(playerPed, dict, animName, animCoords.x, animCoords.y, animCoords.z, 0.0, 0.0, chairHeading, 8.0, -8.0, -1, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME)

    while GetEntityAnimCurrentTime(playerPed, dict, animName) < 0.99 do
        Wait(0)
    end

    TaskPlayAnim(playerPed, dict, 'readyidle', 8.0, -8.0, -1, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)

    freeAnimDict()
end

local function showScreen(targetScaleform, screenId)
    BeginScaleformMovieMethod(targetScaleform, 'SHOW_SCREEN')
    ScaleformMovieMethodAddParamInt(screenId)
    EndScaleformMovieMethod()

    currentScreensIds[targetScaleform] = screenId
end

local function getCurrentInsideTrackNetEvent()
    if not currentCasinoId then
        return nil
    end

    return m.GetCasino(currentCasinoId).insideTrackNetEvent
end

local function refreshScreenScaleform()
    local currentNetEvent = getCurrentInsideTrackNetEvent()

    BeginScaleformMovieMethod(screenScaleformHandle, 'SET_MAIN_EVENT_IN_PROGRESS')
    ScaleformMovieMethodAddParamBool(currentNetEvent.state ~= m.InsideTrackStates.READY)
    EndScaleformMovieMethod()

    local screenId = currentScreensIds[screenScaleformHandle]
    if not screenId or screenId == SCALEFORM_SCREENS_IDS.GLOBAL_BET or screenId == SCALEFORM_SCREENS_IDS.GLOBAL_HORSE_SELECTION then
        showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.MAIN)
    end
end

local function loadStuff()
    local currentNetEvent = getCurrentInsideTrackNetEvent()
    if not currentNetEvent then
        return false
    end

    while not RequestScriptAudioBank(CASINO_AUDIO_BANK) do
        Wait(0)
    end

    screenScaleformHandle = RequestScaleformMovie('HORSE_RACING_CONSOLE')

    while not HasScaleformMovieLoaded(screenScaleformHandle) do
        Wait(0)
    end

    refreshScreenScaleform()

    return true
end

local function unloadStuff()
    ReleaseNamedScriptAudioBank(CASINO_AUDIO_BANK)
    SetScaleformMovieAsNoLongerNeeded(screenScaleformHandle)
    currentScreensIds[screenScaleformHandle] = nil
    screenScaleformHandle = nil
end

local function getMouseClickedButton()
    CallScaleformMovieMethodWithNumber(screenScaleformHandle, 'SET_INPUT_EVENT', 237.0, -1082130432, -1082130432, -1082130432, -1082130432)
    BeginScaleformMovieMethod(screenScaleformHandle, 'GET_CURRENT_SELECTION')

    local returnValue = EndScaleformMovieMethodReturnValue()
    while not IsScaleformMovieMethodReturnValueReady(returnValue) do
        Wait(0)
    end

    return GetScaleformMovieMethodReturnValueInt(returnValue)
end

local function isConsoleInGlobalRace()
    return currentScreensIds[screenScaleformHandle] == SCALEFORM_SCREENS_IDS.GLOBAL_HORSE_SELECTION or currentScreensIds[screenScaleformHandle] == SCALEFORM_SCREENS_IDS.GLOBAL_BET
end

local function refreshBettingValues()
    BeginScaleformMovieMethod(screenScaleformHandle, 'SET_BETTING_VALUES')
    ScaleformMovieMethodAddParamInt(betData.horseIndex)

    ScaleformMovieMethodAddParamInt(betData.bet)
    ScaleformMovieMethodAddParamInt(m.GetPlayerChipsAmount(true))
    ScaleformMovieMethodAddParamInt(betData.bet * CFG.InsideTrackBetMultiplier)
    ScaleformMovieMethodAddParamBool(isConsoleInGlobalRace())

    EndScaleformMovieMethod()
end

local function showBetScreen(horseIndex)
    betData.horseIndex = horseIndex
    refreshBettingValues()
    showScreen(screenScaleformHandle, not isConsoleInGlobalRace() and SCALEFORM_SCREENS_IDS.BET or SCALEFORM_SCREENS_IDS.GLOBAL_BET)
end

local function setHorse(targetScaleform, horseIndex, name, horsePresetIndex)
    local horsesPresets = m.InsideTrackHorsesPresets

    BeginScaleformMovieMethod(targetScaleform, 'SET_HORSE')
    ScaleformMovieMethodAddParamInt(horseIndex)

    BeginTextCommandScaleformString(name)
    EndTextCommandScaleformString()

    ScaleformMovieMethodAddParamPlayerNameString('')

    ScaleformMovieMethodAddParamInt(horsesPresets[horsePresetIndex][1])
    ScaleformMovieMethodAddParamInt(horsesPresets[horsePresetIndex][2])
    ScaleformMovieMethodAddParamInt(horsesPresets[horsePresetIndex][3])
    ScaleformMovieMethodAddParamInt(horsesPresets[horsePresetIndex][4])

    EndScaleformMovieMethod()
end

local function showHorseSelection()
    table.wipe(usedHorsesNames)
    table.wipe(usedHorsesPresets)

    for i = 1, 6 do
        setHorse(screenScaleformHandle, i, m.GetUniqueHorseName(usedHorsesNames), m.GetUniqueHorsePresetIndex(usedHorsesPresets))
    end

    showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.HORSE_SELECTION)
end

local function showGlobalHorseSelection()
    local currentNetEvent = getCurrentInsideTrackNetEvent()
    if not currentNetEvent then
        return
    end

    for i = 1, #currentNetEvent.data.horses do
        local horse = currentNetEvent.data.horses[i]
        setHorse(screenScaleformHandle, i, horse.name, horse.presetIndex)
    end

    showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.GLOBAL_HORSE_SELECTION)
end

local function isRaceFinished(targetScaleform)
    BeginScaleformMovieMethod(targetScaleform, 'GET_RACE_IS_COMPLETE')

    local raceReturnValue = EndScaleformMovieMethodReturnValue()
    while not IsScaleformMovieMethodReturnValueReady(raceReturnValue) do
        Wait(0)
    end

    return GetScaleformMovieMethodReturnValueBool(raceReturnValue)
end

local function startRace(horsesPositions)
    raceSoundId = GetSoundId()
    PlaySoundFrontend(raceSoundId, 'race_loop', 'dlc_vw_casino_inside_track_betting_single_event_sounds')

    BeginScaleformMovieMethod(screenScaleformHandle, 'START_RACE')
    ScaleformMovieMethodAddParamFloat(CFG.InsideTrackRaceDuration * 1000.0)
    ScaleformMovieMethodAddParamInt(4)

    for i = 1, #horsesPositions do
        ScaleformMovieMethodAddParamInt(horsesPositions[i])
    end

    ScaleformMovieMethodAddParamFloat(0.0)
    ScaleformMovieMethodAddParamBool(false)
    EndScaleformMovieMethod()

    while not isRaceFinished(screenScaleformHandle) do
        Wait(0)
    end

    StopSound(raceSoundId)
    ReleaseSoundId(raceSoundId)
    raceSoundId = nil

    refreshBettingValues()
    showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.RESULTS)
    m:EmitServer('insideTrack:soloRaceDone')
end

local function tryToStartRace()
    m:TriggerServerCallback('insideTrack:startSolo', function(errorCode, horsesPositions)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        startRace(horsesPositions)
    end, betData.horseIndex, betData.bet, currentCasinoId, insideTrackCoordsIndex)
end

local function increaseBet()
    betData.bet += IsControlPressed(0, 21) and 1000 or 100
    refreshBettingValues()
end

local function decreaseBet()
    if betData.bet <= 0 then
        return
    end

    betData.bet -= IsControlPressed(0, 21) and 1000 or 100
    refreshBettingValues()
end

local function startExitAnim()
    local dict <const> = 'anim_casino_a@amb@casino@games@insidetrack@'
    local freeAnimDict = m.RequestAnimDict(dict)

    local playerPed = CPlayer().Ped
    local animName <const> = 'exit_right'

    TaskPlayAnim(playerPed, dict, animName, 8.0, -8.0, -1, rageE.AF.TURN_OFF_COLLISION)

    while GetEntityAnimCurrentTime(playerPed, dict, animName) < 0.6 do
        Wait(0)
    end

    StopAnimTask(playerPed, dict, animName, 1.0)
    freeAnimDict()
end

local function leaveInsideTrack()
    isInsideTrackVisible = false

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    startExitAnim()

    betData = nil
    lastClick = nil
    insideTrackCoordsIndex = nil

    m:EmitServer('insideTrack:leftChair')
end

local function sendGlobalRaceBet()
    m:TriggerServerCallback('insideTrack:sendGlobalRaceBet', function(errorCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        GAME.Notification(i18n('casino_horse_bet_placed'))
        leaveInsideTrack()
    end, betData.horseIndex, betData.bet, currentCasinoId, insideTrackCoordsIndex)
end

local function handleControls()
    if IsControlJustReleased(2, 194) or IsControlJustReleased(2, 200) then
        if currentScreensIds[screenScaleformHandle] == SCALEFORM_SCREENS_IDS.MAIN then
            leaveInsideTrack()
        end
    end

    if IsControlJustReleased(2, 237) then
        lastClick = GetGameTimer()

        local clickedButton = getMouseClickedButton()

        if clickedButton == 12 then
            showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.MAIN)
        elseif clickedButton == 1 then
            showHorseSelection()
        elseif clickedButton == 15 then
            showScreen(screenScaleformHandle, SCALEFORM_SCREENS_IDS.RULES)
        elseif clickedButton == 8 then
            increaseBet()
        elseif clickedButton == 9 then
            decreaseBet()
        elseif clickedButton == 10 then
            if currentScreensIds[screenScaleformHandle] == SCALEFORM_SCREENS_IDS.HORSE_SELECTION or currentScreensIds[screenScaleformHandle] == SCALEFORM_SCREENS_IDS.BET then
                tryToStartRace()
            else
                sendGlobalRaceBet()
            end
        elseif clickedButton == 13 then
            showHorseSelection()
        elseif clickedButton == 0 or clickedButton == 14 then
            showGlobalHorseSelection()
        elseif clickedButton ~= -1 then
            local horseIndex = clickedButton - 1
            showBetScreen(horseIndex)
        end
    end
end

local function drawConsoleScaleform()
    local xMouse, yMouse = GetDisabledControlNormal(2, 239), GetDisabledControlNormal(2, 240)

    BeginScaleformMovieMethod(screenScaleformHandle, 'SET_MOUSE_INPUT')
    ScaleformMovieMethodAddParamFloat(xMouse)
    ScaleformMovieMethodAddParamFloat(yMouse)
    EndScaleformMovieMethod()

    DrawScaleformMovieFullscreen(screenScaleformHandle, 255, 255, 255, 255)
end

local function showInsideTrack()
    if not loadStuff() then
        return
    end

    betData = { bet = 0, horseIndex = 1 }
    isInsideTrackVisible = true

    m:Thread(function()
        while isInsideTrackVisible do
            Wait(0)

            drawConsoleScaleform()
            DisableFrontendThisFrame()
            GAME.DisableAllAddonControlActions()
        end

        unloadStuff()
    end)

    m:Thread(function()
        while isInsideTrackVisible do
            Wait(0)

            if not lastClick or ((GetGameTimer() - lastClick) > 100) then
                handleControls()
            end
        end
    end)
end

local function startInsideTrack(casinoId, coordsIndex)
    if insideTrackCoordsIndex then
        return
    end

    insideTrackCoordsIndex = coordsIndex

    m:TriggerServerCallback('insideTrack:isChairAvailable', function(errorCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            insideTrackCoordsIndex = nil
            return
        end

        SetFollowPedCamViewMode(2)
        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        local casino = m.GetCasino(casinoId)
        sitOnNearestChair(casino.insideTrackScreens[coordsIndex])
        showInsideTrack()
    end, currentCasinoId, coordsIndex)
end

local function setupScreensZones(casinoId, screens)
    local createdZones = {}
    for i = 1, #screens do
        local screenCoords = screens[i]
        local zone = targetMod.Circle({ coords = screenCoords, radius = 1.0 }, { helpText = i18n('casino_horse_play_help') })
        createdZones[i] = zone

        zone:OnControl('context_primary', 'released', function()
            startInsideTrack(casinoId, i)
        end)
    end

    return createdZones
end

local function setCountdown(countdown)
    BeginScaleformMovieMethod(bigScreenScaleformHandle, 'SET_COUNTDOWN')
    ScaleformMovieMethodAddParamInt(countdown)
    EndScaleformMovieMethod()

    if screenScaleformHandle then
        BeginScaleformMovieMethod(screenScaleformHandle, 'SET_COUNTDOWN')
        ScaleformMovieMethodAddParamInt(countdown)
        EndScaleformMovieMethod()
    end
end

local function ready(casinoId, data)
    showScreen(bigScreenScaleformHandle, SCALEFORM_SCREENS_IDS.MAIN)

    for i = 1, #data.horses do
        local horse = data.horses[i]
        setHorse(bigScreenScaleformHandle, i, horse.name, horse.presetIndex)
    end

    m:Thread(function()
        while (CFG.InsideTrackTimeBeforeRace - data.timeSinceTimerBeginning) > 0 do
            local timeBeforeRace = CFG.InsideTrackTimeBeforeRace - data.timeSinceTimerBeginning

            if timeBeforeRace > 0 then
                setCountdown(math.floor(timeBeforeRace / 1000))
                data.timeSinceTimerBeginning += 1000
            end

            Wait(1000)
        end

        setCountdown(0)
    end)
end

local function playSoundFromBigScreen(casino, audioName)
    local freeAudioBank = m.RequestAudioBank()
    local coords = casino.insideTrackBigScreenCoords
    local soundId = GetSoundId()

    PlaySoundFromCoord(soundId, audioName, coords.x, coords.y, coords.z, 'dlc_vw_casino_inside_track_betting_main_event_sounds', false, 5, false)

    freeAudioBank()
    return soundId
end

local function overrideRulesScreen()
    AddTextEntry('HORSEGAME_RULES_H1', GetLabelText('HORSEGAME_RULES_H2'))
    AddTextEntry('HORSEGAME_RULES_B1', GetLabelText('HORSEGAME_RULES_B2'))

    AddTextEntry('HORSEGAME_RULES_B4', i18n('casino_horse_rules', SEED.SecondsToLocalizedString(CFG.InsideTrackTimeBeforeRace / 1000)))

    AddTextEntry('HORSEGAME_RULES_H2', GetLabelText('HORSEGAME_RULES_H4'))
    AddTextEntry('HORSEGAME_RULES_B2', GetLabelText('HORSEGAME_RULES_B4'))

    AddTextEntry('HORSEGAME_RULES_H3', GetLabelText('HORSEGAME_RULES_H5'))
    AddTextEntry('HORSEGAME_RULES_B3', GetLabelText('HORSEGAME_RULES_B5'))

    AddTextEntry('HORSEGAME_RULES_H4', '')
    AddTextEntry('HORSEGAME_RULES_B4', '')

    AddTextEntry('HORSEGAME_RULES_H5', '')
    AddTextEntry('HORSEGAME_RULES_B5', '')
end

m:OnStart(function()
    overrideRulesScreen()
end)

function m.SpawnInsideTrackForCasino(casino)
    local ambLoopSoundId = nil
    local raceLoopSoundId = nil

    casino.insideTrackZones = setupScreensZones(casino.id, casino.insideTrackScreens)

    local insideTrackAnchor = casino.insideTrackScreens[1] or casino.insideCoords
    casino.insideTrackNetEvent = netEvent.NetEvent(('casino_%s:inside_track'):format(casino.id), insideTrackAnchor, m.InsideTrackStates.NOT_READY, {}, 100.0)

    casino.insideTrackNetEvent:on('subscribed', function(state, data)
        currentCasinoId = casino.id
        drawScreens()

        if state == m.InsideTrackStates.READY then
            ambLoopSoundId = playSoundFromBigScreen(casino, 'amb_loop')
            ready(casino.id, data)
        end
    end)

    casino.insideTrackNetEvent:on('unsubscribed', function()
        screensVisible = false
    end)

    casino.insideTrackNetEvent:on('stateUpdated', function(state, data)
        if state == m.InsideTrackStates.READY then
            if screenScaleformHandle then
                refreshScreenScaleform()
            end

            ambLoopSoundId = playSoundFromBigScreen(casino, 'amb_loop')
            ready(casino.id, data)
        elseif state == m.InsideTrackStates.IN_PROGRESS then
            if screenScaleformHandle then
                refreshScreenScaleform()
            end

            if ambLoopSoundId then
                StopSound(ambLoopSoundId)
                ReleaseSoundId(ambLoopSoundId)
                ambLoopSoundId = nil
            end

            local raceStartSoundId = playSoundFromBigScreen(casino, 'race_start')
            raceLoopSoundId = playSoundFromBigScreen(casino, 'race_loop')

            m:Thread(function()
                while not HasSoundFinished(raceStartSoundId) do
                    Wait(0)
                end

                StopSound(raceStartSoundId)
                ReleaseSoundId(raceStartSoundId)
            end)

            m:Thread(function()
                while not isRaceFinished(bigScreenScaleformHandle) do
                    Wait(0)
                end

                if raceLoopSoundId then
                    StopSound(raceLoopSoundId)
                    ReleaseSoundId(raceLoopSoundId)

                    raceLoopSoundId = nil
                end

                local raceFinishSoundId = playSoundFromBigScreen(casino, 'race_finish')
                while not HasSoundFinished(raceFinishSoundId) do
                    Wait(0)
                end

                StopSound(raceFinishSoundId)
                ReleaseSoundId(raceFinishSoundId)
            end)

            BeginScaleformMovieMethod(bigScreenScaleformHandle, 'START_RACE')
            ScaleformMovieMethodAddParamFloat(CFG.InsideTrackRaceDuration * 1000.0)
            ScaleformMovieMethodAddParamInt(4)

            for i = 1, #data.horsesOrder do
                ScaleformMovieMethodAddParamInt(data.horsesOrder[i])
            end

            ScaleformMovieMethodAddParamFloat(0.0)
            ScaleformMovieMethodAddParamBool(false)
            EndScaleformMovieMethod()
        elseif state == m.InsideTrackStates.DONE then
            showScreen(bigScreenScaleformHandle, SCALEFORM_SCREENS_IDS.GLOBAL_RESULTS)
        end
    end)
end

function m.DestroyInsideTrackForCasino(casino)
    if casino.insideTrackZones then
        for i = 1, #casino.insideTrackZones do
            casino.insideTrackZones[i]:Destroy()
        end

        casino.insideTrackZones = nil
    end

    if currentCasinoId == casino.id then
        currentCasinoId = nil
        screensVisible = false
    end

    casino.insideTrackNetEvent = nil
end

m:OnStop(function()
    clearLittleScreens()
end)