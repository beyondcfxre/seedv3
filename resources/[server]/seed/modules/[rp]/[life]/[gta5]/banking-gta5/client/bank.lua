--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("banking-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")
local paymentGateway = Modules.Get("payment-gateway-gta5")

local currentBankNpc = nil
local currentSelectedAccountId = nil
local currentBankIsMain = false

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

local function mapBankAccounts(bankAccounts)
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
            shortId = account.shortId,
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

local function parseHistoryAmount(rawAmount)
    if type(rawAmount) == 'number' then
        return math.floor(math.abs(rawAmount))
    end

    if type(rawAmount) == 'string' then
        local numeric = tonumber(rawAmount)
        if numeric then
            return math.floor(math.abs(numeric))
        end

        local normalized = rawAmount:gsub('[^%d%-]', '')
        local normalizedNumeric = tonumber(normalized)
        if normalizedNumeric then
            return math.floor(math.abs(normalizedNumeric))
        end
    end

    return 0
end

local function sanitizePositiveInteger(value, defaultValue, maxValue)
    local numeric = tonumber(value)
    if not numeric then
        return defaultValue
    end

    numeric = math.floor(numeric)

    if numeric < 1 then
        numeric = 1
    end

    if maxValue and numeric > maxValue then
        numeric = maxValue
    end

    return numeric
end

local function mapHistory(history)
    local transactions = {}

    for i = 1, #history do
        local entry = history[i]
        local args = entry.args or {}
        local amount = parseHistoryAmount(args[1])

        local direction = 'neutral'
        if
            entry.action == m.BankActionType.DEPOSIT or
            entry.action == m.BankActionType.TRANSFER_FROM or
            entry.action == m.BankActionType.SALE or
            entry.action == m.BankActionType.REFUND or
            entry.action == m.BankActionType.TAXATION_FINE_GAIN
        then
            direction = 'in'
        elseif
            entry.action == m.BankActionType.WITHDRAW or
            entry.action == m.BankActionType.TRANSFER_TO or
            entry.action == m.BankActionType.PURCHASE or
            entry.action == m.BankActionType.TAXATION_FINE or
            entry.action == m.BankActionType.PAID_TAX
        then
            direction = 'out'
        end

        transactions[#transactions + 1] = {
            id = ('history_%s_%s_%s_%s'):format(entry.executedAtTimestamp or 0, entry.action or 0, tostring(args[2] or ''), i),
            action = entry.action,
            label = m.TranslateAction(entry.action, args),
            amount = amount,
            direction = direction,
            executedAt = entry.executedAt,
            executedAtTimestamp = entry.executedAtTimestamp or 0,
            targetAccountShortId = args[2],
            note = entry.details and (entry.details[3] or entry.details[2]) or nil,
        }
    end

    return transactions
end

local function sendBankInterfaceData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = "bank_setInterfaceData",
        interfaceId = 'bank',
        name = 'Bank',
        data = data,
    })
end

function m.CloseBankInterface()
    currentSelectedAccountId = nil
    currentBankIsMain = false

    if ui.vueUi then
        ui.vueUi:Unfocus()

        sendBankInterfaceData({
            visible = false,
        })
    end

    if currentBankNpc then
        currentBankNpc:SetFocused(false)
        currentBankNpc = nil
    end

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
end

local function syncBankInterface(selectedAccountId, cb)
    if not ui.vueUi then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    m:EmitServerCb('getBankInterfaceData', function(payload)
        local bankPayload = payload or {}
        local mappedAccounts, personalAccountId = mapBankAccounts(bankPayload.accounts or {})
        local recentTransactions = mapHistory(bankPayload.recentHistory or bankPayload.history or {})

        if #mappedAccounts <= 0 then
            local noAccountError = i18n('no_bank_account')
            GAME.Notification(noAccountError)
            m.CloseBankInterface()
            sendUiResponse(cb, { success = false, error = noAccountError })
            return
        end

        local accountId = selectedAccountId or bankPayload.selectedAccountId or personalAccountId
        if not hasAccountId(mappedAccounts, accountId) then
            accountId = personalAccountId
        end

        currentSelectedAccountId = accountId

        ui.vueUi:Focus(true, false)

        sendBankInterfaceData({
            visible = true,
            accounts = mappedAccounts,
            selectedAccountId = accountId,
            cash = getPlayerCashAmount(),
            transactions = recentTransactions,
            recentTransactions = recentTransactions,
            transactionCount = bankPayload.transactionCount or #recentTransactions,
            monthlyCashflow = bankPayload.monthlyCashflow or {},
            transferCounterparts = bankPayload.transferCounterparts or {},
            canCreateSocietyAccount = bankPayload.canCreateSocietyAccount == true,
            creatableSocieties = bankPayload.creatableSocieties or {},
            societyAccountCreationPrice = bankPayload.societyAccountCreationPrice or 0,
            canCreateSocietyAccountAtCurrentBank = currentBankIsMain,
        })

        sendUiResponse(cb, { success = true })
    end, selectedAccountId)
end

function m.OpenBankInterface(bank, advisor)
    if not ui.vueUi then
        return
    end

    currentBankIsMain = bank and bank.isMain == true or false

    if advisor and advisor.npc then
        currentBankNpc = advisor.npc
        currentBankNpc:SetFocused(true)
    end

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    syncBankInterface(currentSelectedAccountId)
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

local function normalizeShortId(rawShortId)
    if type(rawShortId) ~= 'string' then
        return ''
    end

    return Utils.String.Trim(rawShortId):gsub('%s+', ''):upper()
end

local function handleBankOperation(serverCallback, successActionLabel, payload, cb)
    local accountId = payload and payload.accountId or currentSelectedAccountId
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
            local errMsg = type(errorCode) == "string" and errorCode or m.ERRORS[errorCode] or i18n('generic_error')
            GAME.Notification(errMsg)
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        GAME.Notification(i18n('bank_account_action', i18n(successActionLabel), SEED.LocalizeCurrency(amount, "cash", true)))

        currentSelectedAccountId = accountId
        syncBankInterface(accountId)

        sendUiResponse(cb, { success = true })
    end, accountId, amount, note)
end

local function handleBankTransfer(payload, cb)
    local accountId = payload and payload.accountId or currentSelectedAccountId
    local targetAccountShortId = normalizeShortId(payload and payload.targetAccountShortId)
    local amount = getAmountFromUiPayload(payload)
    local note = getNoteFromUiPayload(payload)

    if not accountId or targetAccountShortId == '' or not amount then
        sendUiResponse(cb, { success = false, error = i18nU('invalid_amount') })
        return
    end

    GAME.LoadingPrompt(i18n('transaction_pending'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)

    m:EmitServerCb('transferMoneyToAccount', function(errorCode)
        GAME.LoadingPromptHide()

        if errorCode then
            local errMsg = type(errorCode) == "string" and errorCode or m.ERRORS[errorCode] or i18n('generic_error')
            GAME.Notification(errMsg)
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        GAME.Notification(i18n('transfered_from_to_bank_account', SEED.LocalizeCurrency(amount, 'cash', true), targetAccountShortId))

        currentSelectedAccountId = accountId
        syncBankInterface(accountId)

        sendUiResponse(cb, { success = true })
    end, accountId, targetAccountShortId, amount, note)
end

local function handleRemoveTransferCounterpart(payload, cb)
    local accountId = payload and payload.accountId or currentSelectedAccountId
    local targetAccountShortId = normalizeShortId(payload and payload.targetAccountShortId)

    if not accountId or targetAccountShortId == '' then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    m:EmitServerCb('removeBankTransferCounterpart', function(payloadResponse)
        if payloadResponse and payloadResponse.success == true then
            sendUiResponse(cb, { success = true })
            return
        end

        local errMsg = i18n((payloadResponse and payloadResponse.error) or 'generic_error')
        sendUiResponse(cb, { success = false, error = errMsg })
    end, accountId, targetAccountShortId)
end

local function handleCopyToClipboard(payload, cb)
    local value = payload and payload.value
    if type(value) ~= 'string' or value == '' then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    local copied = pcall(SEED.CopyToClipboard, value)
    sendUiResponse(cb, { success = copied })
end

m.UiReceivers = m.UiReceivers or {}

m.UiReceivers['bank_hideUI'] = function(_, cb)
    m.CloseBankInterface()
    sendUiResponse(cb, { success = true })
end

m.UiReceivers['bank_selectAccount'] = function(data, cb)
    local accountId = data and data.accountId
    if not accountId then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    syncBankInterface(accountId, cb)
end

m.UiReceivers['bank_deposit'] = function(data, cb)
    handleBankOperation('addMoneyToAccount', 'bank_deposited', data, cb)
end

m.UiReceivers['bank_withdraw'] = function(data, cb)
    handleBankOperation('removeMoneyFromAccount', 'bank_withdrew', data, cb)
end

m.UiReceivers['bank_transfer'] = function(data, cb)
    handleBankTransfer(data, cb)
end

m.UiReceivers['bank_removeTransferCounterpart'] = function(data, cb)
    handleRemoveTransferCounterpart(data, cb)
end

m.UiReceivers['bank_copyToClipboard'] = function(data, cb)
    handleCopyToClipboard(data, cb)
end

m.UiReceivers['bank_getTransactionsPage'] = function(data, cb)
    local accountId = data and data.accountId or currentSelectedAccountId
    if type(accountId) ~= 'string' or accountId == '' then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    local page = sanitizePositiveInteger(data and data.page, 1)
    local perPage = sanitizePositiveInteger(data and data.perPage, 10, 50)
    local timeframe = data and data.timeframe == '48' and '48' or 'all'
    local search = data and data.search or nil

    m:EmitServerCb('getBankTransactionsPage', function(payload)
        if not payload or payload.success ~= true then
            local errMsg = payload and payload.error and i18n(payload.error) or i18n('generic_error')
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        sendUiResponse(cb, {
            success = true,
            rows = mapHistory(payload.rows or {}),
            total = payload.total or 0,
            page = payload.page or page,
            perPage = payload.perPage or perPage,
            timeframe = payload.timeframe or timeframe,
        })
    end, accountId, page, perPage, timeframe, search)
end

m.UiReceivers['bank_getTransferCounterpartsPage'] = function(data, cb)
    local accountId = data and data.accountId or currentSelectedAccountId
    if type(accountId) ~= 'string' or accountId == '' then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    local page = sanitizePositiveInteger(data and data.page, 1)
    local perPage = sanitizePositiveInteger(data and data.perPage, 10, 50)
    local search = data and data.search or nil

    m:EmitServerCb('getBankTransferCounterpartsPage', function(payload)
        if not payload or payload.success ~= true then
            local errMsg = payload and payload.error and i18n(payload.error) or i18n('generic_error')
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        sendUiResponse(cb, {
            success = true,
            rows = payload.rows or {},
            total = payload.total or 0,
            page = payload.page or page,
            perPage = payload.perPage or perPage,
        })
    end, accountId, page, perPage, search)
end

m.UiReceivers['bank_createSocietyAccount'] = function(data, cb)
    local societyId = data and data.societyId

    if type(societyId) ~= 'string' or societyId == '' then
        sendUiResponse(cb, { success = false, error = i18n('generic_error') })
        return
    end

    if not currentBankIsMain then
        local errMsg = i18n('go_to_central_bank')
        GAME.Notification(errMsg)
        sendUiResponse(cb, { success = false, error = errMsg })
        return
    end

    m:EmitServerCb('createSocietyAccount', function(errorCode)
        if errorCode then
            local errMsg = type(errorCode) == 'string' and i18n(errorCode) or m.ERRORS[errorCode] or i18n('generic_error')
            GAME.Notification(errMsg)
            sendUiResponse(cb, { success = false, error = errMsg })
            return
        end

        GAME.Notification(i18n('bank_account_created'))

        syncBankInterface(currentSelectedAccountId)
        sendUiResponse(cb, { success = true })
    end, paymentGateway.Methods.CASH, societyId)
end

local npcsMod = Modules.Get("npcs")
local worldEditorBanks = Modules.Get("world-editor")
local DEFAULT_ADVISOR_MODELS <const> = { `a_f_y_business_01`, `a_m_y_business_02`, `a_f_y_business_02`, `a_m_y_business_01` }
local NODE_OVERLAP_DISTANCE <const> = 15.0

local configBanks = {}

local function hasEditorBankNear(coords)
    local manager = worldEditorBanks and worldEditorBanks.GetNodeManager and worldEditorBanks.GetNodeManager("banks")

    if not manager then
        return false
    end

    for _, node in pairs(manager:GetAllNodes() or {}) do
        if node.coords and #(vector3(node.coords.x, node.coords.y, node.coords.z) - coords) <= NODE_OVERLAP_DISTANCE then
            return true
        end
    end

    return false
end

local function spawnConfigBanks()
    for i, bankCfg in ipairs(CFG.Banks or {}) do
        if not configBanks[i] and not hasEditorBankNear(bankCfg.coords) then
            local bank = { isMain = bankCfg.isMain == true, coords = bankCfg.coords, npcs = {} }
            local label = bank.isMain and "Pacific Standard" or "Fleeca Bank"

            for j, advisorCfg in ipairs(bankCfg.advisors or {}) do
                local model = advisorCfg.model or DEFAULT_ADVISOR_MODELS[((i + j) % #DEFAULT_ADVISOR_MODELS) + 1]
                local advisor = {}

                advisor.npc = npcsMod.CreateLocalNpc(model, advisorCfg.coords, advisorCfg.heading or 0.0, i18n(bank.isMain and "banker" or "advisor"), {
                    {
                        label = i18n(bank.isMain and "banker" or "advisor"),
                        icon = "landmark",
                        onSelect = function()
                            m.OpenBankInterface(bank, advisor)
                        end
                    }
                }, 4.0)

                advisor.npc:on("streamedIn", function(pedHandle)
                    SetBlockingOfNonTemporaryEvents(pedHandle, true)
                    SetEntityInvincible(pedHandle, true)
                    FreezeEntityPosition(pedHandle, true)
                end)

                bank.npcs[j] = advisor.npc
            end

            bank.blip = GAME.RegisterBlip(bankCfg.coords)
                :SetSprite(bank.isMain and 106 or 108)
                :SetColour(bank.isMain and 46 or 2)
                :SetScale(bank.isMain and 0.9 or 0.75)
                :SetName(label)
                :Init()

            configBanks[i] = bank
        end
    end
end

m:OnStart(function()
    m:Thread(function()
        Wait(10000)
        spawnConfigBanks()
    end)
end)