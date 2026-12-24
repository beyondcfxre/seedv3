--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function format(video)
    video.metadata = m.util.decodeMaybe(video.metadata)

    local music = m.util.decodeMaybe(video.music)
    local song = music and m.impl.GetMusicByUrl(music.path)

    if song then
        music = { title = song.Title, artist = song.Artist, cover = song.Cover, volume = music.volume, path = music.path }
    else
        music = nil
    end

    video.music = music
    video.liked = video.liked == 1
    video.saved = video.saved == 1
    video.viewed = video.viewed == 1

    return video
end

local function forward(name, ...)
    local fields <const> = { ... }

    return function(data, cb)
        local args = {}
        for i, field in ipairs(fields) do
            args[i] = data[field]
        end

        m.TriggerCallback('tiktok:' .. name, cb, table.unpack(args, 1, #fields))
    end
end

local function payload(data)
    return type(data) == 'table' and data or {}
end

local actions <const> = {
    login = function(data, cb)
        local account = payload(data.data)
        m.TriggerCallback('tiktok:login', cb, account.username, account.password)
    end,
    signup = function(data, cb)
        local account = payload(data.data)
        m.TriggerCallback('tiktok:signup', cb, account.username, account.password, account.name)
    end,
    changePassword = forward('changePassword', 'oldPassword', 'newPassword'),
    deleteAccount = forward('deleteAccount', 'password'),
    logout = forward('logout'),
    isLoggedIn = forward('isLoggedIn'),
    getProfile = forward('getProfile', 'username'),
    updateProfile = forward('updateProfile', 'data'),
    searchAccounts = forward('searchAccounts', 'query', 'page'),
    toggleFollow = function(data, cb)
        local target = payload(data.data)
        m.TriggerCallback('tiktok:toggleFollow', cb, target.username, target.follow)
    end,
    getFollowing = forward('getFollowing', 'username', 'page'),
    getFollowers = forward('getFollowers', 'username', 'page'),

    uploadVideo = function(data, cb)
        local video = payload(data.data)

        if not video.src or not video.caption then
            return cb({ success = false, error = 'invalid_caption' })
        end

        local music = video.music
        if music ~= nil and (type(music) ~= 'table' or not music.path or not music.volume) then
            return cb({ success = false, error = 'invalid_music' })
        end

        local metadata = video.metadata
        if type(metadata) ~= 'table' or next(metadata) == nil then
            metadata = nil
        end

        m.TriggerCallback('tiktok:uploadVideo', cb, {
            src = video.src,
            caption = video.caption,
            music = music and json.encode(music),
            metadata = metadata and json.encode(metadata),
        })
    end,
    deleteVideo = forward('deleteVideo', 'id'),
    togglePinnedVideo = forward('togglePinnedVideo', 'id', 'toggle'),
    getVideos = function(data, cb)
        m.TriggerCallback('tiktok:getVideos', function(videos)
            videos = type(videos) == 'table' and videos or {}

            for i = 1, #videos do
                videos[i] = format(videos[i])
            end

            cb(videos)
        end, data.data, data.page or 0)
    end,
    getVideo = function(data, cb)
        m.TriggerCallback('tiktok:getVideo', function(result)
            if type(result) == 'table' and result.video then
                result.video = format(result.video)
            end

            cb(result)
        end, data.id)
    end,
    setViewed = function(data, cb)
        m:EmitServer('phone:tiktok:setViewed', data.id)
        cb('ok')
    end,
    toggleLike = function(data, cb)
        m.TriggerCallback('tiktok:toggleVideoAction', cb, 'like', data.id, data.toggle)
    end,
    toggleSave = function(data, cb)
        m.TriggerCallback('tiktok:toggleVideoAction', cb, 'save', data.id, data.toggle)
    end,

    postComment = function(data, cb)
        local comment = payload(data.data)
        m.TriggerCallback('tiktok:postComment', cb, comment.id, comment.replyTo, comment.comment)
    end,
    getComments = function(data, cb)
        local query = payload(data.data)
        m.TriggerCallback('tiktok:getComments', cb, query.id, query.replyTo, query.creator, data.page)
    end,
    deleteComment = forward('deleteComment', 'id', 'videoId'),
    setPinnedComment = forward('setPinnedComment', 'commentId', 'videoId'),
    toggleLikeComment = forward('toggleLikeComment', 'id', 'toggle'),

    getRecentMessages = forward('getRecentMessages'),
    getMessages = forward('getMessages', 'id', 'page'),
    sendMessage = function(data, cb)
        if not m.impl.CanInteract() then
            return cb(false)
        end

        m.TriggerCallback('tiktok:sendMessage', cb, data.data)
    end,
    getChannelId = forward('getChannelId', 'username'),
    getNotifications = forward('getNotifications', 'page'),
    getUnreadMessages = forward('getUnreadMessages'),
    clearUnreadMessages = function(data, cb)
        m:EmitServer('phone:tiktok:clearUnreadMessages', data.id)
        cb('ok')
    end,
}

m.UI.On('TikTok', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local handler = actions[data.action]

    if handler then
        handler(data, cb)
    end
end)

m:OnNet('phone:tiktok:updateFollowers', function(username, method)
    m.UI.Send('tiktok:updateFollowers', { username = username, method = method })
end)

m:OnNet('phone:tiktok:updateFollowing', function(username, method)
    m.UI.Send('tiktok:updateFollowing', { username = username, method = method })
end)

m:OnNet('phone:tiktok:updateVideoStats', function(kind, id, method, count)
    local update = { id = id, method = method, count = count }

    if kind == 'like' then
        m.UI.Send('tiktok:updateLikes', update)
    elseif kind == 'save' then
        m.UI.Send('tiktok:updateSaves', update)
    elseif kind == 'comment' then
        m.UI.Send('tiktok:updateComments', update)
    end
end)

m:OnNet('phone:tiktok:updateCommentStats', function(kind, id, method)
    if kind == 'reply' then
        m.UI.Send('tiktok:updateReplies', { id = id, method = method })
    elseif kind == 'like' then
        m.UI.Send('tiktok:updateCommentLikes', { id = id, method = method })
    end
end)

m:OnNet('phone:tiktok:receivedMessage', function(message)
    m.UI.Send('tiktok:receivedMessage', message)
end)
