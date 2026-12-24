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
local APP <const> = 'PicChat'
local ATTACHMENTS <const> = '<!ATTACHMENTS!>:'
local STORY_TTL <const> = 24 * 3600 * 1000

local accounts = m.Store('picchat_accounts')
local friends = m.Store('picchat_friends')
local posts = m.Store('picchat_posts')
local stories = m.Store('picchat_stories')

local appOpen = {}

local inChat = {}

local function accountOf(username)
    if type(username) ~= 'string' then
        return nil
    end

    username = username:lower()

    return accounts:First(function(row)
        return row.username == username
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

local function friendshipOf(a, b)
    return friends:First(function(row)
        return (row.username == a and row.friend == b) or (row.username == b and row.friend == a)
    end)
end

local function areFriends(a, b)
    local row = friendshipOf(a, b)
    return row ~= nil and row.status == 'accepted'
end

local function emitToUser(username, event, ...)
    for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
        m:EmitClient('phone:picchat:' .. event, login.source, ...)
    end
end

local function notifyUser(username, title, content)
    for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
        if not appOpen[login.source] then
            m.SendNotification(login.number, { app = 'PicChat', title = title, content = content, store = false })
        end
    end
end

local function latestStory(username)
    local since = m.sv.Now() - STORY_TTL
    local latest

    for _, row in pairs(stories:All()) do
        if row.username == username and (row.timestamp or 0) >= since and (not latest or row.id > latest.id) then
            latest = row
        end
    end

    return latest
end

local function locationFor(account, viewer)
    local settings = account.settings or {}

    if not settings.showLocation or not areFriends(account.username, viewer) then
        return nil
    end

    return account.location
end

local function accountData(account)
    local story = latestStory(account.username)

    return {
        name = account.name,
        username = account.username,
        avatar = account.avatar,
        points = account.points or 0,
        phoneNumber = account.phone_number,
        settings = account.settings or {},
        story = story and story.link or nil,
    }
end

local function lastInteraction(a, b)
    local latest

    for _, row in pairs(posts:All()) do
        if ((row.sender == a and row.receiver == b) or (row.sender == b and row.receiver == a)) and (not latest or row.id > latest.id) then
            latest = row
        end
    end

    if not latest then
        return nil
    end

    local kind = latest.post_type == 'chat' and 'chat' or (latest.is_video and 'video' or 'image')

    return { type = kind, opened = latest.opened == true, sender = latest.sender, timestamp = latest.sent_at }
end

local function friendRow(row, myName)
    local otherName = row.username == myName and row.friend or row.username
    local other = accountOf(otherName)

    if not other then
        return nil
    end

    local story = latestStory(other.username)
    local accepted = row.status == 'accepted'

    return {
        name = (row.nicknames or {})[myName] or other.name,
        username = row.username,
        friend = row.friend,
        friendUsername = other.username,
        avatar = other.avatar,
        points = other.points or 0,
        friendPoints = row.points or 0,
        streaks = 0,
        status = row.status,
        bestFriend = (row.best or {})[myName] == true,
        location = accepted and locationFor(other, myName) or nil,
        lastSeen = accepted and other.last_seen or nil,
        lastInteraction = accepted and lastInteraction(myName, other.username) or nil,
        story = accepted and story and story.link or nil,
        seenStory = story ~= nil and (story.viewers or {})[myName] ~= nil,
    }
end

local function session(account)
    local list = {}
    local unread = 0

    for _, row in ipairs(friends:Filter(function(r) return r.username == account.username or r.friend == account.username end)) do
        local entry = friendRow(row, account.username)

        if entry then
            list[#list + 1] = entry

            local last = entry.lastInteraction

            if last and not last.opened and last.sender ~= account.username then
                unread = unread + 1
            end
        end
    end

    return { account = accountData(account), friends = list, notificationCount = unread }
end

m.cb.Register('picchat:getLoggedIn', function(_, number)
    local account = me(number)

    return account and session(account) or false
end, { default = false })

m.cb.Register('picchat:createAccount', function(source, number, data)
    data = type(data) == 'table' and data or {}

    local username = type(data.username) == 'string' and data.username:lower() or nil
    local name = m.sv.Str(data.name, 20)
    local pattern = CFG.UsernameFilter and CFG.UsernameFilter.LuaPattern or '^[%w]+$'

    if not username or #username < 3 or #username > 20 or not username:match(pattern)
        or m.sv.IsBlacklisted(source, username .. ' ' .. (name or ''), 'PicChat') then
        return { success = false, error = 'invalid_username' }
    end

    if not name or #name < 2 or type(data.password) ~= 'string' or #data.password < 3 then
        return { success = false, error = 'invalid_password' }
    end

    if accountOf(username) then
        return { success = false, error = 'username_taken' }
    end

    accounts:Insert({
        username = username,
        name = name,
        password = GetPasswordHash(data.password),
        phone_number = number,
        points = 0,
        settings = { showContact = true, showLocation = false, liveUpdateLocation = false },
    })

    m.sv.SetLogin(number, APP, username)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('picchat:login', function(_, number, username, password)
    local account = accountOf(username)

    if not account or type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return { error = 'invalid_credentials' }
    end

    m.sv.SetLogin(number, APP, account.username)

    return session(account)
end, { default = { error = 'error' } })

m.cb.Register('picchat:logout', function(_, number)
    m.sv.SetLogin(number, APP, nil)

    return true
end, { default = false })

m.cb.Register('picchat:saveSettings', function(_, number, settings)
    local account = me(number)

    if not account or type(settings) ~= 'table' then
        return false
    end

    local wasShown = (account.settings or {}).showLocation

    account.settings = {
        showContact = settings.showContact == true,
        showLocation = settings.showLocation == true,
        liveUpdateLocation = settings.showLocation == true and settings.liveUpdateLocation == true,
    }

    accounts:Save(account)

    if wasShown and not account.settings.showLocation then
        for _, row in ipairs(friends:Filter(function(r) return r.status == 'accepted' and (r.username == account.username or r.friend == account.username) end)) do
            emitToUser(row.username == account.username and row.friend or row.username, 'removeLocation', account.username)
        end
    end

    return true
end, { default = false })

m.cb.Register('picchat:setName', function(source, number, name)
    local account = me(number)
    name = m.sv.Str(name, 20)

    if not account or not name or #name < 3 or m.sv.IsBlacklisted(source, name, 'PicChat') then
        return false
    end

    account.name = name
    accounts:Save(account)

    return true
end, { default = false })

m.cb.Register('picchat:setAvatar', function(_, number, url)
    local account = me(number)
    url = m.sv.Str(url, 500)

    if not account or not url or not m.media.IsMediaLinkAllowed(url) then
        return false
    end

    account.avatar = url
    accounts:Save(account)

    return true
end, { default = false })

m.cb.Register('picchat:changePassword', function(_, number, oldPassword, newPassword)
    local account = me(number)

    if not account or not (CFG.PicChat or {}).ChangePassword
        or type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password)
        or type(newPassword) ~= 'string' or #newPassword < 3 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)
    m.sv.LogoutEverywhere(APP, account.username, number, 'picchat')
    emitToUser(account.username, 'passwordChanged', number)

    return true
end, { default = false })

m.cb.Register('picchat:deleteAccount', function(_, number, password)
    local account = me(number)

    if not account or not (CFG.PicChat or {}).DeleteAccount
        or type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return false
    end

    local username = account.username

    for _, row in ipairs(friends:Filter(function(r) return r.username == username or r.friend == username end)) do
        emitToUser(row.username == username and row.friend or row.username, 'removeFriend', username)
        friends:Delete(row.id)
    end

    posts:DeleteWhere(function(r) return r.sender == username or r.receiver == username end)
    stories:DeleteWhere(function(r) return r.username == username end)
    accounts:Delete(account.id)

    emitToUser(username, 'accountDeleted')
    m.sv.LogoutEverywhere(APP, username, nil, 'picchat')

    return true
end, { default = false })

local function userResult(account, viewer)
    local row = friendshipOf(viewer, account.username)

    return {
        name = account.name,
        username = account.username,
        avatar = account.avatar,
        points = account.points or 0,
        friend = row and (row.username == account.username and row.friend or row.username) or nil,
        status = row and row.status or nil,
    }
end

m.cb.Register('picchat:searchUsers', function(_, number, search, page)
    local account = me(number)
    search = type(search) == 'string' and search:lower() or ''

    if not account or #search < 3 then
        return {}
    end

    local rows = accounts:Filter(function(r)
        return r.username ~= account.username
            and (r.username:find(search, 1, true) ~= nil or (r.name or ''):lower():find(search, 1, true) ~= nil)
    end)

    table.sort(rows, function(a, b) return a.username < b.username end)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 50)) do
        list[#list + 1] = userResult(row, account.username)
    end

    return list
end, { default = {} })

m.cb.Register('picchat:getContacts', function(_, number)
    local account = me(number)

    if not account then
        return {}
    end

    local numbers = {}

    for _, contact in pairs(m.Store('contacts'):All()) do
        if contact.phone_number == number and contact.number then
            numbers[contact.number] = contact
        end
    end

    local list = {}

    for _, row in pairs(accounts:All()) do
        local contact = numbers[row.phone_number]

        if contact and row.username ~= account.username and (row.settings or {}).showContact ~= false
            and not friendshipOf(account.username, row.username) then
            local entry = userResult(row, account.username)
            entry.contactName = contact.firstname or contact.name
            list[#list + 1] = entry
        end
    end

    return list
end, { default = {} })

m.cb.Register('picchat:addFriend', function(_, number, username)
    local account = me(number)
    local target = accountOf(username)

    if not account or not target or target.username == account.username or friendshipOf(account.username, target.username) then
        return false
    end

    friends:Insert({ username = account.username, friend = target.username, status = 'pending', nicknames = {}, best = {} })

    emitToUser(target.username, 'newFriendRequest', {
        name = account.name,
        username = account.username,
        friend = target.username,
        avatar = account.avatar,
        points = account.points or 0,
    })

    notifyUser(target.username, 'PicChat', account.name)

    return true
end, { default = false })

m.cb.Register('picchat:acceptFriend', function(_, number, username)
    local account = me(number)
    local requester = accountOf(username)
    local row = account and requester and friendshipOf(account.username, requester.username)

    if not row or row.status ~= 'pending' or row.friend ~= account.username then
        return false
    end

    row.status = 'accepted'
    friends:Save(row)

    local myStory = latestStory(account.username)

    emitToUser(requester.username, 'acceptFriend', {
        username = account.username,
        location = locationFor(account, requester.username),
        lastSeen = account.last_seen,
        story = myStory and myStory.link or nil,
    })

    local story = latestStory(requester.username)

    return {
        location = locationFor(requester, account.username),
        lastSeen = requester.last_seen,
        story = story and story.link or nil,
    }
end, { default = false })

m.cb.Register('picchat:removeFriend', function(_, number, username)
    local account = me(number)
    local row = account and type(username) == 'string' and friendshipOf(account.username, username:lower())

    if not row then
        return false
    end

    local other = row.username == account.username and row.friend or row.username

    friends:Delete(row.id)
    emitToUser(other, 'removeFriend', account.username)

    return true
end, { default = false })

m.cb.Register('picchat:setFriendNickname', function(_, number, username, name)
    local account = me(number)
    local row = account and type(username) == 'string' and friendshipOf(account.username, username:lower())

    if not row then
        return false
    end

    row.nicknames = type(row.nicknames) == 'table' and row.nicknames or {}
    row.nicknames[account.username] = m.sv.Str(name, 20)
    friends:Save(row)

    return true
end, { default = false })

m.cb.Register('picchat:toggleBestFriend', function(_, number, username, toggle)
    local account = me(number)
    local row = account and type(username) == 'string' and friendshipOf(account.username, username:lower())

    if not row then
        return false
    end

    row.best = type(row.best) == 'table' and row.best or {}
    row.best[account.username] = toggle == true or nil
    friends:Save(row)

    return true
end, { default = false })

local function postRow(row)
    return {
        id = row.id,
        sender = row.sender,
        post_type = row.post_type,
        link = row.link,
        metadata = row.metadata,
        isVideo = row.is_video == true,
        opened = row.opened == true,
        saved = row.saved == true,
        sent_at = row.sent_at,
    }
end

m.cb.Register('picchat:sendPost', function(_, number, usernames, link, isVideo, metadata)
    local account = me(number)
    link = m.sv.Str(link, 500)

    if not account or type(usernames) ~= 'table' or not link or not m.media.IsMediaLinkAllowed(link) then
        return false
    end

    metadata = type(metadata) == 'string' and #metadata < 4000 and metadata or nil

    local sent = false

    for _, username in ipairs(usernames) do
        username = type(username) == 'string' and username:lower() or nil

        if username == account.username then
            local story = stories:Insert({ username = account.username, link = link, metadata = metadata, viewers = {}, timestamp = m.sv.Now() })

            for _, row in ipairs(friends:Filter(function(r) return r.status == 'accepted' and (r.username == account.username or r.friend == account.username) end)) do
                emitToUser(row.username == account.username and row.friend or row.username, 'newStory', account.username, story.id, link)
            end

            sent = true
        elseif username and areFriends(account.username, username) then
            local row = posts:Insert({
                sender = account.username,
                receiver = username,
                post_type = 'media',
                link = link,
                is_video = isVideo == true,
                metadata = metadata,
                opened = false,
                saved = false,
                sent_at = m.sv.Now(),
            })

            local friendship = friendshipOf(account.username, username)
            friendship.points = (friendship.points or 0) + 1
            friends:Save(friendship)

            emitToUser(username, 'newPost', postRow(row))
            notifyUser(username, account.name, isVideo and '🎥' or '📷')
            sent = true
        end
    end

    if sent then
        account.points = (account.points or 0) + 1
        accounts:Save(account)
    end

    return sent
end, { default = false })

m.cb.Register('picchat:getPosts', function(_, number, username)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username then
        return {}
    end

    local rows = posts:Filter(function(r)
        return r.post_type == 'media' and r.sender == username and r.receiver == account.username and not r.opened
    end)

    table.sort(rows, function(a, b) return a.id < b.id end)

    local list = {}

    for _, row in ipairs(rows) do
        list[#list + 1] = postRow(row)
    end

    return list
end, { default = {} })

m.cb.Register('picchat:markPostsAsOpened', function(_, number, ids, username)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username or type(ids) ~= 'table' then
        return false
    end

    local opened = {}

    for _, id in ipairs(ids) do
        local row = posts:Get(tonumber(id))

        if row and row.receiver == account.username and row.sender == username and not row.opened then
            row.opened = true
            posts:Save(row)
            opened[#opened + 1] = row.id
        end
    end

    if #opened > 0 then
        emitToUser(username, 'postsOpened', opened)
        emitToUser(username, 'openedLastPost', account.username)
    end

    return true
end, { default = false })

m.cb.Register('picchat:toggleSavePost', function(_, number, state, id, username)
    local account = me(number)
    local row = posts:Get(tonumber(id))

    if not account or not row or (row.sender ~= account.username and row.receiver ~= account.username) then
        return false
    end

    row.saved = state == true
    posts:Save(row)

    local other = row.sender == account.username and row.receiver or row.sender
    emitToUser(other, 'toggleSavePost', row.id, row.saved)

    return true
end, { default = false })

m.cb.Register('picchat:sendMessage', function(source, number, username, content, attachments)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username or not areFriends(account.username, username) then
        return false
    end

    local metadata

    if type(attachments) == 'string' and attachments ~= '' then
        local ok, list = pcall(json.decode, attachments)
        local kept = {}

        for _, link in ipairs(ok and type(list) == 'table' and list or {}) do
            if type(link) == 'string' and #kept < 6 and m.media.IsMediaLinkAllowed(link) then
                kept[#kept + 1] = link
            end
        end

        if #kept == 0 then
            return false
        end

        metadata = ATTACHMENTS .. json.encode(kept)
    else
        content = m.sv.Str(content, 1000)

        if not content or content == '' or m.sv.IsBlacklisted(source, content, 'PicChat') then
            return false
        end

        metadata = content
    end

    local chatting = inChat[username] and inChat[username][account.username]

    local row = posts:Insert({
        sender = account.username,
        receiver = username,
        post_type = 'chat',
        metadata = metadata,
        opened = chatting == true,
        saved = false,
        sent_at = m.sv.Now(),
    })

    local message = { id = row.id, sender = account.username, opened = row.opened, timestamp = row.sent_at }

    if metadata:sub(1, #ATTACHMENTS) == ATTACHMENTS then
        message.attachments = json.decode(metadata:sub(#ATTACHMENTS + 1))
    else
        message.content = metadata
    end

    emitToUser(username, 'newMessage', message)

    if not chatting then
        notifyUser(username, account.name, message.content or '📷')
    end

    return row.id
end, { default = false })

m.cb.Register('picchat:getMessages', function(_, number, username, lastId)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username then
        return {}
    end

    local rows = posts:Filter(function(r)
        return (r.sender == account.username and r.receiver == username) or (r.sender == username and r.receiver == account.username)
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.After(rows, lastId, 50)) do
        list[#list + 1] = postRow(row)
    end

    return list
end, { default = {} })

m.cb.Register('picchat:getSavedPosts', function(_, number, username, lastId)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username then
        return {}
    end

    local rows = posts:Filter(function(r)
        return r.saved and ((r.sender == account.username and r.receiver == username) or (r.sender == username and r.receiver == account.username))
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.After(rows, lastId, 50)) do
        list[#list + 1] = postRow(row)
    end

    return list
end, { default = {} })

local function pushStatus(username, friendName, event, state)
    emitToUser(friendName, event, username, state == true)
end

m.cb.Register('picchat:toggleTyping', function(_, number, username, state)
    local account = me(number)

    if account and type(username) == 'string' and areFriends(account.username, username:lower()) then
        pushStatus(account.username, username:lower(), 'toggleTyping', state)
    end

    return true
end, { default = true })

m.cb.Register('picchat:toggleInChat', function(_, number, username, state)
    local account = me(number)

    if not account or type(username) ~= 'string' then
        return true
    end

    username = username:lower()
    inChat[account.username] = inChat[account.username] or {}
    inChat[account.username][username] = state == true or nil

    if areFriends(account.username, username) then
        pushStatus(account.username, username, 'toggleInChat', state)
    end

    return true
end, { default = true })

m.cb.Register('picchat:getChatStatus', function(_, number, username)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    return { inChat = account ~= nil and username ~= nil and inChat[username] ~= nil and inChat[username][account.username] == true }
end, { default = { inChat = false } })

m.cb.Register('picchat:getStories', function(_, number, username)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username or (username ~= account.username and not areFriends(account.username, username)) then
        return {}
    end

    local since = m.sv.Now() - STORY_TTL
    local rows = stories:Filter(function(r) return r.username == username and (r.timestamp or 0) >= since end)

    table.sort(rows, function(a, b) return a.id < b.id end)

    local list = {}

    for _, row in ipairs(rows) do
        list[#list + 1] = {
            id = row.id,
            link = row.link,
            metadata = row.metadata,
            timestamp = row.timestamp,
            seen = (row.viewers or {})[account.username] ~= nil,
            viewed = (row.viewers or {})[account.username] ~= nil,
        }
    end

    return list
end, { default = {} })

m.cb.Register('picchat:markStoriesAsViewed', function(_, number, ids)
    local account = me(number)

    if not account or type(ids) ~= 'table' then
        return false
    end

    for _, id in ipairs(ids) do
        local row = stories:Get(tonumber(id))

        if row and row.username ~= account.username then
            row.viewers = type(row.viewers) == 'table' and row.viewers or {}

            if not row.viewers[account.username] then
                row.viewers[account.username] = m.sv.Now()
                stories:Save(row)
            end
        end
    end

    return true
end, { default = false })

m.cb.Register('picchat:removeStory', function(_, number, id)
    local account = me(number)
    local row = stories:Get(tonumber(id))

    if not account or not row or row.username ~= account.username then
        return false
    end

    stories:Delete(row.id)

    return true
end, { default = false })

m.cb.Register('picchat:getStoryViewers', function(_, number, id)
    local account = me(number)
    local row = stories:Get(tonumber(id))

    if not account or not row or row.username ~= account.username then
        return {}
    end

    local list = {}

    for username in pairs(row.viewers or {}) do
        local viewer = accountOf(username)

        if viewer then
            list[#list + 1] = { name = viewer.name, username = viewer.username, avatar = viewer.avatar }
        end
    end

    return list
end, { default = {} })

m:OnNet('phone:picchat:openedApp', function(source)
    appOpen[source] = true
end)

m:OnNet('phone:picchat:closedApp', function(source)
    appOpen[source] = nil

    local number = m.GetEquippedNumber(source)
    local account = number and me(number)

    if account then
        inChat[account.username] = nil
    end
end)

AddEventHandler('playerDropped', function()
    appOpen[source] = nil
end)

local LIVE_LOCATION <const> = (CFG.PicChat or {}).LiveLocation or {}
local LOCATION_INTERVAL <const> = math.max(5000, tonumber(LIVE_LOCATION.Interval) or 60000)

CreateThread(function()
    while true do
        Wait(LOCATION_INTERVAL)

        local batches = {}

        for _, playerId in ipairs(LIVE_LOCATION.Enabled ~= false and GetPlayers() or {}) do
            local source = tonumber(playerId)
            local number = m.GetEquippedNumber(source)
            local account = number and me(number)
            local settings = account and account.settings or {}

            if account and settings.showLocation and (appOpen[source] or settings.liveUpdateLocation) then
                local coords = GetEntityCoords(GetPlayerPed(source))

                account.location = { x = coords.x, y = coords.y }
                account.last_seen = m.sv.Now()
                accounts:Save(account)

                for _, row in ipairs(friends:Filter(function(r) return r.status == 'accepted' and (r.username == account.username or r.friend == account.username) end)) do
                    local other = row.username == account.username and row.friend or row.username
                    batches[other] = batches[other] or {}
                    batches[other][#batches[other] + 1] = { account.username, account.location }
                end
            end
        end

        for username, batch in pairs(batches) do
            emitToUser(username, 'updateLocations', batch)
        end

        local limit = m.sv.Now() - STORY_TTL

        stories:DeleteWhere(function(row)
            return (row.timestamp or 0) < limit
        end)
    end
end)
