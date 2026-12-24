--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("banking-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")
local atmRobbery = Modules.Get('atm-robbery-gta5')
local ui = Modules.Get("ui")
local inventory = Modules.Get("inventory")

local worldEditorMod = Modules.Get('world-editor')

local ATM_DISTANCE <const> = 1.4

local atmOptions = {}
local atmPromptTarget = nil
local atmMenuTarget = nil

local myAccountsMenu = nil
local currentAtmEntity = nil
local currentSelectedAccountId = nil

local ATM_CARD_MODEL <const> = `prop_cs_credit_card`
local ATM_CASH_MODEL <const> = `prop_anim_cash_pile_01`
local ATM_CASH_PHASE <const> = 0.15
local ATM_SLOT_PHASE <const> = 0.33
local ATM_POCKET_PHASE <const> = 0.95
local ATM_REACH_START_PHASE <const> = 0.12
local ATM_TRAY_PHASE <const> = 0.38
local ATM_PAST_TRAY_PHASE <const> = 0.55
local ATM_ANIM_NO_PHYSICS <const> = 1024
local ATM_HAND_CARD_OFFSET <const> = vec3(0.1119, 0.0354, -0.0514)
local ATM_HAND_CARD_ROTATION <const> = vec3(2.0, 16.83, 16.58)
local ATM_HAND_CARD_REACH <const> = vec2(0.2176, 0.5311)
local ATM_HAND_CASH_OFFSET <const> = vec3(0.116, 0.038, -0.025)
local ATM_HAND_CASH_ROTATION <const> = vec3(0.0, 270.0, 270.0)
local ATM_SLOT_CARD_ROTATION <const> = vec2(79.6, 90.0)
local ATM_SLOT_CARD_OFFSETS <const> = {
    [`prop_atm_01`] = vec3(0.195, -0.2042, 1.1213),
    [`prop_atm_02`] = vec3(0.2505, 0.103, 1.1923),
    [`prop_atm_03`] = vec3(0.2505, 0.087, 1.1993),
    [`prop_fleeca_atm`] = vec3(0.249, 0.1028, 1.1958),
}
local ATM_CLIP_MODELS <const> = {
    [`prop_atm_01`] = "01",
    [`prop_atm_02`] = "02",
    [`prop_atm_03`] = "03",
    [`prop_fleeca_atm`] = "fleeca",
}
local ATM_RAISED_CLIP_MODELS <const> = {
    [`prop_atm_02`] = "02_raised2",
}
local ATM_RAISED_MIN_HEIGHT <const> = 0.1

local atmScene = nil
local remoteAtmProps = {}
local remoteAtmPropTokens = {}

local function sendUiResponse(cb, payload)
    if cb then
        cb(payload)
    end
end

local function getPlayerCashAmount()
    local inventory = CPlayer.GetCharacterInventory()
    if not inventory then
        return 0
    end

    local cashItem = inventory:GetItem('cash')
    if not cashItem then
        return 0
    end

    return cashItem.amount or 0
end

local function hasAccountId(accounts, accountId)
    if not accountId then
        return false
    end

    for i = 1, #accounts do
        if accounts[i].id == accountId then
            return true
        end
    end

    return false
end

local function mapAtmAccounts(bankAccounts)
    local playerCharacterId = CPlayer.GetCharacterIdentifier()
    local accounts = {}
    local personalAccountId = nil

    for i = 1, #bankAccounts do
        local account = bankAccounts[i]
        local isPersonal = account.type == m.BankAccountType.PERSONAL or account.ownerId == playerCharacterId
        local label = account.label

        if not label or label == '' then
            label = isPersonal and i18n("layouts.words.personal_account") or ('%s %i'):format(i18n('account'), i)
        end

        accounts[#accounts + 1] = {
            id = account.id,
            label = label,
            balance = account.balance or 0,
            icon = isPersonal and 'personal' or 'business',
            locked = account.locked == true,
        }

        if isPersonal and not personalAccountId then
            personalAccountId = account.id
        end
    end

    if not personalAccountId and accounts[1] then
        personalAccountId = accounts[1].id
    end

    return accounts, personalAccountId
end

local function sendAtmInterfaceData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = "atm_setInterfaceData",
        interfaceId = 'atm',
        name = 'ATM',
        data = data
    })
end

local function getAtmAnimDict(scene, clip)
    local clipModel <const> = clip ~= "base" and scene.clipModel

    if clipModel then
        local custom <const> = ("seed_atm_%s_%s_v%d"):format(clip, clipModel, clip == "exit" and 2 or 1)

        if DoesAnimDictExist(custom) then
            return custom
        end
    end

    return ("anim@amb@prop_human_atm@interior@%s@%s"):format(IsPedMale(scene.ped) and "male" or "female", clip)
end

local function playAtmClip(scene, clip, flags, startPhase)
    local dict <const> = getAtmAnimDict(scene, clip)
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnimAdvanced(scene.ped, dict, clip, scene.coords.x, scene.coords.y, scene.coords.z, 0.0, 0.0, scene.heading, 4.0, -4.0, -1, flags | ATM_ANIM_NO_PHYSICS, startPhase, 2, 0)

    freeAnimDict()
end

local function waitAtmClip(scene, clip, phase)
    local dict <const> = getAtmAnimDict(scene, clip)
    local startTimeout = GetGameTimer() + 500

    while not IsEntityPlayingAnim(scene.ped, dict, clip, 3) and GetGameTimer() < startTimeout do
        Wait(0)
    end

    while IsEntityPlayingAnim(scene.ped, dict, clip, 3) and GetEntityAnimCurrentTime(scene.ped, dict, clip) < phase do
        Wait(0)
    end
end

local function spawnAtmCard(ped)
    local card = GAME.SpawnObject(ATM_CARD_MODEL, GetEntityCoords(ped), false, false, true, true)

    SetEntityCollision(card, false, false)
    AttachEntityToEntity(
        card, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        ATM_HAND_CARD_OFFSET.x, ATM_HAND_CARD_OFFSET.y, ATM_HAND_CARD_OFFSET.z,
        ATM_HAND_CARD_ROTATION.x, ATM_HAND_CARD_ROTATION.y, ATM_HAND_CARD_ROTATION.z,
        false, false, false, false, 2, true
    )

    return card
end

local function spawnAtmCash(ped)
    local cash = GAME.SpawnObject(ATM_CASH_MODEL, GetEntityCoords(ped), false, false, true, true)

    SetEntityCollision(cash, false, false)
    AttachEntityToEntity(
        cash, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        ATM_HAND_CASH_OFFSET.x, ATM_HAND_CASH_OFFSET.y, ATM_HAND_CASH_OFFSET.z,
        ATM_HAND_CASH_ROTATION.x, ATM_HAND_CASH_ROTATION.y, ATM_HAND_CASH_ROTATION.z,
        false, false, false, false, 2, true
    )

    return cash
end

local function placeSlotCard(coords)
    local card = GAME.SpawnObject(ATM_CARD_MODEL, coords.xyz, false, false, true, true)

    FreezeEntityPosition(card, true)
    SetEntityCollision(card, false, false)
    SetEntityRotation(card, ATM_SLOT_CARD_ROTATION.x, ATM_SLOT_CARD_ROTATION.y, coords.w, 2, true)

    return card
end

local function showSlotCard(scene)
    local offset <const> = ATM_SLOT_CARD_OFFSETS[GetEntityModel(scene.entity)]

    if not offset then
        LocalPlayer.state:set("atmCard", nil, true)
        return
    end

    local coords <const> = GetOffsetFromEntityInWorldCoords(scene.entity, offset.x, offset.y, offset.z)
    local slot <const> = vec4(coords.x, coords.y, coords.z, GetEntityHeading(scene.entity))

    scene.slotCard = placeSlotCard(slot)

    LocalPlayer.state:set("atmCard", slot, true)
end

local function hideSlotCard(scene, inHand)
    LocalPlayer.state:set("atmCard", inHand and "hand" or nil, true)

    if not scene.slotCard then
        return
    end

    GAME.DeleteEntity(scene.slotCard)
    scene.slotCard = nil
end

local function insertAtmCard(scene)
    local card = spawnAtmCard(scene.ped)

    LocalPlayer.state:set("atmCard", "hand", true)

    playAtmClip(scene, "enter", 2, 0.0)
    waitAtmClip(scene, "enter", ATM_SLOT_PHASE)

    showSlotCard(scene)
    GAME.DeleteEntity(card)
end

local function settleAtmScene(scene, clip, phase)
    scene.gesture = scene.gesture + 1

    local gesture <const> = scene.gesture

    m:Thread(function()
        waitAtmClip(scene, clip, phase)

        if atmScene == scene and scene.gesture == gesture then
            playAtmClip(scene, "base", 1, 0.0)
        end
    end)
end

local function playAtmWithdrawGesture()
    local scene = atmScene

    if not scene then
        return
    end

    m:Thread(function()
        playAtmClip(scene, "exit", 2, 0.0)
        settleAtmScene(scene, "exit", ATM_TRAY_PHASE)

        local gesture <const> = scene.gesture

        waitAtmClip(scene, "exit", ATM_CASH_PHASE)

        if scene.gesture ~= gesture then
            return
        end

        local cash = spawnAtmCash(scene.ped)

        LocalPlayer.state:set("atmCash", true, true)
        waitAtmClip(scene, "exit", ATM_TRAY_PHASE)

        GAME.DeleteEntity(cash)
        LocalPlayer.state:set("atmCash", nil, true)
    end)
end

local function leaveAtmScene()
    local scene = atmScene

    if not scene then
        return
    end

    m:Thread(function()
        if IsEntityPlayingAnim(scene.ped, getAtmAnimDict(scene, "exit"), "exit", 3) then
            waitAtmClip(scene, "exit", ATM_TRAY_PHASE)
        end

        scene.gesture = scene.gesture + 1

        if not IsPedRagdoll(scene.ped) and not IsPedFatallyInjured(scene.ped) then
            playAtmClip(scene, "enter", 2, ATM_REACH_START_PHASE)
            waitAtmClip(scene, "enter", ATM_SLOT_PHASE)

            local card = spawnAtmCard(scene.ped)

            hideSlotCard(scene, true)
            playAtmClip(scene, "exit", 0, ATM_PAST_TRAY_PHASE)
            waitAtmClip(scene, "exit", ATM_POCKET_PHASE)

            GAME.DeleteEntity(card)
        end

        hideSlotCard(scene)

        atmScene = nil
    end)
end

local function deleteRemoteAtmProp(id)
    if remoteAtmProps[id] then
        GAME.DeleteEntity(remoteAtmProps[id])
        remoteAtmProps[id] = nil
    end
end

local function syncRemoteAtmProp(key, spawn)
    AddStateBagChangeHandler(key, nil, function(bagName, _, value)
        local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

        if serverId == 0 or serverId == CPlayer().ServerID then
            return
        end

        local id <const> = ("%s:%d"):format(key, serverId)
        local token <const> = (remoteAtmPropTokens[id] or 0) + 1

        remoteAtmPropTokens[id] = token
        deleteRemoteAtmProp(id)

        local player <const> = GetPlayerFromServerId(serverId)
        local prop = value and player ~= -1 and spawn(GetPlayerPed(player), value) or nil

        if remoteAtmPropTokens[id] ~= token then
            if prop then
                GAME.DeleteEntity(prop)
            end

            return
        end

        remoteAtmProps[id] = prop
    end)
end

syncRemoteAtmProp("atmCard", function(ped, value)
    return value == "hand" and spawnAtmCard(ped) or placeSlotCard(value)
end)

syncRemoteAtmProp("atmCash", spawnAtmCash)

AddEventHandler("onPlayerDropped", function(serverId)
    for _, key in ipairs({ "atmCard", "atmCash" }) do
        local id <const> = ("%s:%d"):format(key, serverId)

        deleteRemoteAtmProp(id)
        remoteAtmPropTokens[id] = nil
    end
end)

local function setAtmDisplay(visible, selectedAccountId)
    if not ui.vueUi then
        return
    end

    if visible then
        m:EmitServerCb('getPlayerBankAccounts', function(bankAccounts)
            if #bankAccounts <= 0 then
                GAME.Notification(i18n('no_bank_account'))
                leaveAtmScene()
                return
            end

            local accounts, personalAccountId = mapAtmAccounts(bankAccounts)

            if not selectedAccountId or not hasAccountId(accounts, selectedAccountId) then
                selectedAccountId = personalAccountId
            end

            currentSelectedAccountId = selectedAccountId

            ui.vueUi:Focus(true, false)

            sendAtmInterfaceData({
                visible = true,
                accounts = accounts,
                selectedAccountId = selectedAccountId,
                cash = getPlayerCashAmount(),
            })
        end)

        return
    end

    currentSelectedAccountId = nil

    ui.vueUi:Unfocus()

    sendAtmInterfaceData({
        visible = false
    })
end

local function getAmountFromUiPayload(payload)
    local rawAmount = payload and payload.amount
    local amount = tonumber(rawAmount)

    if not amount then
        return nil
    end

    amount = math.floor(amount)

    if amount < 1 then
        return nil
    end

    return amount
end

local function getNoteFromUiPayload(payload)
    local rawNote = payload and payload.note
    if type(rawNote) ~= 'string' then
        return nil
    end

    local note = Utils.String.Trim(rawNote)
    if note == '' then
        return nil
    end

    return note
end

local function handleAtmOperation(serverCallback, successActionLabel, payload, cb, onSuccess)
    local accountId = payload and payload.accountId
    local amount = getAmountFromUiPayload(payload)
    local note = getNoteFromUiPayload(payload)

    if not accountId or not amount then
        sendUiResponse(cb, { success = false, error = i18nU('invalid_amount') })
        return
    end

    GAME.LoadingPrompt(i18n('transaction_pending'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)

    m:EmitServerCb(serverCallback, function(errorCode)
        GAME.LoadingPromptHide()

        if errorCode then
            if currentAtmEntity then
                PlaySoundFromEntity(-1, "Beep_Red", currentAtmEntity, "DLC_HEIST_HACKING_SNAKE_SOUNDS", false, 0)
            end

            local errMsg = type(errorCode) == "string" and errorCode or m.ERRORS[errorCode] or i18n('generic_error')
            GAME.Notification(errMsg)
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        if currentAtmEntity then
            PlaySoundFromEntity(-1, "Beep_Green", currentAtmEntity, "DLC_HEIST_HACKING_SNAKE_SOUNDS", false, 0)
        end

        GAME.Notification(i18n('bank_account_action', i18n(successActionLabel), SEED.LocalizeCurrency(amount, "cash", true)))

        if currentAtmEntity then
            currentSelectedAccountId = accountId
            setAtmDisplay(true, accountId)

            if onSuccess then
                onSuccess()
            end
        end

        sendUiResponse(cb, { success = true })
    end, accountId, amount, note)
end

m.UiReceivers = m.UiReceivers or {}

m.UiReceivers['atm_hideUI'] = function(_, cb)
    setAtmDisplay(false)
    currentAtmEntity = nil
    leaveAtmScene()
    sendUiResponse(cb, { success = true })
end

m.UiReceivers['atm_deposit'] = function(data, cb)
    handleAtmOperation('addMoneyToAccount', 'bank_deposited', data, cb)
end

m.UiReceivers['atm_withdraw'] = function(data, cb)
    handleAtmOperation('removeMoneyFromAccount', 'bank_withdrew', data, cb, playAtmWithdrawGesture)
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

local function signed(hash)
    hash = hash & 0xFFFFFFFF

    return hash >= 0x80000000 and hash - 0x100000000 or hash
end

local function getAtmPromptOffset(hash)
    local slot <const> = ATM_SLOT_CARD_OFFSETS[hash]

    if slot then
        return vec3(0.0, 0.0, slot.z)
    end

    local _, maximum <const> = GetModelDimensions(hash)

    return vec3(0.0, 0.0, maximum.z * 0.7)
end

function m.GetAtmTargets(coords, reach, distance)
    local found = {}

    for _, model in ipairs(CFG.AtmModels or {}) do
        local hash <const> = signed(type(model) == 'string' and GetHashKey(model) or model)
        local atm <const> = GetClosestObjectOfType(coords.x, coords.y, coords.z, reach, hash, false, false, false)

        if atm ~= 0 then
            found[atm] = { entity = atm, offset = getAtmPromptOffset(hash), distance = distance, data = atm }
        end
    end

    return found
end

local function startAtmScene(entity)
    local ped = CPlayer().Ped
    local slot <const> = ATM_SLOT_CARD_OFFSETS[GetEntityModel(entity)]
    local stand <const> = slot and slot.xy - ATM_HAND_CARD_REACH or vec2(0.0, -0.7)
    local coords = GetOffsetFromEntityInWorldCoords(entity, stand.x, stand.y, 1.0)
    local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
    local raised <const> = found and GetEntityCoords(entity).z - groundZ > ATM_RAISED_MIN_HEIGHT

    atmScene = {
        entity = entity,
        ped = ped,
        clipModel = raised and ATM_RAISED_CLIP_MODELS[GetEntityModel(entity)] or ATM_CLIP_MODELS[GetEntityModel(entity)],
        coords = vec3(coords.x, coords.y, found and groundZ + 1.0 or coords.z),
        heading = GetEntityHeading(entity),
        gesture = 0,
    }

    inventory.ClearHand()
    GAME.WalkTo(ped, atmScene.coords, atmScene.heading, { timeout = 1500, slide = 0.1 })

    insertAtmCard(atmScene)
end

local function useAtm(entity)
    if atmScene then
        return
    end

    local atmCoords = GetEntityCoords(entity)
    local atmUniqueId = Utils.CoordsToUniqueId(atmCoords.x, atmCoords.y, atmCoords.z)

    atmRobbery:TriggerServerCallback('isAtmUsable', function(isUsable)
        if not isUsable then
            GAME.Notification(i18n('unusable_atm'))
            return
        end

        currentAtmEntity = entity
        currentSelectedAccountId = nil

        if IsPedHuman(CPlayer().Ped) then
            startAtmScene(entity)
            settleAtmScene(atmScene, "enter", 0.99)
        end

        PlaySoundFromEntity(-1, "ATM_WINDOW", currentAtmEntity, "HUD_FRONTEND_DEFAULT_SOUNDSET", false, 0)
        setAtmDisplay(true, currentSelectedAccountId)
    end, atmUniqueId)
end

local function canShowAtmPrompt()
    return not atmScene and CPlayer().OnFoot and not IsNuiFocused() and not inventory.IsHandling() and not atmRobbery.currentAtmObject
end

local function refreshAtmTargets()
    if atmPromptTarget then
        atmPromptTarget:Destroy()
        atmPromptTarget = nil
    end

    if atmMenuTarget then
        atmMenuTarget:Destroy()
        atmMenuTarget = nil
    end

    local atmHashes = {}

    for i, model in ipairs(CFG.AtmModels or {}) do
        atmHashes[i] = signed(type(model) == 'string' and GetHashKey(model) or model)
    end

    if #atmHashes == 0 then
        return
    end

    atmPromptTarget = target.Model(atmHashes, {
        distance = ATM_DISTANCE,
        mode = 'prompt',
        promptOffset = function(atm)
            return getAtmPromptOffset(GetEntityModel(atm))
        end
    })

    atmPromptTarget:ShowWhen(canShowAtmPrompt)
    atmPromptTarget:AddOptions({
        {
            icon = "credit-card",
            label = i18n('use'),
            onSelect = function(ctx)
                useAtm(ctx.entity)
            end
        }
    })

    if #atmOptions > 0 then
        atmMenuTarget = target.Model(atmHashes, { distance = 2.0 })
        atmMenuTarget:AddOptions(atmOptions)
    end
end

function m.AddAtmOption(option)
    atmOptions[#atmOptions + 1] = option
    refreshAtmTargets()
end

m:On('settingsInit', refreshAtmTargets)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'AtmModels') then
        refreshAtmTargets()
    end
end)

m:OnStart(function()
    if LocalPlayer.state.atmCard then
        LocalPlayer.state:set("atmCard", nil, true)
    end

    if LocalPlayer.state.atmCash then
        LocalPlayer.state:set("atmCash", nil, true)
    end

    refreshAtmTargets()
end)
