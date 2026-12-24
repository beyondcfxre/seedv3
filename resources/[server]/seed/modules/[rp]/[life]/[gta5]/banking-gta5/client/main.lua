--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("banking-gta5")
local CFG = m:CFG()

local ui = Modules.Get('ui')
local npcs = Modules.Get('npcs')
local paymentGateway = Modules.Get('payment-gateway-gta5')
local eco = Modules.Get('economy')

m.ERRORS = {
    [0x1] = i18n('generic_error'),
    [0x2] = i18n('not_enough_account_money'),
    [0x3] = i18n('error_no_self_account'),
    [0x4] = i18n('bag_full'),
    [0x5] = i18n('not_enough_money_for_operation'),
    [0x6] = i18n('target_bank_account_non_existent'),
    [0x7] = i18n('your_bank_account_is_locked'),
    [0x8] = i18n('this_bank_account_is_locked'),
    [0x9] = "~r~Vous ne pouvez déposer qu'un total de %s par jour (Montant restant: %s)",
    [0xA] = "~r~Vous ne pouvez transférer qu'un total de %s par jour (Montant restant: %s)",
    [0xB] = i18n("banking_same_account_transfer")
}

local mainMenu, accountsMenu, accountsActionsMenu, historyMenu = nil, nil, nil, nil
local accountShortIdBtn = nil

local currentNpc, currentBank, currentAccount = nil, nil, nil
local isUsingKeyboard = false
local accountsActionsMenuCbs = {}

m.bankAccounts = {}

function m.AskForInput(menu, inputBox, isAmount)
    isUsingKeyboard = true

    if menu then
        menu:Show(false, true)
    end

    local p = promise.new()
    inputBox:on('confirmed', function(result)
        isUsingKeyboard = false

        if menu then
            menu:Show(true)
        end

        inputBox:Close()
        p:resolve(result)
    end)

    inputBox:on('cancelled', function()
        isUsingKeyboard = false

        if menu then
            menu:Show(true)
        end

        p:resolve(-1)
    end)

    local result = Citizen.Await(p)

    if isAmount then
        if result < 1 then
            GAME.Notification(i18nU('invalid_amount'))
            return nil
        end

        result = math.floor(result)
    end

    isUsingKeyboard = false

    return result
end

local function loadAccountsMenu()
    accountsMenu:Reset()

    m:TriggerServerCallback('getPlayerBankAccounts', function(bankAccounts)
        for i = 1, #bankAccounts do
            local account = bankAccounts[i]
            local accountLabel = account.label or ('%s %i'):format(i18n('account'), i)

            local accountBtn = accountsMenu:AddButton(accountLabel, ('%s : %s'):format(i18n('balance'), SEED.LocalizeCurrency(account.balance, 'cash', true)))

            accountBtn:on('buttonPress', function()
                currentAccount = account
                accountShortIdBtn:SetText(('%s : %s'):format(i18n('bank_account_id'), account.shortId))
                accountsMenu:SwitchTo(accountsActionsMenu)
            end)

            if account.locked then
                accountBtn:SetIcon('lock')
            end
        end

        accountsMenu:Refresh()
    end)
end

function m.OpenBankingMenu(bank, advisorNpc)
    if m.OpenBankInterface then
        m.OpenBankInterface(bank, advisorNpc)
        return
    end

    if not mainMenu:Show(true) then
        return
    end

    currentBank = bank
    currentNpc = advisorNpc

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    currentNpc:SetFocused(true)
end

function m.EnsureActionsMenu(cb)
    if not accountsActionsMenu then
        accountsActionsMenuCbs[#accountsActionsMenuCbs + 1] = cb
        return
    end

    cb(accountsActionsMenu)
end

function m.GetActionsMenuAccount()
    return currentAccount
end

m:OnStart(function()
    m:Thread(function()
        while true do
            local playerCoords = CPlayer().Coords

            for i = 1, #CFG.ObjectsToFreeze do
                local objectToFreeze = CFG.ObjectsToFreeze[i]

                if #(playerCoords - objectToFreeze.coords) < 50 then
                    local objCoords = objectToFreeze.coords
                    local closestObject = GetClosestObjectOfType(objCoords.x, objCoords.y, objCoords.z, 2.0, objectToFreeze.model, false, false, false)

                    if closestObject ~= 0 then
                        FreezeEntityPosition(closestObject, true)
                    end
                end
            end

            Wait(1000)
        end
    end)

    mainMenu = SEED.Classes.xMenu("bank_menu", i18nU('bank'), i18n('available_categories'), true, true)
    local societyChoiceMenu = SEED.Classes.xMenu("account_society_choice_menu", i18n('bank'), i18n('available_societies'), true, true)

    mainMenu:on("close", function(_, goingToMenu)
        if goingToMenu or not currentNpc then return end

        DisplayRadar(true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
        currentNpc:SetFocused(false)
        currentNpc = nil
        currentBank = nil
    end)

    local personalAccountCreationPrice = eco.SA(CFG.PersonalAccountCreationPrice, eco.AT.LIFE_COSTS)
    mainMenu:AddButton(i18n('create_bank_account', SEED.LocalizeCurrency(personalAccountCreationPrice, "cash", true))):SetIcon('wallet'):on("buttonPress", function()
        if not currentBank.isMain then
            GAME.Notification(i18n('go_to_central_bank'))
            currentNpc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
            return
        end

        paymentGateway.OpenPaymentMenu(personalAccountCreationPrice, true, mainMenu, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback("createPlayerMainAccount", function(errorMessage)
                if errorMessage then
                    GAME.Notification(i18n(errorMessage))
                    currentNpc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                    return
                end

                GAME.Notification(i18n('bank_account_created'))
                currentNpc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
            end, paymentMethod)
        end, true)
    end)

    local societyAccountCreationPrice = eco.SA(CFG.SocietyAccountCreationPrice, eco.AT.LIFE_COSTS)
    mainMenu:AddButton(i18n('create_society_account', SEED.LocalizeCurrency(societyAccountCreationPrice, 'cash', true))):SetIcon('building-2'):on("buttonPress", function()
        if not currentBank.isMain then
            GAME.Notification(i18n('go_to_central_bank'))
            currentNpc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
            return
        end

        mainMenu:SwitchTo(societyChoiceMenu)
    end)

    societyChoiceMenu:on('open', function()
        societyChoiceMenu:Reset()

        m:TriggerServerCallback('getManageableSocieties', function(societies)
            for i = 1, #societies do
                local society = societies[i]

                societyChoiceMenu:AddButton(society.name):SetIcon('building-2'):on('buttonPress', function()
                    paymentGateway.OpenPaymentMenu(societyAccountCreationPrice, true, societyChoiceMenu, function(paymentMethod)
                        if not paymentMethod then
                            return
                        end

                        m:TriggerServerCallback('createSocietyAccount', function(errorMessage)
                            if errorMessage then
                                GAME.Notification(i18n(errorMessage))
                                currentNpc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                                return
                            end

                            GAME.Notification(i18n('bank_account_created'))
                            currentNpc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
                        end, paymentMethod, society.id)
                    end, true)
                end)
            end

            societyChoiceMenu:Refresh()
        end)
    end)

    accountsMenu = SEED.Classes.xMenu("bank_accounts_menu", i18n('your_accounts'), i18n('bank_accounts'), true, true)
    accountsMenu:on('open', loadAccountsMenu)
    mainMenu:AddSubmenu(accountsMenu):SetIcon('wallet')

    accountsActionsMenu = SEED.Classes.xMenu("bank_account_actions_menu", i18n('your_account'), i18n('available_actions'), true, true)
    accountsActionsMenu:on('close', function(_, goingToMenu)
        if isUsingKeyboard or goingToMenu then return end
        currentAccount = nil
    end)

    accountShortIdBtn = accountsActionsMenu:AddButton(i18n('unknown_bank_account_id'), i18n('click_to_copy')):SetIcon('copy'):on('buttonPress', function()
        accountsActionsMenu:Show(false)
        SEED.CopyToClipboard(currentAccount.shortId)
        GAME.Notification(i18n('bank_account_id_copied'))
        accountsMenu:SwitchTo(accountsActionsMenu)
    end)

    local depositInput = accountsActionsMenu:AddInput(i18n('deposit_to_bank_account'), nil, i18nU('amount')):SetIcon('arrow-down-to-line')
    depositInput:on('inputChange', function(value)
        local amount = tonumber(value)
        depositInput:SetValue(nil)

        if not amount or amount <= 0 then return end

        GAME.LoadingPrompt(i18n('transaction_pending'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)
        accountsActionsMenu:PauseControls(true)

        m:TriggerServerCallback("addMoneyToAccount", function(errorCode)
            accountsActionsMenu:PauseControls(false)
            GAME.LoadingPromptHide()

            if errorCode then
                local errMsg = type(errorCode) == "string" and errorCode or m.ERRORS[errorCode]
                GAME.Notification(errMsg)
                return
            end

            GAME.Notification(i18n('transfered_to_bank_account', SEED.LocalizeCurrency(amount, 'cash', true)))
            currentNpc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
        end, currentAccount.id, amount)
    end)

    local withdrawInput = accountsActionsMenu:AddInput(i18n('withdraw_from_bank_account'), nil, i18nU("amount")):SetIcon('arrow-up-from-line')
    withdrawInput:on('inputChange', function(value)
        local amount <const> = tonumber(value)
        withdrawInput:SetValue(nil)

        if not amount or amount <= 0 then return end

        GAME.LoadingPrompt(i18n('transaction_pending'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)
        accountsActionsMenu:PauseControls(true)

        m:TriggerServerCallback("removeMoneyFromAccount", function(errorCode)
            accountsActionsMenu:PauseControls(false)
            GAME.LoadingPromptHide()

            if errorCode then
                GAME.Notification(m.ERRORS[errorCode])
                return
            end

            GAME.Notification(i18n('withdrew_from_bank_account', SEED.LocalizeCurrency(amount, 'cash', true)))
            currentNpc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
        end, currentAccount.id, amount)
    end)

    local transferTargetId = nil

    local transferTargetInput = accountsActionsMenu:AddInput(i18n('transfer_on_bank_account'), nil, i18n('bank_account_id')):SetIcon('send')
    transferTargetInput:on('inputChange', function(value)
        if #value ~= 10 then
            transferTargetInput:SetValue(transferTargetId)
            return
        end

        transferTargetId = value
    end)

    local transferAmountInput = accountsActionsMenu:AddInput(i18nU('amount'), nil, i18nU('amount')):SetIcon('banknote')
    transferAmountInput:on('inputChange', function(value)
        local targetAccountShortId <const> = transferTargetId
        local amount <const> = tonumber(value)

        transferAmountInput:SetValue(nil)

        if not targetAccountShortId then
            GAME.Notification(i18n('bank_account_id'))
            return
        end

        if not amount or amount <= 0 then return end

        GAME.LoadingPrompt(i18n('transaction_pending'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)
        accountsActionsMenu:PauseControls(true)

        m:TriggerServerCallback("transferMoneyToAccount", function(errorCode)
            accountsActionsMenu:PauseControls(false)
            GAME.LoadingPromptHide()
            if errorCode then
                local errMsg = type(errorCode) == "string" and errorCode or m.ERRORS[errorCode]
                GAME.Notification(errMsg)
                return
            end

            GAME.Notification(i18n('transfered_from_to_bank_account', SEED.LocalizeCurrency(amount, 'cash', true), targetAccountShortId))
            currentNpc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
        end, currentAccount.id, targetAccountShortId, amount)
    end)

    accountsActionsMenu:AddButton(i18n('check_bank_account_history')):SetIcon('history'):on('buttonPress', function()
        accountsActionsMenu:SwitchTo(historyMenu)
    end)

    for i = 1, #accountsActionsMenuCbs do
        accountsActionsMenuCbs[i](accountsActionsMenu)
    end
    table.wipe(accountsActionsMenuCbs)

    historyMenu = SEED.Classes.xMenu("banking_history_menu", i18n('history'), i18n('your_operations_history'), true, true)

    historyMenu:on('open', function()
        m:TriggerServerCallback('getAccountHistory', function(history)
            historyMenu:Reset()

            if not history then return end

            for i = 1, #history do
                local entry <const> = history[i]
                local actionMsg <const> = m.TranslateAction(entry.action, entry.args)
                local historyBtn = historyMenu:AddButton(actionMsg):SetIcon('receipt')

                historyBtn:SetRightText(entry.executedAt)

                if entry.action == m.BankActionType.PURCHASE then
                    if entry.args[2] and entry.args[3] then
                        historyBtn:SetDescription(i18n("banking_history_beneficiary_product", entry.args[2], entry.args[3]))
                    elseif entry.args[2] then
                        historyBtn:SetDescription(i18n("banking_history_beneficiary", entry.args[2]))
                    end
                elseif entry.action == m.BankActionType.SALE or entry.action == m.BankActionType.REFUND then
                    historyBtn:SetDescription(i18n("banking_history_beneficiary_product", entry.args[2], entry.args[3]))
                end
            end
        end, currentAccount.id)
    end)
end)

local function waitReadyForBankAccountUpdates(bankAccountId)
    while not CPlayer.GetCharacterIdentifier() do
        Wait(0)
    end

    local bankAccountsIds = CPlayer.GetCharacterBankAccountsIds() or {}
    local bankAccountsIdsSet = Utils.Table.MakeSet(bankAccountsIds)

    if bankAccountsIdsSet[bankAccountId] then
        while not m.bankAccounts[bankAccountId] do
            Wait(0)
        end
    end
end

m:OnNet('bankAccount:init', function(clBankAccount)
    while not CPlayer.GetCharacterIdentifier() do
        Wait(0)
    end

    local bankAccountId = clBankAccount.id
    local bankAccount = m.CBankAccount(clBankAccount.ownerId, clBankAccount.type, clBankAccount.balance, clBankAccount.locked, bankAccountId, clBankAccount.shortId)

    m.bankAccounts[bankAccountId] = bankAccount

    m:Emit('cbankAccount:init', bankAccount)
end)

m:OnNet('bankAccount:ids', function(ids)
    while not CPlayer.GetCharacterIdentifier() do
        Wait(0)
    end

    local character = CPlayer.Get('GM') and CPlayer.Get('GM').character

    if character and type(ids) == 'table' then
        character.bankAccountsIds = ids
    end
end)

m:OnNet('bankAccount:removed', function(bankAccountId)
    local bankAccount = m.bankAccounts[bankAccountId]
    if not bankAccount then
        return
    end

    table.wipe(bankAccount)
    m.bankAccounts[bankAccountId] = nil
end)

m:OnNet('bankAccount:balanceUpdated', function(bankAccountId, amount, oldAmount, ignoreLocked)
    waitReadyForBankAccountUpdates(bankAccountId)

    local bankAccount = m.bankAccounts[bankAccountId]
    if not bankAccount then
        return
    end

    bankAccount:SetBalance(amount, true)
end)

m:OnNet('bankAccount:lockedUpdated', function(bankAccountId, locked)
    waitReadyForBankAccountUpdates(bankAccountId)

    local bankAccount = m.bankAccounts[bankAccountId]
    if not bankAccount then
        return
    end

    bankAccount:SetLocked(locked)
end)

do
    local Player = SEED.Classes.CPlayer

    function Player.GetCharacterBankAccountsIds()
        return Player.GM.character?.bankAccountsIds
    end

    function Player.GetCharacterBankAccounts()
        local bankAccounts = {}
        local bankAccountsIds = Player.GetCharacterBankAccountsIds()

        if bankAccountsIds then
            for i = 1, #bankAccountsIds do
                bankAccounts[i] = m.bankAccounts[bankAccountsIds[i]]
            end
        end

        return bankAccounts
    end

    function Player.GetCharacterMainBankAccountId()
        local bankAccountsIds = Player.GetCharacterBankAccountsIds()
        if not bankAccountsIds then
            return nil
        end

        return bankAccountsIds[1]
    end

    function Player.GetCharacterMainBankAccount()
        local bankAccountId = Player.GetCharacterMainBankAccountId()
        if not bankAccountId then
            return nil
        end

        return m.bankAccounts[bankAccountId]
    end
end

function m.GetBankAccounts(cb)
    m:EmitServerCb("getPlayerBankAccounts", function(bankAccounts)
        bankAccounts = bankAccounts or {}

        local out = {}
        for i = 1, #bankAccounts do
            local acc = bankAccounts[i]
            local isCorporate = acc.type == m.BankAccountType.CORPORATE

            out[i] = {
                id = acc.id,
                label = isCorporate and i18n("banking_corporate_account", acc.label) or i18n("banking_main_account"),
                balance = acc.balance or 0,
                type = acc.type,
                shortId = acc.shortId,
                ownerId = acc.ownerId,
                locked = acc.locked,
            }
        end

        cb(out)
    end)
end

function m.GetPersonalBankAccounts(cb)
    m.GetBankAccounts(function(bankAccounts)
        local personalAccounts = {}

        for i = 1, #bankAccounts do
            local account <const> = bankAccounts[i]
            if account.type ~= m.BankAccountType.CORPORATE then
                personalAccounts[#personalAccounts + 1] = account
            end
        end

        cb(personalAccounts, personalAccounts[1]?.id or "")
    end)
end
