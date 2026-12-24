--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

local CFG = m:CFG()

local notes = m.Store('notes')
local alarms = m.Store('alarms')
local memos = m.Store('voice_memos')
local locations = m.Store('map_locations')
local pages = m.Store('yellow_pages')
local market = m.Store('marketplace')

local TITLE_MAX <const> = 80
local TEXT_MAX <const> = 5000
local POSTS_PER_PAGE <const> = 25

local function ownRows(store, number)
    return store:Filter(function(row)
        return row.phone_number == number
    end, true)
end

local function ownRow(store, id, number)
    local row = store:Get(tonumber(id))
    return row and row.phone_number == number and row or nil
end

m.cb.Register('notes:getNotes', function(_, number)
    local list = {}

    for _, row in ipairs(ownRows(notes, number)) do
        list[#list + 1] = { id = row.id, title = row.title, content = row.content, timestamp = row.timestamp }
    end

    return list
end, { default = {} })

m.cb.Register('notes:createNote', function(_, number, title, content)
    local row = notes:Insert({
        phone_number = number,
        title = m.sv.Str(title, TITLE_MAX) or '',
        content = m.sv.Str(content, TEXT_MAX) or '',
        timestamp = m.sv.Now(),
    })

    return row.id
end, { default = false })

m.cb.Register('notes:saveNote', function(_, number, id, title, content)
    local row = ownRow(notes, id, number)

    if not row then
        return false
    end

    row.title = m.sv.Str(title, TITLE_MAX) or ''
    row.content = m.sv.Str(content, TEXT_MAX) or ''
    row.timestamp = m.sv.Now()
    notes:Save(row)

    return true
end, { default = false })

m.cb.Register('notes:removeNote', function(_, number, id)
    local row = ownRow(notes, id, number)

    if row then
        notes:Delete(row.id)
    end

    return row ~= nil
end, { default = false })

local function clockValue(value, max)
    value = math.tointeger(tonumber(value))
    return value and value >= 0 and value <= max and value or nil
end

m.cb.Register('clock:getAlarms', function(_, number)
    local list = {}

    for _, row in ipairs(ownRows(alarms, number)) do
        list[#list + 1] = { id = row.id, label = row.label, hours = row.hours, minutes = row.minutes, enabled = row.enabled }
    end

    return list
end, { default = {} })

m.cb.Register('clock:createAlarm', function(_, number, label, hours, minutes)
    hours, minutes = clockValue(hours, 23), clockValue(minutes, 59)

    if not hours or not minutes then
        return false
    end

    return alarms:Insert({
        phone_number = number,
        label = m.sv.Str(label, 40),
        hours = hours,
        minutes = minutes,
        enabled = true,
    }).id
end, { default = false })

m.cb.Register('clock:updateAlarm', function(_, number, id, label, hours, minutes)
    local row = ownRow(alarms, id, number)
    hours, minutes = clockValue(hours, 23), clockValue(minutes, 59)

    if not row or not hours or not minutes then
        return false
    end

    row.label, row.hours, row.minutes = m.sv.Str(label, 40), hours, minutes
    alarms:Save(row)

    return true
end, { default = false })

m.cb.Register('clock:toggleAlarm', function(_, number, id, enabled)
    local row = ownRow(alarms, id, number)

    if not row then
        return false
    end

    row.enabled = enabled == true
    alarms:Save(row)

    return true
end, { default = false })

m.cb.Register('clock:deleteAlarm', function(_, number, id)
    local row = ownRow(alarms, id, number)

    if row then
        alarms:Delete(row.id)
    end

    return row ~= nil
end, { default = false })

m.cb.Register('voiceMemo:getMemos', function(_, number)
    local list = {}

    for _, row in ipairs(ownRows(memos, number)) do
        list[#list + 1] = { id = row.id, title = row.title, src = row.src, duration = row.duration, timestamp = row.timestamp }
    end

    return list
end, { default = {} })

m.cb.Register('voiceMemo:saveRecording', function(_, number, data)
    if type(data) ~= 'table' then
        return false
    end

    local src = m.sv.Str(data.src, 500)

    if not src or not m.media.IsMediaLinkAllowed(src) then
        return false
    end

    return memos:Insert({
        phone_number = number,
        title = m.sv.Str(data.title, TITLE_MAX) or 'Memo',
        src = src,
        duration = math.floor(tonumber(data.duration) or 0),
        timestamp = m.sv.Now(),
    }).id
end, { default = false })

m.cb.Register('voiceMemo:renameMemo', function(_, number, id, title)
    local row = ownRow(memos, id, number)
    title = m.sv.Str(title, TITLE_MAX)

    if not row or not title or title == '' then
        return false
    end

    row.title = title
    memos:Save(row)

    return true
end, { default = false })

m.cb.Register('voiceMemo:deleteMemo', function(_, number, id)
    local row = ownRow(memos, id, number)

    if row then
        memos:Delete(row.id)
    end

    return row ~= nil
end, { default = false })

m.cb.Register('maps:getSavedLocations', function(_, number)
    local list = {}

    for _, row in ipairs(ownRows(locations, number)) do
        list[#list + 1] = { id = row.id, name = row.name, position = { row.y, row.x } }
    end

    return list
end, { default = {} })

m.cb.Register('maps:addLocation', function(_, number, name, x, y)
    name, x, y = m.sv.Str(name, 50), tonumber(x), tonumber(y)

    if not name or name == '' or not x or not y then
        return false
    end

    return locations:Insert({ phone_number = number, name = name, x = x, y = y }).id
end, { default = false })

m.cb.Register('maps:renameLocation', function(_, number, id, name)
    local row = ownRow(locations, id, number)
    name = m.sv.Str(name, 50)

    if not row or not name or name == '' then
        return false
    end

    row.name = name
    locations:Save(row)

    return true
end, { default = false })

m.cb.Register('maps:removeLocation', function(_, number, id)
    local row = ownRow(locations, id, number)

    if row then
        locations:Delete(row.id)
    end

    return row ~= nil
end, { default = false })

local lastPost = { Pages = {}, Marketplace = {} }

local function board(store, app, prefix, pushEvent, withAttachments)
    local options = CFG[app] or {}

    local function toClient(row)
        return {
            id = row.id,
            number = row.phone_number,
            title = row.title,
            description = row.description,
            attachment = not withAttachments and row.attachment or nil,
            attachments = withAttachments and (row.attachments or {}) or nil,
            price = row.price,
            timestamp = row.timestamp,
        }
    end

    m.cb.Register(prefix .. ':getPosts', function(_, _, query)
        query = type(query) == 'table' and query or {}

        local filter = type(query.filter) == 'table' and query.filter or {}
        local from = type(filter.from) == 'string' and filter.from or nil
        local search = type(filter.search) == 'string' and filter.search:lower() or nil

        local rows = store:Filter(function(row)
            if from and row.phone_number ~= from then
                return false
            end

            if search and not ((row.title or ''):lower():find(search, 1, true)
                or (row.description or ''):lower():find(search, 1, true)) then
                return false
            end

            return true
        end, true)

        local list = {}

        for _, row in ipairs(m.sv.After(rows, query.lastId, POSTS_PER_PAGE)) do
            list[#list + 1] = toClient(row)
        end

        return list
    end, { default = {} })

    m.cb.Register(prefix .. ':createPost', function(source, number, data)
        if type(data) ~= 'table' then
            return { success = false }
        end

        local title = m.sv.Str(data.title, TITLE_MAX)
        local description = m.sv.Str(data.description, 1000)

        if not title or title == '' or not description or description == '' then
            return { success = false }
        end

        if m.sv.IsBlacklisted(source, title .. ' ' .. description, app) then
            return { success = false }
        end

        local now = GetGameTimer()
        local rate = math.max(10000, (tonumber(options.RateLimit) or 0) * 60000)
        local last = lastPost[app][number]

        if last and now - last < rate then
            return { success = false, error = 'rateLimit' }
        end

        local maxPosts = tonumber(options.MaxPosts)

        if maxPosts and maxPosts > 0 and #ownRows(store, number) >= maxPosts then
            return { success = false, error = 'postLimit' }
        end

        local cost = tonumber(options.Cost) or 0

        if cost > 0 then
            local paid = m.sv.ChargeBank and m.sv.ChargeBank(source, cost, app)

            if not paid then
                return { success = false, error = 'noMoney' }
            end
        end

        local row = {
            phone_number = number,
            title = title,
            description = description,
            price = tonumber(data.price) and math.max(0, math.floor(tonumber(data.price))) or nil,
            timestamp = m.sv.Now(),
        }

        if withAttachments then
            local kept = {}

            for _, link in ipairs(type(data.attachments) == 'table' and data.attachments or {}) do
                if type(link) == 'string' and #kept < 5 and m.media.IsMediaLinkAllowed(link) then
                    kept[#kept + 1] = link
                end
            end

            row.attachments = kept
        else
            local link = m.sv.Str(data.attachment, 500)
            row.attachment = link and m.media.IsMediaLinkAllowed(link) and link or nil
        end

        store:Insert(row)
        lastPost[app][number] = now

        local post = toClient(row)

        for _, playerId in ipairs(GetPlayers()) do
            local id = tonumber(playerId)

            if id ~= source and m.GetEquippedNumber(id) then
                m:EmitClient(pushEvent, id, post)
            end
        end

        return { success = true, id = row.id }
    end, { default = { success = false } })

    m.cb.Register(prefix .. ':deletePost', function(source, number, id)
        local row = store:Get(tonumber(id))
        local player = SEED.GetPlayer(source)

        if not row or (row.phone_number ~= number and not (player and player:IsStaff())) then
            return false
        end

        store:Delete(row.id)

        return true
    end, { default = false })

    local hours = tonumber(options.DeleteOld)

    if hours and hours > 0 then
        CreateThread(function()
            while true do
                Wait(30 * 60 * 1000)

                local limit = m.sv.Now() - hours * 3600 * 1000

                store:DeleteWhere(function(row)
                    return (tonumber(row.timestamp) or 0) < limit
                end)
            end
        end)
    end
end

board(pages, 'Pages', 'yellowPages', 'phone:yellowPages:newPost', false)
board(market, 'Marketplace', 'marketplace', 'phone:marketplace:newPost', true)

local function bankMod()
    return Modules.Get('banking-gta5')
end

local function mainAccount(source)
    local bank = bankMod()
    local player = SEED.GetPlayer(source)
    local characterId = player and player:GetCharacterId()

    return bank and characterId and bank.GetCharacterMainAccount(characterId) or nil
end

function m.sv.ChargeBank(source, amount, label)
    local bank = bankMod()
    local account = mainAccount(source)

    if not bank or not account then
        return false
    end

    local purchase = bank.BankActionType and bank.BankActionType.PURCHASE or 6

    return bank.RemoveMoney(account, amount, purchase, { math.floor(amount), label }) == true
end

local INCOMING <const> = { [2] = true, [5] = true, [9] = true, [10] = true, [11] = true }

local function toTransaction(entry)
    local bank = bankMod()
    local args = entry.args or {}
    local amount = math.floor(tonumber(args[1]) or 0)
    local label

    if bank and bank.TranslateAction then
        local ok, translated = pcall(bank.TranslateAction, entry.action, args)
        label = ok and translated or nil
    end

    return {
        amount = INCOMING[entry.action] and amount or -amount,
        company = entry.note or label or tostring(args[2] or ''),
        timestamp = (tonumber(entry.at) or 0) * 1000,
    }
end

m.cb.Register('wallet:getBalance', function(source)
    local bank = bankMod()
    local account = mainAccount(source)

    return account and bank.GetBalance(account) or 0
end, { default = 0 })

m.cb.Register('wallet:getTransactions', function(source, _, page, recent)
    local bank = bankMod()
    local account = mainAccount(source)

    if not account then
        return {}
    end

    local list = {}

    for _, entry in ipairs(bank.GetHistory(account.id) or {}) do
        if entry.action ~= 1 then
            list[#list + 1] = toTransaction(entry)
        end
    end

    if recent then
        return m.sv.Page(list, 0, 5)
    end

    return m.sv.Page(list, page, 25)
end, { default = {} })

m.cb.Register('wallet:doesNumberExist', function(_, number, other)
    return type(other) == 'string' and other ~= number and m.GetPhone(other) ~= nil
end, { default = false })

local dailySent = {}

m.cb.Register('wallet:sendPayment', function(source, number, data)
    local bank = bankMod()

    if type(data) ~= 'table' or not bank then
        return { success = false, reason = 'failed_send' }
    end

    local amount = math.floor(tonumber(data.amount) or 0)
    local target = m.sv.Str(data.phoneNumber, 20)

    if not (amount >= 1 and amount <= (tonumber(CFG.MaxTransferAmount) or 1000000)) then
        return { success = false, reason = 'invalid_amount' }
    end

    if not target or target == number or not m.GetPhone(target) then
        return { success = false, reason = 'number_does_not_exist' }
    end

    local targetSource = m.GetSourceFromNumber(target)

    if not targetSource then
        return { success = false, reason = 'failed_send' }
    end

    local daily = CFG.TransferLimits and tonumber(CFG.TransferLimits.Daily)
    local player = SEED.GetPlayer(source)
    local characterId = player and player:GetCharacterId()
    local today = os.date('%Y-%m-%d')

    if daily and characterId then
        local sent = dailySent[characterId]

        if sent and sent.day == today and sent.amount + amount > daily then
            return { success = false, reason = 'exceed_daily' }
        end
    end

    local from = mainAccount(source)
    local to = mainAccount(targetSource)

    if not from or not to or from == to then
        return { success = false, reason = 'failed_send' }
    end

    if bank.GetBalance(from) < amount then
        return { success = false, reason = 'insufficient_funds' }
    end

    local types = bank.BankActionType or {}

    if not bank.RemoveMoney(from, amount, types.TRANSFER_TO or 4, { amount, to.shortId }) then
        return { success = false, reason = 'insufficient_funds' }
    end

    if not bank.AddMoney(to, amount, types.TRANSFER_FROM or 5, { amount, from.shortId }) then
        bank.AddMoney(from, amount, types.REFUND or 11, { amount, to.shortId })
        return { success = false, reason = 'failed_send' }
    end

    if daily and characterId then
        local sent = dailySent[characterId]

        if not sent or sent.day ~= today then
            sent = { day = today, amount = 0 }
            dailySent[characterId] = sent
        end

        sent.amount = sent.amount + amount
    end

    local now = m.sv.Now()
    local fromName = m.sv.ContactName(target, number) or number
    local toName = m.sv.ContactName(number, target) or target

    m:EmitClient('phone:wallet:addTransaction', source, { amount = -amount, company = toName, timestamp = now },
        bank.GetBalance(from))
    m:EmitClient('phone:wallet:addTransaction', targetSource, { amount = amount, company = fromName, timestamp = now },
        bank.GetBalance(to))

    m.SendNotification(target, {
        app = 'Wallet',
        title = i18n('phone_backend_wallet_bank_credit'),
        content = ('%s: +$%s'):format(fromName, amount),
    })

    return { success = true }
end, { default = { success = false, reason = 'failed_send' } })

m.sv.OnFactoryReset(function(number)
    for _, store in ipairs({ notes, alarms, memos, locations }) do
        store:DeleteWhere(function(row)
            return row.phone_number == number
        end)
    end
end)
