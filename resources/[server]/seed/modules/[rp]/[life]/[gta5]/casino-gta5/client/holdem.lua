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

local netEventMod = Modules.Get('net-event')

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local items = Modules.Get('items')

local PLAYER_DICT <const> = 'anim_casino_b@amb@casino@games@threecardpoker@player'
local DEALER_DICT <const> = 'anim_casino_b@amb@casino@games@threecardpoker@dealer'
local DECK_MODEL <const> = `vw_prop_casino_cards_01`
local HIDDEN_CARD_MODEL <const> = `vw_prop_casino_cards_single`
local HOLE_CARD_LETTERS <const> = { 'a', 'b' }
local SELF_CARD_LETTERS <const> = { 'a', 'b', 'c' }
local HOLDEM_DICT <const> = m.HoldemDicts.HOLDEM
local POSE_PHASE <const> = 0.999
local CARD_LANDED_DISTANCE <const> = 0.015
local CARD_STILL_DISTANCE <const> = 0.001
local CARD_AWAY_DISTANCE <const> = 0.05
local MIN_CUT_PHASE <const> = 0.2
local HANDOVER_DISTANCE <const> = 0.005
local HANDOVER_LATEST_PHASE <const> = 0.9
local HANDOVER_OVERLAP_FRAMES <const> = 3
local DEAL_BLEND <const> = 4.0
local DEAL_RATE <const> = 1.3
local CHAIN_LEAD <const> = 0.15
local DEALER_BLEND_OUT <const> = -8.0
local COLLECT_RATE <const> = 1.6
local RUNOUT_GRACE <const> = 1500
local DEALER_RIGHT_HAND_BONE <const> = 28422
local DEALER_LEFT_HAND_BONE <const> = 60309
local DEALER_SCENE_FLAGS <const> = 13
local MAX_ANIMATION_LAG <const> = 8000
local SEAT_WALK_TIMEOUT <const> = 4000
local SEAT_REACHED_DISTANCE <const> = 0.5
local SEAT_LEFT_DISTANCE <const> = 8.0
local UI_REFRESH_INTERVAL <const> = 100
local ALL_IN_CONFIRM_DELAY <const> = 2000
local CHIPS_REFRESH_INTERVAL <const> = 500
local HUD_KEYS_REFRESH_INTERVAL <const> = 2000
local RESULT_DURATION <const> = 6000
local RULES_SEEN_KVP <const> = 'casino:holdemRulesSeen'
local UI_FOCUS_OWNER <const> = 'holdem'
local FIRST_PERSON_VIEW_MODE <const> = 4
local TABLE_CAM_EASE <const> = 1000
local CARDS_FOCUS_AUDIO_SCENE <const> = 'DLC_VW_Casino_Cards_Focus_Hand'
local TABLE_AUDIO_SCENE <const> = 'DLC_VW_Casino_Table_Games'
local FRONTEND_SOUNDS <const> = 'dlc_vw_table_games_frontend_sounds'

local ZERO <const> = vector3(0.0, 0.0, 0.0)
local CARD_CLEARANCE <const> = 0.0015
local MAX_CARD_HALF_THICKNESS <const> = 0.003
local DEFAULT_CARD_BOUNDS <const> = { -0.0005, 0.0005 }

local DISABLED_CONTROLS <const> = { 21, 22, 24, 25, 36, 37, 44, 45, 47, 73, 74, 140, 141, 142, 257, 263, 264 }

local TRACKED_CONTROLS <const> = { m.HoldemFoldControl, m.PokerCheckCallControl, m.PokerRaiseControl, m.PokerAllInControl, m.ChangeCameraControl }

local STREETS <const> = m.HoldemStreets
local ACTIONS <const> = m.HoldemActions
local EVENTS <const> = m.HoldemEvents
local GESTURES <const> = m.HoldemCardGestures

local HAND_CATEGORIES <const> = m.HoldemHandCategories

local STREET_IDS <const> = {
    [STREETS.PREFLOP] = 'preflop',
    [STREETS.FLOP] = 'flop',
    [STREETS.TURN] = 'turn',
    [STREETS.RIVER] = 'river'
}

local ACTION_IDS <const> = {
    [ACTIONS.FOLD] = 'fold',
    [ACTIONS.CHECK] = 'check',
    [ACTIONS.CALL] = 'call',
    [ACTIONS.RAISE] = 'raise',
    [ACTIONS.ALL_IN] = 'allIn'
}

local tables = {}
local session = nil
local joining = nil
local rejoinedTables = {}
local getBetSpot

local function formatChips(amount)
    return SEED.LocalizeCurrency(amount or 0, 'casino_chips', false)
end

local function isJustReleased(control)
    return IsControlJustReleased(0, control) or IsDisabledControlJustReleased(0, control)
end

local function isSessionTable(tv)
    return session ~= nil and session.tv == tv
end

local function playDealerSpeech(tv, speechName)
    if tv.dealerPed and DoesEntityExist(tv.dealerPed) then
        m.PlayDealerSpeech(tv.dealerPed, speechName)
    end
end

local function getAnimTransform(dict, clip, pos, rot, phase)
    local animPos = GetAnimInitialOffsetPosition(dict, clip, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, phase, 2)
    local animRot = GetAnimInitialOffsetRotation(dict, clip, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, phase, 2)

    return animPos, animRot
end

local function getTableKey(casinoId, tableIndex)
    return ('%s:%d'):format(casinoId, tableIndex)
end

local function getTableEntity(tv)
    if tv.tableEntity and DoesEntityExist(tv.tableEntity) then
        return tv.tableEntity
    end

    if tv.tableStreamable then
        local handle = tv.tableStreamable:GetHandle()

        tv.tableEntity = (handle ~= -1 and tv.placedTable == handle) and handle or nil
        return tv.tableEntity
    end

    local model = type(tv.def.model) == 'string' and GetHashKey(tv.def.model) or tv.def.model
    local coords = tv.def.coords
    local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 3.0, model, false, false, false)

    tv.tableEntity = object ~= 0 and object or nil
    return tv.tableEntity
end

local function toTableWorld(tv, offset)
    return GetOffsetFromEntityInWorldCoords(tv.tableEntity, offset.x, offset.y, offset.z)
end

local function getDealerClip(tv, clip)
    return tv.isDealerMale and clip or ('female_' .. clip)
end

local function toTableHeading(tv, heading)
    return GetEntityHeading(tv.tableEntity) + (heading or 0.0)
end

local function getDealerOrigin(tv)
    if tv.dealerOrigin then
        return tv.dealerOrigin[1], tv.dealerOrigin[2]
    end

    local layout = tv.layout
    local tableRot = GetEntityRotation(tv.tableEntity, 2)

    tv.dealerOrigin = { toTableWorld(tv, layout.dealerOffset or ZERO), vector3(tableRot.x, tableRot.y, tableRot.z + (layout.dealerHeading or 0.0)) }
    return tv.dealerOrigin[1], tv.dealerOrigin[2]
end

local function getSeatTransform(tv, seat)
    local cached = tv.seatTransforms[seat]
    if cached then
        return cached[1], cached[2]
    end

    local seatLayout = tv.layout.seats[seat]
    local pos, rot = nil, nil

    if seatLayout.chairBone then
        local boneIndex = GetEntityBoneIndexByName(tv.tableEntity, seatLayout.chairBone)

        if boneIndex ~= -1 then
            pos = GetEntityBonePosition_2(tv.tableEntity, boneIndex)
            rot = vector3(0.0, 0.0, GetEntityBoneRotation(tv.tableEntity, boneIndex).z)
        end
    end

    if not pos then
        local heading = toTableHeading(tv, seatLayout.chairHeading)

        if seatLayout.chairPedHeading then
            local _, idleRot = getAnimTransform(m.sharedPlayerDict, 'idle_cardgames', ZERO, ZERO, 0.0)
            heading = toTableHeading(tv, seatLayout.chairPedHeading) - idleRot.z
        end

        pos = toTableWorld(tv, seatLayout.chairOffset or ZERO)
        rot = vector3(0.0, 0.0, heading)
    end

    tv.seatTransforms[seat] = { pos, rot }
    return pos, rot
end

local function getSeatDealerClip(tv, seat, base)
    return m.HoldemDealerClip(tv.layout.seats[seat], base)
end

local function getSeatCardClip(tv, seat, base, cardIndex)
    local seatLayout = tv.layout.seats[seat]
    local letter = HOLE_CARD_LETTERS[cardIndex]

    if tv.layout.cardClipPrefix then
        return m.HoldemSeatCardClip(tv.layout, seatLayout, base, letter)
    end

    return DEALER_DICT, ('%s_%s_card_%s'):format(base, seatLayout.dealerClip, letter)
end

local function getSeatCollectClips(tv, seat)
    local seatLayout = tv.layout.seats[seat]

    if tv.layout.cardClipPrefix then
        local dict, dealerClip, cardClips = m.HoldemSeatCollectClips(tv.layout, seatLayout)
        return dict, dealerClip, dict, cardClips
    end

    local base = 'cards_collect_' .. seatLayout.dealerClip
    return DEALER_DICT, base, DEALER_DICT, { base .. '_card_a', base .. '_card_b' }
end

local BOARD_STREETS <const> = { [STREETS.FLOP] = 'flop', [STREETS.TURN] = 'turn', [STREETS.RIVER] = 'river' }

local function getBoardSlotStreet(slot)
    if slot <= 3 then
        return 'flop', slot
    end

    return slot == 4 and 'turn' or 'river', 1
end

local cardBounds = nil

local function getCardBounds()
    if not cardBounds and HasModelLoaded(HIDDEN_CARD_MODEL) then
        local minimum, maximum = GetModelDimensions(HIDDEN_CARD_MODEL)
        cardBounds = { math.max(minimum.z, -MAX_CARD_HALF_THICKNESS), math.min(maximum.z, MAX_CARD_HALF_THICKNESS) }
    end

    return cardBounds or DEFAULT_CARD_BOUNDS
end

local function onFelt(offset, layer, faceDown)
    local bounds = getCardBounds()
    local lowest = faceDown and -bounds[2] or bounds[1]
    local thickness = bounds[2] - bounds[1]

    return vector3(offset.x, offset.y, offset.z - lowest + CARD_CLEARANCE + layer * (thickness + CARD_CLEARANCE))
end

local function getHoleCardTransform(tv, seat, cardIndex, state)
    local seatPos, seatRot = getSeatTransform(tv, seat)
    local clip = (state == 'folded' and 'cards_fold_card_' or 'cards_play_card_') .. HOLE_CARD_LETTERS[cardIndex]

    return getAnimTransform(PLAYER_DICT, clip, seatPos, seatRot, 1.0)
end

local function getCommunityCenter(tv)
    if not tv.communityCenter then
        local sum = vector3(0.0, 0.0, 0.0)

        for slot = 1, 5 do
            sum = sum + toTableWorld(tv, tv.layout.communityOffsets[slot])
        end

        tv.communityCenter = sum / 5
    end

    return tv.communityCenter
end

getBetSpot = function(tv, seat)
    if tv.betSpots[seat] then
        return tv.betSpots[seat]
    end

    local seatLayout = tv.layout.seats[seat]
    local spot = nil

    if seatLayout.betOffset then
        spot = toTableWorld(tv, seatLayout.betOffset)
    else
        local cardPos = getHoleCardTransform(tv, seat, 1, 'played')
        local towardBoard = cardPos + (getCommunityCenter(tv) - cardPos) * 0.3

        spot = vector3(towardBoard.x, towardBoard.y, cardPos.z)
    end

    tv.betSpots[seat] = spot
    return spot
end

local function getPotSpot(tv)
    if tv.layout.potOffset then
        return toTableWorld(tv, tv.layout.potOffset)
    end

    local center = getCommunityCenter(tv)
    local tablePos = GetEntityCoords(tv.tableEntity)

    return vector3(center.x + (tablePos.x - center.x) * 0.3, center.y + (tablePos.y - center.y) * 0.3, center.z)
end

local function getButtonSpot(tv, seat)
    local seatLayout = tv.layout.seats[seat]
    if seatLayout.buttonOffset then
        return toTableWorld(tv, seatLayout.buttonOffset)
    end

    return getBetSpot(tv, seat)
end

local function getBurnSpot(tv, burnIndex)
    return toTableWorld(tv, onFelt(tv.layout.burnOffset, burnIndex - 1, true))
end

local function getDeckRestTransform(tv)
    local origin, rot = getDealerOrigin(tv)
    local pos, deckRot = getAnimTransform(DEALER_DICT, 'deck_pick_up_deck', origin, rot, 0.0)

    if tv.layout.deckOffset then
        pos = toTableWorld(tv, tv.layout.deckOffset)
    end

    return pos, deckRot
end

local function getSeatLabel(tv, seat)
    local seatLayout = tv.layout.seats[seat]
    return seatLayout and seatLayout.label or seat
end

local function trackObject(tv, object)
    tv.objects[object] = true
    return object
end

local function deleteObject(tv, object)
    if not object then
        return
    end

    tv.objects[object] = nil
    GAME.DeleteEntity(object)
end

local function placeEntity(entity, pos, rot)
    StopSynchronizedEntityAnim(entity, -1000.0, true)
    SetEntityCoordsNoOffset(entity, pos.x, pos.y, pos.z, false, false, false)

    if rot then
        SetEntityRotation(entity, rot.x, rot.y, rot.z, 2, true)
    end

    FreezeEntityPosition(entity, true)
end

local function spawnCard(tv, model, pos, rot)
    local object = GAME.SpawnObject(model, pos, false, false, true, true)

    SetEntityCollision(object, false, false)
    placeEntity(object, pos, rot)

    return trackObject(tv, object)
end

local function spawnChipStack(tv, amount, pos, heading, playSound)
    local object = GAME.SpawnObject(m.GetChipModelFromAmount(amount), pos, false, false, true, true)

    SetEntityCollision(object, false, false)
    SetEntityHeading(object, heading or 0.0)
    FreezeEntityPosition(object, true)

    if playSound then
        local freeAudioBank = m.RequestAudioBank()
        PlaySoundFromEntity(-1, m.GetChipSoundNameFromAmount(amount), object, 'dlc_vw_table_games_sounds', false, 0)
        freeAudioBank()
    end

    return trackObject(tv, object)
end

local function moveEntities(moves, duration, lift)
    local starts = {}
    for i, move in ipairs(moves) do
        starts[i] = GetEntityCoords(move.entity)
    end

    local startedAt = GetGameTimer()
    local progress = 0.0

    repeat
        progress = math.min(1.0, (GetGameTimer() - startedAt) / duration)
        local eased = progress * progress * (3.0 - 2.0 * progress)
        local height = math.sin(progress * math.pi) * (lift or 0.0)

        for i, move in ipairs(moves) do
            local targetPos = type(move.to) == 'function' and move.to() or move.to
            local pos = starts[i] + (targetPos - starts[i]) * eased

            SetEntityCoordsNoOffset(move.entity, pos.x, pos.y, pos.z + height, false, false, false)
        end

        if progress < 1.0 then
            Wait(0)
        end
    until progress >= 1.0
end

local function gatherToHand(tv, objects)
    local moves = {}

    for i, object in ipairs(objects) do
        StopSynchronizedEntityAnim(object, -1000.0, true)
        moves[i] = { entity = object, to = function() return GetPedBoneCoords(tv.dealerPed, DEALER_RIGHT_HAND_BONE, 0.0, 0.0, 0.0) end }
    end

    moveEntities(moves, 250, 0.03)

    for _, object in ipairs(objects) do
        AttachEntityToEntity(object, tv.dealerPed, GetPedBoneIndex(tv.dealerPed, DEALER_RIGHT_HAND_BONE), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true)
    end
end

local function placeDealerButton(tv, seat, animate)
    local model = tv.layout.buttonModel
    if not model or not seat or not tv.layout.seats[seat] then
        return
    end

    local pos = getButtonSpot(tv, seat)
    local rot = vector3(0.0, 0.0, toTableHeading(tv, tv.layout.seats[seat].cardHeading))

    if not tv.buttonObject then
        tv.buttonObject = trackObject(tv, GAME.SpawnObject(model, pos, false, false, true, true))
        SetEntityCollision(tv.buttonObject, false, false)
    elseif animate then
        moveEntities({ { entity = tv.buttonObject, to = pos } }, 500, 0.03)
    end

    placeEntity(tv.buttonObject, pos, rot)
end

local function setSeatBet(tv, seat, amount, playSound)
    if tv.seatBetAmounts[seat] == amount then
        return
    end

    deleteObject(tv, tv.seatBets[seat])
    tv.seatBets[seat], tv.seatBetAmounts[seat] = nil, nil

    if amount and amount > 0 then
        local _, seatRot = getSeatTransform(tv, seat)
        tv.seatBets[seat] = spawnChipStack(tv, amount, getBetSpot(tv, seat), seatRot.z, playSound)
        tv.seatBetAmounts[seat] = amount
    end
end

local function setPot(tv, amount)
    if tv.potAmount == amount then
        return
    end

    deleteObject(tv, tv.potObject)
    tv.potObject, tv.potAmount = nil, nil

    if amount and amount > 0 then
        local _, rot = getDealerOrigin(tv)
        tv.potObject = spawnChipStack(tv, amount, getPotSpot(tv), rot.z, false)
        tv.potAmount = amount
    end
end

local function deleteSeatCards(tv, seat)
    local seatCards = tv.seatCards[seat]
    if not seatCards then
        return
    end

    for _, object in ipairs(seatCards.objects) do
        deleteObject(tv, object)
    end

    tv.seatCards[seat] = nil
end

local function clearHandVisuals(tv)
    for seat in pairs(tv.seatCards) do
        deleteSeatCards(tv, seat)
    end

    for _, communityCard in pairs(tv.community) do
        deleteObject(tv, communityCard.object)
    end

    for seat in pairs(tv.seatBets) do
        deleteObject(tv, tv.seatBets[seat])
    end

    deleteObject(tv, tv.potObject)

    for object in pairs(tv.objects) do
        if object ~= tv.deck and object ~= tv.buttonObject then
            deleteObject(tv, object)
        end
    end

    tv.seatCards, tv.community, tv.seatBets, tv.seatBetAmounts, tv.burnCards = {}, {}, {}, {}, {}
    tv.potObject, tv.potAmount = nil, nil
end

local function createScene(pos, rot, looped)
    local scene = CreateSynchronizedScene(pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, 2)

    if looped then
        SetSynchronizedSceneLooped(scene, true)
    end

    return scene
end

local function addEntityToScene(entity, scene, dict, clip)
    FreezeEntityPosition(entity, false)
    PlaySynchronizedEntityAnim(entity, scene, clip, dict, 1000.0, 0, 0, 1000.0)
    ForceEntityAiAndAnimationUpdate(entity)
end

local function playDealerClip(tv, dict, clip, entities, looped, blendIn)
    local origin, rot = getDealerOrigin(tv)
    local scene = createScene(origin, rot, looped)

    if entities and #entities > 0 and not looped then
        SetSynchronizedSceneHoldLastFrame(scene, true)
    end

    TaskSynchronizedScene(tv.dealerPed, scene, dict, getDealerClip(tv, clip), blendIn or 2.0, DEALER_BLEND_OUT, DEALER_SCENE_FLAGS, rageE.AF.UPPERBODY, 1000.0, 0)

    for _, sceneEntity in ipairs(entities or {}) do
        addEntityToScene(sceneEntity.entity, scene, sceneEntity.dict or DEALER_DICT, sceneEntity.clip)
    end

    return scene
end

local sceneRates = {}

local function setSceneRate(scene, rate)
    SetSynchronizedSceneRate(scene, rate)
    sceneRates[scene] = rate
end

local function waitScene(tv, gen, scene, dict, clip, untilFn, endPhase)
    local timeoutAt = GetGameTimer() + math.floor(GetAnimDuration(dict, clip) * 1000) + 1500

    while GetGameTimer() < timeoutAt do
        if tv.gen ~= gen then
            return false
        end

        if GetSynchronizedScenePhase(scene) >= (endPhase or 0.99) then
            return true
        end

        if untilFn and untilFn() then
            return true
        end

        Wait(0)
    end

    return tv.gen == gen
end

local function playCardsScene(sceneEntities, origin, rot)
    local scene = createScene(origin, rot, false)
    SetSynchronizedSceneHoldLastFrame(scene, true)

    for _, sceneEntity in ipairs(sceneEntities) do
        addEntityToScene(sceneEntity.entity, scene, sceneEntity.dict or DEALER_DICT, sceneEntity.clip)
    end

    return scene
end

local function poseCards(sceneEntities, origin, rot)
    if #sceneEntities == 0 then
        return
    end

    local scene = playCardsScene(sceneEntities, origin, rot)
    SetSynchronizedScenePhase(scene, POSE_PHASE)

    for _, sceneEntity in ipairs(sceneEntities) do
        ForceEntityAiAndAnimationUpdate(sceneEntity.entity)
    end
end

local function showWhenRunning(objects, scene)
    local timeoutAt = GetGameTimer() + 500

    repeat
        Wait(0)
    until GetSynchronizedScenePhase(scene) > 0.0 or GetGameTimer() > timeoutAt

    for _, object in ipairs(objects) do
        ForceEntityAiAndAnimationUpdate(object)
        SetEntityVisible(object, true, false)
    end
end

local function getCardPos(object)
    local pos = GetWorldPositionOfEntityBone(object, 0)
    if #pos < 0.001 then
        return GetEntityCoords(object)
    end

    return pos
end

local function cardsLandedTest(objects, spots)
    local distances, farthest = {}, {}

    if not spots then
        return function() return false end, distances, farthest
    end

    local last = {}

    return function()
        local landed = true

        for i, object in ipairs(objects) do
            local pos = getCardPos(object)
            local distance = math.huge

            for _, spot in ipairs(spots) do
                distance = math.min(distance, #(pos - spot))
            end

            distances[i] = distance
            farthest[i] = math.max(farthest[i] or 0.0, distance)

            if farthest[i] < CARD_AWAY_DISTANCE or not last[i] or distance > CARD_LANDED_DISTANCE or #(pos - last[i]) > CARD_STILL_DISTANCE then
                landed = false
            end

            last[i] = pos
        end

        return landed
    end, distances, farthest
end

local function copyCards(tv, objects, models)
    local origin = getDealerOrigin(tv)
    local copies = {}

    for i, object in ipairs(objects) do
        copies[i] = spawnCard(tv, models and models[i] or GetEntityModel(object), origin)
        SetEntityAlpha(copies[i], 0, false)
    end

    return copies
end

local function deleteUnderCopy(tv, old)
    m:Thread(function()
        for _ = 1, HANDOVER_OVERLAP_FRAMES do
            Wait(0)
        end

        if DoesEntityExist(old) then
            deleteObject(tv, old)
        end
    end)
end

local function handOverCards(tv, originals, copies)
    local olds, starts, done = { table.unpack(originals) }, {}, {}

    local function handOver(i)
        done[i] = true
        ResetEntityAlpha(copies[i])
        deleteUnderCopy(tv, olds[i])
    end

    for i, copy in ipairs(copies) do
        starts[i] = getCardPos(copy)
    end

    return function(phase)
        for i, copy in ipairs(copies) do
            if not done[i] and (phase >= HANDOVER_LATEST_PHASE or #(getCardPos(copy) - starts[i]) > HANDOVER_DISTANCE) then
                handOver(i)
            end
        end
    end
end

local function startDealerIdle(tv)
    playDealerClip(tv, m.sharedDealerDict, 'idle', nil, true)
end

local function idleUnlessQueued(tv, gen, grace)
    local untilAt = GetGameTimer() + (grace or 0)

    while #tv.queue == 0 and tv.gen == gen and GetGameTimer() < untilAt do
        Wait(0)
    end

    if tv.gen == gen and #tv.queue == 0 then
        startDealerIdle(tv)
    end
end

local function attachDeck(tv)
    if not tv.deck or IsEntityAttachedToEntity(tv.deck, tv.dealerPed) then
        return
    end

    if tv.layout.deckOffset then
        moveEntities({ { entity = tv.deck, to = function() return GetPedBoneCoords(tv.dealerPed, DEALER_LEFT_HAND_BONE, 0.0, 0.0, 0.0) end } }, 150, 0.0)
    end

    FreezeEntityPosition(tv.deck, false)
    AttachEntityToEntity(tv.deck, tv.dealerPed, GetPedBoneIndex(tv.dealerPed, DEALER_LEFT_HAND_BONE), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, true, 2, true)
end

local function resetDeck(tv, animate)
    if not tv.deck then
        return
    end

    local wasAttached = IsEntityAttachedToEntity(tv.deck, tv.dealerPed)
    local restPos, restRot = getDeckRestTransform(tv)

    DetachEntity(tv.deck, true, true)

    if animate and wasAttached and tv.layout.deckOffset then
        moveEntities({ { entity = tv.deck, to = restPos } }, 150, 0.0)
    end

    placeEntity(tv.deck, restPos, restRot)
end

local animEventPhases = {}

local function getAnimEventPhase(dict, clip, event)
    local key = dict .. '/' .. clip .. '/' .. event

    if animEventPhases[key] == nil then
        if not HasAnimDictLoaded(dict) then
            return false
        end

        local found, startPhase = GTA5.FindAnimEventPhase(dict, clip, event)
        animEventPhases[key] = found and startPhase or false
    end

    return animEventPhases[key]
end

local function waitDealerClip(tv, gen, scene, dict, clip, untilFn)
    local dealerClip = getDealerClip(tv, clip)
    local duration = GetAnimDuration(dict, dealerClip) / (sceneRates[scene] or 1.0)
    local endPhase = math.max(0.5, math.min(0.99, 1.0 - CHAIN_LEAD / math.max(duration, 0.01)))
    local blendOutPhase = getAnimEventPhase(dict, dealerClip, 'BLEND_OUT')
    local pickUpPhase = getAnimEventPhase(dict, dealerClip, 'pick_up_deck')
    local putDownPhase = getAnimEventPhase(dict, dealerClip, 'put_down_deck')

    if blendOutPhase then
        endPhase = math.min(endPhase, math.max(MIN_CUT_PHASE, blendOutPhase))
    end

    return waitScene(tv, gen, scene, dict, dealerClip, function()
        local phase = GetSynchronizedScenePhase(scene)

        if tv.deck and pickUpPhase and phase >= pickUpPhase then
            pickUpPhase = false
            attachDeck(tv)
        end

        if tv.deck and putDownPhase and phase >= putDownPhase then
            putDownPhase = false

            if IsEntityAttachedToEntity(tv.deck, tv.dealerPed) then
                resetDeck(tv, true)
            end
        end

        return untilFn ~= nil and untilFn() or false
    end, endPhase)
end

local function pickUpDeck(tv, gen)
    if not tv.deck or IsEntityAttachedToEntity(tv.deck, tv.dealerPed) then
        return
    end

    local scene = playDealerClip(tv, DEALER_DICT, 'deck_pick_up')
    waitDealerClip(tv, gen, scene, DEALER_DICT, 'deck_pick_up')

    if tv.gen == gen then
        attachDeck(tv)
    end
end

local function putDownDeck(tv, gen)
    if not tv.deck or not IsEntityAttachedToEntity(tv.deck, tv.dealerPed) then
        return
    end

    local scene = playDealerClip(tv, DEALER_DICT, 'deck_put_down')
    waitDealerClip(tv, gen, scene, DEALER_DICT, 'deck_put_down')
    resetDeck(tv)
end

local function playPlayerClip(dict, clip, flags, phaseToWaitFor)
    if not session then
        return
    end

    local playerPed = CPlayer().Ped
    local seatPos, seatRot = getSeatTransform(session.tv, session.seat)
    local animPos, animRot = getAnimTransform(dict, clip, seatPos, seatRot, 0.0)

    TaskPlayAnimAdvanced(playerPed, dict, clip, animPos.x, animPos.y, animPos.z, 0.0, 0.0, animRot.z, 8.0, -8.0, -1, flags, 0.0, 2, 0)

    if phaseToWaitFor then
        local timeoutAt = GetGameTimer() + math.floor(GetAnimDuration(dict, clip) * 1000) + 1000

        while GetEntityAnimCurrentTime(playerPed, dict, clip) < phaseToWaitFor and GetGameTimer() < timeoutAt do
            Wait(0)
        end
    end
end

local function startPlayerIdle()
    playPlayerClip(m.sharedPlayerDict, 'idle_cardgames', rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
end

local function threadPedClips(run)
    local current = session
    current.pedClips += 1

    m:Thread(function()
        run()
        current.pedClips -= 1
    end)
end

local function setLookingAtCards(looking)
    if not session or session.lookingAtCards == looking then
        return
    end

    session.lookingAtCards = looking

    if looking then
        session.previousViewMode = GetFollowPedCamViewMode()
        SetFollowPedCamViewMode(FIRST_PERSON_VIEW_MODE)
        StartAudioScene(CARDS_FOCUS_AUDIO_SCENE)
    else
        SetFollowPedCamViewMode(session.previousViewMode or 0)
        StopAudioScene(CARDS_FOCUS_AUDIO_SCENE)
    end
end

local function playSeatCardsClip(tv, seat, clipPrefix, looped, objects)
    local seatPos, seatRot = getSeatTransform(tv, seat)
    local entities = {}

    for i, object in ipairs(objects or tv.seatCards[seat].objects) do
        entities[i] = { entity = object, dict = PLAYER_DICT, clip = ('%s_card_%s'):format(clipPrefix, HOLE_CARD_LETTERS[i]) }
    end

    local scene = createScene(seatPos, seatRot, looped)

    if not looped then
        SetSynchronizedSceneHoldLastFrame(scene, true)
    end

    for _, sceneEntity in ipairs(entities) do
        addEntityToScene(sceneEntity.entity, scene, sceneEntity.dict, sceneEntity.clip)
    end

    return scene
end

local function canPickUpCards(seatCards)
    return (seatCards.state == 'dealt' or seatCards.state == 'played') and not seatCards.settling
end

local function pickUpSeatCards(tv, gen, seat)
    local seatCards = tv.seatCards[seat]
    if not seatCards or not canPickUpCards(seatCards) then
        return
    end

    seatCards.state = 'held'

    local scene = playSeatCardsClip(tv, seat, 'cards_pickup')
    waitScene(tv, gen, scene, PLAYER_DICT, 'cards_pickup_card_a', function()
        return GetSynchronizedScenePhase(scene) >= 0.5
    end)

    if tv.gen ~= gen or seatCards.state ~= 'held' or tv.seatCards[seat] ~= seatCards then
        return
    end

    playSeatCardsClip(tv, seat, 'cards_idle', true)
end

local function startPutDownSeatCards(tv, seat, toState)
    local seatCards = tv.seatCards[seat]
    if not seatCards or seatCards.state ~= 'held' then
        return nil
    end

    seatCards.state = toState
    seatCards.settling = true

    local clipPrefix = toState == 'folded' and 'cards_fold' or 'cards_play'
    return playSeatCardsClip(tv, seat, clipPrefix), seatCards, clipPrefix .. '_card_a'
end

local function putDownSeatCards(tv, gen, seat, toState)
    local scene, seatCards, clip = startPutDownSeatCards(tv, seat, toState)
    if not scene then
        return
    end

    waitScene(tv, gen, scene, PLAYER_DICT, clip)
    seatCards.settling = false
end

local function waitCardsSettled(seatCards)
    local timeoutAt = GetGameTimer() + 4000

    while seatCards.settling and GetGameTimer() < timeoutAt do
        Wait(0)
    end
end

local function putDownLocalCards(toState)
    if not session then
        return
    end

    local tv, seat = session.tv, session.seat
    local seatCards = tv.seatCards[seat]
    if not seatCards or seatCards.state ~= 'held' then
        return
    end

    local gen = tv.gen
    setLookingAtCards(false)

    m:Thread(function()
        putDownSeatCards(tv, gen, seat, toState)
    end)

    playPlayerClip(PLAYER_DICT, toState == 'folded' and 'cards_fold' or 'cards_play', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
    startPlayerIdle()
end

local function pickUpLocalCards()
    if not session then
        return
    end

    local tv, seat = session.tv, session.seat
    local seatCards = tv.seatCards[seat]
    if not seatCards or not canPickUpCards(seatCards) then
        return
    end

    local gen = tv.gen
    m:EmitServer('holdemCardsGesture', GESTURES.PICKUP)
    setLookingAtCards(true)

    m:Thread(function()
        pickUpSeatCards(tv, gen, seat)
    end)

    playPlayerClip(PLAYER_DICT, 'cards_pickup', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.5)

    if session and session.tv == tv and seatCards.state == 'held' then
        playPlayerClip(PLAYER_DICT, 'cards_idle', rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
    end
end

local function getSeatCardEntities(tv, seat, base, objects)
    local entities = {}

    for i = 1, 2 do
        local dict, clip = getSeatCardClip(tv, seat, base, i)
        entities[i] = { entity = objects[i], dict = dict, clip = clip }
    end

    return entities
end

local function getSeatCardSpots(tv, seat, revealed)
    local offsets = revealed and tv.layout.seats[seat].revealedOffsets or tv.layout.seats[seat].cardOffsets
    return offsets and { toTableWorld(tv, offsets[1]), toTableWorld(tv, offsets[2]) } or nil
end

local function dealSeatCards(tv, gen, seat, models)
    deleteSeatCards(tv, seat)

    local origin = getDealerOrigin(tv)
    local objects = {}

    for i = 1, 2 do
        objects[i] = spawnCard(tv, models[i], origin)
        SetEntityVisible(objects[i], false, false)
    end

    local seatCards = { objects = objects, models = models, state = 'dealt' }
    tv.seatCards[seat] = seatCards

    local entities = getSeatCardEntities(tv, seat, 'deck_deal', objects)
    local dealerDict, dealerClip = getSeatDealerClip(tv, seat, 'deck_deal')
    local scene = playDealerClip(tv, dealerDict, dealerClip, entities, false, DEAL_BLEND)
    setSceneRate(scene, DEAL_RATE)

    local spots = getSeatCardSpots(tv, seat, false)
    local landed, _, farthest = cardsLandedTest(objects, spots)
    local chainedBy = 'its end'

    showWhenRunning(objects, scene)
    waitDealerClip(tv, gen, scene, dealerDict, dealerClip, function()
        if landed() and GetSynchronizedScenePhase(scene) >= MIN_CUT_PHASE then
            chainedBy = 'its cards landed'
            return true
        end

        return false
    end)

    if DEV then
        print(('holdem: %s (seat %s) handed over at phase %.2f, %s'):format(getDealerClip(tv, dealerClip), tostring(getSeatLabel(tv, seat)), GetSynchronizedScenePhase(scene), chainedBy))

        for i, sceneEntity in ipairs(entities) do
            if spots and farthest[i] and farthest[i] < CARD_AWAY_DISTANCE then
                IO.Warn(('holdem: %s lay on the spots of seat %s from its start (%.1f cm from them at most, by its root bone), the deal played to its end'):format(
                    sceneEntity.clip, tostring(getSeatLabel(tv, seat)), farthest[i] * 100))
            end
        end
    end
end

local function prepareRevealCards(tv, order, reveals)
    local origin, rot = getDealerOrigin(tv)

    for _, seat in ipairs(order or {}) do
        local seatCards = tv.seatCards[seat]
        local cards = reveals and reveals[seat]

        if seatCards and cards and not seatCards.prepared then
            local models = { m.CardsModels[cards[1]] or seatCards.models[1], m.CardsModels[cards[2]] or seatCards.models[2] }

            if models[1] ~= seatCards.models[1] or models[2] ~= seatCards.models[2] then
                local copies = copyCards(tv, seatCards.objects, models)

                poseCards(getSeatCardEntities(tv, seat, 'deck_deal', copies), origin, rot)
                seatCards.prepared = { objects = copies, models = models }
            end
        end
    end
end

local function revealSeatsCards(tv, gen, order, reveals)
    local localSeat = isSessionTable(tv) and session.seat or nil
    local puttingDown = {}

    for _, seat in ipairs(order or {}) do
        if seat ~= localSeat and reveals and reveals[seat] then
            local scene, seatCards, clip = startPutDownSeatCards(tv, seat, 'played')

            if scene then
                puttingDown[#puttingDown + 1] = { scene = scene, seatCards = seatCards, clip = clip }
            end
        end
    end

    if localSeat and reveals and reveals[localSeat] then
        putDownLocalCards('played')
    end

    for _, putDown in ipairs(puttingDown) do
        waitScene(tv, gen, putDown.scene, PLAYER_DICT, putDown.clip)
        putDown.seatCards.settling = false
    end

    for _, seat in ipairs(order or {}) do
        if tv.seatCards[seat] then
            waitCardsSettled(tv.seatCards[seat])
        end
    end

    if tv.gen ~= gen then
        return
    end

    prepareRevealCards(tv, order, reveals)

    local origin, rot = getDealerOrigin(tv)
    local turning = {}
    local duration = 0.0

    for _, seat in ipairs(order or {}) do
        local seatCards = tv.seatCards[seat]

        if seatCards and reveals and reveals[seat] and tv.layout.seats[seat] then
            local prepared = seatCards.prepared
            local players = prepared and prepared.objects or seatCards.objects

            local entities = getSeatCardEntities(tv, seat, seatCards.state == 'played' and 'reveal_played' or 'reveal_blind', players)

            turning[#turning + 1] = {
                seatCards = seatCards,
                scene = playCardsScene(entities, origin, rot),
                handOver = prepared and handOverCards(tv, seatCards.objects, players) or function() end
            }
            duration = math.max(duration, GetAnimDuration(entities[1].dict, entities[1].clip))

            if prepared then
                seatCards.objects, seatCards.models, seatCards.prepared = prepared.objects, prepared.models, nil
            end
        end
    end

    local timeoutAt = GetGameTimer() + math.floor(duration * 1000) + 1500
    local pending = #turning

    while pending > 0 and tv.gen == gen do
        pending = 0

        for _, seatTurn in ipairs(turning) do
            if not seatTurn.done then
                local phase = GetSynchronizedScenePhase(seatTurn.scene)
                seatTurn.handOver(phase)

                if phase >= 0.99 or GetGameTimer() > timeoutAt then
                    seatTurn.done = true
                    seatTurn.handOver(1.0)
                    seatTurn.seatCards.state = 'revealed'
                else
                    pending += 1
                end
            end
        end

        if pending > 0 then
            Wait(0)
        end
    end
end

local function collectSeatCards(tv, gen, seat)
    local seatCards = tv.seatCards[seat]
    if not seatCards then
        return
    end

    waitCardsSettled(seatCards)

    local dealerDict, dealerClip, cardsDict, cardClips = getSeatCollectClips(tv, seat)
    local entities = nil

    if seatCards.state == 'revealed' then
        entities = {}

        for i = 1, 2 do
            entities[i] = { entity = seatCards.objects[i], dict = cardsDict, clip = cardClips[i] }
        end
    end

    local scene = playDealerClip(tv, dealerDict, dealerClip, entities)
    local gathered = entities ~= nil
    local hidePhase = getAnimEventPhase(dealerDict, getDealerClip(tv, dealerClip), 'HideCards')

    setSceneRate(scene, COLLECT_RATE)

    waitDealerClip(tv, gen, scene, dealerDict, dealerClip, function()
        local phase = GetSynchronizedScenePhase(scene)

        if not gathered and phase >= 0.3 then
            gathered = true
            gatherToHand(tv, seatCards.objects)
        end

        if hidePhase and phase >= hidePhase then
            deleteSeatCards(tv, seat)
        end

        return tv.seatCards[seat] == nil and phase >= 0.6
    end)

    deleteSeatCards(tv, seat)
end

local function collectCommunity(tv, gen)
    local entities, looseCards = {}, {}
    local boardCards = {}

    for slot = 1, 5 do
        local communityCard = tv.community[slot]

        if communityCard and #boardCards == slot - 1 then
            boardCards[slot] = communityCard.object
        elseif communityCard then
            looseCards[#looseCards + 1] = communityCard.object
        end
    end

    local dealerDict, dealerClip, cardsDict, cardClips = m.HoldemBoardCollectClips(false, #boardCards)
    for slot, object in ipairs(boardCards) do
        entities[slot] = { entity = object, dict = cardsDict, clip = cardClips[slot] }
    end

    for _, object in ipairs(tv.burnCards) do
        looseCards[#looseCards + 1] = object
    end

    if #entities == 0 and #looseCards == 0 then
        return
    end

    local function deleteBoard()
        for slot, communityCard in pairs(tv.community) do
            deleteObject(tv, communityCard.object)
            tv.community[slot] = nil
        end

        for _, object in ipairs(tv.burnCards) do
            deleteObject(tv, object)
        end

        tv.burnCards = {}
    end

    local scene = playDealerClip(tv, dealerDict, dealerClip, entities)
    local gathered = #looseCards == 0
    local hidePhase = getAnimEventPhase(dealerDict, getDealerClip(tv, dealerClip), 'HideCards')

    setSceneRate(scene, COLLECT_RATE)

    waitDealerClip(tv, gen, scene, dealerDict, dealerClip, function()
        local phase = GetSynchronizedScenePhase(scene)

        if not gathered and phase >= 0.3 then
            gathered = true
            gatherToHand(tv, looseCards)
        end

        if hidePhase and phase >= hidePhase then
            deleteBoard()
        end

        return false
    end)

    deleteBoard()
end

local function dealStreet(tv, gen, street, cards, wholeBoard)
    local streetName = BOARD_STREETS[street]
    local firstSlot = (wholeBoard or street == STREETS.FLOP) and 1 or (street == STREETS.TURN and 4 or 5)
    local origin = getDealerOrigin(tv)
    local objects = {}

    for i, card in ipairs(cards) do
        objects[i] = spawnCard(tv, m.CardsModels[card], origin)
        SetEntityVisible(objects[i], false, false)
        tv.community[firstSlot + i - 1] = { object = objects[i], card = card }
    end

    pickUpDeck(tv, gen)
    if tv.gen ~= gen then
        return
    end

    if tv.layout.burnOffset then
        for _ = 1, wholeBoard and 3 or 1 do
            local burnIndex = #tv.burnCards + 1
            tv.burnCards[burnIndex] = spawnCard(tv, HIDDEN_CARD_MODEL, getBurnSpot(tv, burnIndex), vector3(180.0, 0.0, toTableHeading(tv, tv.layout.dealerPedHeading)))
        end
    end

    local function playBoardClip(action)
        local dict, dealerClip, cardClips = nil, nil, nil

        if wholeBoard then
            dict, dealerClip, cardClips = m.HoldemBoardAllClips(action)
        else
            dict, dealerClip, cardClips = m.HoldemBoardClips(streetName, action)
        end

        local entities = {}

        for i, object in ipairs(objects) do
            if cardClips[i] then
                entities[#entities + 1] = { entity = object, dict = dict, clip = cardClips[i] }
            end
        end

        local scene = playDealerClip(tv, dict, dealerClip, entities)

        if action == 'deal' then
            showWhenRunning(objects, scene)
        end

        return waitDealerClip(tv, gen, scene, dict, dealerClip)
    end

    if not playBoardClip('deal') then
        return
    end

    putDownDeck(tv, gen)

    if tv.gen ~= gen or not playBoardClip('reveal') then
        return
    end

    for i = 1, #objects do
        local communityCard = tv.community[firstSlot + i - 1]
        if communityCard then
            communityCard.faceUp = true
        end
    end
end

local function collectBetsToPot(tv, potAmount)
    local moves = {}
    local potSpot = getPotSpot(tv)

    for _, object in pairs(tv.seatBets) do
        moves[#moves + 1] = { entity = object, to = potSpot }
    end

    if #moves > 0 then
        moveEntities(moves, 450, 0.04)
    end

    for seat in pairs(tv.seatBets) do
        deleteObject(tv, tv.seatBets[seat])
    end

    tv.seatBets, tv.seatBetAmounts = {}, {}
    setPot(tv, potAmount)
end

local function isReady(tv)
    return tv.ready == true and tv.dealerPed ~= nil and DoesEntityExist(tv.dealerPed) and tv.tableEntity ~= nil and DoesEntityExist(tv.tableEntity)
end

local function getMyHoleCards(tv, handId)
    if isSessionTable(tv) and tv.myHoleCards and tv.myHoleCards.handId == handId then
        return tv.myHoleCards.cards
    end

    return nil
end

local function syncStatic(tv)
    tv.gen += 1
    clearHandVisuals(tv)

    if not isReady(tv) then
        return
    end

    resetDeck(tv)
    startDealerIdle(tv)

    if isSessionTable(tv) then
        setLookingAtCards(false)
        m:Thread(startPlayerIdle)
    end

    local snapshot = tv.snapshot
    if not snapshot or not snapshot.inHand then
        return
    end

    local myCards = getMyHoleCards(tv, snapshot.handId)
    local origin, rot = getDealerOrigin(tv)

    for seat, seatSnapshot in pairs(snapshot.seats or {}) do
        if tv.layout.seats[seat] then
            if snapshot.dealt and seatSnapshot.inHand and not seatSnapshot.folded then
                local revealedCards = snapshot.reveals and snapshot.reveals[seat]
                local knownCards = revealedCards or (isSessionTable(tv) and session.seat == seat and myCards) or nil
                local state = revealedCards and 'revealed' or 'dealt'
                local objects, models = {}, {}

                for i = 1, 2 do
                    models[i] = knownCards and m.CardsModels[knownCards[i]] or HIDDEN_CARD_MODEL
                    objects[i] = spawnCard(tv, models[i], origin)
                end

                poseCards(getSeatCardEntities(tv, seat, revealedCards and 'reveal_blind' or 'deck_deal', objects), origin, rot)

                tv.seatCards[seat] = { objects = objects, models = models, state = state }
            end

            setSeatBet(tv, seat, seatSnapshot.bet, false)
        end
    end

    local boardEntities = {}

    for slot, card in ipairs(snapshot.community or {}) do
        local object = spawnCard(tv, m.CardsModels[card], origin)
        local streetName, index = getBoardSlotStreet(slot)
        local dict, _, cardClips = m.HoldemBoardClips(streetName, 'reveal')

        boardEntities[#boardEntities + 1] = { entity = object, dict = dict, clip = cardClips[index] }
        tv.community[slot] = { object = object, card = card, faceUp = true }
    end

    poseCards(boardEntities, origin, rot)

    local communityCount = #(snapshot.community or {})
    if tv.layout.burnOffset and communityCount >= 3 then
        local burnRot = vector3(180.0, 0.0, toTableHeading(tv, tv.layout.dealerPedHeading))

        for i = 1, communityCount - 2 do
            tv.burnCards[i] = spawnCard(tv, HIDDEN_CARD_MODEL, getBurnSpot(tv, i), burnRot)
        end
    end

    placeDealerButton(tv, snapshot.button, false)
    setPot(tv, snapshot.pot)
end

local function enqueue(tv, run, mayWait)
    tv.queue[#tv.queue + 1] = { run = run, queuedAt = GetGameTimer(), mayWait = mayWait }

    if tv.queueRunning then
        return
    end

    tv.queueRunning = true

    m:Thread(function()
        while #tv.queue > 0 do
            local entry = table.remove(tv.queue, 1)

            if isReady(tv) then
                if not entry.mayWait and GetGameTimer() - entry.queuedAt > MAX_ANIMATION_LAG then
                    table.wipe(tv.queue)
                    syncStatic(tv)
                else
                    local success, err = pcall(entry.run, tv.gen)

                    if not success then
                        IO.Warn(('holdem: animation of table %s failed, resynced (%s)'):format(tv.key, tostring(err)))
                        syncStatic(tv)
                    end
                end
            end
        end

        tv.queueRunning = false
    end)
end

local EVENT_ANIMATIONS = {}

EVENT_ANIMATIONS[EVENTS.HAND_START] = function(tv, gen, payload)
    clearHandVisuals(tv)
    playDealerSpeech(tv, 'MINIGAME_DEALER_PLACE_CHIPS')
    placeDealerButton(tv, payload.button, true)

    for seat, amount in pairs(payload.posted or {}) do
        setSeatBet(tv, seat, amount, true)
    end

    pickUpDeck(tv, gen)
    if tv.gen ~= gen then
        return
    end

    local origin = getDealerOrigin(tv)
    local spareCards, entities = {}, {}

    for i, letter in ipairs(SELF_CARD_LETTERS) do
        spareCards[i] = spawnCard(tv, HIDDEN_CARD_MODEL, origin)
        SetEntityVisible(spareCards[i], false, false)
        entities[i] = { entity = spareCards[i], clip = 'deck_shuffle_card_' .. letter }
    end

    local scene = playDealerClip(tv, DEALER_DICT, 'deck_shuffle', entities)
    local showPhase = getAnimEventPhase(DEALER_DICT, getDealerClip(tv, 'deck_shuffle'), 'ShowCards')

    waitDealerClip(tv, gen, scene, DEALER_DICT, 'deck_shuffle', function()
        if showPhase and GetSynchronizedScenePhase(scene) >= showPhase then
            for _, object in ipairs(spareCards) do
                SetEntityVisible(object, true, false)
            end
        end

        return false
    end)

    for _, object in ipairs(spareCards) do
        deleteObject(tv, object)
    end

    if tv.gen == gen then
        playDealerClip(tv, DEALER_DICT, 'deck_idle', nil, true)
    end
end

EVENT_ANIMATIONS[EVENTS.DEAL] = function(tv, gen, payload, snapshot)
    local myCards = getMyHoleCards(tv, snapshot.handId)

    for _, seat in ipairs(payload.seats or {}) do
        if tv.gen ~= gen then
            return
        end

        if tv.layout.seats[seat] then
            local isMine = myCards ~= nil and isSessionTable(tv) and session.seat == seat
            local models = {
                isMine and m.CardsModels[myCards[1]] or HIDDEN_CARD_MODEL,
                isMine and m.CardsModels[myCards[2]] or HIDDEN_CARD_MODEL
            }

            dealSeatCards(tv, gen, seat, models)
        end
    end

    if tv.gen ~= gen then
        return
    end

    putDownDeck(tv, gen)
    idleUnlessQueued(tv, gen)
end

EVENT_ANIMATIONS[EVENTS.TURN] = function(tv, gen, payload)
    if not tv.layout.seats[payload.seat] then
        return
    end

    local dict, clip = getSeatDealerClip(tv, payload.seat, 'idle_single')
    playDealerClip(tv, dict, clip, nil, true)
end

EVENT_ANIMATIONS[EVENTS.ACTION] = function(tv, gen, payload)
    local seat = payload.seat
    if not tv.layout.seats[seat] then
        return
    end

    local seatCards = tv.seatCards[seat]
    local isMine = isSessionTable(tv) and session.seat == seat

    if seatCards and seatCards.state == 'held' and not isMine then
        if payload.action == ACTIONS.FOLD then
            putDownSeatCards(tv, gen, seat, 'folded')
        elseif payload.action ~= ACTIONS.CHECK or payload.auto then
            putDownSeatCards(tv, gen, seat, 'played')
        end
    end

    if tv.gen ~= gen then
        return
    end

    if (payload.committed or 0) > 0 then
        setSeatBet(tv, seat, payload.streetBet, true)
    end

    local acknowledgeDict, acknowledgeClip = getSeatDealerClip(tv, seat, 'acknowledge')
    playDealerClip(tv, acknowledgeDict, acknowledgeClip)
end

EVENT_ANIMATIONS[EVENTS.STREET] = function(tv, gen, payload, snapshot)
    collectBetsToPot(tv, snapshot.pot)

    if not (payload.runout and tv.runoutHand == snapshot.handId) then
        playDealerSpeech(tv, 'MINIGAME_DEALER_CLOSED_BETS')
    end

    tv.runoutHand = payload.runout and snapshot.handId or nil
    dealStreet(tv, gen, payload.street, payload.cards or {}, payload.board)
    idleUnlessQueued(tv, gen, payload.runout and RUNOUT_GRACE or nil)
end

EVENT_ANIMATIONS[EVENTS.SHOWDOWN] = function(tv, gen, payload, snapshot)
    prepareRevealCards(tv, payload.order, snapshot.reveals)
    collectBetsToPot(tv, snapshot.pot)

    startDealerIdle(tv)
    revealSeatsCards(tv, gen, payload.order, snapshot.reveals)
end

local function playLocalReaction(tv, payload, snapshot)
    if not isSessionTable(tv) then
        return
    end

    local seatSnapshot = snapshot.seats and snapshot.seats[session.seat]
    if not seatSnapshot or not seatSnapshot.inHand then
        return
    end

    local won = (payload.payouts and payload.payouts[session.seat]) or 0
    local total = seatSnapshot.total or 0
    local reaction = nil

    if won > 0 then
        reaction = won >= total * 3 and 'reaction_great_var_0%d' or 'reaction_good_var_0%d'
    elseif payload.showdown and not seatSnapshot.folded then
        reaction = (seatSnapshot.allIn or total >= (snapshot.bigBlind or 1) * 20) and 'reaction_terrible_var_0%d' or 'reaction_bad_var_0%d'
    end

    if not reaction then
        return
    end

    local clip = reaction:format(math.random(4))
    if not CPlayer.IsPedMale() then
        clip = 'female_' .. clip
    end

    local seatCards = tv.seatCards[session.seat]
    if seatCards and seatCards.state == 'held' then
        putDownLocalCards('played')
    end

    if not session or session.tv ~= tv then
        return
    end

    PlayFacialAnim(CPlayer().Ped, clip .. '_facial', m.sharedPlayerDict)
    playPlayerClip(m.sharedPlayerDict, clip, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
    startPlayerIdle()
end

EVENT_ANIMATIONS[EVENTS.AWARD] = function(tv, gen, payload, snapshot)
    collectBetsToPot(tv, tv.potAmount)

    local moves, stacks = {}, {}
    local potSpot = getPotSpot(tv)
    local _, dealerRot = getDealerOrigin(tv)

    for _, winnings in ipairs({ payload.payouts or {}, payload.refunds or {} }) do
        for seat, amount in pairs(winnings) do
            if amount > 0 and tv.layout.seats[seat] then
                local stack = spawnChipStack(tv, amount, potSpot, dealerRot.z, false)

                stacks[#stacks + 1] = stack
                moves[#moves + 1] = { entity = stack, to = getBetSpot(tv, seat) }
            end
        end
    end

    if (payload.rake or 0) > 0 and tv.layout.chipTrayOffset then
        local rakeStack = spawnChipStack(tv, payload.rake, potSpot, dealerRot.z, false)

        stacks[#stacks + 1] = rakeStack
        moves[#moves + 1] = { entity = rakeStack, to = toTableWorld(tv, tv.layout.chipTrayOffset) }
    end

    setPot(tv, 0)

    if #moves > 0 then
        moveEntities(moves, 650, 0.06)
    end

    if isSessionTable(tv) then
        if (payload.payouts or {})[session.seat] then
            PlaySoundFrontend(-1, 'DLC_VW_WIN_CHIPS', FRONTEND_SOUNDS, true)
        end

        threadPedClips(function()
            playLocalReaction(tv, payload, snapshot)
        end)
    end

    local waitUntil = GetGameTimer() + 1800
    while GetGameTimer() < waitUntil and tv.gen == gen do
        Wait(0)
    end

    for _, stack in ipairs(stacks) do
        tv.objects[stack] = nil
        m.CleanChipDelete(stack)
    end
end

EVENT_ANIMATIONS[EVENTS.HAND_END] = function(tv, gen)
    playDealerSpeech(tv, 'MINIGAME_DEALER_ANOTHER_GO')

    if next(tv.seatCards) or next(tv.community) then
        pickUpDeck(tv, gen)

        for seat = 1, #tv.layout.seats do
            if tv.gen ~= gen then
                return
            end

            if tv.seatCards[seat] then
                collectSeatCards(tv, gen, seat)
            end
        end

        if tv.gen ~= gen then
            return
        end

        collectCommunity(tv, gen)

        if tv.gen ~= gen then
            return
        end

        putDownDeck(tv, gen)
    end

    if tv.gen == gen then
        clearHandVisuals(tv)
        idleUnlessQueued(tv, gen)
    end
end

local function getMySeatSnapshot()
    local snapshot = session and session.tv.snapshot
    return snapshot and snapshot.seats and snapshot.seats[session.seat] or nil
end

local function getLookAction()
    local seatCards = session.tv.seatCards[session.seat]
    local seatSnapshot = getMySeatSnapshot()

    if session.pedClips > 0 or not seatCards or not seatSnapshot or not seatSnapshot.inHand or seatSnapshot.folded or session.tv.snapshot.reveals then
        return nil
    end

    if seatCards.state == 'held' then
        return 'putDown'
    end

    return canPickUpCards(seatCards) and 'pickUp' or nil
end

local function getMyCards()
    local snapshot = session.tv.snapshot
    local seatSnapshot = getMySeatSnapshot()

    if not snapshot or not snapshot.inHand or not seatSnapshot or not seatSnapshot.inHand then
        return nil
    end

    return getMyHoleCards(session.tv, snapshot.handId)
end

local function destroyTableCam()
    if not session or not session.cam then
        return
    end

    GAME.DestroyCamSmooth(session.cam, TABLE_CAM_EASE)
    session.cam = nil
end

local function toggleTableCam()
    if session.cam then
        destroyTableCam()
        return
    end

    local tv = session.tv
    local center = getCommunityCenter(tv)

    local forward = GetEntityForwardVector(tv.tableEntity)
    local camPos = vector3(center.x - forward.x * 0.6, center.y - forward.y * 0.6, center.z + 0.9)

    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, center.x, center.y, center.z)
    SetCamFov(cam, 50.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, TABLE_CAM_EASE, true, false)

    session.cam = cam
end

local function playLocalActionAnim(action)
    if not session then
        return
    end

    local seatCards = session.tv.seatCards[session.seat]
    local holding = seatCards ~= nil and seatCards.state == 'held'

    if action == ACTIONS.FOLD then
        if holding then
            putDownLocalCards('folded')
        end

        return
    end

    if action == ACTIONS.CHECK then
        return
    end

    if holding then
        putDownLocalCards('played')
    end

    if not session then
        return
    end

    local seatSnapshot = getMySeatSnapshot()
    local isLargeBet = seatSnapshot and m.IsLargeBet(seatSnapshot.bet or 0)

    playPlayerClip(PLAYER_DICT, isLargeBet and 'cards_bet_large' or 'cards_bet', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.99)
    startPlayerIdle()
end

local function sendAction(action, amount)
    if not session or session.actionPending then
        return
    end

    local request = {}
    session.actionPending = request

    m:EmitServerCb('holdem:action', function(errorCode)
        if not session or session.actionPending ~= request then
            return
        end

        session.actionPending = nil

        if errorCode then
            PlaySoundFrontend(-1, 'DLC_VW_ERROR_MAX', FRONTEND_SOUNDS, true)
            GAME.Notification(m.Errors[errorCode] or m.Errors[0x1])
            return
        end

        session.turn = nil

        if action == ACTIONS.ALL_IN then
            PlaySoundFrontend(-1, 'DLC_VW_BET_MAX', FRONTEND_SOUNDS, true)
        elseif action == ACTIONS.RAISE then
            PlaySoundFrontend(-1, 'DLC_VW_BET_UP', FRONTEND_SOUNDS, true)
        end

        threadPedClips(function()
            playLocalActionAnim(action)
        end)
    end, action, amount)
end

local function startRaise()
    if session.raising then
        return
    end

    session.raising = true
    ui.vueUi:Focus(true, false, UI_FOCUS_OWNER)
end

local function stopRaise()
    if not session or not session.raising then
        return
    end

    session.raising = false
    ui.vueUi:Unfocus(UI_FOCUS_OWNER)
end

local function confirmRaise(amount)
    local turn = session.turn
    stopRaise()

    if not turn or session.actionPending then
        return
    end

    local legal = turn.legal
    amount = math.floor(tonumber(amount) or 0)

    if amount >= legal.maxRaiseTo then
        sendAction(ACTIONS.ALL_IN)
    elseif amount < legal.minRaiseTo then
        PlaySoundFrontend(-1, 'DLC_VW_ERROR_MAX', FRONTEND_SOUNDS, true)
        GAME.Notification(i18n('casino_holdem_raise_min', formatChips(legal.minRaiseTo)))
    else
        sendAction(ACTIONS.RAISE, amount)
    end
end

local function nextRulesPage()
    local tour = session.rulesTour == true

    if session.rules == nil then
        session.rules = 'hands'
    elseif session.rules == 'hands' then
        session.rules = (not tour) and 'howTo' or nil
    else
        session.rules = tour and 'hands' or nil
    end

    if session.rules == nil then
        session.rulesTour = false
    end

    PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
end

local function getSeatInterruption(tv, seat)
    local player = CPlayer()
    local ped = player.Ped

    if player.Dead or player.KnockedOut or not player.OnFoot or IsPedRagdoll(ped) or IsPedBeingStunned(ped, 0) or IsEntityAttached(ped)
        or (items ~= nil and items.IsPlayerCuffed()) then
        return 'interrupted'
    end

    local seatPos = getSeatTransform(tv, seat)
    if #(GetEntityCoords(ped) - seatPos) > SEAT_LEFT_DISTANCE then
        return 'away'
    end

    return nil
end

local function leaveTable(exit)
    if not session then
        return
    end

    local leaving = session
    local chipsDelta = m.GetPlayerChipsAmount(true) - leaving.startChips

    if chipsDelta > 0 then
        playDealerSpeech(leaving.tv, 'MINIGAME_DEALER_LEAVE_GOOD_GAME')
    elseif chipsDelta < 0 then
        playDealerSpeech(leaving.tv, 'MINIGAME_DEALER_LEAVE_BAD_GAME')
    else
        playDealerSpeech(leaving.tv, 'MINIGAME_DEALER_LEAVE_NEUTRAL_GAME')
    end

    setLookingAtCards(false)
    destroyTableCam()
    stopRaise()
    session = nil
    rejoinedTables[leaving.tv.key] = true
    ui.SendHud({ action = 'holdem_setTable' })

    StopAudioScene(TABLE_AUDIO_SCENE)
    m:EmitServer('leftLobbyTable')

    m:Thread(function()
        local playerPed = CPlayer().Ped

        if exit == 'away' then
            ClearPedTasks(playerPed)
        elseif not exit then
            local seatPos, seatRot = getSeatTransform(leaving.tv, leaving.seat)
            local exitClip <const> = 'sit_exit_left'
            local animPos, animRot = getAnimTransform(m.sharedPlayerDict, exitClip, seatPos, seatRot, 0.0)

            TaskPlayAnimAdvanced(playerPed, m.sharedPlayerDict, exitClip, animPos.x, animPos.y, animPos.z, 0.0, 0.0, animRot.z, 8.0, -8.0, -1, rageE.AF.TURN_OFF_COLLISION, 0.0, 2, 0)

            local timeoutAt = GetGameTimer() + 4000
            while GetEntityAnimCurrentTime(playerPed, m.sharedPlayerDict, exitClip) < 0.4 and GetGameTimer() < timeoutAt do
                Wait(0)
            end

            StopAnimTask(playerPed, m.sharedPlayerDict, exitClip, 1.0)
        end

        DisplayRadar(true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    end)
end

local function requestLeave()
    local seatSnapshot = getMySeatSnapshot()
    local inHand = session.tv.snapshot and session.tv.snapshot.inHand and seatSnapshot and seatSnapshot.inHand and not seatSnapshot.folded

    if inHand and (not session.leaveConfirmUntil or GetGameTimer() > session.leaveConfirmUntil) then
        session.leaveConfirmUntil = GetGameTimer() + 4000
        GAME.Notification(i18n('casino_holdem_leave_confirm'))
        return
    end

    leaveTable()
end

local function getButtons()
    local buttons = { { i18n('layouts.words.leave'), m.LeaveControl }, { i18n('casino_change_view'), m.ChangeCameraControl }, { i18n('holdem.rules.title'), m.PokerRulesControl } }
    local look = getLookAction()

    if look == 'pickUp' then
        buttons[#buttons + 1] = { i18n('holdem.look_cards'), m.PokerLookCardsControl }
    elseif look == 'putDown' then
        buttons[#buttons + 1] = { i18n('casino_holdem_put_cards_down'), m.PokerLookCardsControl }
    end

    return buttons
end

local function refreshButtons(buttonsMgr)
    local buttons = getButtons()
    local signatureParts = {}

    for i, button in ipairs(buttons) do
        signatureParts[i] = button[1] .. button[2]
    end

    local signature = table.concat(signatureParts, '|')
    if signature == session.buttonsSignature then
        return
    end

    session.buttonsSignature = signature
    buttonsMgr:RemoveAll()

    for _, button in ipairs(buttons) do
        buttonsMgr:Add(button[1], button[2])
    end

    buttonsMgr:Refresh()
end

local function handleControls()
    local released = {}

    for _, control in ipairs(TRACKED_CONTROLS) do
        if IsControlJustPressed(0, control) or IsDisabledControlJustPressed(0, control) then
            session.pressedControls[control] = true
        end

        if isJustReleased(control) then
            released[control] = session.pressedControls[control] == true
            session.pressedControls[control] = nil
        end
    end

    if isJustReleased(m.LeaveControl) then
        requestLeave()
        return
    end

    if released[m.ChangeCameraControl] then
        toggleTableCam()
    end

    if isJustReleased(m.PokerRulesControl) then
        nextRulesPage()
    end

    local look = isJustReleased(m.PokerLookCardsControl) and getLookAction()

    if look then
        threadPedClips(function()
            if look == 'pickUp' then
                pickUpLocalCards()
            else
                m:EmitServer('holdemCardsGesture', GESTURES.PUT_DOWN)
                putDownLocalCards('played')
            end
        end)
    end

    local turn = session.turn
    if not turn or session.actionPending then
        return
    end

    local legal = turn.legal

    if released[m.HoldemFoldControl] then
        sendAction(ACTIONS.FOLD)
    elseif released[m.PokerCheckCallControl] then
        sendAction(legal.canCheck and ACTIONS.CHECK or ACTIONS.CALL)
    elseif released[m.PokerRaiseControl] and legal.canRaise and legal.maxRaiseTo > legal.minRaiseTo then
        startRaise()
    elseif released[m.PokerAllInControl] and (legal.canRaise or legal.canCall) then
        if session.allInArmedUntil and GetGameTimer() <= session.allInArmedUntil then
            session.allInArmedUntil = nil
            sendAction(ACTIONS.ALL_IN)
        else
            session.allInArmedUntil = GetGameTimer() + ALL_IN_CONFIRM_DELAY
            PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        end
    end
end

local function withBoard(cards, board)
    local all = { cards[1], cards[2] }

    for i = 1, #board do
        all[#all + 1] = board[i]
    end

    return all
end

local function getHudHand(cards)
    local key = table.concat(cards, ',')
    local hand = session.handsCache[key]

    if not hand then
        local category, ranks, best, combo = m.GetHoldemBestCards(cards)

        hand = { category = category, royal = category == HAND_CATEGORIES.STRAIGHT_FLUSH and ranks[1] == 14, best = best, combo = combo }
        session.handsCache[key] = hand
    end

    return hand
end

local function getShownBoard(tv)
    local board = {}

    for slot = 1, 5 do
        local communityCard = tv.community[slot]
        if not communityCard or not communityCard.faceUp then
            break
        end

        board[slot] = communityCard.card
    end

    return board
end

local function getHudKeys()
    return {
        fold = ui.GetControlAtoms(m.HoldemFoldControl),
        checkCall = ui.GetControlAtoms(m.PokerCheckCallControl),
        raise = ui.GetControlAtoms(m.PokerRaiseControl),
        allIn = ui.GetControlAtoms(m.PokerAllInControl),
        rules = ui.GetControlAtoms(m.PokerRulesControl)
    }
end

local function buildHudTable(now)
    local tv = session.tv
    local snapshot = tv.snapshot or {}
    local stakes = m.GetHoldemStakes(tv.def)
    local inHand = snapshot.inHand == true
    local board = inHand and getShownBoard(tv) or {}
    local seats, pot = {}, 0

    if inHand then
        pot = snapshot.pot or 0

        for _, seatSnapshot in pairs(snapshot.seats or {}) do
            pot += seatSnapshot.bet or 0
        end
    end

    for seat = 1, #tv.layout.seats do
        local seatSnapshot = snapshot.seats and snapshot.seats[seat]
        local playsOn = inHand and seatSnapshot and seatSnapshot.inHand and not seatSnapshot.folded

        if seatSnapshot and (not seatSnapshot.left or playsOn) then
            local dealt = inHand and seatSnapshot.inHand == true
            local entry = {
                seat = seat,
                label = tostring(getSeatLabel(tv, seat)),
                player = seatSnapshot.player,
                away = seatSnapshot.left == true,
                mine = session.seat == seat,
                stack = seatSnapshot.stack or 0,
                bet = seatSnapshot.bet or 0,
                inHand = dealt,
                folded = dealt and seatSnapshot.folded == true,
                allIn = dealt and seatSnapshot.allIn == true,
                button = inHand and snapshot.button == seat,
                acting = dealt and snapshot.actor == seat,
                hasCards = tv.seatCards[seat] ~= nil
            }

            if dealt then
                entry.lastAction = ACTION_IDS[seatSnapshot.lastAction]

                if snapshot.street == STREETS.PREFLOP then
                    if snapshot.sbSeat == seat then
                        entry.blind = 'small'
                    elseif snapshot.bbSeat == seat then
                        entry.blind = 'big'
                    end
                end

                local revealed = snapshot.reveals and snapshot.reveals[seat]
                local seatCards = tv.seatCards[seat]

                if revealed and seatCards and seatCards.state == 'revealed' then
                    entry.cards = revealed
                    entry.hand = getHudHand(withBoard(revealed, board))
                end
            end

            local seatResult = session.result and session.result.seats[seat]
            if seatResult then
                entry.won = seatResult.won

                if not entry.cards and seatResult.cards then
                    entry.cards, entry.hand = seatResult.cards, seatResult.hand
                end
            end

            seats[#seats + 1] = entry
        end
    end

    local hudTable = {
        smallBlind = stakes.smallBlind,
        bigBlind = stakes.bigBlind,
        chips = session.chips or 0,
        phase = inHand and 'playing' or (snapshot.nextHandIn and 'starting' or 'waiting'),
        street = inHand and STREET_IDS[snapshot.street] or nil,
        pot = pot,
        board = board,
        seats = seats,
        timeToPlay = tv.timeToPlay or math.max(5000, CFG.HoldemTimeToPlay or 30000),
        pending = session.actionPending ~= nil,
        raising = session.raising == true,
        rules = session.rules,
        rulesLast = session.rules ~= nil and (session.rules == 'hands') == (session.rulesTour == true),
        keys = session.hudKeys
    }

    local myCards = getMyCards()
    if myCards then
        local mySeatCards = tv.seatCards[session.seat]

        if mySeatCards or getMySeatSnapshot().folded then
            hudTable.myCards = { myCards[1], myCards[2] }
            hudTable.myHand = getHudHand(withBoard(myCards, board))
            hudTable.myCardsExposed = mySeatCards and ((session.lookingAtCards and mySeatCards.state == 'held') or mySeatCards.state == 'revealed') or nil
        else
            hudTable.myCardsHidden = true
        end
    end

    local timers = {}
    local turn = session.turn

    if turn then
        local legal = turn.legal

        hudTable.turn = {
            toCall = legal.toCall or 0,
            canCheck = legal.canCheck == true,
            canCall = legal.canCall == true,
            canRaise = legal.canRaise == true,
            isBet = legal.isBet == true,
            minRaiseTo = legal.minRaiseTo or 0,
            maxRaiseTo = legal.maxRaiseTo or 0,
            allInArmed = session.allInArmedUntil ~= nil and now <= session.allInArmedUntil,
            duration = turn.total
        }
        timers.turn = turn.deadline
    end

    if inHand and snapshot.actor and snapshot.actorRemaining then
        timers.actor = tv.snapshotAt + snapshot.actorRemaining
    elseif not inHand and snapshot.nextHandIn then
        timers.starts = tv.snapshotAt + snapshot.nextHandIn
    end

    if session.result and now < session.result.untilAt then
        hudTable.result = session.result.hud
    end

    return hudTable, timers
end

local mugshots = { peds = {}, pending = false }

local function requestMugshots(seats)
    if mugshots.session ~= session then
        mugshots.session, mugshots.peds = session, {}
    end

    if mugshots.pending or not GAME.GetPedHeadshotBase64 then
        return
    end

    for _, entry in ipairs(seats) do
        local playerSrc = entry.player
        local player = playerSrc and GetPlayerFromServerId(playerSrc) or -1
        local ped = player ~= -1 and GetPlayerPed(player) or 0

        if ped ~= 0 and DoesEntityExist(ped) and mugshots.peds[playerSrc] ~= ped then
            mugshots.peds[playerSrc], mugshots.pending = ped, true

            m:Thread(function()
                GAME.GetPedHeadshotBase64(ped, true, function(err, mugshot)
                    mugshots.pending = false

                    if not err and mugshot and session then
                        ui.SendHud({ action = 'holdem_setMugshot', player = playerSrc, mugshot = mugshot })
                    end
                end)
            end)

            return
        end
    end
end

local function pushHud()
    local now = GetGameTimer()

    if now >= (session.hudKeysAt or 0) then
        session.hudKeysAt = now + HUD_KEYS_REFRESH_INTERVAL
        session.hudKeys = getHudKeys()
    end

    local hudTable, timers = buildHudTable(now)
    requestMugshots(hudTable.seats)
    local signature = ('%s|%s|%s|%s'):format(json.encode(hudTable), timers.turn, timers.actor, timers.starts)

    if signature == session.hudSignature then
        return
    end

    session.hudSignature = signature

    if timers.turn then
        hudTable.turn.endsIn = math.max(0, timers.turn - now)
    end

    if timers.actor then
        hudTable.actorEndsIn = math.max(0, timers.actor - now)
    end

    if timers.starts then
        hudTable.startsIn = math.max(0, timers.starts - now)
    end

    ui.SendHud({ action = 'holdem_setTable', table = hudTable })
end

local function startSessionLoop()
    m:Thread(function()
        local buttonsMgr = rageMenu.InstructionalButton.New()
        local buttonsRefreshAt, chipsRefreshAt, hudRefreshAt = 0, 0, 0

        buttonsMgr:Visible(true)

        while session do
            local interruption = getSeatInterruption(session.tv, session.seat)
            if interruption then
                GAME.Notification(i18n('casino_holdem_left_table'))
                leaveTable(interruption)
                break
            end

            GAME.DisableAllAddonControlActions()

            for i = 1, #DISABLED_CONTROLS do
                DisableControlAction(0, DISABLED_CONTROLS[i], true)
            end

            local now = GetGameTimer()

            if session.raising and not session.turn then
                stopRaise()
            end

            if not session.raising and not SEED.IsUsingInputBox() then
                if now >= buttonsRefreshAt then
                    buttonsRefreshAt = now + UI_REFRESH_INTERVAL
                    refreshButtons(buttonsMgr)
                end

                buttonsMgr:Draw()
                handleControls()
            else
                table.wipe(session.pressedControls)
            end

            if not session then
                break
            end

            if now >= chipsRefreshAt then
                chipsRefreshAt = now + CHIPS_REFRESH_INTERVAL
                session.chips = m.GetPlayerChipsAmount(true)
            end

            if now >= hudRefreshAt then
                hudRefreshAt = now + UI_REFRESH_INTERVAL
                pushHud()
            end

            Wait(0)
        end

        buttonsMgr:Destroy()
    end)
end

local function joinTable(tv)
    if session or (joining and GetGameTimer() < joining) then
        return
    end

    local stakes = m.GetHoldemStakes(tv.def)
    local chips = m.GetPlayerChipsAmount(true)

    if chips < stakes.minBuyIn then
        playDealerSpeech(tv, 'MINIGAME_DEALER_REFUSE_BETS')
        GAME.Notification(i18n('casino_holdem_min_buy_in', formatChips(stakes.minBuyIn)))
        return
    end

    local request = GetGameTimer() + 10000
    joining = request

    m:EmitServerCb('holdem:joinTable', function(errorCode, seat)
        if joining == request then
            joining = nil
        end

        if errorCode then
            if errorCode == 0xE then
                playDealerSpeech(tv, 'MINIGAME_DEALER_REFUSE_BETS')
            end

            GAME.Notification(m.Errors[errorCode] or m.Errors[0x1])
            return
        end

        if not isReady(tv) or not tv.layout.seats[seat] or getSeatInterruption(tv, seat) then
            m:EmitServer('leftLobbyTable')
            return
        end

        session = { tv = tv, seat = seat, startChips = chips, chips = chips, handsCache = {}, pressedControls = {}, pedClips = 0 }

        if GetResourceKvpInt(RULES_SEEN_KVP) ~= 1 then
            SetResourceKvpInt(RULES_SEEN_KVP, 1)
            session.rules, session.rulesTour = 'howTo', true
        end

        playDealerSpeech(tv, rejoinedTables[tv.key] and 'MINIGAME_DEALER_REJOIN_TABLE' or 'MINIGAME_DEALER_GREET')
        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
        StartAudioScene(TABLE_AUDIO_SCENE)

        m:Thread(function()
            local playerPed = CPlayer().Ped
            ClearPedTasksImmediately(playerPed)

            local seatPos, seatRot = getSeatTransform(tv, seat)
            local enterPos, enterRot = getAnimTransform(m.sharedPlayerDict, 'sit_enter_left_side', seatPos, seatRot, 0.0)

            GAME.WalkTo(playerPed, enterPos, enterRot.z, {
                timeout = SEAT_WALK_TIMEOUT,
                radius = SEAT_REACHED_DISTANCE,
                slide = 0.1,
                keepGoing = function()
                    return session and session.tv == tv
                end,
            })

            if not session or session.tv ~= tv then
                return
            end

            playPlayerClip(m.sharedPlayerDict, 'sit_enter_left_side', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, 0.8)
            startPlayerIdle()
        end)

        startSessionLoop()
    end, tv.casinoId, tv.tableIndex)
end

local function onSessionEvent(tv, eventType, payload, snapshot)
    if not isSessionTable(tv) then
        return
    end

    if eventType == EVENTS.TURN or eventType == EVENTS.HAND_START or eventType == EVENTS.HAND_END or (eventType == EVENTS.ACTION and payload.seat == session.seat) then
        session.actionPending, session.allInArmedUntil = nil, nil
    end

    if eventType == EVENTS.TURN then
        if payload.seat == session.seat then
            session.turn = { legal = payload.legal, deadline = GetGameTimer() + (payload.timeMs or 0), total = payload.timeMs or 0, handId = snapshot.handId }
            PlaySoundFrontend(-1, 'DLC_VW_CONTINUE', FRONTEND_SOUNDS, true)
        else
            session.turn = nil
            stopRaise()
        end
    elseif eventType == EVENTS.ACTION then
        if payload.seat == session.seat then
            session.turn = nil
            stopRaise()

            if payload.timedOut then
                GAME.Notification(i18n(payload.action == ACTIONS.FOLD and 'casino_holdem_timeout_fold' or 'casino_holdem_timeout_check'))
            end

            if payload.action == ACTIONS.FOLD then
                m:Thread(function()
                    putDownLocalCards('folded')
                end)
            end
        end
    elseif eventType == EVENTS.AWARD then
        local payouts = payload.payouts or {}
        local mainPot = (payload.pots or {})[1]
        local community = snapshot.community or {}
        local winners, seats = {}, {}

        for seat in pairs(snapshot.seats or {}) do
            local revealed = payload.showdown and snapshot.reveals and snapshot.reveals[seat]
            local won = payouts[seat]

            if revealed or won then
                seats[seat] = {
                    won = won,
                    cards = revealed or nil,
                    hand = revealed and getHudHand(withBoard(revealed, community)) or nil
                }
            end
        end

        for _, seat in ipairs(mainPot and mainPot.winners or {}) do
            local revealed = payload.showdown and snapshot.reveals and snapshot.reveals[seat]

            winners[#winners + 1] = {
                label = tostring(getSeatLabel(tv, seat)),
                mine = seat == session.seat,
                amount = payouts[seat] or 0,
                hand = revealed and getHudHand(withBoard(revealed, community)) or nil
            }
        end

        session.result = {
            untilAt = GetGameTimer() + RESULT_DURATION,
            hud = { winners = winners, myWin = payouts[session.seat] or 0, showdown = payload.showdown == true },
            seats = seats
        }
    elseif eventType == EVENTS.HAND_START or eventType == EVENTS.HAND_END then
        session.turn = nil
        session.leaveConfirmUntil = nil
        stopRaise()

        if eventType == EVENTS.HAND_START then
            session.handsCache, session.result = {}, nil

            local stakes = m.GetHoldemStakes(tv.def)
            if m.GetPlayerChipsAmount(true) < stakes.bigBlind then
                GAME.Notification(i18n('casino_holdem_not_enough_chips'))
            end
        else
            m:Thread(function()
                putDownLocalCards('played')
            end)
        end
    end
end

local function placeTableOnFloor(objectHandle, coords, heading)
    local TABLE_FLOOR_PROBE_UP <const> = 0.5
    local TABLE_FLOOR_PROBE_DOWN <const> = 1.5
    local floorPos = nil

    local exists = m.PlaceTableOnceFloorLoaded(objectHandle, coords, function()
        local probe = StartExpensiveSynchronousShapeTestLosProbe(coords.x, coords.y, coords.z + TABLE_FLOOR_PROBE_UP, coords.x, coords.y, coords.z - TABLE_FLOOR_PROBE_DOWN, 1, objectHandle, 7)
        local _, hit, hitCoords = GetShapeTestResult(probe)

        if hit == true or hit == 1 then
            floorPos = hitCoords
        end

        return floorPos ~= nil
    end)

    if not exists then
        return
    end

    local pos = floorPos or coords

    SetEntityCoordsNoOffset(objectHandle, coords.x, coords.y, pos.z, false, false, false)
    SetEntityRotation(objectHandle, 0.0, 0.0, heading, 2, true)
    FreezeEntityPosition(objectHandle, true)
end

local function loadTableAssets(tv)
    if tv.freeAssets then
        return
    end

    local frees = {
        m.RequestAnimDict(PLAYER_DICT),
        m.RequestAnimDict(DEALER_DICT),
        m.RequestAnimDict(m.sharedPlayerDict),
        m.RequestAnimDict(m.sharedDealerDict)
    }

    if DoesAnimDictExist(HOLDEM_DICT) then
        frees[#frees + 1] = m.RequestAnimDict(HOLDEM_DICT)
    else
        IO.Warn(('holdem: %s is not streamed, the dealer of the table %s cannot deal'):format(HOLDEM_DICT, tv.key))
    end

    local models = { DECK_MODEL, HIDDEN_CARD_MODEL }
    for i = 1, #m.CardsModels do
        models[#models + 1] = m.CardsModels[i]
    end

    for i = 1, #models do
        RequestModel(models[i])
    end

    tv.freeAssets = function()
        for i = 1, #frees do
            frees[i]()
        end

        for i = 1, #models do
            SetModelAsNoLongerNeeded(models[i])
        end
    end
end

local function unloadTableAssets(tv)
    if tv.freeAssets then
        tv.freeAssets()
        tv.freeAssets = nil
    end
end

local function setupDealerPed(tv, pedHandle)
    FreezeEntityPosition(pedHandle, true)
    SetBlockingOfNonTemporaryEvents(pedHandle, true)
    SetEntityInvincible(pedHandle, true)
    SetPedCanLegIk(pedHandle, false)
    SetPedLegIkMode(pedHandle, 0)

    if m.DealerVariations[GetEntityModel(pedHandle)] then
        m.SetDealerVariation(pedHandle, tv.def.pedVariation or 1)
    end
end

local function resetGeometry(tv)
    tv.seatTransforms, tv.betSpots, tv.communityCenter, tv.dealerOrigin = {}, {}, nil, nil
    tv.info = nil
end

local function positionDealer(tv)
    local origin, rot = getDealerOrigin(tv)
    local pos, pedRot = getAnimTransform(m.sharedDealerDict, getDealerClip(tv, 'idle'), origin, rot, 0.0)

    SetEntityCoordsNoOffset(tv.dealerPed, pos.x, pos.y, pos.z, false, false, false)
    SetEntityHeading(tv.dealerPed, pedRot.z)
    resetDeck(tv)
end

local checkedLayouts = {}

local function checkLayoutAgainstClips(tv)
    local LAYOUT_CHECK_TOLERANCE <const> = 0.03
    local layout = tv.layout
    local key = ('%s:%s'):format(layout.models[1], tv.isDealerMale and 'male' or 'female')

    if not layout.cardClipPrefix or checkedLayouts[key] or not HasAnimDictLoaded(HOLDEM_DICT) then
        return
    end

    checkedLayouts[key] = true

    local origin, rot = getDealerOrigin(tv)
    local model = layout.models[1]

    local function check(dict, clip, phase, expected, what)
        if GetAnimDuration(dict, clip) <= 0.0 then
            IO.Warn(('holdem layout check %s: %s / %s is missing'):format(model, dict, clip))
            return
        end

        if expected then
            local pos = getAnimTransform(dict, clip, origin, rot, phase)
            local distance = #(vector2(pos.x, pos.y) - vector2(expected.x, expected.y))

            if distance > LAYOUT_CHECK_TOLERANCE then
                IO.Warn(('holdem layout check %s: %s at phase %.0f is %.1f cm from %s'):format(model, clip, phase, distance * 100, what))
            end
        end
    end

    for seat, seatLayout in ipairs(layout.seats) do
        for _, base in ipairs({ 'deck_deal', 'idle_single', 'acknowledge' }) do
            local dict, clip = getSeatDealerClip(tv, seat, base)
            check(dict, getDealerClip(tv, clip))
        end

        local collectDealerDict, collectDealerClip, collectDict, collectClips = getSeatCollectClips(tv, seat)
        check(collectDealerDict, getDealerClip(tv, collectDealerClip))

        for i, letter in ipairs(HOLE_CARD_LETTERS) do
            local cardPos = toTableWorld(tv, seatLayout.cardOffsets[i])
            local dealDict, dealClip = getSeatCardClip(tv, seat, 'deck_deal', i)
            local blindDict, blindClip = getSeatCardClip(tv, seat, 'reveal_blind', i)
            local playedDict, playedClip = getSeatCardClip(tv, seat, 'reveal_played', i)
            local collectClip = collectClips[i]

            check(dealDict, dealClip, 0.0, cardPos, ('seat %d card%s'):format(seatLayout.seat, letter:upper()))
            check(blindDict, blindClip, 0.0, cardPos, ('seat %d card%s'):format(seatLayout.seat, letter:upper()))
            check(playedDict, playedClip, 0.0, cardPos, ('seat %d card%s'):format(seatLayout.seat, letter:upper()))
            check(collectDict, collectClip, 0.0, toTableWorld(tv, seatLayout.revealedOffsets[i]), ('seat %d revealed%s'):format(seatLayout.seat, letter:upper()))
        end

        local middle = layout.communityOffsets[3]
        local box = (seatLayout.cardOffsets[1] + seatLayout.cardOffsets[2]) / 2
        local revealed = (seatLayout.revealedOffsets[1] + seatLayout.revealedOffsets[2]) / 2

        if #(vector2(revealed.x, revealed.y) - vector2(middle.x, middle.y)) > #(vector2(box.x, box.y) - vector2(middle.x, middle.y)) then
            IO.Warn(('holdem layout check %s: seat %d reveals its cards away from the middle of the table, toward the rail'):format(model, seatLayout.seat))
        end
    end

    local collectDealerDict, collectDealerClip, collectDict, collectClips = m.HoldemBoardCollectClips(false, 5)
    check(collectDealerDict, getDealerClip(tv, collectDealerClip))

    for slot = 1, 5 do
        local slotPos = toTableWorld(tv, layout.communityOffsets[slot])
        local streetName, index = getBoardSlotStreet(slot)

        for _, action in ipairs({ 'deal', 'reveal' }) do
            local dict, dealerClip, cardClips = m.HoldemBoardClips(streetName, action)

            check(dict, cardClips[index], 0.0, slotPos, ('board slot %d'):format(slot))
            if index == 1 then
                check(dict, getDealerClip(tv, dealerClip))
            end
        end

        check(collectDict, collectClips[slot], 0.0, slotPos, ('board slot %d'):format(slot))

        for _, action in ipairs({ 'deal', 'reveal' }) do
            local dict, dealerClip, cardClips = m.HoldemBoardAllClips(action)

            check(dict, cardClips[slot], 0.0, slotPos, ('board slot %d'):format(slot))
            if slot == 1 then
                check(dict, getDealerClip(tv, dealerClip))
            end
        end
    end

    check(m.sharedDealerDict, getDealerClip(tv, 'idle'), 0.0, toTableWorld(tv, layout.dealerStand), 'the dealer stand')
    check(DEALER_DICT, 'deck_pick_up_deck', 0.0, toTableWorld(tv, layout.deckOffset), 'the deck')
end

local function setupDealer(tv, pedHandle)
    SetEntityVisible(pedHandle, false, false)

    local tableEntity = getTableEntity(tv)
    local startedAt = GetGameTimer()

    while not tableEntity do
        if GetGameTimer() - startedAt > 10000 or tv.pedStreamable:GetHandle() ~= pedHandle then
            IO.Warn('holdem: cannot find the table', tv.def.coords, tv.def.model)

            if DoesEntityExist(pedHandle) then
                SetEntityVisible(pedHandle, true, false)
            end

            return
        end

        Wait(250)
        tableEntity = getTableEntity(tv)
    end

    local entityLayout = m.HoldemLayoutFor(tableEntity)
    if entityLayout and entityLayout.model ~= tv.layout.models[1] then
        IO.Warn(('holdem: the table %s is a %s, configured as a %s'):format(tv.key, entityLayout.model, tostring(tv.def.model)))
    end

    loadTableAssets(tv)

    if tv.pedStreamable:GetHandle() ~= pedHandle then
        return
    end

    tv.dealerPed = pedHandle
    tv.isDealerMale = m.IsDealerMale(pedHandle) or GetEntityModel(pedHandle) ~= `s_f_y_casino_01`
    resetGeometry(tv)

    local deckPos, deckRot = getDeckRestTransform(tv)
    tv.deck = trackObject(tv, GAME.SpawnObject(DECK_MODEL, deckPos, false, false, true, true))
    SetEntityCollision(tv.deck, false, false)
    placeEntity(tv.deck, deckPos, deckRot)

    positionDealer(tv)
    setupDealerPed(tv, pedHandle)

    if DEV then
        checkLayoutAgainstClips(tv)
    end
    SetEntityVisible(pedHandle, true, false)

    tv.pedTarget = target.Entity(pedHandle, { distance = 3.0, mode = 'prompt' })

    tv.pedTarget:AddOption(function()
        local stakes = m.GetHoldemStakes(tv.def)
        return i18n('casino_play_holdem', formatChips(stakes.smallBlind), formatChips(stakes.bigBlind))
    end, 'dices')
        :on('select', function()
            joinTable(tv)
        end)
        :UnlockWhen(function()
            return session == nil and not (joining and GetGameTimer() < joining), i18n('already_in_progress')
        end)

    tv.ready = true
    syncStatic(tv)
end

local function onDealerStreamedIn(tv, pedHandle)
    tv.nextDealer = pedHandle

    if tv.settingUp then
        return
    end

    tv.settingUp = true

    while tv.nextDealer do
        local handle = tv.nextDealer
        tv.nextDealer = nil

        if not tv.ready and tv.pedStreamable and tv.pedStreamable:GetHandle() == handle then
            local success, err = pcall(setupDealer, tv, handle)
            if not success then
                IO.Warn(('holdem: dealer of table %s not set up (%s)'):format(tv.key, tostring(err)))
            end
        end
    end

    tv.settingUp = false
end

local function onDealerStreamedOut(tv)
    if isSessionTable(tv) then
        leaveTable('away')
    end

    tv.ready = false
    tv.gen += 1
    table.wipe(tv.queue)

    if tv.pedTarget then
        tv.pedTarget:Destroy()
        tv.pedTarget = nil
    end

    clearHandVisuals(tv)
    deleteObject(tv, tv.deck)
    deleteObject(tv, tv.buttonObject)
    tv.deck, tv.buttonObject = nil, nil
    tv.dealerPed = nil
    tv.tableEntity = nil

    unloadTableAssets(tv)
end

local TABLE_ENTITY_FIELDS <const> = { 'model', 'coords', 'heading', 'spawn', 'pedModel', 'pedVariation' }

local function isSameTable(def, otherDef)
    for _, field in ipairs(TABLE_ENTITY_FIELDS) do
        if def[field] ~= otherDef[field] then
            return false
        end
    end

    return true
end

local function destroyTableView(tv)
    tv.retiring = nil
    tv.def.view = nil

    if tables[tv.key] == tv then
        tables[tv.key] = nil
    end

    onDealerStreamedOut(tv)

    if tv.pedStreamable then
        tv.pedStreamable:Delete()
        tv.pedStreamable = nil
    end

    if tv.tableStreamable then
        tv.tableStreamable:Delete()
        tv.tableStreamable = nil
    end

    for object in pairs(tv.objects) do
        deleteObject(tv, object)
    end

    tv.def.netEvent = nil
end

function m.SpawnHoldemTable(casino, tableIndex)
    local tableDef = casino.holdemTables[tableIndex]
    if not tableDef or not tableDef.coords then
        return
    end

    local key = getTableKey(casino.id, tableIndex)
    local existing = tables[key]

    if existing and isSameTable(existing.def, tableDef) then
        tableDef.netEvent, tableDef.view = existing.def.netEvent, existing
        existing.def, existing.retiring = tableDef, nil
        return
    end

    if existing then
        destroyTableView(existing)
    end

    local tv = {
        key = key,
        casinoId = casino.id,
        tableIndex = tableIndex,
        def = tableDef,
        layout = m.GetHoldemLayout(tableDef.model),
        gen = 0,
        queue = {},
        objects = {},
        seatTransforms = {},
        betSpots = {},
        seatCards = {},
        burnCards = {},
        community = {},
        seatBets = {},
        seatBetAmounts = {},
        snapshotAt = GetGameTimer()
    }

    tables[key] = tv
    tableDef.view = tv

    tableDef.netEvent = netEventMod.NetEvent(('casino_%s:holdem_%d'):format(casino.id, tableIndex), tableDef.coords, m.HoldemTableStates.IDLE, {}, m.HoldemSyncDistance)

    tableDef.netEvent:on('subscribed', function(_, data)
        tv.snapshot, tv.snapshotAt = data, GetGameTimer()
        table.wipe(tv.queue)
        syncStatic(tv)
    end)

    tableDef.netEvent:on('unsubscribed', function()
        tv.snapshot = nil
        table.wipe(tv.queue)
        syncStatic(tv)
    end)

    if tableDef.spawn or tv.layout.spawnByScript then
        local coords = tableDef.coords
        local heading = tableDef.heading or 0.0

        tv.tableStreamable = entityStreamer.StreamableEntity(rageE.EntityType.Object, tableDef.model, vector4(coords.x, coords.y, coords.z, heading))
        tv.tableStreamable.noOffset = true

        tv.tableStreamable:on('streamedIn', function(objectHandle)
            FreezeEntityPosition(objectHandle, true)

            m:Thread(function()
                placeTableOnFloor(objectHandle, coords, heading)

                if tv.tableStreamable and tv.tableStreamable:GetHandle() == objectHandle then
                    tv.placedTable = objectHandle

                    local pedHandle = tv.pedStreamable and tv.pedStreamable:GetHandle() or -1
                    if pedHandle ~= -1 and not tv.ready then
                        onDealerStreamedIn(tv, pedHandle)
                    end
                end
            end)
        end)

        tv.tableStreamable:on('streamedOut', function()
            tv.placedTable = nil

            if tv.ready then
                onDealerStreamedOut(tv)
            end
        end)
    end

    tv.pedStreamable = entityStreamer.StreamableEntity(rageE.EntityType.Ped, tableDef.pedModel, tableDef.coords)
    tv.pedStreamable:on('streamedIn', function(pedHandle)
        onDealerStreamedIn(tv, pedHandle)
    end)

    tv.pedStreamable:on('streamedOut', function()
        onDealerStreamedOut(tv)
    end)
end

function m.DestroyHoldemTable(casino, tableIndex)
    local tableDef = casino.holdemTables[tableIndex]
    local tv = tableDef and tableDef.view

    if not tv or tv.def ~= tableDef then
        return
    end

    tv.retiring = true

    SEED.SetTimeout(0, function()
        if tv.retiring then
            destroyTableView(tv)
        end
    end)
end

netEventMod:OnNet('holdem:event', function(casinoId, tableIndex, eventType, payload, snapshot)
    local tv = tables[getTableKey(casinoId, tableIndex)]
    if not tv then
        return
    end

    tv.snapshot, tv.snapshotAt = snapshot, GetGameTimer()

    if eventType == EVENTS.TURN and payload.timeMs then
        tv.timeToPlay = payload.timeMs
    end

    onSessionEvent(tv, eventType, payload, snapshot)

    local animate = EVENT_ANIMATIONS[eventType]
    if animate then
        enqueue(tv, function(gen)
            animate(tv, gen, payload, snapshot)
        end)
    end

    if eventType == EVENTS.TURN then
        local seat, handId = payload.seat, snapshot.handId

        SEED.SetTimeout(math.floor((payload.timeMs or 0) / 2), function()
            if tv.snapshot and tv.snapshot.actor == seat and tv.snapshot.handId == handId then
                playDealerSpeech(tv, 'MINIGAME_DEALER_COMMENT_SLOW')
            end
        end)
    end
end)

netEventMod:OnNet('holdem:gesture', function(casinoId, tableIndex, handId, seat, gesture)
    local tv = tables[getTableKey(casinoId, tableIndex)]
    if not tv or not tv.layout.seats[seat] or (isSessionTable(tv) and session.seat == seat) then
        return
    end

    enqueue(tv, function(gen)
        if not tv.snapshot or tv.snapshot.handId ~= handId then
            return
        end

        if gesture == GESTURES.PICKUP then
            pickUpSeatCards(tv, gen, seat)
        else
            putDownSeatCards(tv, gen, seat, 'played')
        end
    end)
end)

m:OnNet('holdemHoleCards', function(casinoId, tableIndex, handId, cards)
    local tv = tables[getTableKey(casinoId, tableIndex)]
    if not tv then
        return
    end

    tv.myHoleCards = { handId = handId, cards = cards }

    if not isSessionTable(tv) or not tv.snapshot or not tv.snapshot.dealt or tv.snapshot.handId ~= handId then
        return
    end

    enqueue(tv, function()
        local snapshot = tv.snapshot
        local seatCards = isSessionTable(tv) and tv.seatCards[session.seat]

        if not seatCards or seatCards.models[1] ~= HIDDEN_CARD_MODEL or not snapshot or snapshot.handId ~= handId or snapshot.reveals then
            return
        end

        local seat = session.seat
        local origin, rot = getDealerOrigin(tv)
        local objects, models = {}, {}

        for i = 1, 2 do
            models[i] = m.CardsModels[cards[i]]
            objects[i] = spawnCard(tv, models[i], origin)
        end

        poseCards(getSeatCardEntities(tv, seat, 'deck_deal', objects), origin, rot)
        deleteSeatCards(tv, seat)

        tv.seatCards[seat] = { objects = objects, models = models, state = 'dealt' }
    end, true)
end)

m:OnNet('holdemRemoved', function(reason)
    if not session then
        return
    end

    if reason == 'afk' then
        GAME.Notification(i18n('casino_holdem_removed_afk'))
    elseif reason == 'chips' then
        GAME.Notification(i18n('casino_holdem_not_enough_chips'))
    else
        GAME.Notification(i18n('casino_holdem_left_table'))
    end

    leaveTable(reason == nil and 'away' or nil)
end)

SEED.On('playerDied', function()
    if session then
        leaveTable('interrupted')
    end
end)

local UI_RECEIVERS <const> = {
    holdem_raise = function(data)
        if session and session.raising then
            confirmRaise(data.amount)
        end
    end,
    holdem_cancelRaise = function()
        stopRaise()
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local receiver = UI_RECEIVERS[data.action]
        if receiver then
            receiver(data)
            cb({})
        end
    end)
end)
