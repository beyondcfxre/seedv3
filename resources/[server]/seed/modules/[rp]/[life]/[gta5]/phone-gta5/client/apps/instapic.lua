--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local throttled <const> = {
    sendLiveMessage = true,
    logIn = true,
    toggleFollow = true,
    toggleLike = true,
    postComment = true,
    sendMessage = true,
}

local userLists <const> = { getFollowers = 'followers', getFollowing = 'following', getLikes = 'likes' }

local live = false

local watching

local watchingSources = {}

local function liveVolume()
    local settings <const> = m.phoneState and m.phoneState.settings
    local volume <const> = settings and settings.sound and settings.sound.volume

    return (tonumber(volume) or 0.5) + 0.0
end

local function listen(source)
    if source ~= GetPlayerServerId(PlayerId()) then
        MumbleSetVolumeOverrideByServerId(source, liveVolume())
    end
end

local function stopListening()
    for _, source in ipairs(watchingSources) do
        MumbleSetVolumeOverrideByServerId(source, -1.0)
    end

    watching = nil
    watchingSources = {}
end

function m.impl.IsLive()
    return live
end

function m.impl.IsWatchingLive()
    return watching
end

function m.impl.GetWatchingSources()
    return watchingSources
end

function m.impl.EndLive()
    if not live then
        return
    end

    live = false
    m.impl.DisableWalkableCam()
    m.AwaitCallback('instagram:endLive')
end

local function decodeAttachments(rows)
    rows = rows or {}

    for _, row in ipairs(rows) do
        row.attachments = m.util.decodeMaybe(row.attachments)
    end

    return rows
end

local function forward(name, ...)
    local fields <const> = { ... }

    return function(data, cb)
        local args = {}
        for i, field in ipairs(fields) do
            args[i] = data[field]
        end

        m.TriggerCallback('instagram:' .. name, cb, table.unpack(args, 1, #fields))
    end
end

local actions <const> = {
    getLives = forward('getLives'),
    getLiveViewers = forward('getLiveViewers', 'username'),

    goLive = function(_, cb)
        cb(m.AwaitCallback('instagram:canGoLive') == true)
    end,

    setLive = function(data, cb)
        if not m.AwaitCallback('instagram:startLive', data.id) then
            return cb(false)
        end

        live = true
        m.impl.EnableWalkableCam()
        cb(true)
    end,

    endLive = function(_, cb)
        m.impl.EndLive()
        cb(true)
    end,

    viewLive = function(data, cb)
        local info <const> = m.AwaitCallback('instagram:viewLive', data.username)
        if not info then
            return cb(false)
        end

        stopListening()
        watching = data.username
        watchingSources = { info.host }

        for _, source in ipairs(info.sources or {}) do
            watchingSources[#watchingSources + 1] = source
        end

        for _, source in ipairs(watchingSources) do
            listen(source)
        end

        cb(info.viewers)
    end,

    stopViewing = function(data, cb)
        m.AwaitCallback('instagram:stopViewing', data.username)
        stopListening()
        cb('ok')
    end,

    sendLiveMessage = function(data)
        m:EmitServer('phone:instagram:sendLiveMessage', data.data)
    end,

    addCall = function(data)
        m:EmitServer('phone:instagram:addCall', data.id)
    end,

    inviteLive = function(data)
        m:EmitServer('phone:instagram:inviteLive', data.username)
    end,

    removeLive = function(data)
        m:EmitServer('phone:instagram:removeLive', data.username)
    end,

    joinLive = function(data, cb)
        local joined <const> = m.AwaitCallback('instagram:joinLive', data.username, data.streamId)
        cb(joined)

        if joined then
            live = true
            m.impl.EnableWalkableCam()
        end
    end,

    addToStory = function(data, cb)
        if not m.AwaitCallback('instagram:canCreateStory') then
            return cb(false)
        end

        m.TriggerCallback('instagram:addToStory', cb, data.media, data.metadata)
    end,

    removeFromStory = forward('removeFromStory', 'id'),
    getStories = forward('getStories'),
    getStory = forward('getStory', 'username'),
    getViewers = forward('getViewers', 'id', 'page'),
    viewedStory = forward('viewedStory', 'id'),

    flipCamera = function()
        m.impl.ToggleSelfieCam(not m.impl.IsSelfieCam())
    end,

    createAccount = forward('createAccount', 'name', 'username', 'password'),
    changePassword = forward('changePassword', 'oldPassword', 'newPassword'),
    deleteAccount = forward('deleteAccount', 'password'),
    logIn = forward('logIn', 'username', 'password'),
    signOut = forward('signOut'),
    isLoggedIn = forward('isLoggedIn'),
    getProfile = forward('getProfile', 'username'),

    newPost = function(data, cb)
        local post <const> = data.data or {}
        m.TriggerCallback('instagram:createPost', cb, post.images, post.caption, post.location)
    end,

    deletePost = forward('deletePost', 'id'),
    getPosts = forward('getPosts', 'filters', 'page'),
    getPost = forward('getPost', 'id'),
    updateProfile = forward('updateProfile', 'data'),

    toggleFollow = function(data, cb)
        local follow <const> = data.data or {}
        m.TriggerCallback('instagram:toggleFollow', cb, follow.username, follow.following)
    end,

    toggleLike = function(data, cb)
        local like <const> = data.data or {}
        m.TriggerCallback('instagram:toggleLike', cb, like.postId, like.toggle, like.isComment)
    end,

    getComments = function(data, cb)
        local rows <const> = m.AwaitCallback('instagram:getComments', data.postId, data.page or 0) or {}
        local comments = {}

        for i, row in ipairs(rows) do
            comments[i] = {
                user = { username = row.username, avatar = row.profile_image, verified = row.verified },
                comment = { content = row.comment, timestamp = row.timestamp, likes = row.like_count, liked = row.liked, id = row.id },
            }
        end

        cb(comments)
    end,

    postComment = function(data, cb)
        local comment <const> = data.data or {}
        m.TriggerCallback('instagram:postComment', cb, comment.postId, comment.comment)
    end,

    getNotifications = function(data, cb)
        m.TriggerCallback('instagram:getNotifications', cb, data.page or 0)
    end,

    getFollowRequests = function(data, cb)
        m.TriggerCallback('instagram:getFollowRequests', cb, data.page or 0)
    end,

    handleFollowRequest = forward('handleFollowRequest', 'username', 'accept'),

    getRecentMessages = function(data, cb)
        cb(decodeAttachments(m.AwaitCallback('instagram:getRecentMessages', data.page)))
    end,

    getMessages = function(data, cb)
        cb(decodeAttachments(m.AwaitCallback('instagram:getMessages', data.username, data.page)))
    end,

    sendMessage = forward('sendMessage', 'username', 'message'),
    search = forward('search', 'query', 'page'),
}

m.UI.On('Instagram', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action <const> = data.action

    if throttled[action] and not m.impl.CanInteract() then
        return cb(false)
    end

    local kind <const> = userLists[action]
    if kind then
        return m.TriggerCallback('instagram:getData', cb, kind, data.data)
    end

    local handler <const> = actions[action]
    if handler then
        handler(data, cb)
    end
end)

m:OnNet('phone:instagram:addLiveMessage', function(message)
    m.UI.Send('instagram:addMessage', message)
end)

m:OnNet('phone:instagram:updateLives', function(lives)
    m.UI.Send('instagram:updateLives', lives)
end)

m:OnNet('phone:instagram:endLive', function(username)
    if username == watching then
        stopListening()
    end

    m.UI.Send('instagram:liveEnded', username)
end)

m:OnNet('phone:instagram:joinedLive', function(guest)
    m.UI.Send('instagram:joinedLive', guest)

    if watching and guest.source ~= GetPlayerServerId(PlayerId()) then
        watchingSources[#watchingSources + 1] = guest.source
        listen(guest.source)
    end
end)

m:On('settingsUpdated', function()
    for _, source in ipairs(watchingSources) do
        listen(source)
    end
end)

m:OnNet('phone:instagram:leftLive', function(host, guest, guestSource)
    m.UI.Send('instagram:leftLive', { host = host, participant = guest })

    if guestSource == GetPlayerServerId(PlayerId()) then
        return
    end

    for i, source in ipairs(watchingSources) do
        if source == guestSource then
            MumbleSetVolumeOverrideByServerId(source, -1.0)
            table.remove(watchingSources, i)
            break
        end
    end
end)

m:OnNet('phone:instagram:endCall', function(callId)
    m.UI.Send('instagram:endCall', callId)
end)

m:OnNet('phone:instagram:updateViewers', function(username, viewers)
    m.UI.Send('instagram:updateViewers', { username = username, viewers = viewers })
end)

m:OnNet('phone:instagram:updateProfileData', function(username, data, increment)
    m.UI.Send('instagram:updateProfileData', { username = username, data = data, increment = increment })
end)

m:OnNet('phone:instagram:updatePostData', function(postId, data, increment)
    m.UI.Send('instagram:updatePostData', { postId = postId, data = data, increment = increment })
end)

m:OnNet('phone:instagram:updateCommentLikes', function(commentId, increment)
    m.UI.Send('instagram:updateCommentLikes', { commentId = commentId, increment = increment })
end)

m:OnNet('phone:instagram:newMessage', function(message)
    m.UI.Send('instagram:newMessage', message)
end)

m:OnNet('phone:instagram:invitedLive', function(host)
    m.UI.Send('instagram:invitedLive', host)
end)

m:OnNet('phone:instagram:removedLive', function()
    m.impl.EndLive()
end)

m:OnStop(stopListening)
