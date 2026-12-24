--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local bool <const> = m.util.bool

local THROTTLED <const> = { login = true, toggleFollow = true, toggleLike = true, toggleRetweet = true, sendMessage = true }

local function formatTweet(row)
    if not row then
        return {}
    end

    local attachments = m.util.decodeMaybe(row.attachments)
    if type(attachments) ~= 'table' or attachments[1] == nil then
        attachments = nil
    end

    return {
        user = {
            profile_picture = row.profile_image,
            name = row.display_name,
            username = row.username,
            verified = row.verified,
            private = bool(row.private),
        },
        tweet = {
            id = row.id,
            content = row.content,
            date_created = row.timestamp,
            replies = row.reply_count,
            likes = row.like_count,
            retweets = row.retweet_count,
            attachments = attachments,
            replyToId = row.reply_to,
            liked = bool(row.liked),
            retweeted = bool(row.retweeted),
            replyToAuthor = row.replyToAuthor,
            retweetedByName = row.retweeted_by_display_name,
            retweetedByUsername = row.retweeted_by_username,
        },
    }
end

local function getPosts(filter, page)
    local rows = m.AwaitCallback('birdy:getPosts', filter, page) or {}
    local posts = {}

    for i = 1, #rows do
        posts[i] = formatTweet(rows[i])
    end

    local promote = m:CFG().PromoteBirdy
    if promote and promote.Enabled and #rows > 1 then
        local promoted = m.AwaitCallback('birdy:getRandomPromoted')

        if promoted then
            local position = math.random(3, 6)
            if #posts <= position then
                position = #posts - 1
            end

            local post = formatTweet(promoted)
            post.tweet.promoted = true
            table.insert(posts, position, post)
        end
    end

    return posts
end

local function decodeAttachments(rows)
    rows = rows or {}

    for i = 1, #rows do
        rows[i].attachments = m.util.decodeMaybe(rows[i].attachments)
    end

    return rows
end

local actions <const> = {
    createAccount = function(data, cb)
        local account = data.data or {}
        m.TriggerCallback('birdy:createAccount', cb, account.name, account.username, account.password)
    end,
    changePassword = function(data, cb)
        m.TriggerCallback('birdy:changePassword', cb, data.oldPassword, data.newPassword)
    end,
    deleteAccount = function(data, cb)
        m.TriggerCallback('birdy:deleteAccount', cb, data.password)
    end,
    login = function(data, cb)
        local account = data.data or {}
        m.TriggerCallback('birdy:login', cb, account.username, account.password)
    end,
    isLoggedIn = function(_, cb)
        m.TriggerCallback('birdy:isLoggedIn', cb)
    end,
    sendTweet = function(data, cb)
        local post = data.data or {}
        m.TriggerCallback('birdy:sendPost', cb, post.content, post.attachments, post.replyTo, post.hashtags)
    end,
    updateProfile = function(data, cb)
        m.TriggerCallback('birdy:updateProfile', cb, data.data)
    end,
    searchAccounts = function(data, cb)
        m.TriggerCallback('birdy:searchAccounts', function(rows)
            local accounts = {}

            for i = 1, #(rows or {}) do
                local row = rows[i]
                accounts[i] = {
                    username = row.username,
                    name = row.display_name,
                    profile_picture = row.profile_image,
                    verified = row.verified,
                    private = bool(row.private),
                }
            end

            cb(accounts)
        end, data.query, data.page)
    end,
    searchTweets = function(data, cb)
        m.TriggerCallback('birdy:searchTweets', function(rows)
            local posts = {}

            for i = 1, #(rows or {}) do
                posts[i] = formatTweet(rows[i])
            end

            cb(posts)
        end, data.query, data.page)
    end,
    getProfile = function(data, cb)
        local username = data.data and data.data.username

        m.TriggerCallback('birdy:getProfile', function(profile)
            if not profile then
                IO.Debug(('Birdy: failed to get profile %s'):format(tostring(username)))
                return cb()
            end

            if profile.pinnedTweet then
                profile.pinnedTweet = formatTweet(profile.pinnedTweet)
            end

            cb(profile)
        end, username)
    end,
    getFollowers = function(data, cb)
        m.TriggerCallback('birdy:getData', cb, 'followers', data.data.username, data.data.page)
    end,
    getFollowing = function(data, cb)
        m.TriggerCallback('birdy:getData', cb, 'following', data.data.username, data.data.page)
    end,
    getLikes = function(data, cb)
        m.TriggerCallback('birdy:getData', cb, 'likes', data.data.tweet_id, data.data.page)
    end,
    getRetweeters = function(data, cb)
        m.TriggerCallback('birdy:getData', cb, 'retweeters', data.data.tweet_id, data.data.page)
    end,
    getTweets = function(data, cb)
        local filter = data.filter or data.filters
        if type(filter) ~= 'table' or next(filter) == nil then
            filter = nil
        end

        cb(getPosts(filter, data.page))
    end,
    getTweet = function(data, cb)
        m.TriggerCallback('birdy:getPost', function(row)
            cb(formatTweet(row))
        end, data.tweetId)
    end,
    getAuthor = function(data, cb)
        m.TriggerCallback('birdy:getAuthor', cb, data.tweetId)
    end,
    toggleFollow = function(data, cb)
        m.TriggerCallback('birdy:toggleFollow', cb, data.data.username, data.data.following)
    end,
    toggleNotifications = function(data, cb)
        m.TriggerCallback('birdy:toggleNotifications', cb, data.data.username, data.data.toggle)
    end,
    toggleLike = function(data, cb)
        m.TriggerCallback('birdy:toggleInteraction', cb, 'like', data.tweet_id, data.liked)
    end,
    toggleRetweet = function(data, cb)
        m.TriggerCallback('birdy:toggleInteraction', cb, 'retweet', data.tweet_id, data.retweeted)
    end,
    deleteTweet = function(data, cb)
        m.TriggerCallback('birdy:deletePost', cb, data.tweet_id)
    end,
    promoteTweet = function(data, cb)
        m.TriggerCallback('birdy:promotePost', cb, data.tweet_id)
    end,
    sendMessage = function(data, cb)
        local message = data.data or {}
        m.TriggerCallback('birdy:sendMessage', cb, message.recipient, message.content, message.attachments)
    end,
    getMessages = function(data, cb)
        local query = data.data or {}
        m.TriggerCallback('birdy:getMessages', function(messages)
            cb(decodeAttachments(messages))
        end, query.username, query.page)
    end,
    getRecentMessages = function(data, cb)
        m.TriggerCallback('birdy:getRecentMessages', cb, data.page)
    end,
    signOut = function(_, cb)
        m.TriggerCallback('birdy:signOut', cb)
    end,
    getNotifications = function(data, cb)
        m.TriggerCallback('birdy:getNotifications', function(result)
            result = result or { notifications = {}, requests = 0 }
            decodeAttachments(result.notifications)
            cb(result)
        end, data.page)
    end,
    getRecentHashtags = function(_, cb)
        m.TriggerCallback('birdy:getRecentHashtags', cb)
    end,
    pinTweet = function(data, cb)
        m.TriggerCallback('birdy:pinPost', cb, data.toggle and data.tweet_id)
    end,
    getFollowRequests = function(data, cb)
        m.TriggerCallback('birdy:getFollowRequests', cb, data.page or 0)
    end,
    handleFollowRequest = function(data, cb)
        m.TriggerCallback('birdy:handleFollowRequest', cb, data.username, data.accept)
    end,
}

m.UI.On('Twitter', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = data.action

    if THROTTLED[action] and not m.impl.CanInteract() then
        return cb(false)
    end

    local handler = actions[action]

    if handler then
        handler(data, cb)
    end
end)

m:OnNet('phone:twitter:updateTweetData', function(tweetId, data, increment)
    m.UI.Send('twitter:updateTweetData', { tweetId = tweetId, data = data, increment = increment })
end)

m:OnNet('phone:twitter:updateProfileData', function(username, data, increment)
    m.UI.Send('twitter:updateProfileData', { username = username, data = data, increment = increment })
end)

m:OnNet('phone:twitter:newMessage', function(message)
    m.UI.Send('twitter:newMessage', message)
end)

m:OnNet('phone:twitter:newtweet', function(post)
    m.UI.Send('twitter:newTweet', formatTweet(post))
end)
