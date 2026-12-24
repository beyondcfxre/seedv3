--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

m.HoldemSyncDistance = 50.0

local function fromHoldemLayout(source)
    local seats = {}

    for i = #source.seats, 1, -1 do
        local seat = source.seats[i]

        seats[#seats + 1] = {
            seat = seat.seat,
            label = seat.seat,
            chairBone = ('Chair_Base_%02d'):format(seat.seat),
            chairOffset = seat.chair,
            chairPedHeading = seat.heading,
            cardHeading = seat.heading,
            dealerClip = seat.dealerClip,
            cardOffsets = { seat.cardA, seat.cardB },
            revealedOffsets = { seat.revealedA, seat.revealedB },
            betOffset = seat.bet,
            buttonOffset = seat.dealerButton
        }
    end

    return {
        models = { source.model },
        spawnByScript = true,
        cardClipPrefix = source.cardClipPrefix,
        dealerOffset = source.sceneOrigin,
        dealerHeading = 0.0,
        dealerStand = source.dealer.stand,
        dealerPedHeading = source.dealer.heading,
        potOffset = source.dealer.pot,
        deckOffset = source.dealer.deck,
        burnOffset = source.dealer.muck,
        chipTrayOffset = source.dealer.chipTray,
        communityOffsets = source.community,
        communityHeading = 0.0,
        seats = seats
    }
end

m.HoldemTableLayouts = {
    {
        models = {
            'vw_prop_casino_3cardpoker_01',
            'vw_prop_casino_3cardpoker_01b',
            'h4_prop_casino_3cardpoker_01a',
            'h4_prop_casino_3cardpoker_01b',
            'h4_prop_casino_3cardpoker_01c',
            'h4_prop_casino_3cardpoker_01e'
        },
        dealerOffset = vector3(0.0, 0.0, 0.0),
        dealerHeading = 0.0,
        potOffset = vector3(0.0, 0.03, 0.95),
        communityOffsets = m.HoldemLayouts.unity_holdem_table_small.community,
        communityHeading = 0.0,
        seats = {
            { chairBone = 'Chair_Base_04', dealerClip = 'p01', betOffset = vector3(0.59535, 0.200875, 0.95) },
            { chairBone = 'Chair_Base_03', dealerClip = 'p02', betOffset = vector3(0.247825, -0.123625, 0.95) },
            { chairBone = 'Chair_Base_02', dealerClip = 'p03', betOffset = vector3(-0.2804, -0.109775, 0.95) },
            { chairBone = 'Chair_Base_01', dealerClip = 'p04', betOffset = vector3(-0.606975, 0.249675, 0.95) }
        }
    },
    fromHoldemLayout(m.HoldemLayouts.unity_holdem_table),
    fromHoldemLayout(m.HoldemLayouts.unity_holdem_table_small)
}

local layoutsByModel = nil

local function getModelKey(model)
    if type(model) == 'string' then
        model = GetHashKey(model)
    end

    return model and (model & 0xFFFFFFFF) or nil
end

function m.GetHoldemLayout(model)
    if not layoutsByModel then
        layoutsByModel = {}

        for i = 1, #m.HoldemTableLayouts do
            local layout = m.HoldemTableLayouts[i]

            for j = 1, #layout.models do
                layoutsByModel[getModelKey(layout.models[j])] = layout
            end
        end
    end

    return layoutsByModel[getModelKey(model)] or m.HoldemTableLayouts[1]
end

function m.GetHoldemSeatsCount(tableDef)
    return #m.GetHoldemLayout(tableDef.model).seats
end

function m.GetHoldemStakes(tableDef)
    local bigBlind = math.max(2, math.floor(tableDef.bigBlind or CFG.HoldemBigBlind or 100))
    local smallBlind = math.max(1, math.min(bigBlind, math.floor(tableDef.smallBlind or CFG.HoldemSmallBlind or bigBlind // 2)))
    local minBuyIn = math.max(bigBlind, math.floor(tableDef.minBuyIn or CFG.HoldemMinBuyIn or bigBlind * 20))
    local maxBuyIn = math.max(minBuyIn, math.floor(tableDef.maxBuyIn or CFG.HoldemMaxBuyIn or bigBlind * 200))

    return { smallBlind = smallBlind, bigBlind = bigBlind, minBuyIn = minBuyIn, maxBuyIn = maxBuyIn }
end

function m.GetHoldemCardRank(card)
    return m.PokerCardsValues[card]
end

function m.GetHoldemCardSuit(card)
    return (card - 1) // 13
end

m.HoldemHandCategories = {
    HIGH_CARD = 0,
    PAIR = 1,
    TWO_PAIR = 2,
    THREE_OF_A_KIND = 3,
    STRAIGHT = 4,
    FLUSH = 5,
    FULL_HOUSE = 6,
    FOUR_OF_A_KIND = 7,
    STRAIGHT_FLUSH = 8
}

local CATEGORIES <const> = m.HoldemHandCategories

local function encodeScore(category, ranks)
    local score = category

    for i = 1, 5 do
        score = score * 15 + (ranks[i] or 0)
    end

    return score
end

local function getStraightHigh(presentRanks)
    for high = 14, 5, -1 do
        local found = true

        for rank = high, high - 4, -1 do
            if not presentRanks[rank == 1 and 14 or rank] then
                found = false
                break
            end
        end

        if found then
            return high
        end
    end

    return nil
end

function m.EvaluateHoldemHand(cards)
    if #cards == 0 then
        return 0, CATEGORIES.HIGH_CARD, {}
    end

    local counts, presentRanks = {}, {}
    local suitsRanks = { [0] = {}, [1] = {}, [2] = {}, [3] = {} }

    for i = 1, #cards do
        local rank, suit = m.GetHoldemCardRank(cards[i]), m.GetHoldemCardSuit(cards[i])
        local suitRanks = suitsRanks[suit]

        counts[rank] = (counts[rank] or 0) + 1
        presentRanks[rank] = true
        suitRanks[#suitRanks + 1] = rank
    end

    local flushRanks = nil

    for suit = 0, 3 do
        local suitRanks = suitsRanks[suit]

        if #suitRanks >= 5 then
            local suitPresentRanks = {}
            for i = 1, #suitRanks do
                suitPresentRanks[suitRanks[i]] = true
            end

            local straightFlushHigh = getStraightHigh(suitPresentRanks)
            if straightFlushHigh then
                return encodeScore(CATEGORIES.STRAIGHT_FLUSH, { straightFlushHigh }), CATEGORIES.STRAIGHT_FLUSH, { straightFlushHigh }
            end

            table.sort(suitRanks, function(a, b) return a > b end)
            flushRanks = { suitRanks[1], suitRanks[2], suitRanks[3], suitRanks[4], suitRanks[5] }
        end
    end

    local groups = {}
    for rank, count in pairs(counts) do
        groups[#groups + 1] = { rank = rank, count = count }
    end

    table.sort(groups, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end

        return a.rank > b.rank
    end)

    local function getKickers(excludedRanks, amount)
        local kickers = {}

        for rank = 14, 2, -1 do
            if presentRanks[rank] and not excludedRanks[rank] then
                kickers[#kickers + 1] = rank

                if #kickers == amount then
                    break
                end
            end
        end

        return kickers
    end

    local function result(category, ranks)
        return encodeScore(category, ranks), category, ranks
    end

    local first, second = groups[1], groups[2]

    if first.count == 4 then
        return result(CATEGORIES.FOUR_OF_A_KIND, { first.rank, table.unpack(getKickers({ [first.rank] = true }, 1)) })
    end

    if first.count == 3 and second and second.count >= 2 then
        return result(CATEGORIES.FULL_HOUSE, { first.rank, second.rank })
    end

    if flushRanks then
        return result(CATEGORIES.FLUSH, flushRanks)
    end

    local straightHigh = getStraightHigh(presentRanks)
    if straightHigh then
        return result(CATEGORIES.STRAIGHT, { straightHigh })
    end

    if first.count == 3 then
        return result(CATEGORIES.THREE_OF_A_KIND, { first.rank, table.unpack(getKickers({ [first.rank] = true }, 2)) })
    end

    if first.count == 2 and second and second.count == 2 then
        return result(CATEGORIES.TWO_PAIR, { first.rank, second.rank, table.unpack(getKickers({ [first.rank] = true, [second.rank] = true }, 1)) })
    end

    if first.count == 2 then
        return result(CATEGORIES.PAIR, { first.rank, table.unpack(getKickers({ [first.rank] = true }, 3)) })
    end

    return result(CATEGORIES.HIGH_CARD, getKickers({}, 5))
end

local function getComboRanks(category, ranks)
    if category == CATEGORIES.TWO_PAIR then
        return { [ranks[1]] = true, [ranks[2]] = true }
    elseif category == CATEGORIES.PAIR or category == CATEGORIES.THREE_OF_A_KIND or category == CATEGORIES.FOUR_OF_A_KIND or category == CATEGORIES.HIGH_CARD then
        return { [ranks[1]] = true }
    end

    return nil
end

function m.GetHoldemBestCards(cards)
    if #cards == 0 then
        return CATEGORIES.HIGH_CARD, {}, {}, {}
    end

    local best = cards
    local bestScore, category, ranks = m.EvaluateHoldemHand(cards)

    if #cards > 5 then
        bestScore = -1

        local count = #cards
        local hand = {}

        for a = 1, count - 4 do
            for b = a + 1, count - 3 do
                for c = b + 1, count - 2 do
                    for d = c + 1, count - 1 do
                        for e = d + 1, count do
                            hand[1], hand[2], hand[3], hand[4], hand[5] = cards[a], cards[b], cards[c], cards[d], cards[e]

                            local score, handCategory, handRanks = m.EvaluateHoldemHand(hand)
                            if score > bestScore then
                                bestScore, category, ranks = score, handCategory, handRanks
                                best = { hand[1], hand[2], hand[3], hand[4], hand[5] }
                            end
                        end
                    end
                end
            end
        end
    end

    local comboRanks = getComboRanks(category, ranks)
    local wheel = (category == CATEGORIES.STRAIGHT or category == CATEGORIES.STRAIGHT_FLUSH) and ranks[1] == 5
    local ordered, combo = {}, {}

    for i = 1, #best do
        ordered[i] = best[i]
    end

    local function sortValue(card)
        local rank = m.GetHoldemCardRank(card)
        local value = (wheel and rank == 14) and 1 or rank

        if comboRanks and comboRanks[rank] then
            value += 100
        elseif category == CATEGORIES.FULL_HOUSE and rank == ranks[1] then
            value += 100
        end

        return value
    end

    table.sort(ordered, function(x, y)
        local valueX, valueY = sortValue(x), sortValue(y)
        if valueX ~= valueY then
            return valueX > valueY
        end

        return x < y
    end)

    for i = 1, #ordered do
        if not comboRanks or comboRanks[m.GetHoldemCardRank(ordered[i])] then
            combo[#combo + 1] = ordered[i]
        end
    end

    return category, ranks, ordered, combo
end
