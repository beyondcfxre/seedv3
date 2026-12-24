--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local function isExitNumberInThoseAdditionalNumbers(exitNumber, additionalNumbers)
    for i = 1, #additionalNumbers do
        if additionalNumbers[i] == exitNumber then
            return true
        end
    end

    return false
end

function m.IsBetValidForExitNumber(betIndex, exitNumber)
    if betIndex == m.RouletteSpecialBetIndexes.ZERO and exitNumber == 1 then
        return true
    end

    if betIndex == m.RouletteSpecialBetIndexes.DOUBLE_ZERO and exitNumber == 38 then
        return true
    end

    exitNumber = exitNumber - 1

    if betIndex == exitNumber then
        return true
    end

    if betIndex == m.RouletteSpecialBetIndexes.RED then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.RED)
    end

    if betIndex == m.RouletteSpecialBetIndexes.BLACK then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.BLACK)
    end

    if betIndex == m.RouletteSpecialBetIndexes.EVEN then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.EVEN)
    end

    if betIndex == m.RouletteSpecialBetIndexes.ODD then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.ODD)
    end

    if betIndex == m.RouletteSpecialBetIndexes.ONE_TO_18 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.ONE_TO_18)
    end

    if betIndex == m.RouletteSpecialBetIndexes.NINETEEN_TO_36 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.NINETEEN_TO_36)
    end

    if betIndex == m.RouletteSpecialBetIndexes.FIRST_12 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.FIRST_12)
    end

    if betIndex == m.RouletteSpecialBetIndexes.SECOND_12 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.SECOND_12)
    end

    if betIndex == m.RouletteSpecialBetIndexes.THIRD_12 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.THIRD_12)
    end

    if betIndex == m.RouletteSpecialBetIndexes.FIRST_TWO_TO_1 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.FIRST_TWO_TO_1)
    end

    if betIndex == m.RouletteSpecialBetIndexes.SECOND_TWO_TO_1 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.SECOND_TWO_TO_1)
    end

    if betIndex == m.RouletteSpecialBetIndexes.THIRD_TWO_TO_1 then
        return isExitNumberInThoseAdditionalNumbers(exitNumber, m.RouletteAdditionalNumbers.THIRD_TWO_TO_1)
    end

    return false
end

function m.GetStateName(states, stateId)
    for name, id in pairs(states) do
        if id == stateId then
            return name
        end
    end

    return 'UNKNOWN'
end

function m.IsLargeBet(bet)
    return bet >= 10000
end

local function getCardType(cardArrayId)
    if cardArrayId >= 1 and cardArrayId <= 13 then
        return 0
    elseif cardArrayId >= 14 and cardArrayId <= 26 then
        return 1
    elseif cardArrayId >= 26 and cardArrayId <= 39 then
        return 2
    elseif cardArrayId >= 39 and cardArrayId <= 52 then
        return 3
    end

    return -1
end

function m.GetHandValue(cardsIndexes, bParam1, bParam2)
    local cardsValues = m.PokerCardsValues
    local firstCardVal, secondCardVal, thirdCardVal = cardsValues[cardsIndexes[1]], cardsValues[cardsIndexes[2]], cardsValues[cardsIndexes[3]]
    local handValue = 0

    if (firstCardVal ~= secondCardVal and firstCardVal ~= thirdCardVal) and secondCardVal ~= thirdCardVal then
        local flush = false

        handValue = firstCardVal + secondCardVal + thirdCardVal

        if handValue == 19 then
            if (firstCardVal == 14 or firstCardVal == 2 or firstCardVal == 3) and (secondCardVal == 14 or secondCardVal == 2 or secondCardVal == 3) and (thirdCardVal == 14 or thirdCardVal == 2 or thirdCardVal == 3) then
                flush = true
            end
        elseif handValue == 9 then
            if (firstCardVal == 2 or firstCardVal == 3 or firstCardVal == 4) and (secondCardVal == 2 or secondCardVal == 3 or secondCardVal == 4) and (thirdCardVal == 2 or thirdCardVal == 3 or thirdCardVal == 4) then
                flush = true
            end
        elseif handValue == 12 then
            if (firstCardVal == 3 or firstCardVal == 4 or firstCardVal == 5) and (secondCardVal == 3 or secondCardVal == 4 or secondCardVal == 5) and (thirdCardVal == 3 or thirdCardVal == 4 or thirdCardVal == 5) then
                flush = true
            end
        elseif handValue == 15 then
            if (firstCardVal == 4 or firstCardVal == 5 or firstCardVal == 6) and (secondCardVal == 4 or secondCardVal == 5 or secondCardVal == 6) and (thirdCardVal == 4 or thirdCardVal == 5 or thirdCardVal == 6) then
                flush = true
            end
        elseif handValue == 18 then
            if (firstCardVal == 5 or firstCardVal == 6 or firstCardVal == 7) and (secondCardVal == 5 or secondCardVal == 6 or secondCardVal == 7) and (thirdCardVal == 5 or thirdCardVal == 6 or thirdCardVal == 7) then
                flush = true
            end
        elseif handValue == 21 then
            if (firstCardVal == 6 or firstCardVal == 7 or firstCardVal == 8) and (secondCardVal == 6 or secondCardVal == 7 or secondCardVal == 8) and (thirdCardVal == 6 or thirdCardVal == 7 or thirdCardVal == 8) then
                flush = true
            end
        elseif handValue == 24 then
            if (firstCardVal == 7 or firstCardVal == 8 or firstCardVal == 9) and (secondCardVal == 7 or secondCardVal == 8 or secondCardVal == 9) and (thirdCardVal == 7 or thirdCardVal == 8 or thirdCardVal == 9) then
                flush = true
            end
        elseif handValue == 27 then
            if (firstCardVal == 8 or firstCardVal == 9 or firstCardVal == 10) and (secondCardVal == 8 or secondCardVal == 9 or secondCardVal == 10) and (thirdCardVal == 8 or thirdCardVal == 9 or thirdCardVal == 10) then
                flush = true
            end
        elseif handValue == 30 then
            if (firstCardVal == 9 or firstCardVal == 10 or firstCardVal == 11) and (secondCardVal == 9 or secondCardVal == 10 or secondCardVal == 11) and (thirdCardVal == 9 or thirdCardVal == 10 or thirdCardVal == 11) then
                flush = true
            end
        elseif handValue == 33 then
            if (firstCardVal == 10 or firstCardVal == 11 or firstCardVal == 12) and (secondCardVal == 10 or secondCardVal == 11 or secondCardVal == 12) and (thirdCardVal == 10 or thirdCardVal == 11 or thirdCardVal == 12) then
                flush = true
            end
        elseif handValue == 36 then
            if (firstCardVal == 11 or firstCardVal == 12 or firstCardVal == 13) and (secondCardVal == 11 or secondCardVal == 12 or secondCardVal == 13) and (thirdCardVal == 11 or thirdCardVal == 12 or thirdCardVal == 13) then
                flush = true
            end
        elseif handValue == 39 then
            if (firstCardVal == 12 or firstCardVal == 13 or firstCardVal == 14) and (secondCardVal == 12 or secondCardVal == 13 or secondCardVal == 14) and (thirdCardVal == 12 or thirdCardVal == 13 or thirdCardVal == 14) then
                flush = true
            end
        end

        if flush then
            if handValue == 19 then
                handValue = 6
            end

            if getCardType(cardsIndexes[1]) == getCardType(cardsIndexes[2]) and getCardType(cardsIndexes[1]) == getCardType(cardsIndexes[3]) then
                return handValue + 500
            end

            return handValue + 300
        end
    end

    handValue = 0

    if (firstCardVal == secondCardVal) and firstCardVal ~= thirdCardVal then
        if not bParam1 and not bParam2 then
            return (firstCardVal + secondCardVal) + 100
        else
            return thirdCardVal
        end
    elseif (secondCardVal == thirdCardVal) and secondCardVal ~= firstCardVal then
        if not bParam1 and not bParam2 then
            return (secondCardVal + thirdCardVal) + 100
        else
            return firstCardVal
        end
    elseif (thirdCardVal == firstCardVal) and thirdCardVal ~= secondCardVal then
        if not bParam1 and not bParam2 then
            return (firstCardVal + thirdCardVal) + 100
        else
            return secondCardVal
        end
    elseif firstCardVal == secondCardVal and firstCardVal == thirdCardVal then
        return firstCardVal + secondCardVal + thirdCardVal + 400
    elseif getCardType(cardsIndexes[1]) == getCardType(cardsIndexes[2]) and getCardType(cardsIndexes[1]) == getCardType(cardsIndexes[3]) then
        handValue = 200
    end

    if firstCardVal > secondCardVal and firstCardVal > thirdCardVal then
        if bParam1 then
            if secondCardVal > thirdCardVal then
                return handValue + secondCardVal
            else
                return handValue + thirdCardVal
            end
        elseif bParam2 then
            if secondCardVal > thirdCardVal then
                return handValue + thirdCardVal
            else
                return handValue + secondCardVal
            end
        end

        return handValue + firstCardVal
    elseif secondCardVal > firstCardVal and secondCardVal > thirdCardVal then
        if bParam1 then
            if firstCardVal > thirdCardVal then
                return handValue + firstCardVal
            else
                return handValue + thirdCardVal
            end
        elseif bParam2 then
            if firstCardVal > thirdCardVal then
                return handValue + thirdCardVal
            else
                return handValue + firstCardVal
            end
        end

        return handValue + secondCardVal
    elseif thirdCardVal > firstCardVal and thirdCardVal > secondCardVal then
        if bParam1 then
            if firstCardVal > secondCardVal then
                return handValue + firstCardVal
            else
                return handValue + secondCardVal
            end
        elseif bParam2 then
            if firstCardVal > secondCardVal then
                return handValue + secondCardVal
            else
                return handValue + firstCardVal
            end
        end

        return handValue + thirdCardVal
    end

    return handValue
end

function m.FormatHandValue(handValue)
    if handValue > 500 then
        return i18n('casino_poker_straight_flush')
    elseif handValue > 400 then
        return i18n('casino_poker_three_of_a_kind')
    elseif handValue > 300 then
        return i18n('straight')
    elseif handValue > 200 then
        return i18n('flush')
    elseif handValue > 100 then
        if handValue == 128 then
            return i18n('casino_poker_pair_aces')
        elseif handValue == 104 then
            return i18n('casino_poker_pair', '2')
        elseif handValue == 106 then
            return i18n('casino_poker_pair', '3')
        elseif handValue == 108 then
            return i18n('casino_poker_pair', '4')
        elseif handValue == 110 then
            return i18n('casino_poker_pair', '5')
        elseif handValue == 112 then
            return i18n('casino_poker_pair', '6')
        elseif handValue == 114 then
            return i18n('casino_poker_pair', '7')
        elseif handValue == 116 then
            return i18n('casino_poker_pair', '8')
        elseif handValue == 118 then
            return i18n('casino_poker_pair', '9')
        elseif handValue == 120 then
            return i18n('casino_poker_pair', '10')
        elseif handValue == 122 then
            return i18n('casino_poker_pair', i18n('jack'))
        elseif handValue == 124 then
            return i18n('casino_poker_pair', i18n('queen'))
        elseif handValue == 126 then
            return i18n('casino_poker_pair', i18n('king'))
        end
    elseif handValue == 5 then
        return i18n('casino_poker_high_card', '5')
    elseif handValue == 6 then
        return i18n('casino_poker_high_card', '6')
    elseif handValue == 7 then
        return i18n('casino_poker_high_card', '7')
    elseif handValue == 8 then
        return i18n('casino_poker_high_card', '8')
    elseif handValue == 9 then
        return i18n('casino_poker_high_card', '9')
    elseif handValue == 10 then
        return i18n('casino_poker_high_card', '10')
    elseif handValue == 11 then
        return i18n('casino_poker_high_card', i18n('jack'))
    elseif handValue == 12 then
        return i18n('casino_poker_high_card', i18n('queen'))
    elseif handValue == 13 then
        return i18n('casino_poker_high_card', i18n('king'))
    else
        return i18n('casino_poker_high_card', i18n('ace'))
    end

    return i18n('unknown_f')
end

function m.CanDealerPlay(dealerHandValue)
    return dealerHandValue >= 12
end

function m.GetPairMultiplier(handValue)
    if handValue > 500 then
        return 40
    elseif handValue > 400 then
        return 30
    elseif handValue > 300 then
        return 6
    elseif handValue > 200 then
        return 4
    elseif handValue > 100 then
        return 1
    end

    return 0
end

function m.GetAnteMultiplier(handValue)
    if handValue > 500 then
        return 5
    elseif handValue > 400 then
        return 4
    elseif handValue > 300 then
        return 1
    end

    return 0
end

function m.GetPokerResult(dealerHand, playerHand)
    local dealerHandValue = m.GetHandValue(dealerHand)
    local dealerHandValue_2 = m.GetHandValue(dealerHand, true, false)
    local dealerHandValue_3 = m.GetHandValue(dealerHand, false, true)

    local playerHandValue = m.GetHandValue(playerHand)
    local playerHandValue_2 = m.GetHandValue(playerHand, true, false)
    local playerHandValue_3 = m.GetHandValue(playerHand, false, true)

    if m.CanDealerPlay(dealerHandValue) then
        if playerHandValue > dealerHandValue then
            return m.PokerResults.WIN
        elseif playerHandValue < dealerHandValue then
            return m.PokerResults.LOSS
        elseif playerHandValue == dealerHandValue then
            if playerHandValue_2 == dealerHandValue_2 then
                if playerHandValue_3 > dealerHandValue_3 then
                    return m.PokerResults.WIN
                elseif playerHandValue_3 == dealerHandValue_3 then
                    return m.PokerResults.DRAW
                else
                    return m.PokerResults.LOSS
                end
            elseif playerHandValue_2 > dealerHandValue_2 then
                return m.PokerResults.WIN
            else
                return m.PokerResults.LOSS
            end
        end
    else
        return m.PokerResults.DRAW
    end
end

function m.GetBlackjackHandValue(modelsIndexes)
    local handValue = 0
    local acesNumber = 0

    for _, modelIndex in pairs(modelsIndexes) do
        local value = m.BlackjackCardsValues[modelIndex]

        if value == 11 then
            acesNumber += 1
        end

        handValue += value
    end

    if handValue > 21 and acesNumber > 0 then
        for i = 1, acesNumber do
            handValue -= 10

            if handValue <= 21 then
                break
            end
        end
    end

    return handValue
end

local function generateHorseName()
    local randomNumber = math.random(0, 99)
    return (randomNumber < 10) and ('ITH_NAME_00'.. randomNumber) or ('ITH_NAME_0'.. randomNumber)
end

function m.GetUniqueHorseName(used)
    local randomName = generateHorseName()

    while used[randomName] or randomName == 'ITH_NAME_038' do
        randomName = generateHorseName()
        Wait(0)
    end

    used[randomName] = true
    return randomName
end

function m.GetUniqueHorsePresetIndex(used)
    local horsePresetIndex = math.random(#m.InsideTrackHorsesPresets)

    while used[horsePresetIndex] do
        horsePresetIndex = math.random(#m.InsideTrackHorsesPresets)
        Wait(0)
    end

    used[horsePresetIndex] = true
    return horsePresetIndex
end