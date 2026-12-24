--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local ATTACHMENTS <const> = '<!ATTACHMENTS!>:'

local appOpen = false
local inCamera = false
local followCoords = false

local function formatLocation(location)
    if type(location) ~= 'table' or not location.x or not location.y then
        return nil
    end

    local found, groundZ = GetGroundZFor_3dCoord(location.x, location.y, 1000.0, false)
    local z = found and groundZ or 100.0
    local street = GetStreetNameAtCoord(location.x, location.y, z)
    local zone = GetNameOfZone(location.x, location.y, z)

    return {
        x = location.x,
        y = location.y,
        street = street and GetStreetNameFromHashKey(street) or nil,
        zone = zone and GetLabelText(zone) or nil,
    }
end

local function decode(metadata)
    return type(metadata) == 'string' and json.decode(metadata) or metadata
end

local function getMediaMetadata()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local altitude = math.floor(coords.z + 0.5)
    local street = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local zone = GetNameOfZone(coords.x, coords.y, coords.z)
    local data = {
        street = street and GetStreetNameFromHashKey(street) or nil,
        zone = zone and GetLabelText(zone) or nil,
        altitude = { meters = altitude, feet = math.floor(altitude * 3.2808399 + 0.5) },
    }

    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        local speed = GetEntitySpeed(vehicle)
        if speed > 1 then
            data.speed = { kph = math.floor(speed * 3.6 + 0.5), mph = math.floor(speed * 2.236936 + 0.5) }
        end
    end

    return data
end

local function updateAvatar()
    for handle = 1, 32 do
        if IsPedheadshotValid(handle) then
            UnregisterPedheadshot(handle)
        end
    end

    local handle = RegisterPedheadshot(PlayerPedId())
    local deadline = GetGameTimer() + 5000

    while not (IsPedheadshotReady(handle) and IsPedheadshotValid(handle)) do
        if GetGameTimer() >= deadline then
            return
        end
        Wait(0)
    end

    local txd = GetPedheadshotTxdString(handle)
    m.UI.Send('picchat:uploadAvatar', ('https://nui-img/%s/%s'):format(txd, txd))
end

local function followLoop()
    while followCoords do
        if appOpen and m.phoneState.open then
            local coords = GetEntityCoords(PlayerPedId())
            m.UI.Send('picchat:updateCoords', { x = coords.x, y = coords.y })
        end
        Wait(100)
    end
end

local function stopCamera()
    m.impl.DisableWalkableCam()
    m.impl.ToggleFlashlight(false)
end

local function shapeMessages(rows)
    for i, row in ipairs(rows) do
        local content, attachments = nil, nil

        if row.post_type == 'chat' then
            content = row.metadata or ''
            if content:sub(1, #ATTACHMENTS) == ATTACHMENTS then
                attachments = json.decode(content:sub(#ATTACHMENTS + 1))
                content = nil
            end
        end

        rows[i] = {
            id = row.id,
            sender = row.sender,
            type = row.post_type,
            content = content,
            attachment = row.link,
            attachments = attachments,
            metadata = row.post_type == 'media' and decode(row.metadata) or nil,
            opened = row.opened,
            saved = row.saved,
            timestamp = row.sent_at,
        }
    end

    return rows
end

local function shapeSaved(rows)
    local items = {}

    for _, row in ipairs(rows) do
        local metadata = row.metadata
        if row.post_type == 'chat' and type(metadata) == 'string' and metadata:sub(1, #ATTACHMENTS) == ATTACHMENTS then
            for _, link in ipairs(json.decode(metadata:sub(#ATTACHMENTS + 1)) or {}) do
                items[#items + 1] = { sender = row.sender, link = link }
            end
        elseif row.post_type == 'media' then
            items[#items + 1] = { id = row.id, sender = row.sender, link = row.link, metadata = decode(metadata) }
        end
    end

    return items
end

local function forward(name, ...)
    local fields <const> = { ... }

    return function(data, cb)
        local args = {}
        for i, field in ipairs(fields) do
            args[i] = data[field]
        end

        m.TriggerCallback('picchat:' .. name, cb, table.unpack(args, 1, #fields))
    end
end

local actions <const> = {
    open = function(_, cb)
        appOpen = true
        m:EmitServer('phone:picchat:openedApp')
        cb('ok')
    end,

    close = function(_, cb)
        m:EmitServer('phone:picchat:closedApp')
        stopCamera()
        appOpen, inCamera, followCoords = false, false, false
        cb('ok')
    end,

    getConfig = function(_, cb)
        local cfg = m:CFG().PicChat
        cb({ deleteAccount = cfg.DeleteAccount, changePassword = cfg.ChangePassword, debug = m:CFG().Debug, units = cfg.Units })
    end,

    toggleUpdateCoords = function(data, cb)
        cb('ok')

        local toggle = data.toggle == true
        if followCoords == toggle then
            return
        end

        followCoords = toggle
        if toggle then
            CreateThread(followLoop)
        end
    end,

    getLoggedIn = function(_, cb)
        local result = m.AwaitCallback('picchat:getLoggedIn')
        if result then
            for _, friend in ipairs(result.friends or {}) do
                friend.location = formatLocation(friend.location)
            end
        end

        cb(result or false)
    end,

    createAccount = forward('createAccount', 'data'),

    login = function(data, cb)
        local credentials = type(data.data) == 'table' and data.data or {}
        local result = m.AwaitCallback('picchat:login', credentials.username, credentials.password)
        if type(result) == 'table' then
            for _, friend in ipairs(result.friends or {}) do
                friend.location = formatLocation(friend.location)
            end
        end

        cb(result)
    end,

    logout = forward('logout'),
    saveSettings = forward('saveSettings', 'settings'),
    setName = forward('setName', 'name'),
    setAvatar = forward('setAvatar', 'url'),
    changePassword = forward('changePassword', 'oldPassword', 'newPassword'),
    deleteAccount = forward('deleteAccount', 'password'),

    updateAvatar = function(_, cb)
        cb('ok')
        updateAvatar()
    end,

    toggleCameraView = function(data, cb)
        inCamera = data.toggle == true

        if inCamera then
            m.impl.EnableWalkableCam()
        else
            stopCamera()
        end

        cb('ok')
    end,

    flipCamera = function(_, cb)
        if inCamera then
            m.impl.ToggleSelfieCam(not m.impl.IsSelfieCam())
        end

        cb('ok')
    end,

    toggleFlash = function(data, cb)
        if not inCamera then
            return cb(false)
        end

        m.impl.ToggleFlashlight(data.toggle == true)
        cb('ok')
    end,

    getMediaMetadata = function(_, cb)
        cb(getMediaMetadata())
    end,

    searchUsers = forward('searchUsers', 'search', 'page'),
    getContacts = forward('getContacts'),
    addFriend = forward('addFriend', 'username'),

    acceptFriend = function(data, cb)
        local result = m.AwaitCallback('picchat:acceptFriend', data.username)
        if type(result) == 'table' then
            result.location = formatLocation(result.location)
        end

        cb(result)
    end,

    removeFriend = forward('removeFriend', 'username'),
    setFriendNickname = forward('setFriendNickname', 'username', 'name'),
    toggleBestFriend = forward('toggleBestFriend', 'username', 'toggle'),

    getPosts = function(data, cb)
        local rows = m.AwaitCallback('picchat:getPosts', data.username) or {}
        for _, row in ipairs(rows) do
            row.metadata = decode(row.metadata)
            row.timestamp = row.sent_at
            row.sent_at = nil
        end

        cb(rows)
    end,

    sendPost = function(data, cb)
        local post = type(data.data) == 'table' and data.data or {}
        local metadata = post.metadata ~= nil and json.encode(post.metadata) or nil

        m.TriggerCallback('picchat:sendPost', cb, post.usernames, post.link, post.isVideo == true, metadata)
    end,

    viewedPosts = forward('markPostsAsOpened', 'posts', 'username'),
    toggleSave = forward('toggleSavePost', 'state', 'id', 'username'),
    toggleTyping = forward('toggleTyping', 'username', 'state'),
    toggleInChat = forward('toggleInChat', 'username', 'state'),
    getChatStatus = forward('getChatStatus', 'username'),

    sendMessage = function(data, cb)
        local attachments = data.attachments ~= nil and json.encode(data.attachments) or nil

        m.TriggerCallback('picchat:sendMessage', cb, data.username, data.content, attachments)
    end,

    getMessages = function(data, cb)
        cb(shapeMessages(m.AwaitCallback('picchat:getMessages', data.username, data.lastId) or {}))
    end,

    getSavedPosts = function(data, cb)
        cb(shapeSaved(m.AwaitCallback('picchat:getSavedPosts', data.username, data.lastId) or {}))
    end,

    getStories = forward('getStories', 'username'),
    viewedStories = forward('markStoriesAsViewed', 'stories', 'username'),
    removeStory = forward('removeStory', 'id'),
    getStoryViewers = forward('getStoryViewers', 'id'),
}

m.UI.On('PicChat', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local handler <const> = actions[data.action]
    if handler then
        handler(data, cb)
    end
end)

m:On('phoneToggled', function(open)
    if not appOpen then
        return
    end

    if not open then
        stopCamera()
    elseif inCamera then
        m.impl.EnableWalkableCam()
    end
end)

local function relay(event, push, shape)
    m:OnNet('phone:picchat:' .. event, function(...)
        m.UI.Send('picchat:' .. push, shape and shape(...) or (...))
    end)
end

relay('removeFriend', 'removeFriend')
relay('newFriendRequest', 'newFriendRequest')
relay('postsOpened', 'viewedPosts')
relay('openedLastPost', 'openedLastPost')
relay('newMessage', 'newMessage')
relay('accountDeleted', 'accountDeleted')
relay('removeLocation', 'removeLocation')

relay('acceptFriend', 'acceptFriend', function(friend)
    friend.location = formatLocation(friend.location)
    return friend
end)

relay('toggleSavePost', 'toggleSave', function(id, state)
    return { id = id, state = state }
end)

relay('newPost', 'newPost', function(post)
    post.metadata = decode(post.metadata)
    return post
end)

relay('newStory', 'newStory', function(username, id, link)
    return { username = username, id = id, link = link }
end)

relay('toggleTyping', 'toggleTyping', function(username, toggle)
    return { username = username, toggle = toggle }
end)

relay('toggleInChat', 'toggleInChat', function(username, toggle)
    return { username = username, toggle = toggle }
end)

relay('updateLocation', 'updateLocation', function(username, location)
    return { username = username, location = formatLocation(location) }
end)

relay('updateLocations', 'updateLocations', function(batch)
    local list = {}
    for i, entry in ipairs(batch or {}) do
        list[i] = { username = entry[1], location = formatLocation(entry[2]) }
    end
    return list
end)

m:OnNet('phone:picchat:passwordChanged', function(number)
    if number ~= m.impl.GetEquippedPhoneNumber() then
        m.UI.Send('picchat:logout')
    end
end)

m:OnStop(function()
    if appOpen then
        stopCamera()
    end
end)
