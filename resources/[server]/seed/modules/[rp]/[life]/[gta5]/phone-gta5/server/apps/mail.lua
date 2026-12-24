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

local accounts = m.Store('mail_accounts')
local mails = m.Store('mail_messages')

local PER_PAGE <const> = 10
local DOMAIN <const> = (CFG.EmailDomain or 'umail.com'):lower()

local function accountOf(address)
    if type(address) ~= 'string' then
        return nil
    end

    address = address:lower()

    return accounts:First(function(row)
        return row.address == address
    end)
end

function m.GetEmailAddress(number)
    local phone = m.GetPhone(number)
    local address = phone and phone.mail_address

    return address and accountOf(address) and address or nil
end

local function setLogin(number, address)
    local phone = m.GetPhone(number)

    if phone then
        phone.mail_address = address
        m.SavePhone(phone)
    end
end

local function emitToAddress(address, event, ...)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)
        local number = m.GetEquippedNumber(id)

        if number and m.GetEmailAddress(number) == address then
            m:EmitClient(event, id, ...)
        end
    end
end

local function toClient(row, full)
    local message = row.message or ''

    return {
        id = row.id,
        to = row.to,
        sender = row.sender,
        subject = row.subject,
        message = full and message or message:sub(1, 120),
        attachments = row.attachments,
        actions = full and row.actions or nil,
        read = row.read == true,
        timestamp = row.timestamp,
    }
end

function m.SendMail(data)
    if type(data) ~= 'table' or type(data.to) ~= 'string' then
        return nil
    end

    local to = data.to:lower()

    if not accountOf(to) then
        return nil
    end

    local row = mails:Insert({
        to = to,
        sender = tostring(data.sender or ('system@' .. DOMAIN)),
        subject = m.sv.Str(data.subject, 120) or '',
        message = m.sv.Str(data.message, 10000) or '',
        attachments = type(data.attachments) == 'table' and data.attachments or {},
        actions = type(data.actions) == 'table' and data.actions or {},
        read = false,
        timestamp = m.sv.Now(),
    })

    emitToAddress(to, 'phone:mail:newMail', toClient(row, false))

    for _, playerId in ipairs(GetPlayers()) do
        local number = m.GetEquippedNumber(tonumber(playerId))

        if number and m.GetEmailAddress(number) == to then
            m.SendNotification(number, { app = 'Mail', title = row.sender, content = row.subject, store = false })
        end
    end

    return row.id
end

m.impl.SendMail = m.SendMail

m.cb.Register('mail:isLoggedIn', function(_, number)
    return m.GetEmailAddress(number) or false
end, { default = false })

m.cb.Register('mail:createAccount', function(source, number, name, password)
    name = m.sv.Str(name, 30)

    if not name or not name:match('^[%w%._%-]+$') then
        return { success = false, error = 'Invalid address' }
    end

    if type(password) ~= 'string' or #password < 3 or #password > 64 then
        return { success = false, error = 'Invalid password' }
    end

    if m.sv.IsBlacklisted(source, name, 'Mail') then
        return { success = false, error = 'Invalid address' }
    end

    local address = ('%s@%s'):format(name:lower(), DOMAIN)

    if accountOf(address) then
        return { success = false, error = 'Address already exists' }
    end

    accounts:Insert({
        address = address,
        password = GetPasswordHash(password),
        phone_number = number,
        created_at = m.sv.Now(),
    })

    setLogin(number, address)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('mail:login', function(_, number, address, password)
    local account = accountOf(m.sv.Str(address, 100))

    if not account then
        return { success = false, error = 'Invalid address' }
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return { success = false, error = 'Invalid password' }
    end

    setLogin(number, account.address)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('mail:logout', function(_, number)
    setLogin(number, nil)

    return true
end, { default = false })

m.cb.Register('mail:changePassword', function(_, number, oldPassword, newPassword)
    local account = accountOf(m.GetEmailAddress(number))

    if not CFG.ChangePassword or not CFG.ChangePassword.Mail or not account then
        return false
    end

    if type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password) then
        return false
    end

    if type(newPassword) ~= 'string' or #newPassword < 3 or #newPassword > 64 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)

    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)
        local other = m.GetEquippedNumber(id)

        if other and other ~= number and m.GetEmailAddress(other) == account.address then
            setLogin(other, nil)
            m:EmitClient('phone:logoutFromApp', id, { app = 'mail', username = account.address, number = number })
            m.SendNotification(other, {
                app = 'Mail',
                title = i18n('phone_backend_misc_logged_out_password_title'),
                content = i18n('phone_backend_misc_logged_out_password_description'),
            })
        end
    end

    return true
end, { default = false })

m.cb.Register('mail:deleteAccount', function(_, number, password)
    local account = accountOf(m.GetEmailAddress(number))

    if not CFG.DeleteAccount or not CFG.DeleteAccount.Mail or not account then
        return false
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return false
    end

    mails:DeleteWhere(function(row)
        return row.to == account.address
    end)

    accounts:Delete(account.id)

    for _, phone in pairs(m.Store('phones'):All()) do
        if phone.mail_address == account.address then
            phone.mail_address = nil
            m.SavePhone(phone)
        end
    end

    return true
end, { default = false })

m.cb.Register('mail:getMails', function(_, number, query)
    local address = m.GetEmailAddress(number)

    if not address then
        return {}
    end

    query = type(query) == 'table' and query or {}

    local search = type(query.search) == 'string' and query.search:lower() or nil

    local rows = mails:Filter(function(row)
        if row.to ~= address and row.sender ~= address then
            return false
        end

        if search and not ((row.subject or ''):lower():find(search, 1, true)
            or (row.message or ''):lower():find(search, 1, true)
            or (row.sender or ''):lower():find(search, 1, true)) then
            return false
        end

        return true
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.After(rows, query.lastId, PER_PAGE)) do
        list[#list + 1] = toClient(row, false)
    end

    return list
end, { default = {} })

m.cb.Register('mail:getMail', function(_, number, id)
    local address = m.GetEmailAddress(number)
    local row = mails:Get(tonumber(id))

    if not address or not row or (row.to ~= address and row.sender ~= address) then
        return false
    end

    if row.to == address and not row.read then
        row.read = true
        mails:Save(row)
    end

    return toClient(row, true)
end, { default = false })

m.cb.Register('mail:sendMail', function(source, number, data)
    local address = m.GetEmailAddress(number)

    if not address or type(data) ~= 'table' then
        return false
    end

    if m.sv.IsBlacklisted(source, tostring(data.subject or '') .. ' ' .. tostring(data.message or ''), 'Mail') then
        return false
    end

    local attachments = {}

    for _, link in ipairs(type(data.attachments) == 'table' and data.attachments or {}) do
        if type(link) == 'string' and #attachments < 5 and m.media.IsMediaLinkAllowed(link) then
            attachments[#attachments + 1] = link
        end
    end

    return m.SendMail({
        to = m.sv.Str(data.to, 100),
        sender = address,
        subject = data.subject,
        message = data.message,
        attachments = attachments,
    }) or false
end, { default = false })

m.cb.Register('mail:deleteMail', function(_, number, id)
    local address = m.GetEmailAddress(number)
    local row = mails:Get(tonumber(id))

    if not CFG.DeleteMail or not address or not row or (row.to ~= address and row.sender ~= address) then
        return false
    end

    mails:Delete(row.id)
    emitToAddress(address, 'phone:mail:mailDeleted', row.id)

    return true
end, { default = false })

m.sv.OnFactoryReset(function(number)
    setLogin(number, nil)
end)
