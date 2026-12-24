--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local ui = Modules.Get('ui')

local entityStreamer = Modules.Get('entity-streamer')

local rageMenu = Modules.Get('rage-menu')

local netEventMod = Modules.Get('net-event')

local BET_TOLERANCE <const> = 30
local TABLE_Z_OFFSET <const> = 0.9448
local DEALER_IDLE_ANIM <const> = 'IDLE_VAR01'
local DEFAULT_BET_AMOUNT <const> = 100
local PLAY_ROULETTE_LABEL <const> = i18n('casino_play_roulette')

local WHEEL_NUMBERS_TO_WHEEL_INDEXES <const> = {
    [0] = 20,
    [28] = 21,
    [9] = 22,
    [26] = 23,
    [30] = 24,
    [11] = 25,
    [7] = 26,
    [20] = 27,
    [32] = 28,
    [17] = 29,
    [5] = 30,
    [22] = 31,
    [34] = 32,
    [15] = 33,
    [3] = 34,
    [24] = 35,
    [36] = 36,
    [13] = 37,
    [1] = 38,
    [37] = 1,
    [27] = 2,
    [10] = 3,
    [10] = 3,
    [25] = 4,
    [29] = 5,
    [12] = 6,
    [8] = 7,
    [19] = 8,
    [31] = 9,
    [18] = 10,
    [6] = 11,
    [21] = 12,
    [21] = 12,
    [33] = 13,
    [16] = 14,
    [4] = 15,
    [23] = 16,
    [35] = 17,
    [14] = 18,
    [2] = 19
}

local isPlaying, canAct = false, true
local currentTableEntity = nil
local drawInstructionalButtons = true
local tableCam, wheelCam = nil, nil
local tableBetPositions = {}
local lastBetIndex, currentBetIndex = nil, nil
local freeMarkerModels = {}
local hoverObjects, chipsObjects = {}, {}
local handleBetDetection = true
local currentTableIndex, currentChairIndex, currentCasinoId = nil, nil, nil
local rouletteSpinTimer = nil
local instructionalButtonsMgr = nil
local betBar, totalBetBar = nil, nil
local freeGeneralAudioBank = nil
local currentBets, betAmount = {}, DEFAULT_BET_AMOUNT

local function createTableCam()
    local camCoords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.0, -0.2, 2.5)

    tableCam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    SetCamCoord(tableCam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtEntity(tableCam, currentTableEntity)
    SetCamActive(tableCam, true)
    RenderScriptCams(true, false, 0, true, false)
end

local function destroyCameras()
    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    if tableCam then GAME.DestroyCam(tableCam) end
    if wheelCam then GAME.DestroyCam(wheelCam) end

    RenderScriptCams(false, false, 0, false, false)

    tableCam = nil
    wheelCam = nil
end

local function leaveRouletteTable()
    m:Thread(function()
        local chairIndex = currentChairIndex
        m:Emit('leavingRouletteTable')

        local exitAnim <const> = 'sit_exit_left'
        m.StartPlayerAnimBasedOnChair(currentTableEntity, m.sharedPlayerDict, exitAnim, chairIndex, rageE.AF.TURN_OFF_COLLISION, 0.4)
        StopAnimTask(CPlayer().Ped, m.sharedPlayerDict, exitAnim, 1.0)

        m:Emit('rouletteTableLeft')
    end)
end

local function createWheelCam()
    wheelCam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    local camCoords = GetOffsetFromEntityInWorldCoords(currentTableEntity, -0.0, -0.6, 2.3)
    local wheelCoords = GetWorldPositionOfEntityBone(currentTableEntity, GetEntityBoneIndexByName(currentTableEntity, 'Roulette_Wheel'))

    SetCamCoord(wheelCam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(wheelCam, wheelCoords.x, wheelCoords.y, wheelCoords.z)
    SetCamFov(wheelCam, 40.0)
end

local function createBetHoverObject(betData)
    local object = GAME.SpawnObject(betData.objectModel, betData.coords, false)

    SetEntityHeading(object, GetEntityHeading(currentTableEntity))
    hoverObjects[#hoverObjects + 1] = object
end

local function hoverNumbers()
    if #hoverObjects > 0 then
        for i = 1, #hoverObjects do
            GAME.DeleteEntity(hoverObjects[i])
        end

        table.wipe(hoverObjects)
    end

    if currentBetIndex then
        local betData = tableBetPositions[currentBetIndex]

        if betData.objectModel then
            createBetHoverObject(betData)
        end

        if betData.additionalNumbers then
            for i = 1, #betData.additionalNumbers do
                local index = betData.additionalNumbers[i]
                IO.Debug('index', index)
                createBetHoverObject(tableBetPositions[index])
            end
        end
    end
end

local function resetBet()
    handleBetDetection = false
    currentBetIndex = nil
    lastBetIndex = nil

    hoverNumbers()
end

local function changeCamera()
    if not wheelCam or not IsCamActive(wheelCam) then
        if not wheelCam then
            createWheelCam()
        end

        if IsCamActive(tableCam) then
            SetCamActiveWithInterp(wheelCam, tableCam, 500, 0, 0)
            SetCamActive(tableCam, false)
        else
            SetCamActive(wheelCam, true)
            RenderScriptCams(true, true, 500, true, true)
        end

        resetBet()
    else
        if tableCam then
            SetCamActiveWithInterp(tableCam, wheelCam, 500, 0, 0)
            SetCamActive(wheelCam, false)

            handleBetDetection = true
        else
            SetCamActive(wheelCam, false)
            RenderScriptCams(false, true, 500, false, false)
        end
    end
end

local function detectBet()
    SetMouseCursorActiveThisFrame()

    local cursorX, cursorY = GetNuiCursorPosition()
    local screenRes = GAME.GetScreenResolution()
    local betFound = false

    for i = 1, #tableBetPositions do
        local betPos = tableBetPositions[i]
        local _, screenX, screenY = GetScreenCoordFromWorldCoord(betPos.coords.x, betPos.coords.y, betPos.coords.z)
        local diff = math.sqrt(math.pow(screenX * screenRes.x - cursorX, 2) + math.pow(screenY * screenRes.y - cursorY, 2))

        if diff < BET_TOLERANCE then
            currentBetIndex = i
            betFound = true
        end
    end

    if not betFound then
        currentBetIndex = nil
    end

    if lastBetIndex ~= currentBetIndex then
        lastBetIndex = currentBetIndex

        if currentBetIndex then
            IO.Debug(('Index: %d | Name: %s'):format(currentBetIndex, tableBetPositions[currentBetIndex].name))
        end

        hoverNumbers()
    end
end

local function getZoneFromBetIndex(betIndex)
    if betIndex >= 1 and betIndex <= 12 then
        return 1
    end

    if betIndex >= 13 and betIndex <= 24 then
        return 2
    end

    if betIndex >= 25 and betIndex <= 36 then
        return 3
    end

    return tableBetPositions[betIndex].zone
end

local function updateTotalBetBar()
    local totalBet = 0

    for _, thisBetAmount in pairs(currentBets) do
        totalBet += thisBetAmount
    end

    totalBetBar:Caption(totalBet)
end

local function areBetsEmpty()
    return Utils.Table.Length(currentBets) == 0
end

local function refreshInstructionalButtons()
    instructionalButtonsMgr:RemoveAll()

    if canAct then
        if areBetsEmpty() then
            instructionalButtonsMgr:Add(i18n('layouts.words.leave'), m.LeaveControl)
        end

        instructionalButtonsMgr:Add(i18n('bet'), m.RouletteBetControl)
        instructionalButtonsMgr:Add(i18n('casino_change_bet'), m.ChangeBetControl)
    end

    instructionalButtonsMgr:Add(i18n('casino_change_view'), m.ChangeCameraControl)
    instructionalButtonsMgr:Refresh()
end

local function placeBet(betIndex)
    m:TriggerServerCallback('placeRouletteBet', function(errorCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        PlaySoundFrontend(-1, 'DLC_VW_BET_DOWN', 'dlc_vw_table_games_frontend_sounds', false)

        if not currentBets[betIndex] then
            currentBets[betIndex] = betAmount
        else
            currentBets[betIndex] += betAmount
        end

        updateTotalBetBar()
        refreshInstructionalButtons()

        if chipsObjects[betIndex] then
            GAME.DeleteEntity(chipsObjects[betIndex].handle)
            chipsObjects[betIndex] = nil
        end

        chipsObjects[betIndex] = {
            zone = getZoneFromBetIndex(betIndex),
            handle = GAME.SpawnObject(m.GetChipModelFromAmount(betAmount), tableBetPositions[betIndex].coords, false)
        }
    end, betIndex, betAmount)
end

local function startEnterScene()
    ClearPedTasksImmediately(CPlayer().Ped)
    m.StartPlayerAnimBasedOnChair(currentTableEntity, m.sharedPlayerDict, 'sit_enter_left', currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.8)
    m.StartPlayerAnimBasedOnChair(currentTableEntity, m.sharedPlayerDict, 'idle_a', currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
end

local function loadTableBetPositions()
    for columnIndex = 0, 11 do
        for rowIndex = 0, 2 do
            tableBetPositions[#tableBetPositions + 1] = {
                name = ('%d_%d'):format(rowIndex, columnIndex),
                coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, (0.081 * columnIndex) - 0.057, (0.167 * rowIndex) - 0.192, TABLE_Z_OFFSET),
                objectModel = `vw_prop_vw_marker_02a`
            }
        end
    end

    tableBetPositions[m.RouletteSpecialBetIndexes.ZERO] = {
        name = 'Zero',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, -0.137, -0.148, TABLE_Z_OFFSET),
        objectModel = `vw_prop_vw_marker_01a`,
        zone = 1
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.DOUBLE_ZERO] = {
        name = 'Double Zero',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, -0.137, 0.104, TABLE_Z_OFFSET),
        objectModel = `vw_prop_vw_marker_01a`,
        zone = 1
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.RED] = {
        name = 'Rouge',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.3, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.RED,
        zone = 2
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.BLACK] = {
        name = 'Noir',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.5, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.BLACK,
        zone = 2
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.EVEN] = {
        name = 'Even',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.15, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.EVEN,
        zone = 1
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.ODD] = {
        name = 'ODD',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.65, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.ODD,
        zone = 3
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.ONE_TO_18] = {
        name = '1 to 18',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, -0.02, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.ONE_TO_18,
        zone = 1
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.NINETEEN_TO_36] = {
        name = '19 to 36',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.78, -0.4, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.NINETEEN_TO_36,
        zone = 3
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.FIRST_12] = {
        name = '1st 12',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.05, -0.3, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.FIRST_12,
        zone = 1
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.SECOND_12] = {
        name = '2nd 12',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.4, -0.3, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.SECOND_12,
        zone = 2
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.THIRD_12] = {
        name = '3rd 12',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.75, -0.3, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.THIRD_12,
        zone = 3
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.FIRST_TWO_TO_1] = {
        name = '2 to 1',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.91, -0.15, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.FIRST_TWO_TO_1,
        zone = 3
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.SECOND_TWO_TO_1] = {
        name = '2 to 1',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.91, 0.0, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.SECOND_TWO_TO_1,
        zone = 3
    }

    tableBetPositions[m.RouletteSpecialBetIndexes.THIRD_TWO_TO_1] = {
        name = '2 to 1',
        coords = GetOffsetFromEntityInWorldCoords(currentTableEntity, 0.91, 0.15, TABLE_Z_OFFSET),
        additionalNumbers = m.RouletteAdditionalNumbers.THIRD_TWO_TO_1,
        zone = 3
    }
end

local function loadMarkerModels()
    freeMarkerModels[1] = GAME.RequestModel(`vw_prop_vw_marker_01a`)
    freeMarkerModels[2] = GAME.RequestModel(`vw_prop_vw_marker_02a`)
end

local function getCurrentDealerHandle()
    if not currentCasinoId then
        return -1
    end

    local casino = m.GetCasino(currentCasinoId)
    if not casino then
        return -1
    end

    local table = casino.rouletteTables[currentTableIndex]
    if not table or not table.pedStreamableEntity then
        return -1
    end

    return table.pedStreamableEntity:GetHandle()
end

local function updateBetAmount(amount)
    betAmount = amount
    betBar:Caption(betAmount)
end

local function openBetInputBox()
    local inputBox = SEED.Classes.InputBox(i18n('casino_bet_amount'), { type = 'number' })
    canAct = false

    inputBox:on('confirmed', function(result)
        inputBox:Close()
        canAct = true

        if result <= 0 or result == betAmount then
            return
        end

        updateBetAmount(result)
    end)

    inputBox:on('cancelled', function()
        canAct = true
    end)
end

local function draw()
    m:Thread(function()
        drawInstructionalButtons = true

        instructionalButtonsMgr = rageMenu.InstructionalButton.New()

        refreshInstructionalButtons()
        instructionalButtonsMgr:Visible(true)

        local drawBars = m.SetupBars(rouletteSpinTimer)

        betBar = GAME.TextTimerBar(i18n('casino_bet_amount'), betAmount)
        totalBetBar = GAME.TextTimerBar(i18n('casino_current_bet'), 0)

        while drawInstructionalButtons do
            instructionalButtonsMgr:Draw()

            if IsControlJustReleased(0, m.ChangeCameraControl) then
                changeCamera()
            end

            if canAct then
                if IsControlJustReleased(0, m.LeaveControl) and areBetsEmpty() then
                    leaveRouletteTable()
                elseif IsControlJustReleased(0, m.ChangeBetControl) then
                    openBetInputBox()
                elseif IsControlJustReleased(0, m.RouletteBetControl) then
                    if currentBetIndex ~= nil then
                        placeBet(currentBetIndex)
                    end
                end

                if handleBetDetection then
                    detectBet()
                end

                betBar:Draw(34.0)
                totalBetBar:Draw(44.0)
            end

            drawBars(rouletteSpinTimer)

            if (rouletteSpinTimer - GetGameTimer() < 1000) and canAct then
                canAct = false
                resetBet()
                refreshInstructionalButtons()
            end

            GAME.DisableAllAddonControlActions()

            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
        instructionalButtonsMgr = nil
    end)
end

local function getRouletteWheelCoords(tableEntity)
    local freeModel = GAME.RequestModel(GetEntityModel(tableEntity))
    local boneIndex = GetEntityBoneIndexByName(tableEntity, 'Roulette_Wheel')
    if boneIndex == -1 then
        IO.Warn(('getRouletteWheelCoords: boneIndex == -1 -> tableEntity exists: %s -> model loaded: %s'):format(DoesEntityExist(tableEntity), HasModelLoaded(GetEntityModel(tableEntity))))
    end

    local boneCoords = GetWorldPositionOfEntityBone(tableEntity, boneIndex)
    freeModel()

    return boneCoords
end

local function resetBallCoords(ballObject, tableObject)
    local rouletteWheelCoords = getRouletteWheelCoords(tableObject)

    IO.Debug('Reset ball object', rouletteWheelCoords)
    SetEntityCoords(ballObject, rouletteWheelCoords.x, rouletteWheelCoords.y, rouletteWheelCoords.z)
    SetEntityHeading(ballObject, GetEntityHeading(tableObject) + 90.0)
end

local function playRoulette(casinoId, tableIndex, tableEntity)
    if tableEntity == -1 then
        GAME.Notification(i18n('generic_error'))
        return
    end

    isPlaying = true

    m:TriggerServerCallback('joinRouletteTable', function(errorCode, chairIndex, timeSinceStart)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            isPlaying = false
            return
        end

        IO.Debug('timeSinceStart', timeSinceStart)

        currentCasinoId = casinoId
        currentTableEntity = tableEntity
        currentTableIndex = tableIndex
        currentChairIndex = chairIndex
        rouletteSpinTimer = (GetGameTimer() - timeSinceStart) + CFG.RouletteTimeBeforeSpin

        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        m.PlayDealerSpeech(getCurrentDealerHandle(), 'MINIGAME_DEALER_GREET')

        freeGeneralAudioBank = m.RequestAudioBank()
        startEnterScene()
        createTableCam()
        loadTableBetPositions()
        loadMarkerModels()
        draw()
    end, casinoId, tableIndex)
end

local function getDealerPedDict(dealerPed)
    return m.IsDealerMale(dealerPed) and 'anim_casino_b@amb@casino@games@roulette@dealer' or 'anim_casino_b@amb@casino@games@roulette@dealer_female'
end

local function getExitSpeechFromExitNumber(exitNumber)
    local numberIndex = exitNumber - 1

    if numberIndex == 37 then
        return 'MINIGAME_ROULETTE_BALL_00'
    end

    return 'MINIGAME_ROULETTE_BALL_' .. numberIndex
end

local function destroyTableCam()
    if tableCam == nil then return end

    SetCamActive(tableCam, false)
    GAME.DestroyCam(tableCam)
    RenderScriptCams(false, false, 0, false, false)

    tableCam = nil
end

local function getRouletteTableObject(rouletteTable)
    if rouletteTable.streamableEntity then
        return rouletteTable.streamableEntity:GetHandle()
    end

    local closestObject = GetClosestObjectOfType(rouletteTable.coords.x, rouletteTable.coords.y, rouletteTable.coords.z, 4.0, rouletteTable.model, false)
    if closestObject == 0 then
        return -1
    end

    return closestObject
end

local function createTableBallObject(rouletteTable)
    rouletteTable.ballStreamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, `vw_prop_roulette_ball`, rouletteTable.coords)
    rouletteTable.ballStreamableEntity:on('streamedIn', function(objectHandle)
        local tableHandle = getRouletteTableObject(rouletteTable)

        resetBallCoords(objectHandle, tableHandle)
        SetEntityVisible(objectHandle, false)
    end)
end

local function checkWinForCurrentBets(exitNumber)
    for betIndex in pairs(currentBets) do
        if m.IsBetValidForExitNumber(betIndex, exitNumber) then
            return true
        end
    end

    return false
end

m:On('rouletteTableStateUpdated', function(casinoId, tableIndex, state, data)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local rouletteTable = casino.rouletteTables[tableIndex]
    if not rouletteTable then return end

    local isInThisLobby = (currentCasinoId and currentCasinoId == casinoId and currentTableIndex == tableIndex)

    IO.Debug('rouletteStateUpdated', state)

    local dealerPed = rouletteTable.pedStreamableEntity:GetHandle()
    local tableObject = getRouletteTableObject(rouletteTable)
    local ballObject = rouletteTable.ballStreamableEntity and rouletteTable.ballStreamableEntity:GetHandle() or -1

    if state == m.RouletteTableStates.IDLE then
        if isInThisLobby then
            rouletteSpinTimer = GetGameTimer() + CFG.RouletteTimeBeforeSpin
            canAct = true
            table.wipe(currentBets)
            updateTotalBetBar()
            handleBetDetection = true
            refreshInstructionalButtons()
            createTableCam()
        end

        rouletteTable.ballStreamableEntity:Delete()
        rouletteTable.ballStreamableEntity = nil

        createTableBallObject(rouletteTable)
        rouletteTable.ballStreamableEntity:Spawn()
    end

    if state == m.RouletteTableStates.NO_MORE_BETS and dealerPed ~= -1 then
        m.PlayDealerSpeech(dealerPed, 'MINIGAME_DEALER_CLOSED_BETS')
        m.StartDealerAnim(dealerPed, getDealerPedDict(dealerPed), 'no_more_bets', rageE.AF.HOLD_LAST_FRAME)
    end

    if state == m.RouletteTableStates.SPINNING and dealerPed ~= -1 then
        if ballObject == -1 then
            IO.Debug('Ignore wheel spinning because ballObject does not exist yet')
            return
        end

        local rouletteTableDict = 'anim_casino_b@amb@casino@games@roulette@table'
        local freeRouletteTableDict = m.RequestAnimDict(rouletteTableDict)

        local freeAudioBank = m.RequestAudioBank()

        destroyTableCam()

        local dict = getDealerPedDict(dealerPed)
        m.StartDealerAnim(dealerPed, dict, 'spin_wheel', rageE.AF.HOLD_LAST_FRAME, function()
            m.StartDealerAnim(dealerPed, dict, DEALER_IDLE_ANIM, rageE.AF.LOOPING)
        end)

        PlayEntityAnim(ballObject, 'intro_ball', rouletteTableDict, 1000.0, false, false, true, 0, 136704)
        ForceEntityAiAndAnimationUpdate(ballObject)

        PlayEntityAnim(tableObject, 'intro_wheel', rouletteTableDict, 1000.0, false, false, true, 0, 136704)
        ForceEntityAiAndAnimationUpdate(tableObject)

        while not HasAnimEventFired(ballObject, `SHOW_BALL`) do
            Wait(0)
            IO.Debug('Waiting for SHOW_BALL event ...')
        end

        SetEntityVisible(ballObject, true)

        while GetEntityAnimCurrentTime(ballObject, rouletteTableDict, 'intro_ball') < 0.35 do
            Wait(0)
        end

        local ballLoopSoundId = GetSoundId()
        PlaySoundFromEntity(ballLoopSoundId, 'DLC_VW_ROULETTE_BALL_LOOP', tableObject, 'dlc_vw_table_games_sounds', false, 20)

        while IsEntityPlayingAnim(ballObject, rouletteTableDict, 'intro_ball', 3) do
            Wait(0)
        end

        if isInThisLobby then
            m:Thread(function()
                local introAnimName, loopAnimName = nil, nil

                if not areBetsEmpty() then
                    introAnimName = ('ready_up_high_bet_intro_seat%d'):format(currentChairIndex)
                    loopAnimName = ('ready_up_high_bet_loop_seat%d'):format(currentChairIndex)
                else
                    introAnimName = ('ready_up_no_bet_intro_seat%d'):format(currentChairIndex)
                    loopAnimName = ('ready_up_no_bet_loop_seat%d'):format(currentChairIndex)
                end

                m.StartPlayerAnimBasedOnChair(currentTableEntity, 'anim_casino_b@amb@casino@games@roulette@player', introAnimName, currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
                m.StartPlayerAnimBasedOnChair(currentTableEntity, 'anim_casino_b@amb@casino@games@roulette@player', loopAnimName, currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
            end)
        end

        resetBallCoords(ballObject, tableObject)

        PlayEntityAnim(ballObject, 'loop_ball', rouletteTableDict, 1000.0, false, false, false, 0, 136704)
        ForceEntityAiAndAnimationUpdate(ballObject)

        PlayEntityAnim(tableObject, 'loop_wheel', rouletteTableDict, 1000.0, true, true, false, 0, 136704)
        ForceEntityAiAndAnimationUpdate(tableObject)

        while not IsEntityPlayingAnim(ballObject, rouletteTableDict, 'loop_ball', 3) do
            Wait(0)
        end

        while IsEntityPlayingAnim(ballObject, rouletteTableDict, 'loop_ball', 3) do
            Wait(0)
            IO.Debug('Waiting for loop_ball to stop')
        end

        StopSound(ballLoopSoundId)
        ReleaseSoundId(ballLoopSoundId)

        resetBallCoords(ballObject, tableObject)

        local wheelNumber = WHEEL_NUMBERS_TO_WHEEL_INDEXES[data.exitNumber - 1]

        local exitSoundId = GetSoundId()
        PlaySoundFromEntity(exitSoundId, ('dlc_vw_roulette_exit_%d'):format(wheelNumber), tableObject, 'dlc_vw_table_games_roulette_exit_sounds', false, 20)

        PlayEntityAnim(tableObject, ('exit_%d_wheel'):format(wheelNumber), rouletteTableDict, 1000.0, false, true, false, 0, 136704)
        ForceEntityAiAndAnimationUpdate(tableObject)

        local exitBallAnim = ('exit_%d_ball'):format(wheelNumber)
        PlayEntityAnim(ballObject, exitBallAnim, rouletteTableDict, 1000.0, false, true, false, 0, 136704)
        ForceEntityAiAndAnimationUpdate(ballObject)

        while GetEntityAnimCurrentTime(ballObject, rouletteTableDict, exitBallAnim) < 0.8 do
            IO.Debug('Waiting for ball to stop ...')
            Wait(0)
        end

        StopSound(exitSoundId)
        ReleaseSoundId(exitSoundId)

        m.PlayDealerSpeech(dealerPed, getExitSpeechFromExitNumber(data.exitNumber))

        if isInThisLobby then
            local animName = nil

            if not areBetsEmpty() then
                local isWin = checkWinForCurrentBets(data.exitNumber)
                animName = isWin and ('reaction_great_var01_seat%d'):format(currentChairIndex) or ('reaction_bad_var01_seat%d'):format(currentChairIndex)
            else
                animName = ('reaction_no_bet_var01_seat%d'):format(currentChairIndex)
            end

            m.StartPlayerAnimBasedOnChair(currentTableEntity, 'anim_casino_b@amb@casino@games@roulette@player', animName, currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 1.0)
            m.StartPlayerAnimBasedOnChair(currentTableEntity, m.sharedPlayerDict, 'idle_a', currentChairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
        end

        freeRouletteTableDict()
        freeAudioBank()
    end

    local function waitAndDeleteZoneObjects(event, zone)
        while not HasAnimEventFired(dealerPed, event) do
            Wait(0)
        end

        for _, chipObject in pairs(chipsObjects) do
            if chipObject.zone == zone then
                GAME.DeleteEntity(chipObject.handle)
            end
        end
    end

    if state == m.RouletteTableStates.CLEAR_CHIPS then
        local dict = getDealerPedDict(dealerPed)
        local freeDealerPedDict = m.RequestAnimDict(dict)

        GAME.StartPedSequenceTask(dealerPed, function(sequenceId)
            TaskPlayAnim(sequenceId, dict, 'clear_chips_intro', 8.0, -8.0, -1, rageE.AF.DEFAULT)
            TaskPlayAnim(sequenceId, dict, 'clear_chips_zone1', 8.0, -8.0, -1, rageE.AF.DEFAULT)
            TaskPlayAnim(sequenceId, dict, 'clear_chips_zone2', 8.0, -8.0, -1, rageE.AF.DEFAULT)
            TaskPlayAnim(sequenceId, dict, 'clear_chips_zone3', 8.0, -8.0, -1, rageE.AF.DEFAULT)
            TaskPlayAnim(sequenceId, dict, 'clear_chips_outro', 8.0, -8.0, -1, rageE.AF.DEFAULT)
            TaskPlayAnim(sequenceId, dict, DEALER_IDLE_ANIM, 8.0, -8.0, -1, rageE.AF.LOOPING)
        end)

        if isInThisLobby and Utils.Table.Length(chipsObjects) > 0 then
            waitAndDeleteZoneObjects(`CLEAR_CHIPS_ZONE_ONE`, 1)
            waitAndDeleteZoneObjects(`CLEAR_CHIPS_ZONE_TWO`, 2)
            waitAndDeleteZoneObjects(`CLEAR_CHIPS_ZONE_THREE`, 3)

            table.wipe(chipsObjects)
        end

        freeDealerPedDict()
    end
end)

local function deleteHoverObjects()
    for i = 1, #hoverObjects do
        GAME.DeleteEntity(hoverObjects[i])
    end

    table.wipe(hoverObjects)
end

m:On('leavingRouletteTable', function()
    deleteHoverObjects()

    drawInstructionalButtons = false
    currentCasinoId = nil
    currentTableIndex = nil
    currentChairIndex = nil
    rouletteSpinTimer = nil

    table.wipe(tableBetPositions)

    destroyCameras()
    m.PlayDealerSpeech(getCurrentDealerHandle(), 'MINIGAME_DEALER_LEAVE_NEUTRAL_GAME')
end)

m:On('rouletteTableLeft', function()
    canAct = true
    isPlaying = false
    currentTableEntity = nil

    freeMarkerModels[1]()
    freeMarkerModels[2]()
    table.wipe(freeMarkerModels)

    freeGeneralAudioBank()
    freeGeneralAudioBank = nil

    m:EmitServer('leftLobbyTable')
end)

SEED.On('playerDied', function()
    if not isPlaying then
        return
    end

    m:Emit('leavingRouletteTable')
    m:Emit('rouletteTableLeft')
end)

function m.SpawnRouletteTable(casino, i)
    local rouletteTable = casino.rouletteTables[i]

    rouletteTable.netEvent = netEventMod.NetEvent(('casino_%s:roulette_%d'):format(casino.id, i), rouletteTable.coords, m.RouletteTableStates.IDLE, {}, 100.0)

    rouletteTable.netEvent:on('stateUpdated', function(state, data)
        m:Emit('rouletteTableStateUpdated', casino.id, i, state, data)
    end)

    rouletteTable.netEvent:on('unsubscribed', function()
        deleteHoverObjects()

        for _, objectData in pairs(chipsObjects) do
            GAME.DeleteEntity(objectData.handle)
        end

        table.wipe(chipsObjects)
    end)

    if rouletteTable.spawn then
        local coords = rouletteTable.coords
        rouletteTable.streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, rouletteTable.model, vector4(coords.x, coords.y, coords.z, rouletteTable.heading or 0.0))
        rouletteTable.streamableEntity:on('streamedIn', function(objectHandle)
            local placed = PlaceObjectOnGroundProperly(objectHandle)
            FreezeEntityPosition(objectHandle, true)

            if not placed then
                m.PlaceTableOnceFloorLoaded(objectHandle, coords, function()
                    return PlaceObjectOnGroundProperly(objectHandle)
                end)
            end
        end)
    end

    rouletteTable.pedStreamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Ped, rouletteTable.pedModel, rouletteTable.coords)
    rouletteTable.pedStreamableEntity:on('streamedIn', function(pedHandle)
        SetEntityVisible(pedHandle, false)

        local rouletteTableObject = getRouletteTableObject(rouletteTable)
        if rouletteTableObject == -1 then
            local started = GetGameTimer()

            while rouletteTableObject == -1 do
                rouletteTableObject = getRouletteTableObject(rouletteTable)

                if (GetGameTimer() - started) > 10000 then
                    IO.Warn('Cannot find closestTable', rouletteTable.coords, rouletteTable.model)
                    return
                end

                Wait(0)
            end
        end

        IO.Debug('Got rouletteTableObject', rouletteTableObject)
        createTableBallObject(rouletteTable)

        local tableCoords = GetEntityCoords(rouletteTableObject)
        local tableHeading = GetEntityHeading(rouletteTableObject)
        local dict = getDealerPedDict(pedHandle)

        local freeDealerDict = m.RequestAnimDict(dict)
        local coords = GetAnimInitialOffsetPosition(dict, 'spin_wheel', tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 0.01, 2)
        freeDealerDict()

        SetEntityCoordsNoOffset(pedHandle, coords.x, coords.y, coords.z)
        SetEntityHeading(pedHandle, (tableHeading + 180.0) % 360.0)
        m.SetupDealer(pedHandle, rouletteTable.pedVariation, true)
        SetEntityVisible(pedHandle, true)

        m.StartDealerAnim(pedHandle, getDealerPedDict(pedHandle), DEALER_IDLE_ANIM, rageE.AF.LOOPING)

        rouletteTable.pedTarget = target.Entity(pedHandle, { distance = 3.0, mode = 'prompt' })
        rouletteTable.pedTarget:AddOption(PLAY_ROULETTE_LABEL, 'dices')
            :on('select', function()
                if isPlaying then return end

                local tableEntity = getRouletteTableObject(rouletteTable)
                playRoulette(casino.id, i, tableEntity)
            end)
            :UnlockWhen(function()
                return not isPlaying, i18n('already_in_progress')
            end)
    end)

    rouletteTable.pedStreamableEntity:on('streamedOut', function()
        if rouletteTable.pedTarget then
            rouletteTable.pedTarget:Destroy()
            rouletteTable.pedTarget = nil
        end
    end)
end

function m.DestroyRouletteTable(casino, i)
    local rouletteTable = casino.rouletteTables[i]
    if not rouletteTable then
        return
    end

    if isPlaying and currentCasinoId == casino.id and currentTableIndex == i then
        m:Emit('leavingRouletteTable')
        m:Emit('rouletteTableLeft')
    end

    if rouletteTable.streamableEntity then
        rouletteTable.streamableEntity:Delete()
        rouletteTable.streamableEntity = nil
    end

    if rouletteTable.pedStreamableEntity then
        rouletteTable.pedStreamableEntity:Delete()
        rouletteTable.pedStreamableEntity = nil
    end

    if rouletteTable.ballStreamableEntity then
        rouletteTable.ballStreamableEntity:Delete()
        rouletteTable.ballStreamableEntity = nil
    end

    rouletteTable.netEvent = nil
end
