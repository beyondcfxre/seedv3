--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.HURRICANE) and not CHECK_SERVER_ID("unity_legacy") then
    return
end

local m = iAm('jobsbuilder')
local s = m.Schema('taxation')

local banking = Modules.Get('banking-gta5')

local accountManagementMenu, accountHistoryMenu, alertsMenu, bankAccountsMenu = nil

local currentAccount = nil

local PAGE_CACHE_REQUEST_COOLDOWN <const> = DEV and 0 or 2 * 60 * 1000
local pagesCache = {}
local pagesCount, pageIndex = 0, 1

local historyCache = {}
local historyPagesCount, historyPageIndex = 0, 1

local alertsPagesCount, alertsPageIndex = 1, 1

local function ensurePageCache(filter)
    local cache = pagesCache[pageIndex]
    local currentTimer = GetGameTimer()

    if cache and (currentTimer - cache.time) < PAGE_CACHE_REQUEST_COOLDOWN and not filter and not cache.filter then
        IO.Debug(('Page cache up to date (index : %d)'):format(pageIndex))
        return true
    end

    local p = promise.new()

    IO.Debug(('Request page (index : %d) ...'):format(pageIndex))
    m:TriggerServerCallback('taxation:getPageBankAccounts', function(errorCode, result, _pagesCount)
        if errorCode then
            IO.Debug(('Page request failed (index : %d)'):format(pageIndex))
            GAME.Notification(i18n(s.Errors[errorCode]))
            p:resolve(false)
            return
        end

        IO.Debug(('Page request success (index : %d)'):format(pageIndex))

        pagesCache[pageIndex] = { data = result, time = currentTimer, filter = filter }
        pagesCount = _pagesCount
        p:resolve(true)
    end, pageIndex, filter)

    return Citizen.Await(p)
end

local bankAccountsLoadId = 0

local function loadBankAccountsMenu(menu, filter)
    bankAccountsLoadId += 1
    local loadId = bankAccountsLoadId

    menu:PauseControls(true)

    menu:Reset()
    menu:AddButton(i18n('taxation_loading')):SetIcon('loader')
    menu:Refresh()

    local loaded = ensurePageCache(filter)

    if loadId ~= bankAccountsLoadId then
        return
    end

    if not loaded then
        menu:PauseControls(false)
        return
    end

    local result = pagesCache[pageIndex].data
    menu:Reset()

    local searchInput = menu:AddInput(i18n("search"), filter, i18n("taxation_search_placeholder")):SetIcon("search")
    searchInput:on("inputChange", function(search)
        if search == "" or #search > 30 then
            searchInput:SetValue(filter)
            return
        end

        pageIndex = 1

        loadBankAccountsMenu(menu, search:lower())
    end)

    if filter then
        menu:AddButton(i18n("cancel_the_search"), ""):SetIcon("x"):on("buttonPress", function()
            pageIndex = 1

            loadBankAccountsMenu(menu, nil)
        end)
    end

    if pagesCount > 1 then
        menu:AddNumeralList(i18nU("page"), 1, pagesCount == 0 and 1 or pagesCount, nil, pageIndex):SetIcon("list-ordered"):on('listChange', function(listIndex)
            if pageIndex == listIndex then
                return
            end

            pageIndex = listIndex
            loadBankAccountsMenu(menu, filter)
        end)
    end

    for i = 1, #result do
        local account = result[i]
        local isPersonalAccount = account.type == banking.BankAccountType.PERSONAL
        local label = isPersonalAccount and ('%s %s'):format(account.character?.firstname, account.character?.lastname) or account.society?.name or i18nU('unknown')

        local accountBtn = menu:AddButton(label):SetIcon('landmark')
        accountBtn:SetUnsafeDescription(i18n("taxation_account_desc",
            isPersonalAccount and i18n('citizen') or i18n('society'),
            account.shortId,
            account.lastPaidTax and SEED.SecondsToLocalizedString(account.lastPaidTax) or i18nU('never'))
        )

        accountBtn:SetRightText(SEED.LocalizeCurrency(account.balance, 'cash', true))

        if account.locked then
            accountBtn:SetIcon('lock')
        end

        accountBtn:on('buttonPress', function()
            currentAccount = account
            menu:SwitchTo(accountManagementMenu)
        end)
    end

    menu:Refresh()
    menu:PauseControls(false)
end

local function loadAccountManagementMenu(menu, jobId)
    if not currentAccount then
        return
    end

    accountManagementMenu:Reset()

    local accountIdButton = accountManagementMenu:AddButton(i18n('account_number')):SetIcon('hash')
    accountIdButton:SetRightText(currentAccount.shortId)
    accountIdButton:on("buttonPress", function()
        accountManagementMenu:Show(false)

        SEED.CopyToClipboard(currentAccount.shortId)
        GAME.Notification(i18n('bank_account_id_copied'))

        menu:SwitchTo(accountManagementMenu)
    end)

    local amountButton = accountManagementMenu:AddButton(i18n("balance")):SetIcon("wallet")
    amountButton:SetRightText(SEED.LocalizeCurrency(currentAccount.balance, "cash", true))

    local ceasingButton = accountManagementMenu:AddButton(i18n("taxation_seize_account")):SetIcon("gavel")
    ceasingButton:on("buttonPress", function()
        local inputBox = SEED.Classes.InputBox(i18nU("amount"), { type = "number" })

        inputBox:on("confirmed", function(amount)
            inputBox:Close()

            if amount == 0 then return end

            m:TriggerServerCallback("taxation:applyBankAccountFine", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                GAME.Notification(i18n("taxation_seizure_applied", SEED.LocalizeCurrency(amount, "cash", true)))
            end, jobId, currentAccount.shortId, amount)
        end)
    end)

    local isPersonalAccount = currentAccount.type == banking.BankAccountType.PERSONAL
    local ownerName = isPersonalAccount and
        ('%s %s'):format(currentAccount.character?.firstname, currentAccount.character?.lastname) or
        currentAccount.society?.name or i18nU('unknown')

    accountManagementMenu:AddButton(i18nU('owner')):SetIcon('user')
        :SetRightText(ownerName)
        :SetDescription(i18n('taxation_account_type', isPersonalAccount and i18n('citizen') or i18n('society')))

    local lockAccountCheckbox = accountManagementMenu:AddCheckbox(i18n('taxation_freeze_account')):SetIcon('snowflake')
    if currentAccount.locked then
        lockAccountCheckbox:SetChecked(true)
    end

    lockAccountCheckbox:on('checkboxChange', function(checked)
        m:TriggerServerCallback('taxation:setBankAccountLock', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
                return
            end

            currentAccount.locked = checked
            GAME.Notification(i18n(checked and 'taxation_account_frozen' or 'taxation_account_unfrozen'))
        end, currentAccount.shortId, checked)
    end)

    accountManagementMenu:AddButton(i18n('layouts.words.transaction_history')):SetIcon('history'):on('buttonPress', function()
        accountManagementMenu:SwitchTo(accountHistoryMenu)
    end)

    accountManagementMenu:Refresh()
end

local function createBankAccountsMenu(actionsMenu)
    if not bankAccountsMenu then
        bankAccountsMenu = SEED.Classes.xMenu('taxation_bank_accounts', i18n('bank_accounts'), i18n('taxation_bank_accounts_desc'))

        bankAccountsMenu:on('open', function()
            loadBankAccountsMenu(bankAccountsMenu, nil)
        end)
    end

    actionsMenu:AddSubmenu(bankAccountsMenu):SetIcon('landmark')
end

local function ensureHistoryCache(accountShortId)
    local currentTimer = GetGameTimer()
    local cache = historyCache[accountShortId]

    if cache and (currentTimer - cache.time) < PAGE_CACHE_REQUEST_COOLDOWN then
        IO.Debug(('History cache up to date (index : %d)'):format(historyPageIndex))
        return true
    end

    local p = promise.new()

    IO.Debug(('Request history cache (index : %d) ...'):format(historyPageIndex))
    m:TriggerServerCallback('taxation:getPageBankAccountHistory', function(errorCode, result, pageCount)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            p:resolve(false)
            IO.Debug(('History cache request failed (index : %d)'):format(historyPageIndex))
            return
        end

        IO.Debug(('History cache request success (index : %d)'):format(historyPageIndex))
        historyPagesCount = pageCount
        historyCache[accountShortId] = { data = result, time = currentTimer }
        p:resolve(true)
    end, accountShortId, historyPageIndex)

    return Citizen.Await(p)
end

local function loadAccountHistoryMenu()
    if not currentAccount or not accountHistoryMenu then
        return
    end

    local menu = accountHistoryMenu

    menu:PauseControls(true)

    menu:Reset()
    menu:AddButton(i18n('taxation_loading')):SetIcon('loader')
    menu:Refresh()

    if not ensureHistoryCache(currentAccount.shortId) then
        menu:PauseControls(false)
        return
    end

    menu:Reset()

    menu:AddNumeralList(i18nU('page'), 1, historyPagesCount == 0 and 1 or historyPagesCount, nil, historyPageIndex):SetIcon('list-ordered'):on('listChange', function(listIndex)
        if historyPageIndex == listIndex then
            return
        end

        historyPageIndex = listIndex
        loadAccountHistoryMenu()
    end)

    local result = historyCache[currentAccount.shortId].data

    for i = 1, #result do
        local entry <const> = result[i]
        local actionMsg <const> = banking.TranslateAction(entry.action, entry.args)
        local historyBtn = menu:AddButton(actionMsg):SetIcon('file-text')

        historyBtn:SetRightText(entry.executedAt)

        if entry.action == banking.BankActionType.PURCHASE then
            if entry.args[2] and entry.args[3] then
                historyBtn:SetDescription(i18n('taxation_history_recipient_product', entry.args[2], entry.args[3]))
            elseif entry.args[2] then
                historyBtn:SetDescription(i18n('taxation_history_recipient', entry.args[2]))
            end
        elseif entry.action == banking.BankActionType.SALE then
            historyBtn:SetDescription(i18n('taxation_history_recipient_product', entry.args[2], entry.args[3]))
        end
    end

    menu:Refresh()
    menu:PauseControls(false)
end

local function loadAlertsMenu()
    alertsMenu:PauseControls(true)

    alertsMenu:Reset()
    alertsMenu:AddButton(i18n('taxation_loading')):SetIcon('loader')
    alertsMenu:Refresh()

    local p = promise.new()

    m:TriggerServerCallback('taxation:getPageAlerts', function(errorCode, alerts, pagesCount, page)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            p:resolve(nil)
            return
        end

        alertsPagesCount, alertsPageIndex = pagesCount, page

        p:resolve(alerts)
    end, alertsPageIndex)

    local alerts = Citizen.Await(p)
    if not alerts then
        alertsMenu:PauseControls(false)
        return
    end

    alertsMenu:Reset()

    if alertsPagesCount > 1 then
        alertsMenu:AddNumeralList(i18nU('page'), 1, alertsPagesCount, nil, alertsPageIndex):on('listChange', function(listIndex)
            if alertsPageIndex == listIndex then
                return
            end

            alertsPageIndex = listIndex

            loadAlertsMenu()
        end)
    end

    local bankActionTypeLabels <const> = {
        [banking.BankActionType.TRANSFER_TO] = i18n('transfer'),
        [banking.BankActionType.DEPOSIT] = i18n('layouts.words.deposit'),
        [banking.BankActionType.PURCHASE] = i18n('purchase')
    }

    for i = 1, #alerts do
        local alert = alerts[i]
        local amount = SEED.LocalizeCurrency(alert.amount, 'cash', true)
        local alertBtn = alertsMenu:AddButton(m.AlertNames[alert.type]):SetIcon('bell-ring')
        alertBtn:SetRightText(alert.date)

        if alert.targetAccountLabel then
            alertBtn:SetUnsafeDescription(i18n("taxation_alert_desc_target", alert.accountLabel, alert.targetAccountLabel, amount, bankActionTypeLabels[alert.actionType]))
        else
            alertBtn:SetUnsafeDescription(i18n("taxation_alert_desc", alert.accountLabel, amount, bankActionTypeLabels[alert.actionType]))
        end

        alertBtn:on('buttonPress', function()
            m:TriggerServerCallback('taxation:removeAlert', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                GAME.Notification(i18n('taxation_alert_removed'))
                alertBtn:Remove()
                alertsMenu:SetIndex(1)
            end, alert.id)
        end)
    end

    alertsMenu:Refresh()
    alertsMenu:PauseControls(false)
end

local function openJobActionsMenu(job, menu)
    local jobActionsMenu <const> = menu or SEED.Classes.xMenu('taxation_job_actions', i18nU('actions_menu'), i18n('available_actions'))
    createBankAccountsMenu(jobActionsMenu)

    if not accountManagementMenu then
        accountManagementMenu = SEED.Classes.xMenu('taxation_bank_account_management', i18n('layouts.words.bank_account'), i18n('available_actions'))
        accountManagementMenu:on('open', function()
            loadAccountManagementMenu(jobActionsMenu, job.id)
        end)
    end

    if not accountHistoryMenu then
        accountHistoryMenu = SEED.Classes.xMenu('taxation_bank_account_history', i18n('transactions'), i18n('taxation_transactions_desc'))
        accountHistoryMenu:on('open', function()
            loadAccountHistoryMenu()
        end)
    end

    if not alertsMenu then
        alertsMenu = SEED.Classes.xMenu('taxation_alerts', i18n('alerts'), i18n('taxation_alerts_desc'))
        alertsMenu:on('open', function()
            loadAlertsMenu()
        end)
    end

    jobActionsMenu:AddSubmenu(alertsMenu):SetIcon('triangle-alert')

    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', openJobActionsMenu)

m:OnNet('taxation:newAlert', function()
    GAME.Notification(i18n('taxation_new_suspicious_transaction'))
end)