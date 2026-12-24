--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('taxation')

local SCHEMA <const> = 'taxation'
local ALERTS <const> = 'taxation_alerts'
local PAGE_SIZE <const> = 10

local function cfg()
    return s:Get('cfg') or {}
end

local function banking()
    return Modules.Get('banking-gta5')
end

local function officerOf(playerId, jobId, inService)
    local player = SEED.GetPlayer(playerId)
    if not player then
        return nil
    end

    local entry, society = m.CheckJob(player, jobId, SCHEMA, inService == true)
    if not entry then
        return nil
    end

    return player, society
end

local function paginate(list, page)
    local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
    page = math.min(pages, math.max(1, math.floor(tonumber(page) or 1)))

    local rows = {}
    for i = (page - 1) * PAGE_SIZE + 1, math.min(#list, page * PAGE_SIZE) do
        rows[#rows + 1] = list[i]
    end

    return rows, pages, page
end

local function accountRow(bank, account)
    local row = bank.AccountToClient(account)

    if account.type == bank.BankAccountType.PERSONAL then
        local character = SEED.GetCharacter(account.ownerId)
        row.character = character and { firstname = character.firstname, lastname = character.lastname } or nil
    else
        local society = Modules.Get('society') and Modules.Get('society').GetSociety(account.ownerId)
        row.society = society and { name = society.name } or nil
    end

    row.lastPaidTax = account.lastPaidTax and (os.time() - account.lastPaidTax) or nil
    row.label = bank.GetAccountLabel(account)

    return row
end

m:OnNetCb('taxation:getPageBankAccounts', function(playerId, reply, page, filter)
    local bank = banking()
    if not officerOf(playerId) or not bank then
        return reply(0x1)
    end

    filter = type(filter) == 'string' and filter:lower() or nil

    local list = {}

    for _, account in pairs(DB.All('bank_accounts') or {}) do
        local live = bank.GetAccount(account.id) or account
        local row = accountRow(bank, live)

        if not filter or (row.label or ''):lower():find(filter, 1, true) or row.shortId:find(filter, 1, true) then
            list[#list + 1] = row
        end
    end

    table.sort(list, function(a, b)
        return (a.balance or 0) > (b.balance or 0)
    end)

    local rows, pages = paginate(list, page)
    reply(nil, rows, pages)
end)

m:OnNetCb('taxation:applyBankAccountFine', function(playerId, reply, jobId, shortId, amount)
    local bank = banking()
    local player, society = officerOf(playerId, jobId, true)
    local account = bank and bank.GetAccountByShortId(shortId)
    amount = tonumber(amount) or 0

    if not player or not account or not (amount >= 1 and amount <= 1000000000) then
        return reply(0x1)
    end

    amount = math.floor(amount)

    if not bank.RemoveMoney(account, amount, bank.BankActionType.TAXATION_FINE, { amount }, nil, true) then
        return reply(0x2)
    end

    local share = math.floor(amount * math.min(1.0, math.max(0.0, tonumber(cfg().FineTakePercentage) or 1.0)))

    if share > 0 and society then
        local own = bank.GetSocietyAccount(society.id)

        if own then
            bank.AddMoney(own, share, bank.BankActionType.TAXATION_FINE_GAIN, { share }, nil, true)
        else
            Modules.Get('society').AddTreasury(society.id, share, 'taxation_fine')
        end
    end

    reply(nil)
end)

m:OnNetCb('taxation:setBankAccountLock', function(playerId, reply, shortId, locked)
    local bank = banking()
    local account = bank and bank.GetAccountByShortId(shortId)

    if not officerOf(playerId) or not account then
        return reply(0x1)
    end

    bank.SetLocked(account, locked == true)
    reply(nil)
end)

m:OnNetCb('taxation:getPageBankAccountHistory', function(playerId, reply, shortId, page)
    local bank = banking()
    local account = bank and bank.GetAccountByShortId(shortId)

    if not officerOf(playerId) or not account then
        return reply(0x1)
    end

    local list = {}
    for i, entry in ipairs(bank.GetHistory(account.id)) do
        list[i] = bank.HistoryEntryToClient(entry)
    end

    local rows, pages = paginate(list, page)
    reply(nil, rows, pages)
end)

local function alertsSorted()
    local list = {}

    for _, alert in pairs(DB.All(ALERTS) or {}) do
        list[#list + 1] = alert
    end

    table.sort(list, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    return list
end

m:OnNetCb('taxation:getPageAlerts', function(playerId, reply, page)
    if not officerOf(playerId) then
        return reply(0x1)
    end

    local rows, pages, current = paginate(alertsSorted(), page)
    reply(nil, rows, pages, current)
end)

m:OnNetCb('taxation:removeAlert', function(playerId, reply, alertId)
    if not officerOf(playerId) or type(alertId) ~= 'string' or not DB.Get(ALERTS, alertId) then
        return reply(0x1)
    end

    DB.Delete(ALERTS, alertId)
    reply(nil)
end)

SEED.On('banking:operation', function(account, action, amount, args)
    local bank = banking()
    if not bank or not action then
        return
    end

    local c = cfg()
    local ACT = bank.BankActionType
    local alertType = nil

    if action == ACT.TRANSFER_TO and amount >= (c.MinTransactionAlertAmount or 50000) then
        alertType = m.AlertTypes and m.AlertTypes.HIGH_TRANSACTION or 1
    elseif action == ACT.DEPOSIT and amount >= (c.MinDepositAlertAmount or 5000) then
        alertType = m.AlertTypes and m.AlertTypes.HIGH_DEPOSIT or 2
    elseif action == ACT.PURCHASE and amount >= (c.MinTransactionAlertAmount or 50000) then
        alertType = m.AlertTypes and m.AlertTypes.HIGH_PURCHASE or 3
    elseif action == ACT.SALE and amount >= (c.MinTransactionAlertAmount or 50000) then
        alertType = m.AlertTypes and m.AlertTypes.HIGH_SALE or 4
    end

    if not alertType then
        return
    end

    local target = action == ACT.TRANSFER_TO and args and bank.GetAccountByShortId(args[2])
    local now = os.time()
    local id = DB.GenerateId()

    DB.Set(ALERTS, id, {
        id = id,
        type = alertType,
        actionType = action,
        amount = amount,
        accountLabel = ('%s (%s)'):format(bank.GetAccountLabel(account), account.shortId),
        targetAccountLabel = target and ('%s (%s)'):format(bank.GetAccountLabel(target), target.shortId) or nil,
        date = os.date('%d/%m/%Y %H:%M', now),
        at = now,
    })

    for _, member in ipairs(m.GetSchemaMembers(SCHEMA, true)) do
        m:EmitClient('taxation:newAlert', member.source)
    end
end)

m:OnNetCb('taxation:payTax', function(playerId, reply, shortId)
    local bank = banking()
    local player = SEED.GetPlayer(playerId)
    local account = bank and bank.GetAccountByShortId(shortId)

    if not player or not account then
        return reply(0x1)
    end

    if account.type ~= bank.BankAccountType.CORPORATE then
        return reply(0x4)
    end

    local societies = Modules.Get('society')
    if not societies or not (societies.Can(player, account.ownerId, E.SGPermissions.MANAGE_TREASURY) or player:IsOwner()) then
        return reply(0x1)
    end

    local interval = math.floor((tonumber(cfg().TaxInterval) or 604800000) / 1000)

    if account.lastPaidTax and os.time() - account.lastPaidTax < interval then
        return reply(0x3)
    end

    local amount = math.floor(tonumber(cfg().TaxAmount) or 0)

    if amount > 0 then
        if not bank.RemoveMoney(account, amount, bank.BankActionType.PAID_TAX, { amount }) then
            return reply(0x2)
        end

        for _, society in pairs(societies.GetAllSocieties() or {}) do
            if m.GetSocietySchema(society.id) == SCHEMA then
                societies.AddTreasury(society.id, amount, 'taxes')
                break
            end
        end
    end

    account.lastPaidTax = os.time()
    DB.Set('bank_accounts', account.id, account)

    reply(nil)
end)

IO.Info('jobsbuilder: taxation server ready')
