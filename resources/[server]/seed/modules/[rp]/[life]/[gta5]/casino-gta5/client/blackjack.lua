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

local entityStreamer = Modules.Get('entity-streamer')

local netEvent = Modules.Get('net-event')

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local PLAY_BLACKJACK_LABEL <const> = i18n('casino_play_blackjack')
local PLAYER_BLACKJACK_DICT <const> = 'anim_casino_b@amb@casino@games@blackjack@player'
local DEALER_BLACKJACK_DICT <const> = 'anim_casino_b@amb@casino@games@blackjack@dealer'
local GIVE_CARD_PHASE_TO_WAIT_FOR <const> = 0.6

local TABLE_MODELS <const> = {
    `vw_prop_casino_blckjack_01b`,
    `vw_prop_casino_blckjack_01`
}

local CHIP_OFFSETS_PER_CHAIR_INDEX <const> = {
    [1] = vector3(-0.685925, 0.173275, 0.95),
    [2] = vector3(-0.279425, -0.2238, 0.95),
    [3] = vector3(0.2827, -0.227825, 0.95),
    [4] = vector3(0.6931, 0.1952, 0.95)
}

local CHIP_DOUBLE_DOWN_OFFSETS_PER_CHAIR_INDEX <const> = {
    [1] = vector3(-0.6568, 0.092525, 0.95),
    [2] = vector3(-0.200775, -0.25855, 0.95),
    [3] = vector3(0.3605, -0.1898, 0.95),
    [4] = vector3(0.724925, 0.26955, 0.95)
}

local CHIP_SPLIT_OFFSETS_PER_CHAIR_INDEX <const> = {
    [1] = vector3(-0.612875, 0.033025, 0.95),
    [2] = vector3(-0.125775, -0.26815, 0.95),
    [3] = vector3(0.4309, -0.16365, 0.95),
    [4] = vector3(0.7374, 0.349625, 0.95)
}

local CHIP_SECOND_HAND_DOUBLE_DOWN_OFFSETS_PER_CHAIR_INDEX <const> = {
    [1] = vector3(-0.58465, -0.0374, 0.95),
    [2] = vector3(-0.05615, -0.29435, 0.95),
    [3] = vector3(0.49275, -0.111575, 0.95),
    [4] = vector3(0.76415, 0.419225, 0.95)
}

local MACHINE_CARD_COORDS_OFFSET <const> = vector3(0.526, 0.571, 0.963)
local MACHINE_CARD_ROT_OFFSET <const> = vec3(0.0, 164.52, 11.5)

local isPlaying = false
local currentLobby = {}
local canAct = true
local drawStuff = false
local instructionalButtonsMgr = nil
local chipObjects, dealersCardsObjects, playersCardsObjects = {}, {}, {}
local dealerCam = nil
local playersCardsIndexes, dealersCardsIndexes = {}, {}
local playersBets = {}
local playersTrackingPoints, dealerTrackingPoint = {}, nil

local function getTableKey(casinoId, tableIndex)
    return ('%s:%d'):format(casinoId, tableIndex)
end

local function getDealerCardOffset(offsetIndex)
    if offsetIndex == 1 then
        return vec3(0.0356, 0.2105, 0.94885)
    elseif offsetIndex == 2 then
        return vec3(-0.0436, 0.21205, 0.948875)
    elseif offsetIndex == 3 then
        return vec3(-0.0636, 0.213825, 0.9496)
    elseif offsetIndex == 4 then
        return vec3(-0.0806, 0.2137, 0.950225)
    elseif offsetIndex == 5 then
        return vec3(-0.1006, 0.21125, 0.950875)
    elseif offsetIndex == 6 then
        return vec3(-0.1256, 0.21505, 0.951875)
    elseif offsetIndex == 7 then
        return vec3(-0.1416, 0.21305, 0.953)
    elseif offsetIndex == 8 then
        return vec3(-0.1656, 0.21205, 0.954025)
    elseif offsetIndex == 9 then
        return vec3(-0.1836, 0.21255, 0.95495)
    elseif offsetIndex == 10 then
        return vec3(-0.2076, 0.21105, 0.956025)
    elseif offsetIndex == 11 then
        return vec3(-0.2246, 0.21305, 0.957)
    end

    return vec3(0.0, 0.0, 0.0)
end

local function getDealerCardRotOffset(offsetIndex, hideCard)
    local offset = vec3(0.0, 0.0, 0.0)

    if offsetIndex == 1 then
        offset = vec3(0.0, 0.0, 178.92)
    elseif offsetIndex == 2 then
        offset = vec3(0.0, 0.0, -180.0)
    elseif offsetIndex == 3 then
        offset = vec3(0.0, 0.0, -178.92)
    elseif offsetIndex == 4 then
        offset = vec3(0.0, 0.0, -177.12)
    elseif offsetIndex == 5 then
        offset = vec3(0.0, 0.0, 180.0)
    elseif offsetIndex == 6 then
        offset = vec3(0.0, 0.0, 178.56)
    elseif offsetIndex == 7 then
        offset = vec3(0.0, 0.0, 180.0)
    elseif offsetIndex == 8 then
        offset = vec3(0.0, 0.0, 178.2)
    elseif offsetIndex == 9 then
        offset = vec3(0.0, 0.0, -177.12)
    elseif offsetIndex == 10 then
        offset = vec3(0.0, 0.0, 180.0)
    elseif offsetIndex == 11 then
        offset = vec3(0.0, 0.0, 178.56)
    end

    if hideCard then
        offset += vec3(180.0, 0.0, 0.0)
    end

    return offset
end

local function getCardTableOffset(offsetIndex, chairIndex, isSecondHand)
    if chairIndex == 1 then
        if offsetIndex == 1 then
            return not isSecondHand and vec3(-0.5765, 0.2229, 0.9482) or vec3(-0.5205, 0.1122, 0.9478)
        elseif offsetIndex == 2 then
            return not isSecondHand and vec3(-0.558925, 0.2197, 0.949175) or vec3(-0.503175, 0.108525, 0.94865)
        elseif offsetIndex == 3 then
            return not isSecondHand and vec3(-0.5425, 0.213025, 0.9499) or vec3(-0.485125, 0.10475, 0.949175)
        elseif offsetIndex == 4 then
            return not isSecondHand and vec3(-0.525925, 0.21105, 0.95095) or vec3(-0.468275, 0.099175, 0.94995)
        elseif offsetIndex == 5 then
            return not isSecondHand and vec3(-0.509475, 0.20535, 0.9519) or vec3(-0.45155, 0.09435, 0.95085)
        elseif offsetIndex == 6 then
            return not isSecondHand and vec3(-0.491775, 0.204075, 0.952825) or vec3(-0.434475, 0.089725, 0.95145)
        elseif offsetIndex == 7 then
            return not isSecondHand and vec3(-0.4752, 0.197525, 0.9543) or vec3(-0.415875, 0.0846, 0.9523)
        end
    elseif chairIndex == 2 then
        if offsetIndex == 1 then
            return not isSecondHand and vec3(-0.2359, -0.1091, 0.9483) or vec3(-0.116, -0.1501, 0.947875)
        elseif offsetIndex == 2 then
            return not isSecondHand and vec3(-0.221025, -0.100675, 0.949) or vec3(-0.102725, -0.13795, 0.948525)
        elseif offsetIndex == 3 then
            return not isSecondHand and vec3(-0.20625, -0.092875, 0.949725) or vec3(-0.08975, -0.12665, 0.949175)
        elseif offsetIndex == 4 then
            return not isSecondHand and vec3(-0.193225, -0.07985, 0.950325) or vec3(-0.075025, -0.1159, 0.949875)
        elseif offsetIndex == 5 then
            return not isSecondHand and vec3(-0.1776, -0.072, 0.951025) or vec3(-0.0614, -0.104775, 0.9507)
        elseif offsetIndex == 6 then
            return not isSecondHand and vec3(-0.165, -0.060025, 0.951825) or vec3(-0.046275, -0.095025, 0.9516)
        elseif offsetIndex == 7 then
            return not isSecondHand and vec3(-0.14895, -0.05155, 0.95255) or vec3(-0.031425, -0.0846, 0.952675)
        end
    elseif chairIndex == 3 then
        if offsetIndex == 1 then
            return not isSecondHand and vec3(0.2325, -0.1082, 0.94805) or vec3(0.3431, -0.0527, 0.94855)
        elseif offsetIndex == 2 then
            return not isSecondHand and vec3(0.23645, -0.0918, 0.949) or vec3(0.348575, -0.0348, 0.949425)
        elseif offsetIndex == 3 then
            return not isSecondHand and vec3(0.2401, -0.074475, 0.950225) or vec3(0.35465, -0.018825, 0.9502)
        elseif offsetIndex == 4 then
            return not isSecondHand and vec3(0.244625, -0.057675, 0.951125) or vec3(0.3581, -0.001625, 0.95115)
        elseif offsetIndex == 5 then
            return not isSecondHand and vec3(0.249675, -0.041475, 0.95205) or vec3(0.36515, 0.015275, 0.952075)
        elseif offsetIndex == 6 then
            return not isSecondHand and vec3(0.257575, -0.0256, 0.9532) or vec3(0.368525, 0.032475, 0.95335)
        elseif offsetIndex == 7 then
            return not isSecondHand and vec3(0.2601, -0.008175, 0.954375) or vec3(0.373275, 0.0506, 0.9543)
        end
    elseif chairIndex == 4 then
        if offsetIndex == 1 then
            return not isSecondHand and vec3(0.5737, 0.2376, 0.948025) or vec3(0.6083, 0.3523, 0.94795)
        elseif offsetIndex == 2 then
            return not isSecondHand and vec3(0.562975, 0.2523, 0.94875) or vec3(0.598475, 0.366475, 0.948925)
        elseif offsetIndex == 3 then
            return not isSecondHand and vec3(0.553875, 0.266325, 0.94955) or vec3(0.589525, 0.3807, 0.94975)
        elseif offsetIndex == 4 then
            return not isSecondHand and vec3(0.5459, 0.282075, 0.9501) or vec3(0.58045, 0.39435, 0.950375)
        elseif offsetIndex == 5 then
            return not isSecondHand and vec3(0.536125, 0.29645, 0.95085) or vec3(0.571975, 0.4092, 0.951075)
        elseif offsetIndex == 6 then
            return not isSecondHand and vec3(0.524975, 0.30975, 0.9516) or vec3(0.5614, 0.4237, 0.951775)
        elseif offsetIndex == 7 then
            return not isSecondHand and vec3(0.515775, 0.325325, 0.95235) or vec3(0.554325, 0.4402, 0.952525)
        end
    end

    return vec3(0.0, 0.0, 0.0)
end

local function getCardTableRotOffset(offsetIndex, chairIndex, isSecondHand, isHorizontal)
    local offset = vec3(0.0, 0.0, 0.0)

    if chairIndex == 1 then
        if offsetIndex == 1 then
            offset = isSecondHand and vec3(0.0, 0.0, -67.03) or vec3(0.0, 0.0, -67.03)
        elseif offsetIndex == 2 then
            offset = isSecondHand and vec3(0.0, 0.0, -67.6) or vec3(0.0, 0.0, -69.12)
        elseif offsetIndex == 3 then
            offset = isSecondHand and vec3(0.0, 0.0, -69.4) or vec3(0.0, 0.0, -64.44)
        elseif offsetIndex == 4 then
            offset = isSecondHand and vec3(0.0, 0.0, -69.04) or vec3(0.0, 0.0, -67.68)
        elseif offsetIndex == 5 then
            offset = isSecondHand and vec3(0.0, 0.0, -68.68) or vec3(0.0, 0.0, -63.72)
        elseif offsetIndex == 6 then
            offset = isSecondHand and vec3(0.0, 0.0, -66.16) or vec3(0.0, 0.0, -68.4)
        elseif offsetIndex == 7 then
            offset = isSecondHand and vec3(0.0, 0.0, -63.28) or vec3(0.0, 0.0, -64.44)
        end
    elseif chairIndex == 2 then
        if offsetIndex == 1 then
            offset = isSecondHand and vec3(0.0, 0.0, -14.04) or vec3(0.0, 0.0, -21.43)
        elseif offsetIndex == 2 then
            offset = isSecondHand and vec3(0.0, 0.0, -15.48) or vec3(0.0, 0.0, -20.16)
        elseif offsetIndex == 3 then
            offset = isSecondHand and vec3(0.0, 0.0, -16.56) or vec3(0.0, 0.0, -16.92)
        elseif offsetIndex == 4 then
            offset = isSecondHand and vec3(0.0, 0.0, -15.84) or vec3(0.0, 0.0, -23.4)
        elseif offsetIndex == 5 then
            offset = isSecondHand and vec3(0.0, 0.0, -16.92) or vec3(0.0, 0.0, -21.24)
        elseif offsetIndex == 6 then
            offset = isSecondHand and vec3(0.0, 0.0, -14.4) or vec3(0.0, 0.0, -23.76)
        elseif offsetIndex == 7 then
            offset = isSecondHand and vec3(0.0, 0.0, -14.28) or vec3(0.0, 0.0, -19.44)
        end
    elseif chairIndex == 3 then
        if offsetIndex == 1 then
            offset = isSecondHand and vec3(0.0, 0.0, 22.11) or vec3(0.0, 0.0, 22.11)
        elseif offsetIndex == 2 then
            offset = isSecondHand and vec3(0.0, 0.0, 22) or vec3(0.0, 0.0, 22.32)
        elseif offsetIndex == 3 then
            offset = isSecondHand and vec3(0.0, 0.0, 24.44) or vec3(0.0, 0.0, 20.8)
        elseif offsetIndex == 4 then
            offset = isSecondHand and vec3(0.0, 0.0, 21.08) or vec3(0.0, 0.0, 19.8)
        elseif offsetIndex == 5 then
            offset = isSecondHand and vec3(0.0, 0.0, 25.96) or vec3(0.0, 0.0, 19.44)
        elseif offsetIndex == 6 then
            offset = isSecondHand and vec3(0.0, 0.0, 26.16) or vec3(0.0, 0.0, 26.28)
        elseif offsetIndex == 7 then
            offset = isSecondHand and vec3(0.0, 0.0, 28.76) or vec3(0.0, 0.0, 22.68)
        end
    elseif chairIndex == 4 then
        if offsetIndex == 1 then
            offset = isSecondHand and vec3(0.0, 0.0, 68.57) or vec3(0.0, 0.0, 69.12)
        elseif offsetIndex == 2 then
            offset = isSecondHand and vec3(0.0, 0.0, 67.52) or vec3(0.0, 0.0, 67.8)
        elseif offsetIndex == 3 then
            offset = isSecondHand and vec3(0.0, 0.0, 67.76) or vec3(0.0, 0.0, 66.6)
        elseif offsetIndex == 4 then
            offset = isSecondHand and vec3(0.0, 0.0, 67.04) or vec3(0.0, 0.0, 70.44)
        elseif offsetIndex == 5 then
            offset = isSecondHand and vec3(0.0, 0.0, 68.84) or vec3(0.0, 0.0, 70.84)
        elseif offsetIndex == 6 then
            offset = isSecondHand and vec3(0.0, 0.0, 65.96) or vec3(0.0, 0.0, 67.88)
        elseif offsetIndex == 7 then
            offset = isSecondHand and vec3(0.0, 0.0, 67.76) or vec3(f, 0.0, 69.56)
        end
    end

    if isHorizontal then
        offset += vec3(0.0, 0.0, 90.0)
    end

    return offset
end

local function getCurrentDealerHandle()
    if not currentLobby then
        return -1
    end

    local casino = m.GetCasino(currentLobby.casinoId)
    if not casino then
        return -1
    end

    local table = casino.blackjackTables[currentLobby.tableIndex]
    if not table or not table.pedStreamableEntity then
        return -1
    end

    return table.pedStreamableEntity:GetHandle()
end

local function startPlayerIdleAnim()
    m.StartPlayerAnimBasedOnChair(currentLobby.tableEntity, m.sharedPlayerDict, 'idle_cardgames', currentLobby.chairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
end

local function startEnterScene()
    m.PlayDealerSpeech(getCurrentDealerHandle(), 'MINIGAME_DEALER_GREET')

    ClearPedTasksImmediately(CPlayer().Ped)
    m.StartPlayerAnimBasedOnChair(currentLobby.tableEntity, m.sharedPlayerDict, 'sit_enter_left_side', currentLobby.chairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.8)
    startPlayerIdleAnim()

    m.PlayDealerSpeech(getCurrentDealerHandle(), 'MINIGAME_DEALER_PLACE_CHIPS')
end

local function leaveTable()
    m:Thread(function()
        local chairIndex = currentLobby.chairIndex
        local tableEntity = currentLobby.tableEntity

        m:Emit('leavingBlackjackTable')

        local exitAnim <const> = 'sit_exit_left'
        m.StartPlayerAnimBasedOnChair(tableEntity, m.sharedPlayerDict, exitAnim, chairIndex, rageE.AF.TURN_OFF_COLLISION, 0.4)
        StopAnimTask(CPlayer().Ped, m.sharedPlayerDict, exitAnim, 1.0)

        m:Emit('blackjackTableLeft')
    end)
end

local function getPlayerHand(tableKey, isSecondHand, customChairIndex)
    local tableCards = playersCardsIndexes[tableKey]
    if not tableCards then
        IO.Warn(('Cannot get player hand because tableCards does not exist (table: %s)'):format(tableKey))
        return nil
    end

    local chairIndex = customChairIndex or currentLobby.chairIndex
    local playerCards = tableCards[chairIndex]
    if not playerCards then
        IO.Warn(('Cannot get player hand because playerCards does not exist (table: %s, chairIndex: %d)'):format(tableKey, chairIndex))
        return nil
    end

    local hand = not isSecondHand and playerCards.firstHand or playerCards.secondHand
    return hand
end

local function splitNotDoneYet()
    return not currentLobby.doneActions[1][m.BlackjackActionsIds.SPLIT] and not currentLobby.doneActions[2][m.BlackjackActionsIds.SPLIT]
end

local function canDouble()
    return not currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.DOUBLE] and not currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.REQUEST_CARD]
end

local function isSplitAvailable()
    local myCards = getPlayerHand(currentLobby.tableKey, false)
    return m.BlackjackCardsValues[myCards[1]] == m.BlackjackCardsValues[myCards[2]]
end

local function refreshInstructionalButtons()
    if not instructionalButtonsMgr then
        IO.Warn('refreshInstructionalButtons: instructionalButtonsMgr does not exist yet')
        return
    end

    instructionalButtonsMgr:RemoveAll()

    if currentLobby.state == m.BlackjackTableStates.IDLE then
        if not currentLobby.placedBet then
            instructionalButtonsMgr:Add(i18n('layouts.words.leave'), m.LeaveControl)
            instructionalButtonsMgr:Add(i18n('bet'), m.TableBetControl)
        end
    elseif currentLobby.state == m.BlackjackTableStates.START then
        if currentLobby.waitingForMyAction then
            if not currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.DOUBLE] then
                instructionalButtonsMgr:Add(i18n('stand'), m.BlackjackStayControl)
                instructionalButtonsMgr:Add(i18n('hit'), m.BlackjackRequestControl)

                if canDouble() then
                    instructionalButtonsMgr:Add(i18n('double'), m.BlackjackDoubleControl)

                    if splitNotDoneYet() then
                        if isSplitAvailable() then
                            instructionalButtonsMgr:Add(i18n('split'), 'context_secondary')
                        end
                    end
                end
            end
        end
    end

    if currentLobby.state ~= m.BlackjackTableStates.IDLE then
        instructionalButtonsMgr:Add(i18n('casino_change_camera'), m.ChangeCameraControl)
    end

    instructionalButtonsMgr:Refresh()
end

local function placeBet()
    local inputBox = SEED.Classes.InputBox(i18n('casino_bet_amount'), { type = 'number' })
    canAct = false

    inputBox:on('confirmed', function(result)
        inputBox:Close()
        canAct = true

        if result <= 0 then return end

        m:TriggerServerCallback('blackjack:placeBet', function(errorCode)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            currentLobby.placedBet = result
            canAct = false
            refreshInstructionalButtons()

            local isLargeBet = m.IsLargeBet(result)
            local animName = not isLargeBet and 'place_bet_small' or 'place_bet_large'

            m.StartPlayerAnimBasedOnChair(currentLobby.tableEntity, PLAYER_BLACKJACK_DICT, animName, currentLobby.chairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
            startPlayerIdleAnim()

            canAct = true
        end, result)
    end)

    inputBox:on('cancelled', function()
        canAct = true
    end)
end

local function startActionAnim(animName)
    m.StartPlayerAnimBasedOnChair(currentLobby.tableEntity, PLAYER_BLACKJACK_DICT, animName, currentLobby.chairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
    startPlayerIdleAnim()
end

local function handleAction(actionId, animName, doneCb)
    if currentLobby.doneActions[currentLobby.handIndex][actionId] then
        return
    end

    currentLobby.doneActions[currentLobby.handIndex][actionId] = true
    refreshInstructionalButtons()

    m:TriggerServerCallback('blackjack:action', function(errorCode)
        if doneCb then
            doneCb()
        end

        if errorCode then
            currentLobby.doneActions[currentLobby.handIndex][actionId] = nil
            refreshInstructionalButtons()

            GAME.Notification(m.Errors[errorCode])
            return
        end

        SEED.SetTimeout(4000, function()
            currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.REQUEST_CARD] = nil
        end)

        if animName then
            startActionAnim(animName)
        end
    end, actionId)
end

local function destroyDealerCam()
    if not dealerCam then
        return
    end

    GAME.DestroyCam(dealerCam)
    RenderScriptCams(false, false, 0, false, false)

    dealerCam = nil
end

local function switchCam()
    if GetFollowPedCamViewMode() == 4 then
        SetFollowPedCamViewMode(0)
        return
    end

    if not dealerCam then
        dealerCam = m.CreateDealerCam(currentLobby.tableEntity)
    else
        SetFollowPedCamViewMode(4)
        destroyDealerCam()
    end
end

local function getDealerCards()
    return dealersCardsIndexes[currentLobby.tableKey]
end

local function drawDealerHandValue(coords, value)
    local isLoading = value == -1
    local text = isLoading and i18n('casino_blackjack_waiting_cards') or i18n('casino_blackjack_value', value > 21 and '~r~' or '~b~', value)

    if not dealerTrackingPoint then
        local point = CreateTrackedPoint()
        SetTrackedPointInfo(point, coords.x, coords.y, coords.z, 0.3)
        dealerTrackingPoint = point
    end

    if IsTrackedPointVisible(dealerTrackingPoint) then
        GAME.DrawText3D(text, coords, 0.3, 21, { 255, 255, 255, 255 }, true, false)
    end
end

local function drawDealerHand(dealerCoords)
    local dealerCards = getDealerCards()
    local dealerCardsValue = -1

    if dealerCards then
        dealerCardsValue = m.GetBlackjackHandValue(dealerCards)
    end

    drawDealerHandValue(dealerCoords, dealerCardsValue)
end

local function drawPlayerHandValue(coords, value, betAmount)
    local textScale = 0.3
    local valueText = i18n('casino_blackjack_value_bet', value > 21 and '~r~' or '~b~', value, SEED.LocalizeCurrency(betAmount, 'casino_chips', false))

    GAME.DrawText3D(valueText, coords, textScale, 21, { 255, 255, 255, 255 }, true, false)
    ClearDrawOrigin()
end

local function getPlayerBetAmount(tableKey, chairIndex, isSecondHand)
    local tableBets = playersBets[tableKey]
    if not tableBets then
        return 0
    end

    local playerBets = tableBets[chairIndex]
    if not playerBets then
        return 0
    end

    if not isSecondHand then
        return playerBets.firstHand
    else
        return playerBets.secondHand
    end
end

local function ensureChairTrackingPoint(chairIndex, isSecondHand)
    local hand = not isSecondHand and playersTrackingPoints[chairIndex].firstHand or playersTrackingPoints[chairIndex].secondHand

    if not hand then
        local tableCoords = GetEntityCoords(currentLobby.tableEntity)
        local offset = getCardTableOffset(1, chairIndex, isSecondHand)
        local coords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, GetEntityHeading(currentLobby.tableEntity), offset.x, offset.y, offset.z)
        local point = CreateTrackedPoint()

        SetTrackedPointInfo(point, coords.x, coords.y, coords.z, 0.1)

        local data = { point = point, coords = coords }

        if not isSecondHand then
            playersTrackingPoints[chairIndex].firstHand = data
        else
            playersTrackingPoints[chairIndex].secondHand = data
        end
    end
end

local function drawPlayersHands()
    local tableCards = playersCardsIndexes[currentLobby.tableKey]
    if not tableCards then
        return
    end

    for chairIndex, indexes in pairs(tableCards) do
        if not playersTrackingPoints[chairIndex] then
            playersTrackingPoints[chairIndex] = {}
        end

        ensureChairTrackingPoint(chairIndex, false)

        if IsTrackedPointVisible(playersTrackingPoints[chairIndex].firstHand.point) then
            drawPlayerHandValue(playersTrackingPoints[chairIndex].firstHand.coords, m.GetBlackjackHandValue(indexes.firstHand), getPlayerBetAmount(currentLobby.tableKey, chairIndex, false))
        end

        if indexes.secondHand and #indexes.secondHand > 0 then
            ensureChairTrackingPoint(chairIndex, true)

            if IsTrackedPointVisible(playersTrackingPoints[chairIndex].secondHand.point) then
                drawPlayerHandValue(playersTrackingPoints[chairIndex].secondHand.coords, m.GetBlackjackHandValue(indexes.secondHand), getPlayerBetAmount(currentLobby.tableKey, chairIndex, true))
            end
        end
    end
end

local function canSplit()
    return canAct and currentLobby ~= nil and currentLobby.state == m.BlackjackTableStates.START and currentLobby.waitingForMyAction
        and not currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.DOUBLE] and splitNotDoneYet() and isSplitAvailable()
end

local function onSplit()
    if canSplit() then
        local animName = (currentLobby.placedBet and m.IsLargeBet(currentLobby.placedBet)) and 'place_bet_large_split' or 'place_bet_small_split'
        handleAction(m.BlackjackActionsIds.SPLIT, animName)
    end
end

GAME.GetControl('context_secondary'):on('released', onSplit)

local function draw()
    m:Thread(function()
        drawStuff = true

        instructionalButtonsMgr = rageMenu.InstructionalButton.New()
        refreshInstructionalButtons()
        instructionalButtonsMgr:Visible(true)

        local drawBars = m.SetupBars(currentLobby.currentTimer)
        local tableCoords = GetEntityCoords(currentLobby.tableEntity)
        local dealerCardsOffset = getDealerCardOffset(1)
        local dealerCardsCoords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, GetEntityHeading(currentLobby.tableEntity), dealerCardsOffset.x, dealerCardsOffset.y, dealerCardsOffset.z)

        while drawStuff do
            if canAct then
                instructionalButtonsMgr:Draw()

                if currentLobby.state == m.BlackjackTableStates.IDLE and not currentLobby.placedBet then
                    if IsControlJustReleased(0, m.LeaveControl) then
                        leaveTable()
                    elseif IsControlJustReleased(0, m.TableBetControl) then
                        placeBet()
                    end
                elseif currentLobby.state == m.BlackjackTableStates.START and currentLobby.waitingForMyAction then
                    if not currentLobby.doneActions[currentLobby.handIndex][m.BlackjackActionsIds.DOUBLE] then
                        if IsControlJustReleased(0, m.BlackjackStayControl) then
                            handleAction(m.BlackjackActionsIds.STAY, 'decline_card_001')
                        elseif IsControlJustReleased(0, m.BlackjackDoubleControl) and canDouble() then
                            local animName = (currentLobby.placedBet and m.IsLargeBet(currentLobby.placedBet)) and 'place_bet_large_split' or 'place_bet_small_split'
                            handleAction(m.BlackjackActionsIds.DOUBLE, currentLobby.handIndex == 1 and 'place_bet_double_down' or animName)
                        elseif IsControlJustReleased(0, m.BlackjackRequestControl) then
                            handleAction(m.BlackjackActionsIds.REQUEST_CARD, 'request_card')
                        end
                    end
                end

                if currentLobby.state ~= m.BlackjackTableStates.IDLE and IsControlJustReleased(0, m.ChangeCameraControl) then
                    switchCam()
                end
            end

            drawBars(currentLobby.currentTimer)

            drawDealerHand(dealerCardsCoords)
            drawPlayersHands()

            Wait(0)
        end

        for chairIndex, data in pairs(playersTrackingPoints) do
            if data.firstHand then
                IO.Debug('Destroyed tracked point', data.firstHand.point)
                DestroyTrackedPoint(data.firstHand.point)
            end

            if data.secondHand then
                IO.Debug('Destroyed tracked point', data.secondHand.point)
                DestroyTrackedPoint(data.secondHand.point)
            end
        end

        table.wipe(playersTrackingPoints)

        if dealerTrackingPoint then
            DestroyTrackedPoint(dealerTrackingPoint)
            dealerTrackingPoint = nil
        end

        instructionalButtonsMgr:Destroy()
        instructionalButtonsMgr = nil
    end)
end

local function getBlackjackTableObject(blackjackTable)
    if blackjackTable.streamableEntity then
        local handle = blackjackTable.streamableEntity:GetHandle()
        return handle ~= -1 and handle or nil
    end

    return m.GetNearestTable(TABLE_MODELS, blackjackTable.coords.xyz)
end

local function playBlackjack(casinoId, tableIndex)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local table = casino.blackjackTables[tableIndex]
    if not table then return end

    local tableEntity = getBlackjackTableObject(table)
    if not tableEntity then
        GAME.Notification(i18n('generic_error'))
        return
    end

    isPlaying = true

    m:Thread(function()
        while isPlaying do
            GAME.DisableAllAddonControlActions()

            if canSplit() then
                GAME.EnableAddonControlAction('context_secondary')
            end

            Wait(0)
        end
    end)

    m:TriggerServerCallback('blackjack:joinTable', function(errorCode, chairIndex, timeSinceStart)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            isPlaying = false
            return
        end

        currentLobby = {
            casinoId = casinoId,
            tableIndex = tableIndex,
            tableKey = getTableKey(casinoId, tableIndex),
            chairIndex = chairIndex,
            tableEntity = tableEntity,
            state = m.BlackjackTableStates.IDLE,
            currentTimer = (GetGameTimer() - timeSinceStart) + CFG.BlackjackTimeBeforeStart,
            placedBet = nil,
            waitingForMyAction = false,
            doneActions = { [1] = {}, [2] = {} },
            handIndex = 1
        }

        IO.Debug('timeSinceStart', timeSinceStart)
        IO.Debug('chairIndex', chairIndex)

        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        startEnterScene()
        draw()
    end, casinoId, tableIndex)
end

local function createAndHandleDealCard(dealerPed, cardModel, tableHandle, startCb, doneCb)
    local offset = MACHINE_CARD_COORDS_OFFSET
    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)

    local defaultCardCoords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, tableHeading, offset.x, offset.y, offset.z)
    local cardObject = GAME.SpawnObject(cardModel, defaultCardCoords, false, false, true, true)
    local cardRot = MACHINE_CARD_ROT_OFFSET

    cardRot += GetEntityRotation(tableHandle)
    SetEntityRotation(cardObject, cardRot.x, cardRot.y, cardRot.z, 2, true)
    SetEntityVisible(cardObject, false)

    if startCb then startCb() end

    while not HasAnimEventFired(dealerPed, `showcard`) do
        Wait(0)
    end

    Wait(150)
    AttachEntityToEntity(cardObject, dealerPed, GetPedBoneIndex(dealerPed,28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true, 0)
    SetEntityVisible(cardObject, true)

    while not HasAnimEventFired(dealerPed, `hidecard`) do
        Wait(0)
    end

    DetachEntity(cardObject, true)
    if doneCb then doneCb(cardObject) end

    return cardObject
end

local function setupCard(cardObject, tableHandle, coordsOffset, rotOffset)
    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)
    local cardCoords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, tableHeading, coordsOffset.x, coordsOffset.y, coordsOffset.z)
    local cardRot = GetEntityRotation(tableHandle) + rotOffset

    SetEntityCoordsNoOffset(cardObject, cardCoords.x, cardCoords.y, cardCoords.z, false, false, true)
    SetEntityRotation(cardObject, cardRot.x, cardRot.y, cardRot.z, 2, true)
    FreezeEntityPosition(cardObject, true)
end

local function storePlayerCardObject(tableKey, chairIndex, cardObject)
    if not playersCardsObjects[tableKey] then
        playersCardsObjects[tableKey] = {}
    end

    if not playersCardsObjects[tableKey][chairIndex] then
        playersCardsObjects[tableKey][chairIndex] = {}
    end

    local len = #playersCardsObjects[tableKey][chairIndex]
    playersCardsObjects[tableKey][chairIndex][len + 1] = cardObject
end

local function storeDealerCardObject(tableKey, cardIndex, cardObject)
    if not dealersCardsObjects[tableKey] then
        dealersCardsObjects[tableKey] = {}
    end

    dealersCardsObjects[tableKey][cardIndex] = cardObject
end

local function getSpeechFromHand(hand, isDealer)
    if not hand then
        return nil
    end

    local handValue = m.GetBlackjackHandValue(hand)

    if handValue <= 21 then
        return ('MINIGAME_BJACK_DEALER_%d'):format(handValue)
    else
        return not isDealer and 'MINIGAME_BJACK_DEALER_PLAYER_BUST' or 'MINIGAME_DEALER_BUSTS'
    end
end

m:On('leavingBlackjackTable', function()
    local dealerHandle = getCurrentDealerHandle()

    destroyDealerCam()
    drawStuff = false
    currentLobby = nil

    m.PlayDealerSpeech(dealerHandle, 'MINIGAME_DEALER_LEAVE_NEUTRAL_GAME')
end)

m:On('blackjackTableLeft', function()
    canAct = true
    isPlaying = false

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    m:EmitServer('leftLobbyTable')
end)

local function clearTableData(tableKey)
    if playersCardsIndexes[tableKey] then
        playersCardsIndexes[tableKey] = nil
    end

    if dealersCardsIndexes[tableKey] then
        dealersCardsIndexes[tableKey] = nil
    end

    if playersBets[tableKey] then
        playersBets[tableKey] = nil
    end
end

function m.SpawnBlackjackTable(casino, tableIndex)
    local blackjackTable = casino.blackjackTables[tableIndex]
    local tableKey = getTableKey(casino.id, tableIndex)

    blackjackTable.netEvent = netEvent.NetEvent(('casino_%s:blackjack_%d'):format(casino.id, tableIndex), blackjackTable.coords, m.BlackjackTableStates.IDLE, {}, 100.0)

    blackjackTable.netEvent:on('stateUpdated', function(state, data)
        m:Emit('blackjackTableStateUpdated', casino.id, tableIndex, state, data)
    end)

    blackjackTable.netEvent:on('unsubscribed', function()
        local tableChipObjects = chipObjects[tableKey]
        if tableChipObjects then
            for k = 1, #tableChipObjects do
                GAME.DeleteEntity(tableChipObjects[k])
            end

            chipObjects[tableKey] = nil
        end

        local tableDealerCardsObjects = dealersCardsObjects[tableKey]
        if tableDealerCardsObjects then
            for cardIndex, cardObject in pairs(tableDealerCardsObjects) do
                GAME.DeleteEntity(cardObject)
            end

            dealersCardsObjects[tableKey] = nil
        end

        local tablePlayersCardsObjects = playersCardsObjects[tableKey]
        if tablePlayersCardsObjects then
            for chairIndex, cardsObjects in pairs(tablePlayersCardsObjects) do
                for cardIndex, cardObject in pairs(cardsObjects) do
                    GAME.DeleteEntity(cardObject)
                end
            end

            playersCardsObjects[tableKey] = nil
        end

        clearTableData(tableKey)
    end)

    if blackjackTable.spawn then
        local coords = blackjackTable.coords
        blackjackTable.streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, blackjackTable.model or TABLE_MODELS[1], vector4(coords.x, coords.y, coords.z, blackjackTable.heading or 0.0))
        blackjackTable.streamableEntity:on('streamedIn', function(objectHandle)
            local placed = PlaceObjectOnGroundProperly(objectHandle)
            FreezeEntityPosition(objectHandle, true)

            if not placed then
                m.PlaceTableOnceFloorLoaded(objectHandle, coords, function()
                    return PlaceObjectOnGroundProperly(objectHandle)
                end)
            end
        end)
    end

    blackjackTable.pedStreamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Ped, blackjackTable.pedModel, blackjackTable.coords)
    blackjackTable.pedStreamableEntity:on('streamedIn', function(pedHandle)
        IO.Debug('Blackjack table ped streamed in', casino.id, tableIndex)

        SetEntityVisible(pedHandle, false)

        local blackjackTableObject = getBlackjackTableObject(blackjackTable)

        if not blackjackTableObject then
            local started = GetGameTimer()

            while not blackjackTableObject do
                blackjackTableObject = getBlackjackTableObject(blackjackTable)

                if (GetGameTimer() - started) > 10000 then
                    IO.Warn('Cannot find blackjackTableObject', blackjackTable.coords)
                    return
                end

                Wait(0)
            end
        end

        IO.Debug('1 table', tableIndex)
        IO.Debug('Got blackjackTableObject', blackjackTableObject, DoesEntityExist(blackjackTableObject))

        local tableCoords = GetEntityCoords(blackjackTableObject)
        local tableHeading = GetEntityHeading(blackjackTableObject)

        local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)
        local coords = GetAnimInitialOffsetPosition(DEALER_BLACKJACK_DICT, 'deal_card_self', tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 0.01, 2)
        freeDealerDict()

        IO.Debug('2 table', tableIndex)
        SetEntityCoordsNoOffset(pedHandle, coords.x, coords.y, coords.z)
        SetEntityHeading(pedHandle, (tableHeading + 180.0) % 360.0)
        m.SetupDealer(pedHandle, blackjackTable.pedVariation)
        SetEntityVisible(pedHandle, true)

        blackjackTable.pedTarget = target.Entity(pedHandle, { distance = 3.0, mode = 'prompt' })
        blackjackTable.pedTarget:AddOption(PLAY_BLACKJACK_LABEL, 'dices')
            :on('select', function()
                if isPlaying then return end
                playBlackjack(casino.id, tableIndex)
            end)
            :UnlockWhen(function()
                return not isPlaying, i18n('already_in_progress')
            end)
    end)

    blackjackTable.pedStreamableEntity:on('streamedOut', function()
        if blackjackTable.pedTarget then
            blackjackTable.pedTarget:Destroy()
            blackjackTable.pedTarget = nil
        end
    end)
end

function m.DestroyBlackjackTable(casino, tableIndex)
    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then
        return
    end

    if isPlaying and currentLobby and currentLobby.casinoId == casino.id and currentLobby.tableIndex == tableIndex then
        m:Emit('leavingBlackjackTable')
        m:Emit('blackjackTableLeft')
        ClearPedTasks(CPlayer().Ped)
    end

    if blackjackTable.streamableEntity then
        blackjackTable.streamableEntity:Delete()
        blackjackTable.streamableEntity = nil
    end

    if blackjackTable.pedStreamableEntity then
        blackjackTable.pedStreamableEntity:Delete()
        blackjackTable.pedStreamableEntity = nil
    end

    blackjackTable.netEvent = nil
end

m:On('blackjackTableStateUpdated', function(casinoId, tableIndex, state, data)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    local isInThisLobby = (currentLobby and currentLobby.casinoId == casinoId and currentLobby.tableIndex == tableIndex)

    if isInThisLobby then
        currentLobby.state = state
        refreshInstructionalButtons()
    end

    local dealerPed = blackjackTable.pedStreamableEntity:GetHandle()
    local isDealerMale = m.IsDealerMale(dealerPed)

    local tableHandle = getBlackjackTableObject(blackjackTable)
    if not tableHandle then return end

    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)

    IO.Debug('blackjackStateUpdated', m.GetStateName(m.BlackjackTableStates, state), Utils.StringSerializer(data))

    if state == m.BlackjackTableStates.START then
        local playersToGiveCards = data.playersToGiveCards

        m.PlayDealerSpeech(dealerPed, 'MINIGAME_DEALER_CLOSED_BETS')
        Wait(2000)

        local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

        playersCardsIndexes[tableKey] = {}

        for i = 1, 2 do
            for chairIndex, cardsIndexes in pairs(playersToGiveCards) do
                local animPlayerId = m.GetPlayerAnimIdAsDealerFromChairIndex(tonumber(chairIndex))
                local giveCardScene = nil
                local cardIndex = cardsIndexes[i]

                if not playersCardsIndexes[tableKey][chairIndex] then
                    playersCardsIndexes[tableKey][chairIndex] = { firstHand = {}, secondHand = {} }
                end

                local playerCardObject = createAndHandleDealCard(dealerPed, m.CardsModels[cardsIndexes[i]], tableHandle, function()
                    local dealCardAnimName <const> = isDealerMale and 'deal_card_player_%s' or 'female_deal_card_player_%s'
                    giveCardScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)
                    TaskSynchronizedScene(dealerPed, giveCardScene, DEALER_BLACKJACK_DICT, dealCardAnimName:format(animPlayerId), 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)
                end, function(cardObject)
                    local coordsOffset = getCardTableOffset(i, chairIndex, false)
                    local rotOffset = getCardTableRotOffset(i, chairIndex, false, false)

                    playersCardsIndexes[tableKey][chairIndex].firstHand[i] = cardIndex
                    setupCard(cardObject, tableHandle, coordsOffset, rotOffset)
                    m.PlayDealerSpeech(dealerPed, getSpeechFromHand(getPlayerHand(tableKey, false, chairIndex)))
                end)

                storePlayerCardObject(tableKey, chairIndex, playerCardObject)

                while not giveCardScene or GetSynchronizedScenePhase(giveCardScene) < GIVE_CARD_PHASE_TO_WAIT_FOR do
                    Wait(0)
                end
            end

            local giveSelfCardScene = nil
            local isHiddenCard = i == 1
            local dealerCardModel = not isHiddenCard and m.CardsModels[data.secondDealerCard] or `vw_prop_cas_card_hrt_ace`
            local dealerCardObject = createAndHandleDealCard(dealerPed, dealerCardModel, tableHandle, function()
                giveSelfCardScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)

                local animName = nil

                if isHiddenCard then
                    animName = isDealerMale and 'deal_card_self' or 'female_deal_card_self'
                else
                    animName = isDealerMale and 'deal_card_self_second_card' or 'female_deal_card_self_second_card'
                end

                TaskSynchronizedScene(dealerPed, giveSelfCardScene, DEALER_BLACKJACK_DICT, animName, 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)
            end, function(cardObject)
                local cardCoordsOffset = getDealerCardOffset(i)
                local cardRotOffset = getDealerCardRotOffset(i, isHiddenCard)
                setupCard(cardObject, tableHandle, cardCoordsOffset, cardRotOffset)

                if not isHiddenCard then
                    if not dealersCardsIndexes[tableKey] then
                        dealersCardsIndexes[tableKey] = {}
                    end

                    dealersCardsIndexes[tableKey][2] = data.secondDealerCard
                end
            end)

            storeDealerCardObject(tableKey, i, dealerCardObject)

            while not giveSelfCardScene or GetSynchronizedScenePhase(giveSelfCardScene) < GIVE_CARD_PHASE_TO_WAIT_FOR do
                Wait(0)
            end
        end

        freeDealerDict()
        m.StartDealerIdleAnim(dealerPed)
    end

    if state == m.BlackjackTableStates.REVEAL then
        local cardsObjects = dealersCardsObjects[tableKey]
        if not cardsObjects then return end

        local cardObject = cardsObjects[1]

        if dealersCardsIndexes[tableKey] then
            dealersCardsIndexes[tableKey][1] = data.firstDealerCard
        end

        local fakeCardCoords = GetEntityCoords(cardObject)
        local fakeCardRot = GetEntityRotation(cardObject)

        local realCardObject = GAME.SpawnObject(m.CardsModels[data.firstDealerCard], fakeCardCoords, false, false, true, true)
        GAME.DeleteEntity(cardObject)

        SetEntityRotation(realCardObject, fakeCardRot.x, fakeCardRot.y, fakeCardRot.z)
        dealersCardsObjects[tableKey][1] = realCardObject

        m.StartDealerAnim(dealerPed, DEALER_BLACKJACK_DICT, isDealerMale and 'turn_card' or 'female_turn_card', rageE.AF.DEFAULT, function()
            m.StartDealerIdleAnim(dealerPed)
        end)

        while not HasAnimEventFired(dealerPed, `showcard`) do
            Wait(0)
        end

        AttachEntityToEntity(realCardObject, dealerPed, GetPedBoneIndex(dealerPed, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true, 0)

        while not HasAnimEventFired(dealerPed, `hidecard`) do
            Wait(0)
        end

        DetachEntity(realCardObject)

        local cardCoordsOffset = getDealerCardOffset(1)
        local cardRotOffset = getDealerCardRotOffset(1, false)
        setupCard(realCardObject, tableHandle, cardCoordsOffset, cardRotOffset)

        m.PlayDealerSpeech(dealerPed, getSpeechFromHand(dealersCardsIndexes[tableKey], true))
    end

    if state == m.BlackjackTableStates.RETRIEVE_CARDS then
        local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

        local cardsObjects = playersCardsObjects[tableKey]
        local dealerCardsObjects = dealersCardsObjects[tableKey]
        if not cardsObjects or not dealerCardsObjects then
            freeDealerDict()
            return
        end

        for chairIndex, playerCardsObjects in pairs(cardsObjects) do
            local animName = isDealerMale and 'retrieve_cards_player_%s' or 'female_retrieve_cards_player_%s'
            local animPlayerId = m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)
            local retrievePlayerCardsScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)

            TaskSynchronizedScene(dealerPed, retrievePlayerCardsScene, DEALER_BLACKJACK_DICT, animName:format(animPlayerId), 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)

            while not HasAnimEventFired(dealerPed, `showcard`) do
                Wait(0)
            end

            for i = 1, #playerCardsObjects do
                AttachEntityToEntity(playerCardsObjects[i], dealerPed, GetPedBoneIndex(dealerPed, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true, 0)
            end

            while not HasAnimEventFired(dealerPed, `hidecard`) do
                Wait(0)
            end

            for i = 1, #playerCardsObjects do
                GAME.DeleteEntity(playerCardsObjects[i])
            end

            while GetSynchronizedScenePhase(retrievePlayerCardsScene) < 0.7 do
                Wait(0)
            end
        end

        table.wipe(playersCardsObjects[tableKey])

        local animName = isDealerMale and 'retrieve_own_cards_and_remove' or 'female_retrieve_own_cards_and_remove'
        local retrieveOwnCardsScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)

        TaskSynchronizedScene(dealerPed, retrieveOwnCardsScene, DEALER_BLACKJACK_DICT, animName, 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)

        while not HasAnimEventFired(dealerPed, `showcard`) do
            Wait(0)
        end

        for i = 1, #dealerCardsObjects do
            AttachEntityToEntity(dealerCardsObjects[i], dealerPed, GetPedBoneIndex(dealerPed, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true, 0)
        end

        while not HasAnimEventFired(dealerPed, `hidecard`) do
            Wait(0)
        end

        for i = 1, #dealerCardsObjects do
            GAME.DeleteEntity(dealerCardsObjects[i])
        end

        table.wipe(dealersCardsObjects[tableKey])
        m.WaitForSynchronizedScene(retrieveOwnCardsScene)
        freeDealerDict()

        m.StartDealerIdleAnim(dealerPed)
    end
end)

local function storePlayerBet(tableKey, chairIndex, amount, isSecondHand)
    if not playersBets[tableKey] then
        playersBets[tableKey] = {}
    end

    if not playersBets[tableKey][chairIndex] then
        playersBets[tableKey][chairIndex] = { firstHand = 0, secondHand = 0 }
    end

    if not isSecondHand then
        playersBets[tableKey][chairIndex].firstHand += amount
    else
        playersBets[tableKey][chairIndex].secondHand += amount
    end
end

netEvent:OnNet('blackjack:createChip', function(casinoId, tableIndex, chairIndex, betAmount, betType, isSecondHand)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    storePlayerBet(tableKey, chairIndex, betAmount, isSecondHand)

    local tableHandle = getBlackjackTableObject(blackjackTable)
    if not tableHandle then return end

    local chipOffset = nil

    if betType == m.BlackjackBetTypes.DEFAULT then
        chipOffset = CHIP_OFFSETS_PER_CHAIR_INDEX[chairIndex]
    elseif betType == m.BlackjackBetTypes.DOUBLE_DOWN then
        chipOffset = not isSecondHand and CHIP_DOUBLE_DOWN_OFFSETS_PER_CHAIR_INDEX[chairIndex] or CHIP_SECOND_HAND_DOUBLE_DOWN_OFFSETS_PER_CHAIR_INDEX[chairIndex]
    elseif betType == m.BlackjackBetTypes.SPLIT then
        chipOffset = CHIP_SPLIT_OFFSETS_PER_CHAIR_INDEX[chairIndex]
    end

    if not chipOffset then
        return
    end

    local tableCoords = GetEntityCoords(tableHandle)
    local coords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, GetEntityHeading(tableHandle), chipOffset.x, chipOffset.y, chipOffset.z)
    local freeAudioBank = m.RequestAudioBank()
    local chip = GAME.SpawnObject(m.GetChipModelFromAmount(betAmount), coords, false, true)
    local _, chairRot = m.GetTableChairCoordsAndRot(tableHandle, chairIndex)
    local soundName = m.GetChipSoundNameFromAmount(betAmount)

    SetEntityHeading(chip, chairRot.z)
    PlaySoundFromEntity(-1, soundName, chip, 'dlc_vw_table_games_sounds', false, 0)

    if not chipObjects[tableKey] then
        chipObjects[tableKey] = {}
    end

    chipObjects[tableKey][#chipObjects[tableKey] + 1] = chip
    freeAudioBank()
end)

netEvent:OnNet('blackjack:resetLobby', function(casinoId, tableIndex)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    local chips = chipObjects[tableKey]
    if chips then
        for i = 1, #chips do
            m.CleanChipDelete(chips[i])
        end

        table.wipe(chipObjects[tableKey])
    end

    local isInThisLobby = (currentLobby and currentLobby.casinoId == casinoId and currentLobby.tableIndex == tableIndex)
    if isInThisLobby then
        destroyDealerCam()

        currentLobby.currentTimer = GetGameTimer() + CFG.BlackjackTimeBeforeStart
        currentLobby.placedBet = nil
        currentLobby.waitingForMyAction = false
        currentLobby.handIndex = 1

        table.wipe(currentLobby.doneActions[1])
        table.wipe(currentLobby.doneActions[2])
        refreshInstructionalButtons()
    end

    clearTableData(tableKey)
end)

local function startDealerFocusAnim(dealerPed, chairIndex, isSecondHand, skipIntro)
    local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

    GAME.StartPedSequenceTask(dealerPed, function(sequenceId)
        local sexPrefix = m.IsDealerMale(dealerPed) and '' or 'female_'
        local playerAnimId = m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)
        local secondHandPrefix = isSecondHand and '_split' or ''

        if not skipIntro then
            TaskPlayAnim(sequenceId, DEALER_BLACKJACK_DICT, ('%sdealer_focus_player_%s_idle_intro'):format(sexPrefix, playerAnimId), 8.0, -8.0, -1, rageE.AF.DEFAULT)
        end

        TaskPlayAnim(sequenceId, DEALER_BLACKJACK_DICT, ('%sdealer_focus_player_%s_idle%s'):format(sexPrefix, playerAnimId, secondHandPrefix), 8.0, -8.0, -1, rageE.AF.LOOPING)
    end, not skipIntro and 1 or nil)

    freeDealerDict()
end

netEvent:OnNet('blackjack:addPlayerCard', function(casinoId, tableIndex, chairIndex, cardIndex, cardModelIndex, isDoubleCard, isSecondHand)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    local tableHandle = getBlackjackTableObject(blackjackTable)
    if not tableHandle then return end

    local isInThisLobby = (currentLobby and currentLobby.casinoId == casinoId and currentLobby.tableIndex == tableIndex)
    local skipAtTheEnd = false

    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)

    local dealerPed = blackjackTable.pedStreamableEntity:GetHandle()
    local animPlayerId = m.GetPlayerAnimIdAsDealerFromChairIndex(tonumber(chairIndex))
    local giveCardScene = nil

    local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

    local cardObject = createAndHandleDealCard(dealerPed, m.CardsModels[cardModelIndex], tableHandle, function()
        local dealCardAnimName <const> = not isSecondHand and '%sdeal_card_player_%s' or '%shit_second_card_player_%s'
        local sexPrefix = m.IsDealerMale(dealerPed) and '' or 'female_'

        giveCardScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)
        TaskSynchronizedScene(dealerPed, giveCardScene, DEALER_BLACKJACK_DICT, dealCardAnimName:format(sexPrefix, animPlayerId), 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)
    end, function(cardObject)
        local cardOffset = getCardTableOffset(cardIndex, chairIndex, isSecondHand)
        local rotOffset = getCardTableRotOffset(cardIndex, chairIndex, isSecondHand, isDoubleCard)

        setupCard(cardObject, tableHandle, cardOffset, rotOffset)

        if playersCardsIndexes[tableKey] and playersCardsIndexes[tableKey][chairIndex] then
            if not isSecondHand then
                local playerCardsLen = #playersCardsIndexes[tableKey][chairIndex].firstHand
                playersCardsIndexes[tableKey][chairIndex].firstHand[playerCardsLen + 1] = cardModelIndex
            else
                local playerCardsLen = #playersCardsIndexes[tableKey][chairIndex].secondHand
                playersCardsIndexes[tableKey][chairIndex].secondHand[playerCardsLen + 1] = cardModelIndex
            end

            if isInThisLobby and currentLobby.chairIndex == chairIndex then
                local hand = not isSecondHand and playersCardsIndexes[tableKey][chairIndex].firstHand or playersCardsIndexes[tableKey][chairIndex].secondHand
                local newValue = m.GetBlackjackHandValue(hand)

                if newValue >= 21 then
                    currentLobby.waitingForMyAction = false
                    currentLobby.currentTimer = nil
                    skipAtTheEnd = true
                end
            end
        end

        m.PlayDealerSpeech(dealerPed, getSpeechFromHand(getPlayerHand(tableKey, isSecondHand, chairIndex)))
    end)

    storePlayerCardObject(tableKey, chairIndex, cardObject)

    while not giveCardScene do
        Wait(0)
    end

    m.WaitForSynchronizedScene(giveCardScene)
    freeDealerDict()

    startDealerFocusAnim(dealerPed, chairIndex, isSecondHand, true)

    if skipAtTheEnd then
        handleAction(m.BlackjackActionsIds.STAY, 'decline_card_001')
    end
end)

netEvent:OnNet('blackjack:focusPlayer', function(casinoId, tableIndex, chairIndex, isSecondHand, skipIntro)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local dealerPed = blackjackTable.pedStreamableEntity:GetHandle()
    local isInThisLobby = (currentLobby and currentLobby.casinoId == casinoId and currentLobby.tableIndex == tableIndex)

    startDealerFocusAnim(dealerPed, chairIndex, isSecondHand, skipIntro)

    if isInThisLobby and currentLobby.chairIndex == chairIndex then
        local myCards = getPlayerHand(currentLobby.tableKey, isSecondHand)
        if not myCards then return end

        local handValue = m.GetBlackjackHandValue(myCards)

        currentLobby.handIndex = not isSecondHand and 1 or 2

        if handValue < 21 then
            currentLobby.currentTimer = GetGameTimer() + CFG.BlackjackTimeToPlay
            currentLobby.waitingForMyAction = true
            refreshInstructionalButtons()

            m:Thread(function()
                while currentLobby and currentLobby.currentTimer and GetGameTimer() < currentLobby.currentTimer do
                    Wait(0)
                end

                if not currentLobby then
                    return
                end

                currentLobby.waitingForMyAction = false
                refreshInstructionalButtons()
            end)
        else
            handleAction(m.BlackjackActionsIds.STAY, 'decline_card_001')
        end
    end
end)

netEvent:OnNet('blackjack:startPlayerSplit', function(casinoId, tableIndex, chairIndex, newCardsIndexes)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    local tableHandle = getBlackjackTableObject(blackjackTable)
    if not tableHandle then return end

    local tablePlayersCardsObjects = playersCardsObjects[tableKey]
    if not tablePlayersCardsObjects then return end

    local playerCards = tablePlayersCardsObjects[chairIndex]
    if not playerCards then return end

    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)

    local dealerPed = blackjackTable.pedStreamableEntity:GetHandle()
    local sexPrefix = m.IsDealerMale(dealerPed) and '' or 'female_'

    local playerAnimId = m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)
    m.StartDealerAnim(dealerPed, DEALER_BLACKJACK_DICT, ('%ssplit_card_player_%s'):format(sexPrefix, playerAnimId), rageE.AF.HOLD_LAST_FRAME)

    local playerTargetCard = playerCards[2]

    while not HasAnimEventFired(dealerPed, `showcard`) do
        Wait(0)
    end

    AttachEntityToEntity(playerTargetCard, dealerPed, GetPedBoneIndex(dealerPed, 60309), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true, 0)

    while not HasAnimEventFired(dealerPed, `hidecard`) do
        Wait(0)
    end

    local splitCardOffset = getCardTableOffset(1, chairIndex, true)
    local splitCardRotOffset = getCardTableRotOffset(1, chairIndex, true, false)
    DetachEntity(playerTargetCard)
    setupCard(playerTargetCard, tableHandle, splitCardOffset, splitCardRotOffset)

    local animPlayerId = m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)
    local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

    for i = 1, 2 do
        local giveCardScene = nil
        local cardIndex = newCardsIndexes[i]

        local cardObject = createAndHandleDealCard(dealerPed, m.CardsModels[cardIndex], tableHandle, function()
            local dealCardAnimName = nil

            if i == 1 then
                dealCardAnimName = m.IsDealerMale(dealerPed) and 'hit_card_player_%s' or 'female_hit_card_player_%s'
            else
                dealCardAnimName = m.IsDealerMale(dealerPed) and 'hit_second_card_player_%s' or 'female_hit_second_card_player_%s'
            end

            giveCardScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)
            TaskSynchronizedScene(dealerPed, giveCardScene, DEALER_BLACKJACK_DICT, dealCardAnimName:format(animPlayerId), 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)
        end, function(cardObject)
            local cardOffset = getCardTableOffset(2, chairIndex, i == 2)
            local cardRotOffset = getCardTableRotOffset(2, chairIndex, i == 2, false)

            setupCard(cardObject, tableHandle, cardOffset, cardRotOffset)
        end)

        storePlayerCardObject(tableKey, chairIndex, cardObject)

        while not giveCardScene or GetSynchronizedScenePhase(giveCardScene) < GIVE_CARD_PHASE_TO_WAIT_FOR do
            Wait(0)
        end

        freeDealerDict()
    end

    if playersCardsIndexes[tableKey] then
        playersCardsIndexes[tableKey][chairIndex].secondHand[1] = playersCardsIndexes[tableKey][chairIndex].firstHand[2]
        playersCardsIndexes[tableKey][chairIndex].secondHand[2] = newCardsIndexes[2]
        playersCardsIndexes[tableKey][chairIndex].firstHand[2] = newCardsIndexes[1]
    end

    local animName = m.IsDealerMale(dealerPed) and 'dealer_focus_player_%s_idle' or 'female_dealer_focus_player_%s_idle'
    m.StartDealerAnim(dealerPed, DEALER_BLACKJACK_DICT, animName:format(m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)), rageE.AF.LOOPING)
end)

netEvent:OnNet('blackjack:addDealerCard', function(casinoId, tableIndex, cardIndex, cardModelIndex)
    local casino = m.GetCasino(casinoId)
    if not casino then return end

    local blackjackTable = casino.blackjackTables[tableIndex]
    if not blackjackTable then return end

    local tableKey = getTableKey(casinoId, tableIndex)

    local tableHandle = getBlackjackTableObject(blackjackTable)
    if not tableHandle then return end

    local tableCoords = GetEntityCoords(tableHandle)
    local tableHeading = GetEntityHeading(tableHandle)

    local dealerPed = blackjackTable.pedStreamableEntity:GetHandle()
    local giveSelfCardScene = nil

    local freeDealerDict = m.RequestAnimDict(DEALER_BLACKJACK_DICT)

    local dealerCardObject = createAndHandleDealCard(dealerPed, m.CardsModels[cardModelIndex], tableHandle, function()
        giveSelfCardScene = CreateSynchronizedScene(tableCoords.x, tableCoords.y, tableCoords.z, 0.0, 0.0, tableHeading, 2)

        local animName = m.IsDealerMale(dealerPed) and 'deal_card_self_second_card' or 'female_deal_card_self_second_card'
        TaskSynchronizedScene(dealerPed, giveSelfCardScene, DEALER_BLACKJACK_DICT, animName, 2.0, -2.0, 13, rageE.AF.UPPERBODY, 1000.0, 0)
    end, function(cardObject)
        local cardCoordsOffset = getDealerCardOffset(cardIndex)
        local cardRotOffset = getDealerCardRotOffset(cardIndex, false)

        if dealersCardsIndexes[tableKey] then
            dealersCardsIndexes[tableKey][#dealersCardsIndexes[tableKey] + 1] = cardModelIndex
        end

        setupCard(cardObject, tableHandle, cardCoordsOffset, cardRotOffset)
        m.PlayDealerSpeech(dealerPed, getSpeechFromHand(dealersCardsIndexes[tableKey], true))
    end)

    storeDealerCardObject(tableKey, cardIndex, dealerCardObject)

    while not giveSelfCardScene or GetSynchronizedScenePhase(giveSelfCardScene) < GIVE_CARD_PHASE_TO_WAIT_FOR do
        Wait(0)
    end

    freeDealerDict()
    m.StartDealerIdleAnim(dealerPed)
end)

m:OnNet('playerResult', function(result)
    local helpDuration <const> = 5000
    local isPlayerMale = CPlayer.IsPedMale()
    local animName = nil

    if result == m.BlackjackResults.WIN then
        PlaySoundFrontend(-1, 'LOCAL_PLYR_CASH_COUNTER_COMPLETE', 'DLC_HEISTS_GENERAL_FRONTEND_SOUNDS', 1)
        GAME.HelpText(i18n('casino_blackjack_won'), helpDuration, false)

        animName = isPlayerMale and 'reaction_great_var_01' or 'female_reaction_great_var_01'
    elseif result == m.BlackjackResults.EQUALITY or result == m.BlackjackResults.SINGLE_HAND_WIN then
        if result == m.BlackjackResults.EQUALITY then
            GAME.HelpText(i18n('casino_blackjack_push'), helpDuration, false)
        else
            GAME.HelpText(i18n('casino_blackjack_split_result'), helpDuration, false)
        end

        PlaySoundFrontend(-1, 'CHALLENGE_UNLOCKED', 'HUD_AWARDS', 1)
        animName = isPlayerMale and 'reaction_impartial_var_01' or 'female_reaction_impartial_var_01'
    elseif result == m.BlackjackResults.LOSS then
        GAME.HelpText(i18n('casino_blackjack_lost'), helpDuration, false)
        PlaySoundFrontend(-1, 'ERROR', 'HUD_AMMO_SHOP_SOUNDSET', 1)

        animName = isPlayerMale and 'reaction_bad_var_01' or 'female_reaction_bad_var_01'
    end

    local freeSharedDict = m.RequestAnimDict(m.sharedPlayerDict)
    PlayFacialAnim(CPlayer().Ped, animName .. '_facial', m.sharedPlayerDict)
    m.StartPlayerAnimBasedOnChair(currentLobby.tableEntity, m.sharedPlayerDict, animName, currentLobby.chairIndex, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
    startPlayerIdleAnim()
    freeSharedDict()
end)

SEED.On('playerDied', function()
    if not isPlaying then
        return
    end

    m:Emit('leavingBlackjackTable')
    m:Emit('blackjackTableLeft')
end)
