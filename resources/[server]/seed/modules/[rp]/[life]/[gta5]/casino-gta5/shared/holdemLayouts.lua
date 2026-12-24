--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

m.HoldemDicts = {
    VANILLA_DEALER = 'anim_casino_b@amb@casino@games@threecardpoker@dealer',
    VANILLA_SHARED = 'anim_casino_b@amb@casino@games@shared@dealer@',
    HOLDEM = 'unity@holdem@dealer'
}

m.HoldemLayouts = {
    unity_holdem_table = {
        model = 'unity_holdem_table',
        cardClipPrefix = 't8',
        sceneOrigin = vector3(0.000, 0.019, 0.000),
        seats = {
            { seat = 1, dealerClip = 'p05', chair = vector3(-0.945, 0.879, 0.000), seatBone = vector3(-0.945, 0.879, 0.568), heading = 195.6,
              cardBox = vector3(-0.834, 0.482, 0.950), cardA = vector3(-0.812, 0.488, 0.957), cardB = vector3(-0.856, 0.475, 0.954),
              revealedA = vector3(-0.862, 0.325, 0.954), revealedB = vector3(-0.864, 0.254, 0.953),
              bet = vector3(-0.781, 0.289, 0.950), dealerButton = vector3(-0.940, 0.452, 0.950) },
            { seat = 2, dealerClip = 'p06', chair = vector3(-1.581, 0.234, 0.000), seatBone = vector3(-1.581, 0.234, 0.568), heading = 255.1,
              cardBox = vector3(-1.183, 0.128, 0.950), cardA = vector3(-1.177, 0.151, 0.957), cardB = vector3(-1.189, 0.106, 0.954),
              revealedA = vector3(-1.062, 0.025, 0.954), revealedB = vector3(-1.003, -0.013, 0.953),
              bet = vector3(-0.990, 0.077, 0.950), dealerButton = vector3(-1.211, 0.022, 0.950) },
            { seat = 3, dealerClip = 'p04', chair = vector3(-1.349, -0.641, 0.000), seatBone = vector3(-1.349, -0.641, 0.568), heading = 314.7,
              cardBox = vector3(-1.056, -0.351, 0.950), cardA = vector3(-1.072, -0.335, 0.957), cardB = vector3(-1.040, -0.368, 0.954),
              revealedA = vector3(-0.905, -0.300, 0.954), revealedB = vector3(-0.842, -0.267, 0.953),
              bet = vector3(-0.913, -0.211, 0.950), dealerButton = vector3(-0.978, -0.430, 0.950) },
            { seat = 4, dealerClip = 'p03', chair = vector3(-0.474, -0.912, 0.000), seatBone = vector3(-0.474, -0.912, 0.568), heading = 0.0,
              cardBox = vector3(-0.474, -0.500, 0.950), cardA = vector3(-0.497, -0.500, 0.957), cardB = vector3(-0.451, -0.500, 0.954),
              revealedA = vector3(-0.403, -0.359, 0.954), revealedB = vector3(-0.382, -0.290, 0.953),
              bet = vector3(-0.474, -0.300, 0.950), dealerButton = vector3(-0.364, -0.500, 0.950) },
            { seat = 5, dealerClip = 'p02', chair = vector3(0.474, -0.912, 0.000), seatBone = vector3(0.474, -0.912, 0.568), heading = 0.0,
              cardBox = vector3(0.474, -0.500, 0.950), cardA = vector3(0.451, -0.500, 0.957), cardB = vector3(0.497, -0.500, 0.954),
              revealedA = vector3(0.545, -0.359, 0.954), revealedB = vector3(0.566, -0.290, 0.953),
              bet = vector3(0.474, -0.300, 0.950), dealerButton = vector3(0.584, -0.500, 0.950) },
            { seat = 6, dealerClip = 'p01', chair = vector3(1.349, -0.641, 0.000), seatBone = vector3(1.349, -0.641, 0.568), heading = 45.3,
              cardBox = vector3(1.056, -0.351, 0.950), cardA = vector3(1.040, -0.368, 0.957), cardB = vector3(1.072, -0.335, 0.954),
              revealedA = vector3(1.004, -0.201, 0.954), revealedB = vector3(0.969, -0.139, 0.953),
              bet = vector3(0.913, -0.211, 0.950), dealerButton = vector3(1.133, -0.273, 0.950) },
            { seat = 7, dealerClip = 'p07', chair = vector3(1.581, 0.234, 0.000), seatBone = vector3(1.581, 0.234, 0.568), heading = 104.9,
              cardBox = vector3(1.183, 0.128, 0.950), cardA = vector3(1.189, 0.106, 0.957), cardB = vector3(1.177, 0.151, 0.954),
              revealedA = vector3(1.028, 0.160, 0.954), revealedB = vector3(0.956, 0.161, 0.953),
              bet = vector3(0.990, 0.077, 0.950), dealerButton = vector3(1.155, 0.235, 0.950) },
            { seat = 8, dealerClip = 'p08', chair = vector3(0.945, 0.879, 0.000), seatBone = vector3(0.945, 0.879, 0.568), heading = 164.4,
              cardBox = vector3(0.834, 0.482, 0.950), cardA = vector3(0.856, 0.475, 0.957), cardB = vector3(0.812, 0.488, 0.954),
              revealedA = vector3(0.728, 0.363, 0.954), revealedB = vector3(0.690, 0.302, 0.953),
              bet = vector3(0.781, 0.289, 0.950), dealerButton = vector3(0.728, 0.511, 0.950) }
        },
        community = {
            vector3(-0.280, 0.144, 0.952),
            vector3(-0.140, 0.144, 0.950),
            vector3(0.000, 0.144, 0.949),
            vector3(0.140, 0.144, 0.949),
            vector3(0.280, 0.144, 0.949)
        },
        dealer = {
            stand = vector3(0.004, 0.780, 0.000), heading = 180.0,
            deck = vector3(0.290, 0.313, 0.957),
            muck = vector3(-0.290, 0.313, 0.950),
            chipTray = vector3(0.000, 0.359, 0.950),
            pot = vector3(0.000, 0.000, 0.950)
        }
    },
    unity_holdem_table_small = {
        model = 'unity_holdem_table_small',
        cardClipPrefix = 't4',
        sceneOrigin = vector3(0.000, 0.000, 0.000),
        seats = {
            { seat = 1, dealerClip = 'p04', chair = vector3(-1.109, 0.048, 0.000), seatBone = vector3(-1.109, 0.048, 0.568), heading = 290.0,
              cardBox = vector3(-0.720, 0.189, 0.950), cardA = vector3(-0.728, 0.211, 0.957), cardB = vector3(-0.712, 0.168, 0.954),
              revealedA = vector3(-0.561, 0.174, 0.954), revealedB = vector3(-0.491, 0.177, 0.953),
              bet = vector3(-0.532, 0.258, 0.950), dealerButton = vector3(-0.682, 0.086, 0.950) },
            { seat = 2, dealerClip = 'p03', chair = vector3(-0.449, -0.625, 0.000), seatBone = vector3(-0.449, -0.625, 0.568), heading = 340.0,
              cardBox = vector3(-0.307, -0.235, 0.950), cardA = vector3(-0.329, -0.227, 0.957), cardB = vector3(-0.285, -0.243, 0.954),
              revealedA = vector3(-0.191, -0.127, 0.954), revealedB = vector3(-0.149, -0.069, 0.953),
              bet = vector3(-0.239, -0.047, 0.950), dealerButton = vector3(-0.204, -0.273, 0.950) },
            { seat = 3, dealerClip = 'p02', chair = vector3(0.450, -0.626, 0.000), seatBone = vector3(0.450, -0.626, 0.568), heading = 20.0,
              cardBox = vector3(0.309, -0.237, 0.950), cardA = vector3(0.287, -0.245, 0.957), cardB = vector3(0.330, -0.229, 0.954),
              revealedA = vector3(0.328, -0.080, 0.954), revealedB = vector3(0.323, -0.008, 0.953),
              bet = vector3(0.240, -0.049, 0.950), dealerButton = vector3(0.412, -0.199, 0.950) },
            { seat = 4, dealerClip = 'p01', chair = vector3(1.109, 0.033, 0.000), seatBone = vector3(1.109, 0.033, 0.568), heading = 70.0,
              cardBox = vector3(0.720, 0.175, 0.950), cardA = vector3(0.712, 0.153, 0.957), cardB = vector3(0.728, 0.196, 0.954),
              revealedA = vector3(0.610, 0.289, 0.954), revealedB = vector3(0.552, 0.332, 0.953),
              bet = vector3(0.532, 0.243, 0.950), dealerButton = vector3(0.757, 0.278, 0.950) }
        },
        community = {
            vector3(-0.280, 0.125, 0.952),
            vector3(-0.140, 0.125, 0.950),
            vector3(0.000, 0.125, 0.949),
            vector3(0.140, 0.125, 0.949),
            vector3(0.280, 0.125, 0.949)
        },
        dealer = {
            stand = vector3(0.004, 0.761, 0.000), heading = 180.0,
            deck = vector3(0.290, 0.294, 0.957),
            muck = vector3(-0.290, 0.294, 0.950),
            chipTray = vector3(0.000, 0.433, 0.950),
            pot = vector3(0.000, -0.125, 0.950)
        }
    }
}

local BOARD_CARD_LETTERS <const> = { 'a', 'b', 'c', 'd', 'e' }
local HOLDEM_SEAT_CLIPS <const> = { p05 = true, p06 = true, p07 = true, p08 = true }

function m.HoldemLayoutFor(entity)
    local model = GetEntityModel(entity) & 0xFFFFFFFF

    for key, layout in pairs(m.HoldemLayouts) do
        if (GetHashKey(key) & 0xFFFFFFFF) == model then
            return layout
        end
    end

    return nil
end

function m.HoldemToWorld(entity, localPos)
    return GetOffsetFromEntityInWorldCoords(entity, localPos.x, localPos.y, localPos.z)
end

function m.HoldemHeading(entity, localHeading)
    return (GetEntityHeading(entity) + localHeading) % 360.0
end

function m.HoldemSceneOrigin(entity, layout)
    return m.HoldemToWorld(entity, layout.sceneOrigin), GetEntityRotation(entity, 2)
end

function m.HoldemDealerClip(seat, base, female)
    if base == 'cards_collect' then
        error('m.HoldemDealerClip: use m.HoldemSeatCollectClips(layout, seat, female) for cards_collect', 2)
    end

    local extra = HOLDEM_SEAT_CLIPS[seat.dealerClip] or base == 'deck_deal'
    local shared = base == 'idle_single' or base == 'acknowledge'
    local dict = extra and m.HoldemDicts.HOLDEM or (shared and m.HoldemDicts.VANILLA_SHARED or m.HoldemDicts.VANILLA_DEALER)

    return dict, (female and 'female_' or '') .. base .. '_' .. seat.dealerClip
end

function m.HoldemSeatCollectClips(layout, seat, female)
    local base = ('%s_cards_collect_s%d'):format(layout.cardClipPrefix, seat.seat)
    return m.HoldemDicts.HOLDEM, (female and 'female_' or '') .. base, { base .. '_card_a', base .. '_card_b' }
end

function m.HoldemSeatCardClip(layout, seat, base, card)
    return m.HoldemDicts.HOLDEM, ('%s_%s_s%d_card_%s'):format(layout.cardClipPrefix, base, seat.seat, card)
end

function m.HoldemBoardClips(street, action, female)
    local base = (action == 'deal' and 'deck_deal_' or 'reveal_') .. street
    local cards = street == 'flop' and { base .. '_card_a', base .. '_card_b', base .. '_card_c' } or { base .. '_card' }

    return m.HoldemDicts.HOLDEM, (female and 'female_' or '') .. base, cards
end

function m.HoldemBoardAllClips(action, female)
    local base = action == 'deal' and 'deck_deal_board' or 'reveal_board'
    local cards = {}

    for slot = 1, 5 do
        cards[slot] = ('%s_card_%s'):format(base, BOARD_CARD_LETTERS[slot])
    end

    return m.HoldemDicts.HOLDEM, (female and 'female_' or '') .. base, cards
end

function m.HoldemBoardCollectClips(female, slots)
    local cards = {}

    for slot = 1, slots or 5 do
        cards[slot] = 'cards_collect_self_card_' .. BOARD_CARD_LETTERS[slot]
    end

    return m.HoldemDicts.VANILLA_DEALER, (female and 'female_' or '') .. 'cards_collect_self', m.HoldemDicts.HOLDEM, cards
end
