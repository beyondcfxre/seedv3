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
local APP <const> = 'DarkChat'

local accounts = m.Store('darkchat_accounts')
local rooms = m.Store('darkchat_channels')
local messages = m.Store('darkchat_messages')

local function accountOf(username)
    if type(username) ~= 'string' then
        return nil
    end

    return accounts:First(function(row)
        return row.username == username
    end)
end

local function roomOf(name)
    if type(name) ~= 'string' then
        return nil
    end

    name = name:lower()

    return rooms:First(function(row)
        return row.name:lower() == name
    end)
end

m.sv.RegisterLoginApp(APP, {
    exists = function(username)
        return accountOf(username) ~= nil
    end,
})

local function me(number)
    return accountOf(m.sv.GetLogin(number, APP))
end

local function memberCount(room)
    local count = 0

    for _ in pairs(room.members or {}) do
        count = count + 1
    end

    return count
end

local function roomData(room)
    return {
        name = room.name,
        members = memberCount(room),
        lastMessage = room.last_message,
        sender = room.last_sender,
        timestamp = room.timestamp or room.created_at,
    }
end

local function emitToRoom(room, exceptUsername, event, ...)
    for username in pairs(room.members or {}) do
        if username ~= exceptUsername then
            for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
                m:EmitClient(event, login.source, ...)
            end
        end
    end
end

m.cb.Register('darkchat:getUsername', function(_, number)
    local account = me(number)

    return account and { username = account.username, password = account.password ~= nil } or false
end, { default = false })

m.cb.Register('darkchat:setPassword', function(_, number, password)
    local account = me(number)

    if not account or account.password or type(password) ~= 'string' or #password < 3 then
        return { success = false, reason = 'invalid_password' }
    end

    account.password = GetPasswordHash(password)
    accounts:Save(account)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('darkchat:register', function(source, number, username, password)
    username = m.sv.Str(username, 20)

    if not username or #username < 3 or not username:match('^[%w_%.%-]+$') or m.sv.IsBlacklisted(source, username, 'DarkChat') then
        return { success = false, reason = 'invalid_username' }
    end

    if type(password) ~= 'string' or #password < 3 then
        return { success = false, reason = 'invalid_password' }
    end

    if accountOf(username) then
        return { success = false, reason = 'username_taken' }
    end

    accounts:Insert({ username = username, password = GetPasswordHash(password), phone_number = number })
    m.sv.SetLogin(number, APP, username)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('darkchat:login', function(_, number, username, password)
    local account = accountOf(username)

    if not account or type(password) ~= 'string' or not account.password or not VerifyPasswordHash(password, account.password) then
        return { success = false, reason = 'invalid_credentials' }
    end

    m.sv.SetLogin(number, APP, account.username)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('darkchat:logout', function(_, number)
    m.sv.SetLogin(number, APP, nil)

    return true
end, { default = false })

m.cb.Register('darkchat:changePassword', function(_, number, oldPassword, newPassword)
    local account = me(number)

    if not account or not (CFG.ChangePassword or {}).DarkChat
        or type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password or '')
        or type(newPassword) ~= 'string' or #newPassword < 3 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)
    m.sv.LogoutEverywhere(APP, account.username, number, 'darkchat')

    return true
end, { default = false })

m.cb.Register('darkchat:deleteAccount', function(_, number, password)
    local account = me(number)

    if not account or not (CFG.DeleteAccount or {}).DarkChat
        or type(password) ~= 'string' or not VerifyPasswordHash(password, account.password or '') then
        return false
    end

    for _, room in pairs(rooms:All()) do
        if room.members and room.members[account.username] then
            room.members[account.username] = nil
            rooms:Save(room)
        end
    end

    accounts:Delete(account.id)
    m.sv.LogoutEverywhere(APP, account.username, nil, 'darkchat')

    return true
end, { default = false })

m.cb.Register('darkchat:getChannels', function(_, number)
    local account = me(number)
    local list = {}

    if not account then
        return list
    end

    for _, room in pairs(rooms:All()) do
        if room.members and room.members[account.username] then
            list[#list + 1] = roomData(room)
        end
    end

    return list
end, { default = {} })

m.cb.Register('darkchat:createChannel', function(source, number, name, password)
    local account = me(number)
    name = m.sv.Str(name, 30)

    if not account then
        return false
    end

    if not name or #name < 2 or not name:match('^[%w_%-%. ]+$') or m.sv.IsBlacklisted(source, name, 'DarkChat') then
        return 'invalid_name'
    end

    if roomOf(name) then
        return 'channel_exists'
    end

    local room = rooms:Insert({
        name = name,
        password = type(password) == 'string' and password ~= '' and GetPasswordHash(password) or nil,
        members = { [account.username] = true },
        created_at = m.sv.Now(),
    })

    return roomData(room)
end, { default = false })

m.cb.Register('darkchat:joinChannel', function(_, number, name, password)
    local account = me(number)
    local room = roomOf(name)

    if not account then
        return false
    end

    if not room then
        return 'invalid_channel'
    end

    if room.members and room.members[account.username] then
        return 'already_in_channel'
    end

    if room.password then
        if type(password) ~= 'string' or password == '' then
            return 'password_required'
        end

        if not VerifyPasswordHash(password, room.password) then
            return 'incorrect_password'
        end
    end

    room.members = type(room.members) == 'table' and room.members or {}
    room.members[account.username] = true
    rooms:Save(room)

    emitToRoom(room, account.username, 'phone:darkChat:updateChannel', room.name, account.username, 'joined')

    return roomData(room)
end, { default = false })

m.cb.Register('darkchat:leaveChannel', function(_, number, name)
    local account = me(number)
    local room = roomOf(name)

    if not account or not room or not (room.members and room.members[account.username]) then
        return false
    end

    room.members[account.username] = nil

    if memberCount(room) == 0 then
        messages:DeleteWhere(function(row) return row.channel_id == room.id end)
        rooms:Delete(room.id)
    else
        rooms:Save(room)
        emitToRoom(room, account.username, 'phone:darkChat:updateChannel', room.name, account.username, 'left')
    end

    return true
end, { default = false })

m.cb.Register('darkchat:getMessages', function(_, number, name, lastId)
    local account = me(number)
    local room = roomOf(name)

    if not account or not room or not (room.members and room.members[account.username]) then
        return {}
    end

    local rows = messages:Filter(function(row) return row.channel_id == room.id end, true)
    local list = {}

    for _, row in ipairs(m.sv.After(rows, lastId, 15)) do
        list[#list + 1] = { id = row.id, sender = row.sender, content = row.content, timestamp = row.timestamp }
    end

    return list
end, { default = {} })

m.cb.Register('darkchat:sendMessage', function(source, number, name, content)
    local account = me(number)
    local room = roomOf(name)
    content = m.sv.Str(content, 1000)

    if not account or not room or not (room.members and room.members[account.username]) or not content or content == '' then
        return false
    end

    if m.sv.IsBlacklisted(source, content, 'DarkChat') then
        return false
    end

    local row = messages:Insert({ channel_id = room.id, sender = account.username, content = content, timestamp = m.sv.Now() })

    room.last_message = content
    room.last_sender = account.username
    room.timestamp = row.timestamp
    rooms:Save(room)

    emitToRoom(room, account.username, 'phone:darkChat:newMessage', room.name, account.username, content)

    for username in pairs(room.members) do
        if username ~= account.username then
            for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
                m.SendNotification(login.number, { app = 'DarkChat', title = room.name, content = content, store = false })
            end
        end
    end

    return true
end, { default = false })
