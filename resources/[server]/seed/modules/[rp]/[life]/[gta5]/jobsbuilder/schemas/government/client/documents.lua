--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('government')
local CFG = s:Get('cfg')
local DISPLAY <const> = CFG.DocumentDisplay

local govTerritories = Modules.Get('gov-territories')

local inventoryMod = Modules.Get('inventory')

local items = Modules.Get('items')

local rageMenu = Modules.Get('rage-menu')
local pauseMenu = Modules.Get('pausemenu')

local drivingSchool = Modules.Get('driving-school-gta5')

local DISPLAY_STATE_KEY <const> = 'documentDisplay'

local CLOSE_CONTROLS <const> = { 200 , 202  }
local CLOSE_PROMPT_CONTROL <const> = 202

local BLOCKED_CONTROLS <const> = {
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_ATTACK2,
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_MELEE_BLOCK,
    rageE.Controls.INPUT_MELEE_ATTACK1,
    rageE.Controls.INPUT_MELEE_ATTACK2
}

local SWITCH_COOLDOWN_MS <const> = 1000

local SELF_KEY_PREFIX <const> = 'self:'

local function getSelfKey(display)
    return ('%s%s:%d'):format(SELF_KEY_PREFIX, display.uniqueId, display.revision or 0)
end

local TICK_INTERVAL <const> = 50
local ANIM_KEEPALIVE_INTERVAL <const> = 250

local DOCUMENT_RETRY_DELAYS_MS <const> = { 1500, 4000 }
local DOCUMENT_GIVE_UP_MS <const> = 30000
local DOCUMENT_READ_RETRY_MS <const> = 1500
local DOCUMENT_REQUEST_TIMEOUT_MS <const> = 5000

local DISPLAY_MODES <const> = { watch = true, show = true }

for _, mode in pairs(DISPLAY.vehicleShowModes) do
    DISPLAY_MODES[mode] = true
end

local DOCUMENT_NAMES <const> = {}

for i = 1, #GlobalCFG.Documents do
    DOCUMENT_NAMES[GlobalCFG.Documents[i].name] = true
end

local PHOTO_HOSTS <const> = {
    ['r2.fivemanage.com'] = true,
    ['i.fmfile.com'] = true,
    ['i.imgur.com'] = true,
    ['media.discordapp.net'] = true,
    ['cdn.discordapp.com'] = true,
    ['i.ibb.co'] = true,
    ['i.goopics.net'] = true,
    ['public-cdn-images.s3.sbg.io.cloud.ovh.net'] = true
}

local frame = nil
local frameKey = nil

local CARD_SLOTS <const> = #DISPLAY.prop.models
local OVERFLOW_SLOT <const> = CARD_SLOTS + 1
local SLOT_MODELS <const> = {}
local SLOT_MODEL_HASHES <const> = {}

for i = 1, CARD_SLOTS do
    SLOT_MODELS[i] = DISPLAY.prop.models[i]
end

SLOT_MODELS[OVERFLOW_SLOT] = DISPLAY.prop.overflowModel

for i = 1, #SLOT_MODELS do
    SLOT_MODEL_HASHES[i] = GetHashKey(SLOT_MODELS[i])
end

local cardSlots = {}

local DUI_RELEASE_DELAY_MS <const> = 10000

local TEXTURE_SETTLE_MS <const> = 150
local PROP_SHOW_TIMEOUT_MS <const> = 3000
local nextPageId = 0

local isSpawned = false

local localDisplay = nil
local freeDisplayAnimDict = nil
local displayHints = nil
local lastSwitchAt = 0

local holders = {}

local pendingDocumentRequest = nil

local remoteDisplays = {}

local cardProps = {}

local SELF_HOLDER <const> = 'self'

local SLOT_KEEP_MARGIN <const> = 1.0

local PROP_DROP_DELAY_MS <const> = 1000

local driverLicenseEditMenu = nil

local function withSafePhoto(doc)
    if type(doc) ~= 'table' then
        return {}
    end

    local photo <const> = doc.photo

    if photo ~= nil and not (type(photo) == 'string' and PHOTO_HOSTS[(photo:match('^[Hh][Tt][Tt][Pp][Ss]?://([^/]+)') or ''):lower()]) then
        doc.photo = nil
    end

    return doc
end

local function getInitMessage()
    return {
        action = 'init',
        MAP = MAP,
        GovTerritory = govTerritories.GovTerritory,
        POB = E.POB,
        documents = GlobalCFG.Documents,
        labels = {
            lastname = i18nU('lastname'),
            firstname = i18nU('firstname'),
            sex = i18nU('sex'),
            height = i18n('layouts.words.size'),
            dob = i18nU('dob'),
            pob = i18nU('pob'),
            createdAt = i18n('join_date'),
            expireAt = i18n('government_doc_expire_at'),
            categories = i18n('categories'),
            issuer = i18n('government_doc_issuer', '%s'),
            pobOther = i18n('pob_other'),
            sexes = { i18nU('male'), i18nU('female') }
        }
    }
end

local function ensureFrame()
    if frame then
        return
    end

    local p = promise.new()

    frame = SEED.AddFrame('documents', m:GetCfxNuiPath('ui/documents/index.html'), false)

    frame:once('load', function()
        frame:Show()
        frame:SendMessage(getInitMessage())
        p:resolve()
    end)

    Citizen.Await(p)
end

local function renderFrame(key, name, doc)
    if frameKey == key then
        return
    end

    if not key then
        frame:SendMessage({ action = 'close' })
        frameKey = nil
        return
    end

    ensureFrame()
    frame:SendMessage({ action = 'open', name = name, doc = doc })
    frameKey = key
end

local function getCardSlot(slotIdx)
    local slot = cardSlots[slotIdx]

    if not slot then
        slot = { dui = nil, pageId = 0, ready = false, key = nil, renderedAt = 0, releaseToken = 0 }
        cardSlots[slotIdx] = slot
    end

    return slot
end

local function ensureSlotDui(slot)
    if slot.dui then
        return true
    end

    if slot.creating then
        return false
    end

    nextPageId = nextPageId + 1
    slot.pageId = nextPageId
    slot.ready = false
    slot.creating = true

    slot.dui = SEED.Classes.Dui({
        url = ('%s?texture=1&resource=%s&page=%d'):format(m:GetCfxNuiPath('ui/documents/index.html'), GetCurrentResourceName(), slot.pageId),
        width = DISPLAY.texture.width,
        height = DISPLAY.texture.height,
        pool = 'document'
    })

    slot.creating = nil

    return slot.dui ~= nil
end

RegisterNuiCallback('government:documentDuiReady', function(data, cb)
    local pageId <const> = type(data) == 'table' and tonumber(data.page)

    for _, slot in pairs(cardSlots) do
        if slot.pageId == pageId then
            slot.ready = true
        end
    end

    cb('ok')
end)

local function releaseSlotDui(slotIdx)
    local slot <const> = cardSlots[slotIdx]

    if not slot or not slot.dui then
        return
    end

    if slot.key then
        RemoveReplaceTexture(SLOT_MODELS[slotIdx], DISPLAY.prop.txn)
    end

    slot.dui:Remove()

    slot.dui = nil
    slot.pageId = 0
    slot.key = nil
    slot.ready = false
end

local function renderCard(slotIdx, key, name, doc)
    local slot <const> = getCardSlot(slotIdx)

    if slot.key == key then
        return
    end

    slot.releaseToken = slot.releaseToken + 1

    if not key then
        RemoveReplaceTexture(SLOT_MODELS[slotIdx], DISPLAY.prop.txn)
        slot.key = nil

        local token <const> = slot.releaseToken

        SetTimeout(DUI_RELEASE_DELAY_MS, function()
            if slot.releaseToken == token and not slot.key and not slot.keep then
                releaseSlotDui(slotIdx)
            end
        end)

        return
    end

    if not ensureSlotDui(slot) or not slot.ready then
        return
    end

    if not slot.key then
        AddReplaceTexture(SLOT_MODELS[slotIdx], DISPLAY.prop.txn, slot.dui.dictName, slot.dui.txtName)
    end

    slot.dui:SendMessage(getInitMessage())
    slot.dui:SendMessage({ action = 'open', name = name, doc = doc })
    slot.key = key
    slot.renderedAt = GetGameTimer()
end

local function getCardCoords(ped, mode)
    return GetPedBoneCoords(ped, DISPLAY[mode].attach.boneTag, 0.0, 0.0, 0.0)
end

local function getAnimFlags(animCfg)
    local flags = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY

    if animCfg.loop then
        flags = flags | rageE.AF.LOOPING
    end

    return flags
end

local function playDisplayAnim(ped, animCfg)
    TaskPlayAnim(ped, animCfg.dict, animCfg.anim, 2.0, 2.0, -1, getAnimFlags(animCfg), animCfg.holdPhase or 0.0, false, false, false)
end

local function holdDisplayAnim(ped, animCfg)
    if animCfg.holdPhase and IsEntityPlayingAnim(ped, animCfg.dict, animCfg.anim, 3) then
        SetEntityAnimCurrentTime(ped, animCfg.dict, animCfg.anim, animCfg.holdPhase)
        SetEntityAnimSpeed(ped, animCfg.dict, animCfg.anim, 0.0)
    end
end

GAME.GetControl('context_secondary'):on('pressed', function()
    local display <const> = localDisplay
    local timeNow <const> = GetGameTimer()

    if not display or not display.held or timeNow - lastSwitchAt < SWITCH_COOLDOWN_MS then
        return
    end

    lastSwitchAt = timeNow
    m:EmitServer('government:switchDocumentDisplay')
end)

local function updateDisplayHints(display)
    if not display then
        if displayHints then
            displayHints:Hide()
        end

        return
    end

    displayHints = displayHints or rageMenu.InstructionalButton.New()

    local hints = {}

    if display.held then
        hints[#hints + 1] = { display.mode == 'watch' and i18n('show') or i18nU('watch'), 'context_secondary' }
    end

    hints[#hints + 1] = { i18n('government_put_away_document'), CLOSE_PROMPT_CONTROL }

    displayHints:Set(hints):Show()
end

local function stopLocalDisplay(notifyServer)
    if not localDisplay then
        return
    end

    local animCfg <const> = DISPLAY[localDisplay.mode]
    localDisplay = nil

    updateDisplayHints(nil)

    StopAnimTask(CPlayer().Ped, animCfg.dict, animCfg.anim, 1.0)

    if freeDisplayAnimDict then
        freeDisplayAnimDict()
        freeDisplayAnimDict = nil
    end

    if frameKey and frameKey:sub(1, #SELF_KEY_PREFIX) == SELF_KEY_PREFIX then
        renderFrame(nil)
    end

    if notifyServer then
        m:EmitServer('government:stopDocumentDisplay')
    end
end

local function canKeepHolding(display)
    local player <const> = CPlayer()

    if (player.Vehicle ~= 0) ~= display.inVehicle then
        return false
    end

    return not player.Dead
        and not IsPedRagdoll(player.Ped)
        and not player.Shooting
        and not GAME.IsPressingAimControl()
        and not (items and items.IsPlayerCuffed())
end

local function watchLocalDisplay(display)
    local animCfg <const> = DISPLAY[display.mode]

    updateDisplayHints(display)

    local nextAnimCheck = 0

    m:ThreadNow(function()
        while localDisplay == display do
            pauseMenu.CaptureEscape()

            for i = 1, #BLOCKED_CONTROLS do
                DisableControlAction(0, BLOCKED_CONTROLS[i], true)
            end

            local ped <const> = CPlayer().Ped

            if GetGameTimer() >= nextAnimCheck then
                nextAnimCheck = GetGameTimer() + ANIM_KEEPALIVE_INTERVAL

                if not IsEntityPlayingAnim(ped, animCfg.dict, animCfg.anim, 3) then
                    playDisplayAnim(ped, animCfg)
                end
            end

            holdDisplayAnim(ped, animCfg)

            for i = 1, #CLOSE_CONTROLS do
                if IsControlJustReleased(0, CLOSE_CONTROLS[i]) or IsDisabledControlJustReleased(0, CLOSE_CONTROLS[i]) then
                    stopLocalDisplay(true)
                    break
                end
            end

            if localDisplay == display and not canKeepHolding(display) then
                stopLocalDisplay(true)
            end

            Wait(0)
        end
    end)
end

m:OnNet('government:startDocumentDisplay', function(mode, documentName, uniqueId, docData, held)
    if inventoryMod.IsUiVisible() then
        inventoryMod.ToggleInventoryUi(false)
        while IsPauseMenuActive() do
            Wait(0)
        end
    end

    local previous <const> = localDisplay

    stopLocalDisplay(false)

    local animCfg <const> = DISPLAY[mode]

    freeDisplayAnimDict = GAME.RequestAnimDict(animCfg.dict)

    playDisplayAnim(CPlayer().Ped, animCfg)

    local display <const> = {
        mode = mode,
        name = documentName,
        uniqueId = uniqueId,
        doc = docData == nil and previous and previous.uniqueId == uniqueId and previous.doc or withSafePhoto(docData),
        inVehicle = CPlayer().Vehicle ~= 0,
        held = held == true,
        revision = 0
    }

    localDisplay = display
    watchLocalDisplay(display)
end)

m:OnNet('government:refreshDocumentDisplay', function(uniqueId, docData)
    local display <const> = localDisplay

    if not display or display.uniqueId ~= uniqueId or type(docData) ~= 'table' then
        return
    end

    display.doc = withSafePhoto(docData)
    display.revision = display.revision + 1
end)

m:OnNet('government:stopDocumentDisplay', function()
    stopLocalDisplay(false)
end)

local function deleteCardProp(handle, delayMs)
    SetTimeout(delayMs, function()
        if DoesEntityExist(handle) then
            DetachEntity(handle, true, true)
            DeleteEntity(handle)
        end
    end)
end

local function dropCardProp(prop)
    deleteCardProp(prop.handle, DoesEntityExist(prop.ped) and 0 or PROP_DROP_DELAY_MS)
end

local function attachCardProp(handle, ped, mode)
    local attach <const> = DISPLAY[mode].attach

    AttachEntityToEntity(
        handle, ped, GetPedBoneIndex(ped, attach.boneTag),
        attach.offset.x, attach.offset.y, attach.offset.z,
        attach.rotation.x, attach.rotation.y, attach.rotation.z,
        attach.detachWhenDead, attach.detachWhenRagdoll, false, false, attach.rotOrder, true
    )
end

local missingModelWarned = {}

local function createCardProp(ped, mode, slot)
    local model <const> = SLOT_MODEL_HASHES[slot]

    if not IsModelInCdimage(model) then
        if not missingModelWarned[slot] then
            missingModelWarned[slot] = true
            IO.Warn(('government: document card model %s is not streamed'):format(SLOT_MODELS[slot]))
        end

        return nil
    end

    SEED.RequestModel(model)

    local coords <const> = GetEntityCoords(ped) - vec3(0.0, 0.0, 50.0)
    local handle <const> = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, true)

    if handle == 0 then
        return nil
    end

    SetEntityVisible(handle, false, false)

    if not DoesEntityExist(ped) then
        deleteCardProp(handle, PROP_DROP_DELAY_MS)
        return nil
    end

    attachCardProp(handle, ped, mode)

    return handle
end

local function assignCardSlots(cards)
    for i = 1, #cards do
        local prop <const> = cardProps[cards[i].holder]
        local hasSlot <const> = prop ~= nil and prop.slot <= CARD_SLOTS

        cards[i].rank = cards[i].distance - (hasSlot and SLOT_KEEP_MARGIN or 0.0)
    end

    table.sort(cards, function(a, b)
        return a.rank < b.rank
    end)

    local used = {}

    for i = 1, math.min(#cards, CARD_SLOTS) do
        local prop <const> = cardProps[cards[i].holder]

        if prop and prop.slot <= CARD_SLOTS and not used[prop.slot] then
            cards[i].slot = prop.slot
            used[prop.slot] = true
        end
    end

    local nextFree = 1

    for i = 1, #cards do
        local card <const> = cards[i]

        if i > CARD_SLOTS then
            card.slot = OVERFLOW_SLOT
        elseif not card.slot then
            while used[nextFree] do
                nextFree = nextFree + 1
            end

            card.slot = nextFree
            used[nextFree] = true
        end
    end
end

local function syncCardProps(cards)
    local seen = {}

    for i = 1, #cards do
        local card <const> = cards[i]
        local prop = cardProps[card.holder]

        seen[card.holder] = true

        if prop and (not DoesEntityExist(prop.handle) or prop.ped ~= card.ped or prop.slot ~= card.slot) then
            dropCardProp(prop)
            cardProps[card.holder] = nil
            prop = nil
        end

        if not prop then
            local handle <const> = createCardProp(card.ped, card.mode, card.slot)

            if handle then
                prop = { handle = handle, ped = card.ped, mode = card.mode, slot = card.slot, createdAt = GetGameTimer(), shown = false }
                cardProps[card.holder] = prop
            end
        elseif prop.mode ~= card.mode then
            attachCardProp(prop.handle, card.ped, card.mode)
            prop.mode = card.mode
        end
    end

    for holder, prop in pairs(cardProps) do
        if not seen[holder] then
            dropCardProp(prop)
            cardProps[holder] = nil
        end
    end
end

local function updateCardPropVisibility(cards)
    local timeNow <const> = GetGameTimer()

    for i = 1, #cards do
        local card <const> = cards[i]
        local prop <const> = cardProps[card.holder]

        if prop then
            if not prop.shown then
                local slot <const> = cardSlots[card.slot]
                local isWorn <const> = slot ~= nil and slot.key ~= nil
                    and (card.slot == OVERFLOW_SLOT or slot.key == card.key)
                    and timeNow - slot.renderedAt >= TEXTURE_SETTLE_MS

                prop.shown = isWorn or timeNow - prop.createdAt >= PROP_SHOW_TIMEOUT_MS
            end

            local visible <const> = prop.shown and IsEntityVisible(card.ped)

            if IsEntityVisible(prop.handle) ~= visible then
                SetEntityVisible(prop.handle, visible, false)
            end
        end
    end
end

local function prepareCards()
    for i = 1, #SLOT_MODEL_HASHES do
        if IsModelInCdimage(SLOT_MODEL_HASHES[i]) then
            SEED.RequestModel(SLOT_MODEL_HASHES[i])
        end
    end

    local slot <const> = getCardSlot(1)

    slot.keep = true
    ensureSlotDui(slot)
end

local function isValidDisplayState(value)
    return type(value) == 'table'
        and DISPLAY_MODES[value.mode] == true
        and DOCUMENT_NAMES[value.name] == true
        and type(value.uniqueId) == 'string'
end

local function requestDocument(serverId, holder, timeNow)
    local request <const> = { at = timeNow }
    local askedUniqueId <const> = holder.uniqueId

    pendingDocumentRequest = request

    m:EmitServerCb('government:getDocumentDisplay', function(uniqueId, doc)
        if pendingDocumentRequest == request then
            pendingDocumentRequest = nil
        end

        local current <const> = holders[serverId]

        if not current or current.uniqueId ~= askedUniqueId then
            return
        end

        if uniqueId == askedUniqueId and type(doc) == 'table' then
            local remote <const> = remoteDisplays[serverId]

            current.doc = withSafePhoto(doc)
            current.failures = nil

            if remote and remote.uniqueId == askedUniqueId then
                remote.doc = current.doc
            end

            return
        end

        current.failures = (current.failures or 0) + 1
        current.askAt = uniqueId == false and math.huge
            or GetGameTimer() + (DOCUMENT_RETRY_DELAYS_MS[current.failures] or DOCUMENT_GIVE_UP_MS)
    end, serverId)
end

local function scanRemoteDisplays()
    local playerCoords <const> = CPlayer().Coords

    for serverId, holder in pairs(holders) do
        local playerIdx <const> = GetPlayerFromServerId(serverId)
        local ped <const> = playerIdx ~= -1 and GetPlayerPed(playerIdx) or 0
        local distance <const> = ped ~= 0 and #(playerCoords - GetEntityCoords(ped)) or math.huge

        if distance > DISPLAY.drawDistance then
            remoteDisplays[serverId] = nil
        elseif not remoteDisplays[serverId] then
            remoteDisplays[serverId] = { mode = holder.mode, name = holder.name, uniqueId = holder.uniqueId, revision = holder.revision, doc = holder.doc }
        end
    end
end

local function canAskDocument(serverId, isReading, timeNow)
    local holder <const> = holders[serverId]

    if not holder or holder.doc or (pendingDocumentRequest and timeNow - pendingDocumentRequest.at < DOCUMENT_REQUEST_TIMEOUT_MS) then
        return false
    end

    if isReading then
        return timeNow >= (holder.askedAt or 0) + DOCUMENT_READ_RETRY_MS
    end

    return timeNow >= (holder.askAt or 0)
end

local function askDocument(serverId, isReading, timeNow)
    if not canAskDocument(serverId, isReading, timeNow) then
        return
    end

    local holder <const> = holders[serverId]

    holder.askedAt = timeNow
    holder.askAt = timeNow + DOCUMENT_REQUEST_TIMEOUT_MS
    requestDocument(serverId, holder, timeNow)
end

AddStateBagChangeHandler(DISPLAY_STATE_KEY, '', function(bagName, _, value)
    local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))

    if not serverId or serverId == CPlayer().ServerID then
        return
    end

    local holder <const> = isValidDisplayState(value) and value or nil
    local previous <const> = holders[serverId]
    local remote <const> = remoteDisplays[serverId]

    if holder and previous and previous.uniqueId == holder.uniqueId and previous.revision == holder.revision then
        holder.doc, holder.failures, holder.askAt, holder.askedAt = previous.doc, previous.failures, previous.askAt, previous.askedAt
    end

    holders[serverId] = holder

    if remote then
        if holder and holder.uniqueId == remote.uniqueId and holder.revision == remote.revision then
            remote.mode = holder.mode
        else
            remoteDisplays[serverId] = nil
        end
    end
end)

AddEventHandler('onPlayerDropped', function(serverId)
    holders[serverId] = nil
    remoteDisplays[serverId] = nil

    local prop <const> = cardProps[serverId]

    if prop then
        cardProps[serverId] = nil
        deleteCardProp(prop.handle, PROP_DROP_DELAY_MS)
    end
end)

local function getReadDistance(mode)
    return DISPLAY[mode].readDistance or DISPLAY.readDistance
end

local function dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local NO_READ_MARGIN <const> = { distance = 0.0, faceDot = 0.0, screenRadius = 0.0, headingDot = 0.0 }

local SIGHT_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects
local SIGHT_FLAGS_WITH_VEHICLES <const> = SIGHT_FLAGS | rageE.TraceFlags.IntersectVehicles
local SIGHT_MARGIN <const> = 0.1
local SIGHT_CACHE_MS <const> = 150

local function getFaceDot(holderPed, face, direction)
    local forward <const> = GetEntityForwardVector(holderPed)

    if face == 'front' then
        return dot(direction, forward)
    end

    if face == 'back' then
        return -dot(direction, forward)
    end

    local rightDot <const> = direction.x * forward.y - direction.y * forward.x

    return face == 'right' and rightDot or -rightDot
end

local function hasCardInSight(remote, holderServerId, holderPed, camCoords, cardCoords)
    local timeNow <const> = GetGameTimer()

    if remote.sightAt and timeNow - remote.sightAt < SIGHT_CACHE_MS then
        return remote.isInSight
    end

    local player <const> = CPlayer()
    local isInVehicle <const> = player.Vehicle ~= 0 or GetVehiclePedIsIn(holderPed, false) ~= 0
    local _, hit, hitCoords, _, hitEntity = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(
        camCoords.x, camCoords.y, camCoords.z,
        cardCoords.x, cardCoords.y, cardCoords.z,
        isInVehicle and SIGHT_FLAGS or SIGHT_FLAGS_WITH_VEHICLES, player.Ped, rageE.TraceOptionFlags.OptionDefault
    ))

    local prop <const> = cardProps[holderServerId]

    remote.sightAt = timeNow
    remote.isInSight = not hit
        or (prop ~= nil and hitEntity == prop.handle)
        or #(hitCoords - cardCoords) <= SIGHT_MARGIN

    return remote.isInSight
end

local function isCardReadable(card, holderPed, remote, isRead, viewerCoords)
    local margin <const> = isRead and DISPLAY.readMargin or NO_READ_MARGIN

    local marginDistance <const> = isRead and (DISPLAY[remote.mode].readMarginDistance or margin.distance) or 0.0

    if card.distance > getReadDistance(remote.mode) + marginDistance
        or not card.onScreen
        or card.offCentre > DISPLAY.readScreenRadius + margin.screenRadius then
        return false
    end

    local toCardX <const>, toCardY <const> = card.coords.x - viewerCoords.x, card.coords.y - viewerCoords.y
    local toCardLength <const> = math.sqrt(toCardX * toCardX + toCardY * toCardY)

    if toCardLength > 0.05 then
        local forward <const> = GetEntityForwardVector(CPlayer().Ped)
        local minHeadingDot <const> = (DISPLAY[remote.mode].readHeadingDot or DISPLAY.readHeadingDot) - margin.headingDot

        if (forward.x * toCardX + forward.y * toCardY) / toCardLength < minHeadingDot then
            return false
        end
    end

    local face <const> = DISPLAY[remote.mode].face
    local minFaceDot <const> = DISPLAY.minFaceDot - margin.faceDot
    local camCoords <const> = GetFinalRenderedCamCoord()
    local toCam <const> = camCoords - card.coords
    local camDistance <const> = #(toCam)

    if camDistance > 0.0 and getFaceDot(holderPed, face, toCam / camDistance) < minFaceDot then
        return false
    end

    local holderCoords <const> = GetEntityCoords(holderPed)
    local toViewerX <const>, toViewerY <const> = viewerCoords.x - holderCoords.x, viewerCoords.y - holderCoords.y
    local viewerDistance <const> = math.sqrt(toViewerX * toViewerX + toViewerY * toViewerY)

    if viewerDistance > 0.05
        and getFaceDot(holderPed, face, vec3(toViewerX / viewerDistance, toViewerY / viewerDistance, 0.0)) < -margin.faceDot then
        return false
    end

    return hasCardInSight(remote, card.holder, holderPed, camCoords, card.coords)
end

local function getScreenPlacement(coords)
    local onScreen <const>, screenX <const>, screenY <const> = GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z)

    if not onScreen then
        return false, math.huge
    end

    local offX <const>, offY <const> = screenX - 0.5, screenY - 0.5

    return true, math.sqrt(offX * offX + offY * offY)
end

local function gatherCards()
    local player <const> = CPlayer()
    local playerCoords <const> = player.Coords
    local cards, readable = {}, nil
    local wantedId, wantedRank, wantedIsReading = nil, math.huge, false
    local timeNow <const> = GetGameTimer()

    if localDisplay and localDisplay.held then
        local cardCoords <const> = getCardCoords(player.Ped, localDisplay.mode)
        local onScreen <const>, offCentre <const> = getScreenPlacement(cardCoords)

        cards[#cards + 1] = {
            holder = SELF_HOLDER,
            ped = player.Ped,
            mode = localDisplay.mode,
            key = getSelfKey(localDisplay),
            name = localDisplay.name,
            doc = localDisplay.doc,
            coords = cardCoords,
            distance = 0.0,
            onScreen = onScreen,
            offCentre = offCentre
        }
    end

    for serverId, remote in pairs(remoteDisplays) do
        local playerIdx <const> = GetPlayerFromServerId(serverId)
        local ped <const> = playerIdx ~= -1 and GetPlayerPed(playerIdx) or 0

        if ped ~= 0 then
            local cardCoords <const> = getCardCoords(ped, remote.mode)
            local onScreen <const>, offCentre <const> = getScreenPlacement(cardCoords)

            local card <const> = {
                holder = serverId,
                ped = ped,
                mode = remote.mode,
                key = ('player:%d:%s:%d%s'):format(serverId, remote.uniqueId, remote.revision or 0, remote.doc and '' or ':blank'),
                name = remote.name,
                doc = remote.doc,
                coords = cardCoords,
                distance = #(playerCoords - cardCoords),
                onScreen = onScreen,
                offCentre = offCentre
            }

            cards[#cards + 1] = card

            if not remote.doc and onScreen and card.distance <= DISPLAY.documentDistance then
                local isReading <const> = card.distance <= getReadDistance(remote.mode) and offCentre <= DISPLAY.readScreenRadius
                local rank <const> = isReading and card.distance - DISPLAY.documentDistance or card.distance

                if rank < wantedRank and canAskDocument(serverId, isReading, timeNow) then
                    wantedId, wantedRank, wantedIsReading = serverId, rank, isReading
                end
            end

            local isRead <const> = card.key == frameKey

            if remote.doc
                and (not readable or isRead or (readable.key ~= frameKey and card.distance < readable.distance))
                and isCardReadable(card, ped, remote, isRead, playerCoords) then
                readable = card
            end
        end
    end

    if wantedId then
        askDocument(wantedId, wantedIsReading, timeNow)
    end

    return cards, readable
end

local function renderCards(cards)
    local bySlot = {}

    for i = 1, #cards do
        local card <const> = cards[i]

        if card.slot <= CARD_SLOTS then
            bySlot[card.slot] = card
        elseif not bySlot[OVERFLOW_SLOT] then
            bySlot[OVERFLOW_SLOT] = { key = 'overflow:' .. card.name, name = card.name }
        end
    end

    for slotIdx = 1, OVERFLOW_SLOT do
        local card <const> = bySlot[slotIdx]

        renderCard(slotIdx, card and card.key, card and card.name, card and card.doc)
    end
end

local function isAnyCardRendered()
    for _, slot in pairs(cardSlots) do
        if slot.key then
            return true
        end
    end

    return false
end

local function holdRemoteAnims()
    for serverId, remote in pairs(remoteDisplays) do
        local animCfg <const> = DISPLAY[remote.mode]
        local playerIdx <const> = GetPlayerFromServerId(serverId)

        if animCfg and animCfg.holdPhase and playerIdx ~= -1 then
            holdDisplayAnim(GetPlayerPed(playerIdx), animCfg)
        end
    end
end

m:Thread(function()
    local hideAt = nil

    while true do
        Wait(TICK_INTERVAL)

        if isSpawned and (localDisplay or next(remoteDisplays) or frameKey or next(cardProps) or isAnyCardRendered()) then
            holdRemoteAnims()

            local cards, readable = gatherCards()

            if localDisplay and localDisplay.mode == 'watch' then
                hideAt = nil
                renderFrame(getSelfKey(localDisplay), localDisplay.name, localDisplay.doc)
            elseif readable then
                hideAt = nil
                renderFrame(readable.key, readable.name, readable.doc)
            elseif frameKey then
                hideAt = hideAt or (GetGameTimer() + DISPLAY.hideDelay)

                if GetGameTimer() >= hideAt then
                    hideAt = nil
                    renderFrame(nil)
                end
            else
                hideAt = nil
            end

            assignCardSlots(cards)
            syncCardProps(cards)
            renderCards(cards)
            updateCardPropVisibility(cards)
        end
    end
end)

SEED.On('playerSpawned', function()
    local isFirstSpawn <const> = not isSpawned

    isSpawned = true
    stopLocalDisplay(true)

    if isFirstSpawn then
        m:ThreadNow(prepareCards)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    for slotIdx in pairs(cardSlots) do
        releaseSlotDui(slotIdx)
    end

    for _, prop in pairs(cardProps) do
        if DoesEntityExist(prop.handle) then
            DetachEntity(prop.handle, true, true)
            DeleteEntity(prop.handle)
        end
    end
end)

m:OnNet('government:startDriverLicenseEdit', function(categories)
    if inventoryMod.IsUiVisible() then
        inventoryMod.ToggleInventoryUi(false)
    end

    local newCategories = categories

    if not driverLicenseEditMenu then
        driverLicenseEditMenu = SEED.Classes.xMenu('driver_license_edit_menu', i18nU('driver_license'), i18n('driver_licenses_categories'))
    end

    driverLicenseEditMenu:Reset()

    for _, license in ipairs(drivingSchool.GetLicenseCatalog()) do
        local categoryName = 'c:' .. license.name
        driverLicenseEditMenu:AddCheckbox(license.label, categories[categoryName]):SetIcon('id-card'):on('checkboxChange', function(checked)
            newCategories[categoryName] = checked and true or nil
        end)
    end

    driverLicenseEditMenu:SetActionButton({ label = i18n('confirm') }):on('buttonPress', function()
        driverLicenseEditMenu:Show(false)
        m:EmitServer('government:editDriverLicense', newCategories)
    end)

    driverLicenseEditMenu:Show(true)
end)

m:Thread(function()
    while true do
        Wait(DISPLAY.scanInterval)

        if isSpawned then
            scanRemoteDisplays()
        end
    end
end)
