--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banking-gta5')
local CFG = m:CFG()

local ACCOUNTS <const> = 'bank_accounts'
local HISTORY <const> = 'bank_history'
local MAX_AMOUNT <const> = 0xFFFFFFFF

local AT = m.BankAccountType
local ACT = m.BankActionType

local function societyMod()
    return Modules.Get('society')
end

local function treasuryPerm()
    return E.SGPermissions and E.SGPermissions.MANAGE_TREASURY
end

local accounts = {}
local byShortId = {}
local loaded = false

local function index(account)
    accounts[account.id] = account
    byShortId[account.shortId] = account.id
end

local function newShortId()
    for _ = 1, 50 do
        local shortId = ('%010d'):format(math.random(0, 9999999999))
        if not byShortId[shortId] then
            return shortId
        end
    end

    return tostring(os.time()):sub(-10)
end

local function save(account)
    DB.Set(ACCOUNTS, account.id, account)

    if account.type == 1 then
        local character = SEED.GetCharacter and SEED.GetCharacter(account.ownerId)

        if type(character) == 'table' then
            character.bank = math.floor(account.balance or 0)
        end
    end
end

local function load()
    if loaded then
        return
    end

    for id, account in pairs(DB.All(ACCOUNTS) or {}) do
        account.id = account.id or id
        index(account)
    end

    loaded = true
end

function m.GetAccount(id)
    load()
    return type(id) == 'string' and accounts[id] or nil
end

function m.GetAccountByShortId(shortId)
    load()
    local id = type(shortId) == 'string' and byShortId[shortId:gsub('%s+', ''):upper()]
    return id and accounts[id] or nil
end

function m.GetBalance(account)
    if account.type == AT.CORPORATE then
        local society = societyMod() and societyMod().GetSociety(account.ownerId)
        return society and math.floor(society.treasury or 0) or 0
    end

    return math.floor(account.balance or 0)
end

function m.GetAccountLabel(account)
    if account.type == AT.CORPORATE then
        local society = societyMod() and societyMod().GetSociety(account.ownerId)
        return society and society.name or account.shortId
    end

    local character = SEED.GetCharacter and SEED.GetCharacter(account.ownerId)
    return character and ('%s %s'):format(character.firstname or '', character.lastname or '') or account.shortId
end

function m.GetCharacterMainAccount(characterId)
    load()

    for _, account in pairs(accounts) do
        if account.type == AT.PERSONAL and account.ownerId == characterId then
            return account
        end
    end

    return nil
end

function m.GetSocietyAccount(societyId)
    load()

    for _, account in pairs(accounts) do
        if account.type == AT.CORPORATE and account.ownerId == societyId then
            return account
        end
    end

    return nil
end

local function createAccount(accountType, ownerId, label, startBalance)
    load()

    local account = {
        id = DB.GenerateId(),
        shortId = newShortId(),
        type = accountType,
        ownerId = ownerId,
        label = label,
        balance = startBalance or 0,
        locked = false,
        createdAt = os.time(),
    }

    index(account)
    save(account)

    m.AddHistory(account, ACT.OPENED, {})

    return account
end

function m.GetPlayerAccounts(player)
    load()

    local character = player and player:GetCharacter()
    if not character then
        return {}
    end

    local list = {}
    local personal = m.GetCharacterMainAccount(character.id)

    if personal then
        list[#list + 1] = personal
    end

    local societies = societyMod()
    local perm = treasuryPerm()

    for _, account in pairs(accounts) do
        if account.type == AT.CORPORATE and societies and societies.GetSociety(account.ownerId)
            and (societies.Can(player, account.ownerId, perm) or player:IsOwner()) then
            list[#list + 1] = account
        end
    end

    return list
end

local function canUse(player, account)
    for _, owned in ipairs(m.GetPlayerAccounts(player)) do
        if owned.id == account.id then
            return true
        end
    end

    return false
end

local function toClient(account)
    return {
        id = account.id,
        shortId = account.shortId,
        type = account.type,
        ownerId = account.ownerId,
        label = account.type == AT.CORPORATE and m.GetAccountLabel(account) or account.label,
        balance = m.GetBalance(account),
        locked = account.locked == true,
        lastPaidTax = account.lastPaidTax,
    }
end
m.AccountToClient = toClient

local function viewersOf(account)
    local list = {}

    if account.type == AT.PERSONAL then
        for _, player in pairs(SEED.GetPlayers() or {}) do
            if player:GetCharacterId() == account.ownerId then
                list[#list + 1] = player
            end
        end
    elseif societyMod() then
        for _, member in ipairs(societyMod().GetOnlineMembers(account.ownerId) or {}) do
            list[#list + 1] = member
        end
    end

    return list
end

local function pushBalance(account, oldBalance)
    local balance = m.GetBalance(account)

    for _, player in ipairs(viewersOf(account)) do
        m:EmitClient('bankAccount:balanceUpdated', player.source, account.id, balance, oldBalance, true)
    end
end

function m.SyncPlayer(player)
    local list = m.GetPlayerAccounts(player)
    local ids = {}

    for i, account in ipairs(list) do
        ids[i] = account.id
        m:EmitClient('bankAccount:init', player.source, toClient(account))
    end

    local character = player:GetCharacter()
    if character then
        character.bankAccountsIds = ids
    end

    m:EmitClient('bankAccount:ids', player.source, ids)
end

function m.AddHistory(account, action, args, note)
    DB.Set(HISTORY, DB.GenerateId(), {
        accountId = account.id,
        action = action,
        args = args or {},
        note = note,
        at = os.time(),
    })
end

local function historyOf(accountId)
    local list = {}

    for _, entry in pairs(DB.Find(HISTORY, { accountId = accountId }) or {}) do
        list[#list + 1] = entry
    end

    table.sort(list, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    return list
end

local function entryToClient(entry)
    return {
        action = entry.action,
        args = entry.args or {},
        executedAt = os.date('%d/%m/%Y %H:%M', entry.at or 0),
        executedAtTimestamp = entry.at or 0,
        details = entry.note and { [3] = entry.note } or nil,
    }
end
m.HistoryEntryToClient = entryToClient

function m.GetHistory(accountId)
    return historyOf(accountId)
end

local function validAmount(amount)
    amount = math.floor(tonumber(amount) or 0)
    return amount >= 1 and amount <= MAX_AMOUNT and amount or nil
end

function m.AddMoney(account, amount, action, args, note, ignoreLocked)
    amount = validAmount(amount)

    if not account or not amount or (account.locked and not ignoreLocked) then
        return false
    end

    local old = m.GetBalance(account)

    if account.type == AT.CORPORATE then
        if not societyMod() or not societyMod().AddTreasury(account.ownerId, amount, 'bank') then
            return false
        end
    else
        account.balance = old + amount
        save(account)
    end

    if action then
        m.AddHistory(account, action, args or { amount }, note)
    end

    pushBalance(account, old)
    SEED.Emit('banking:operation', account, action, amount, args)

    return true
end

function m.RemoveMoney(account, amount, action, args, note, ignoreLocked)
    amount = validAmount(amount)

    if not account or not amount or (account.locked and not ignoreLocked) then
        return false
    end

    local old = m.GetBalance(account)

    if old < amount then
        return false
    end

    if account.type == AT.CORPORATE then
        if not societyMod() or not societyMod().RemoveTreasury(account.ownerId, amount, 'bank') then
            return false
        end
    else
        account.balance = old - amount
        save(account)
    end

    if action then
        m.AddHistory(account, action, args or { amount }, note)
    end

    pushBalance(account, old)
    SEED.Emit('banking:operation', account, action, amount, args)

    return true
end

function m.SetLocked(account, locked)
    account.locked = locked == true
    save(account)

    for _, player in ipairs(viewersOf(account)) do
        m:EmitClient('bankAccount:lockedUpdated', player.source, account.id, account.locked)
    end
end

function m.ChargeCard(player, amount, label, product)
    local character = player and player:GetCharacter()
    local account = character and m.GetCharacterMainAccount(character.id)

    if not account then
        return false, 'no_bank_account'
    end

    if account.locked then
        return false, 'your_bank_account_is_locked'
    end

    if not m.RemoveMoney(account, amount, ACT.PURCHASE, { amount, label, product }) then
        return false, 'not_enough_account_money'
    end

    return true
end

local daily = {}

local function checkDaily(characterId, kind, amount)
    if not CFG.MaxOperationAmountLimit then
        return true
    end

    local day = os.date('%Y%m%d')
    local entry = daily[characterId]

    if not entry or entry.day ~= day then
        entry = { day = day, deposit = 0, transfer = 0 }
        daily[characterId] = entry
    end

    local limits = CFG.MaxOperationAmountOnDay or {}
    local limit = kind == 'deposit' and limits.BankDeposit or limits.BankTransfer

    if not limit or limit <= 0 then
        return true
    end

    if entry[kind] + amount > limit then
        return false, limit, limit - entry[kind]
    end

    entry[kind] = entry[kind] + amount
    return true
end

local function accountFor(player, accountId)
    local account = m.GetAccount(accountId)

    if not account or not canUse(player, account) then
        return nil
    end

    return account
end

m:OnNetCb('getPlayerBankAccounts', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local list = {}

    for i, account in ipairs(m.GetPlayerAccounts(player)) do
        list[i] = toClient(account)
    end

    reply(list)
end)

m:OnNetCb('createPlayerMainAccount', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character then
        return reply('generic_error')
    end

    if m.GetCharacterMainAccount(character.id) then
        return reply('already_have_bank_account')
    end

    createAccount(AT.PERSONAL, character.id)
    m.SyncPlayer(player)
    reply(nil)
end)

local function creatableSocieties(player)
    local societies = societyMod()
    local list = {}

    if not societies or not player:GetCharacter() then
        return list
    end

    for _, society in pairs(societies.GetAllSocieties() or {}) do
        if not m.GetSocietyAccount(society.id) and (societies.Can(player, society.id, treasuryPerm()) or player:IsOwner())
            and societies.GetCharacterEntry(player:GetCharacter(), society.id) then
            list[#list + 1] = { id = society.id, name = society.name }
        end
    end

    return list
end

m:OnNetCb('getManageableSocieties', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    reply(player and creatableSocieties(player) or {})
end)

m:OnNetCb('createSocietyAccount', function(playerId, reply, method, societyId)
    local player = SEED.GetPlayer(playerId)
    local allowed = false

    for _, society in ipairs(player and creatableSocieties(player) or {}) do
        if society.id == societyId then
            allowed = true
        end
    end

    if not allowed then
        return reply('generic_error')
    end

    local price = math.floor(CFG.SocietyAccountCreationPrice or 0)
    local gateway = Modules.Get('payment-gateway-gta5')

    if price > 0 then
        local ok, err = gateway and gateway.Charge(player, price, method, { reason = 'bank_account', societyId = societyId })
        if not ok then
            return reply(err or 'not_enough_money')
        end
    end

    local account = createAccount(AT.CORPORATE, societyId)

    for _, member in ipairs(viewersOf(account)) do
        m.SyncPlayer(member)
    end

    reply(nil)
end)

m:OnNetCb('addMoneyToAccount', function(playerId, reply, accountId, amount, note)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)
    amount = validAmount(amount)

    if not account or not amount then
        return reply(0x1)
    end

    if account.locked then
        return reply(0x7)
    end

    if not player:HasEnoughCurrency('cash', amount) then
        return reply(0x5)
    end

    local ok, limit, left = checkDaily(player:GetCharacterId(), 'deposit', amount)
    if not ok then
        return reply(m.FormatLimitError and m.FormatLimitError(0x9, limit, left) or ('Limite de dépôt journalière : %s (reste %s)'):format(limit, left))
    end

    if not player:RemoveCurrency('cash', amount, 'bank_deposit') then
        return reply(0x5)
    end

    note = type(note) == 'string' and note:sub(1, 80) or nil

    if not m.AddMoney(account, amount, ACT.DEPOSIT, { amount }, note) then
        player:AddCurrency('cash', amount, 'bank_deposit_refund')
        return reply(0x1)
    end

    reply(nil)
end)

m:OnNetCb('removeMoneyFromAccount', function(playerId, reply, accountId, amount, note)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)
    amount = validAmount(amount)

    if not account or not amount then
        return reply(0x1)
    end

    if account.locked then
        return reply(0x7)
    end

    if m.GetBalance(account) < amount then
        return reply(0x2)
    end

    note = type(note) == 'string' and note:sub(1, 80) or nil

    if not m.RemoveMoney(account, amount, ACT.WITHDRAW, { amount }, note) then
        return reply(0x2)
    end

    if player:AddCurrency('cash', amount, 'bank_withdraw') == false then
        m.AddMoney(account, amount, nil, nil, nil, true)
        return reply(0x4)
    end

    reply(nil)
end)

m:OnNetCb('transferMoneyToAccount', function(playerId, reply, accountId, targetShortId, amount, note)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)
    local target = m.GetAccountByShortId(targetShortId)
    amount = validAmount(amount)

    if not account or not amount then
        return reply(0x1)
    end

    if not target then
        return reply(0x6)
    end

    if target.id == account.id then
        return reply(0xB)
    end

    if account.locked then
        return reply(0x7)
    end

    if target.locked then
        return reply(0x8)
    end

    if m.GetBalance(account) < amount then
        return reply(0x2)
    end

    local ok, limit, left = checkDaily(player:GetCharacterId(), 'transfer', amount)
    if not ok then
        return reply(('Limite de virement journalière : %s (reste %s)'):format(limit, left))
    end

    note = type(note) == 'string' and note:sub(1, 80) or nil

    if not m.RemoveMoney(account, amount, ACT.TRANSFER_TO, { amount, target.shortId }, note) then
        return reply(0x2)
    end

    if not m.AddMoney(target, amount, ACT.TRANSFER_FROM, { amount, account.shortId }, note, true) then
        m.AddMoney(account, amount, ACT.REFUND, { amount, target.shortId }, nil, true)
        return reply(0x1)
    end

    reply(nil)
end)

m:OnNetCb('getAccountHistory', function(playerId, reply, accountId)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)

    if not account then
        return reply(nil)
    end

    local list = {}

    for i, entry in ipairs(historyOf(account.id)) do
        if i > 50 then
            break
        end

        list[i] = entryToClient(entry)
    end

    reply(list)
end)

local function matchesSearch(entry, search)
    if not search or search == '' then
        return true
    end

    search = search:lower()

    for _, arg in ipairs(entry.args or {}) do
        if tostring(arg):lower():find(search, 1, true) then
            return true
        end
    end

    return entry.note ~= nil and entry.note:lower():find(search, 1, true) ~= nil
end

m:OnNetCb('getBankTransactionsPage', function(playerId, reply, accountId, page, perPage, timeframe, search)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)

    if not account then
        return reply({ success = false, error = 'generic_error' })
    end

    page = math.max(1, math.floor(tonumber(page) or 1))
    perPage = math.min(50, math.max(1, math.floor(tonumber(perPage) or 10)))

    local since = timeframe == '48' and os.time() - 48 * 3600 or 0
    local filtered = {}

    for _, entry in ipairs(historyOf(account.id)) do
        if (entry.at or 0) >= since and matchesSearch(entry, type(search) == 'string' and search or nil) then
            filtered[#filtered + 1] = entry
        end
    end

    local rows = {}
    for i = (page - 1) * perPage + 1, math.min(#filtered, page * perPage) do
        rows[#rows + 1] = entryToClient(filtered[i])
    end

    reply({ success = true, rows = rows, total = #filtered, page = page, perPage = perPage, timeframe = timeframe })
end)

local function counterpartsOf(account)
    local byShort = {}
    local hidden = account.hiddenCounterparts or {}

    for _, entry in ipairs(historyOf(account.id)) do
        local other = (entry.action == ACT.TRANSFER_TO or entry.action == ACT.TRANSFER_FROM) and entry.args and entry.args[2]

        if other and not hidden[other] then
            local row = byShort[other]

            if not row then
                local target = m.GetAccountByShortId(other)
                local online = false

                for _, viewer in ipairs(target and viewersOf(target) or {}) do
                    online = online or viewer ~= nil
                end

                row = { shortId = other, label = target and m.GetAccountLabel(target) or nil, totalSent = 0, totalReceived = 0, status = online and 'online' or 'offline', lastAt = entry.at or 0 }
                byShort[other] = row
            end

            if entry.action == ACT.TRANSFER_TO then
                row.totalSent = row.totalSent + (tonumber(entry.args[1]) or 0)
            else
                row.totalReceived = row.totalReceived + (tonumber(entry.args[1]) or 0)
            end
        end
    end

    local list = {}
    for _, row in pairs(byShort) do
        list[#list + 1] = row
    end

    table.sort(list, function(a, b)
        return a.lastAt > b.lastAt
    end)

    return list
end

m:OnNetCb('getBankTransferCounterpartsPage', function(playerId, reply, accountId, page, perPage, search)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)

    if not account then
        return reply({ success = false, error = 'generic_error' })
    end

    page = math.max(1, math.floor(tonumber(page) or 1))
    perPage = math.min(50, math.max(1, math.floor(tonumber(perPage) or 10)))
    search = type(search) == 'string' and search:lower() or nil

    local filtered = {}
    for _, row in ipairs(counterpartsOf(account)) do
        if not search or row.shortId:lower():find(search, 1, true) or (row.label and row.label:lower():find(search, 1, true)) then
            filtered[#filtered + 1] = row
        end
    end

    local rows = {}
    for i = (page - 1) * perPage + 1, math.min(#filtered, page * perPage) do
        rows[#rows + 1] = filtered[i]
    end

    reply({ success = true, rows = rows, total = #filtered, page = page, perPage = perPage })
end)

m:OnNetCb('removeBankTransferCounterpart', function(playerId, reply, accountId, targetShortId)
    local player = SEED.GetPlayer(playerId)
    local account = player and accountFor(player, accountId)

    if not account or type(targetShortId) ~= 'string' or #targetShortId > 32 then
        return reply({ success = false, error = 'generic_error' })
    end

    account.hiddenCounterparts = account.hiddenCounterparts or {}
    account.hiddenCounterparts[targetShortId] = true
    save(account)

    reply({ success = true })
end)

local function monthlyCashflow(accountId)
    local now = os.date('*t')
    local months = {}

    for i = 5, 0, -1 do
        local month, year = now.month - i, now.year
        while month < 1 do
            month, year = month + 12, year - 1
        end

        months[#months + 1] = { year = year, month = month, income = 0, outcome = 0 }
    end

    local incoming = { [ACT.DEPOSIT] = true, [ACT.TRANSFER_FROM] = true, [ACT.SALE] = true, [ACT.REFUND] = true, [ACT.TAXATION_FINE_GAIN] = true }
    local outgoing = { [ACT.WITHDRAW] = true, [ACT.TRANSFER_TO] = true, [ACT.PURCHASE] = true, [ACT.TAXATION_FINE] = true, [ACT.PAID_TAX] = true }

    for _, entry in ipairs(historyOf(accountId)) do
        local t = os.date('*t', entry.at or 0)
        local amount = tonumber(entry.args and entry.args[1]) or 0

        for _, bucket in ipairs(months) do
            if bucket.year == t.year and bucket.month == t.month then
                if incoming[entry.action] then
                    bucket.income = bucket.income + amount
                elseif outgoing[entry.action] then
                    bucket.outcome = bucket.outcome + amount
                end
            end
        end
    end

    return months
end

m:OnNetCb('getBankInterfaceData', function(playerId, reply, selectedAccountId)
    local player = SEED.GetPlayer(playerId)
    local owned = m.GetPlayerAccounts(player)
    local list = {}

    for i, account in ipairs(owned) do
        list[i] = toClient(account)
    end

    local selected = selectedAccountId and accountFor(player, selectedAccountId) or owned[1]
    local recent, count, cashflow, counterparts = {}, 0, {}, {}

    if selected then
        local history = historyOf(selected.id)
        count = #history

        for i = 1, math.min(10, #history) do
            recent[i] = entryToClient(history[i])
        end

        cashflow = monthlyCashflow(selected.id)

        local all = counterpartsOf(selected)
        for i = 1, math.min(10, #all) do
            counterparts[i] = all[i]
        end
    end

    local creatable = player and creatableSocieties(player) or {}

    reply({
        accounts = list,
        selectedAccountId = selected and selected.id or nil,
        recentHistory = recent,
        transactionCount = count,
        monthlyCashflow = cashflow,
        transferCounterparts = counterparts,
        canCreateSocietyAccount = #creatable > 0,
        creatableSocieties = creatable,
        societyAccountCreationPrice = math.floor(CFG.SocietyAccountCreationPrice or 0),
    })
end)

SEED.On('player:characterSelected', function(player, character)
    load()

    if character and not m.GetCharacterMainAccount(character.id) then
        createAccount(AT.PERSONAL, character.id, nil, math.max(0, math.floor(tonumber(character.bank) or 0)))
    end

    SetTimeout(3000, function()
        if SEED.GetPlayer(player.source) then
            m.SyncPlayer(player)
        end
    end)
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(500)
    end

    load()

    for _, player in pairs(SEED.GetPlayers() or {}) do
        local character = player:GetCharacter()

        if character then
            if not m.GetCharacterMainAccount(character.id) then
                createAccount(AT.PERSONAL, character.id)
            end

            m.SyncPlayer(player)
        end
    end
end)

IO.Debug('banking-gta5: server ready')
