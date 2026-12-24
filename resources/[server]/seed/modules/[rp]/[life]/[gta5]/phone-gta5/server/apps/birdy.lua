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
local APP <const> = 'Twitter'

local accounts = m.Store('birdy_accounts')
local posts = m.Store('birdy_posts')
local likes = m.Store('birdy_likes')
local reposts = m.Store('birdy_reposts')
local follows = m.Store('birdy_follows')
local requests = m.Store('birdy_requests')
local notifs = m.Store('birdy_notifications')
local dms = m.Store('birdy_messages')

local PER_PAGE <const> = 10
local CONTENT_MAX <const> = 280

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

local function followOf(follower, followed)
    return follows:First(function(row)
        return row.follower == follower and row.followed == followed
    end)
end

local function countFollows(username, field)
    local count = 0

    for _, row in pairs(follows:All()) do
        if row[field] == username then
            count = count + 1
        end
    end

    return count
end

local function accountData(account)
    return {
        username = account.username,
        name = account.display_name,
        profile_picture = account.profile_image,
        avatar = account.profile_image,
        header = account.profile_header,
        bio = account.bio,
        verified = account.verified or false,
        private = account.private == true,
        date_joined = account.date_joined,
    }
end

local function canSee(author, viewer)
    return not author.private or author.username == viewer or (viewer ~= nil and followOf(viewer, author.username) ~= nil)
end

local function postRow(post, viewer, repost)
    local author = accountOf(post.username) or {}
    local replyTo = post.reply_to and posts:Get(post.reply_to)
    local by = repost and accountOf(repost.username)

    return {
        id = post.id,
        content = post.content,
        attachments = post.attachments,
        timestamp = post.timestamp,
        reply_to = post.reply_to,
        replyToAuthor = replyTo and replyTo.username or nil,
        reply_count = post.reply_count or 0,
        like_count = post.like_count or 0,
        retweet_count = post.retweet_count or 0,
        liked = viewer ~= nil and likes:First(function(r) return r.username == viewer and r.post_id == post.id end) ~= nil,
        retweeted = viewer ~= nil and reposts:First(function(r) return r.username == viewer and r.post_id == post.id end) ~= nil,
        username = author.username,
        display_name = author.display_name,
        profile_image = author.profile_image,
        verified = author.verified or false,
        private = author.private == true,
        retweeted_by_username = by and by.username or nil,
        retweeted_by_display_name = by and by.display_name or nil,
    }
end

local function broadcastPostData(tweetId, field, increment)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient('phone:twitter:updateTweetData', id, tweetId, field, increment)
        end
    end
end

local function pushProfileData(username, field, increment)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient('phone:twitter:updateProfileData', id, username, field, increment)
        end
    end
end

local function notify(username, from, kind, post, text)
    if username == from then
        return
    end

    notifs:Insert({ username = username, from = from, type = kind, post_id = post and post.id, timestamp = m.sv.Now() })

    for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
        m.SendNotification(login.number, {
            app = 'Twitter',
            title = text,
            content = post and post.content or nil,
            thumbnail = post and post.attachments and post.attachments[1] or nil,
            store = false,
        })
    end
end

local function hashtagsOf(content)
    local list, seen = {}, {}

    for tag in content:gmatch('#([%w_]+)') do
        local lower = tag:lower()

        if not seen[lower] then
            seen[lower] = true
            list[#list + 1] = tag
        end
    end

    return list
end

local function cleanAttachments(attachments)
    if type(attachments) == 'string' then
        local ok, decoded = pcall(json.decode, attachments)
        attachments = ok and decoded or nil
    end

    if type(attachments) ~= 'table' then
        return nil
    end

    local kept = {}

    for _, link in ipairs(attachments) do
        if type(link) == 'string' and #kept < 4 and m.media.IsMediaLinkAllowed(link) then
            kept[#kept + 1] = link
        end
    end

    return #kept > 0 and kept or nil
end

m.cb.Register('birdy:isLoggedIn', function(_, number)
    local account = me(number)

    return account and accountData(account) or false
end, { default = false })

m.cb.Register('birdy:createAccount', function(source, number, name, username, password)
    username = type(username) == 'string' and username:lower() or nil
    name = m.sv.Str(name, 30)

    local pattern = CFG.UsernameFilter and CFG.UsernameFilter.LuaPattern or '^[%w]+$'

    if not username or #username < 3 or #username > 20 or not username:match(pattern) then
        return { success = false, error = 'USERNAME_NOT_ALLOWED' }
    end

    if not name or name == '' or type(password) ~= 'string' or #password < 3 then
        return { success = false, error = 'invalid_password' }
    end

    if m.sv.IsBlacklisted(source, username .. ' ' .. name, 'Birdy') then
        return { success = false, error = 'USERNAME_NOT_ALLOWED' }
    end

    if accountOf(username) then
        return { success = false, error = 'username_taken' }
    end

    accounts:Insert({
        username = username,
        display_name = name,
        password = GetPasswordHash(password),
        phone_number = number,
        verified = false,
        private = false,
        date_joined = m.sv.Now(),
    })

    m.sv.SetLogin(number, APP, username)

    local auto = CFG.AutoFollow

    if auto and auto.Enabled and auto.Birdy and auto.Birdy.Enabled then
        for _, other in ipairs(auto.Birdy.Accounts or {}) do
            if accountOf(other) then
                follows:Insert({ follower = username, followed = other:lower(), notifications = false })
            end
        end
    end

    return { success = true }
end, { default = { success = false } })

m.cb.Register('birdy:login', function(_, number, username, password)
    local account = accountOf(username)

    if not account then
        return { success = false, error = 'invalid_account' }
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return { success = false, error = 'invalid_password' }
    end

    m.sv.SetLogin(number, APP, account.username)

    return { success = true, data = accountData(account) }
end, { default = { success = false } })

m.cb.Register('birdy:signOut', function(_, number)
    m.sv.SetLogin(number, APP, nil)

    return true
end, { default = false })

m.cb.Register('birdy:changePassword', function(_, number, oldPassword, newPassword)
    local account = me(number)

    if not account or not (CFG.ChangePassword or {}).Birdy then
        return false
    end

    if type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password)
        or type(newPassword) ~= 'string' or #newPassword < 3 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)
    m.sv.LogoutEverywhere(APP, account.username, number, 'twitter')

    return true
end, { default = false })

m.cb.Register('birdy:deleteAccount', function(_, number, password)
    local account = me(number)

    if not account or not (CFG.DeleteAccount or {}).Birdy then
        return false
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return false
    end

    local username = account.username

    posts:DeleteWhere(function(row) return row.username == username end)
    likes:DeleteWhere(function(row) return row.username == username end)
    reposts:DeleteWhere(function(row) return row.username == username end)
    follows:DeleteWhere(function(row) return row.follower == username or row.followed == username end)
    requests:DeleteWhere(function(row) return row.requester == username or row.requested == username end)
    notifs:DeleteWhere(function(row) return row.username == username or row.from == username end)
    dms:DeleteWhere(function(row) return row.sender == username or row.recipient == username end)
    accounts:Delete(account.id)

    m.sv.LogoutEverywhere(APP, username, nil, 'twitter')

    return true
end, { default = false })

m.cb.Register('birdy:updateProfile', function(source, number, data)
    local account = me(number)

    if not account or type(data) ~= 'table' then
        return false
    end

    local name = m.sv.Str(data.name, 30)
    local bio = m.sv.Str(data.bio, 160)

    if (name and m.sv.IsBlacklisted(source, name, 'Birdy')) or (bio and m.sv.IsBlacklisted(source, bio, 'Birdy')) then
        return false
    end

    if name and name ~= '' then
        account.display_name = name
    end

    account.bio = bio

    for field, key in pairs({ profile_picture = 'profile_image', header = 'profile_header' }) do
        local link = m.sv.Str(data[field], 500)
        account[key] = link and m.media.IsMediaLinkAllowed(link) and link or nil
    end

    if account.private and data.private == false then
        for _, request in ipairs(requests:Filter(function(r) return r.requested == account.username end)) do
            follows:Insert({ follower = request.requester, followed = account.username, notifications = false })
            requests:Delete(request.id)
        end
    end

    account.private = data.private == true
    accounts:Save(account)

    return true
end, { default = false })

m.cb.Register('birdy:getProfile', function(_, number, username)
    local account = accountOf(username)
    local viewer = me(number)

    if not account then
        return false
    end

    local data = accountData(account)
    local viewerName = viewer and viewer.username
    local follow = viewerName and followOf(viewerName, account.username)

    data.followers = countFollows(account.username, 'followed')
    data.following = countFollows(account.username, 'follower')
    data.isFollowing = follow ~= nil
    data.followsYou = viewerName ~= nil and followOf(account.username, viewerName) ~= nil
    data.notificationsEnabled = follow ~= nil and follow.notifications == true
    data.requested = viewerName ~= nil and requests:First(function(r)
        return r.requester == viewerName and r.requested == account.username
    end) ~= nil

    local pinned = account.pinned_post and posts:Get(account.pinned_post)

    if pinned and canSee(account, viewerName) then
        data.pinnedTweet = postRow(pinned, viewerName)
    end

    return data
end, { default = false })

m.cb.Register('birdy:searchAccounts', function(_, _, query, page)
    query = type(query) == 'string' and query:lower() or ''

    if query == '' then
        return {}
    end

    local rows = accounts:Filter(function(row)
        return row.username:find(query, 1, true) ~= nil or (row.display_name or ''):lower():find(query, 1, true) ~= nil
    end)

    table.sort(rows, function(a, b) return a.username < b.username end)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        list[#list + 1] = {
            username = row.username,
            display_name = row.display_name,
            profile_image = row.profile_image,
            verified = row.verified or false,
            private = row.private == true,
        }
    end

    return list
end, { default = {} })

m.cb.Register('birdy:toggleFollow', function(_, number, username, following)
    local account = me(number)
    local target = accountOf(username)

    if not account or not target or target.username == account.username then
        return false
    end

    local follow = followOf(account.username, target.username)

    if following then
        if follow then
            return true
        end

        if target.private then
            local request = requests:First(function(r)
                return r.requester == account.username and r.requested == target.username
            end)

            if request then
                requests:Delete(request.id)
            else
                requests:Insert({ requester = account.username, requested = target.username, timestamp = m.sv.Now() })
                notify(target.username, account.username, 'follow_request', nil,
                    i18n('phone_backend_twitter_new_follow_request', account.username))
            end

            return true
        end

        follows:Insert({ follower = account.username, followed = target.username, notifications = false })
        pushProfileData(target.username, 'followers', true)
        notify(target.username, account.username, 'follow', nil,
            i18n('phone_backend_twitter_follow', account.display_name or account.username))
    elseif follow then
        follows:Delete(follow.id)
        pushProfileData(target.username, 'followers', false)
    end

    return true
end, { default = false })

m.cb.Register('birdy:toggleNotifications', function(_, number, username, toggle)
    local account = me(number)
    local follow = account and followOf(account.username, type(username) == 'string' and username:lower() or '')

    if not follow then
        return false
    end

    follow.notifications = toggle == true
    follows:Save(follow)

    return follow.notifications
end, { default = false })

m.cb.Register('birdy:getFollowRequests', function(_, number, page)
    local account = me(number)

    if not account then
        return {}
    end

    local rows = requests:Filter(function(r) return r.requested == account.username end, true)
    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 20)) do
        local requester = accountOf(row.requester)

        if requester then
            list[#list + 1] = accountData(requester)
        end
    end

    return list
end, { default = {} })

m.cb.Register('birdy:handleFollowRequest', function(_, number, username, accept)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    local request = account and username and requests:First(function(r)
        return r.requester == username and r.requested == account.username
    end)

    if not request then
        return false
    end

    requests:Delete(request.id)

    if accept then
        follows:Insert({ follower = username, followed = account.username, notifications = false })

        for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
            m.SendNotification(login.number, {
                app = 'Twitter',
                title = i18n('phone_backend_twitter_follow_request_accepted_description', account.username),
            })
        end
    end

    return true
end, { default = false })

m.cb.Register('birdy:getData', function(_, number, kind, key, page)
    local viewer = me(number)
    local names = {}

    if kind == 'followers' or kind == 'following' then
        local target = accountOf(key)

        if not target or not canSee(target, viewer and viewer.username) then
            return {}
        end

        for _, row in ipairs(follows:Filter(function(r)
            return (kind == 'followers' and r.followed == target.username) or (kind == 'following' and r.follower == target.username)
        end, true)) do
            names[#names + 1] = kind == 'followers' and row.follower or row.followed
        end
    elseif kind == 'likes' or kind == 'retweeters' then
        local postId = tonumber(key)
        local store = kind == 'likes' and likes or reposts

        for _, row in ipairs(store:Filter(function(r) return r.post_id == postId end, true)) do
            names[#names + 1] = row.username
        end
    end

    local list = {}

    for _, username in ipairs(m.sv.Page(names, page, 20)) do
        local account = accountOf(username)

        if account then
            local data = accountData(account)
            data.isFollowing = viewer ~= nil and followOf(viewer.username, account.username) ~= nil
            list[#list + 1] = data
        end
    end

    return list
end, { default = {} })

local lastPostAt = {}

m.cb.Register('birdy:sendPost', function(source, number, content, attachments, replyTo)
    local account = me(number)

    if not account then
        return false
    end

    content = m.sv.Str(content, CONTENT_MAX) or ''
    attachments = cleanAttachments(attachments)

    if content == '' and not attachments then
        return false
    end

    if m.sv.IsBlacklisted(source, content, 'Birdy') then
        return false
    end

    local now = GetGameTimer()

    if lastPostAt[account.username] and now - lastPostAt[account.username] < 5000 then
        return false
    end

    lastPostAt[account.username] = now

    local parent = replyTo and posts:Get(tonumber(replyTo))

    local post = posts:Insert({
        username = account.username,
        content = content,
        attachments = attachments,
        hashtags = hashtagsOf(content),
        reply_to = parent and parent.id or nil,
        reply_count = 0,
        like_count = 0,
        retweet_count = 0,
        timestamp = m.sv.Now(),
    })

    if parent then
        parent.reply_count = (parent.reply_count or 0) + 1
        posts:Save(parent)
        broadcastPostData(parent.id, 'replies', true)
        notify(parent.username, account.username, 'reply', post,
            i18n('phone_backend_twitter_reply', account.display_name or account.username))
    else
        local row = postRow(post)

        for _, playerId in ipairs(GetPlayers()) do
            local id = tonumber(playerId)

            if id ~= source and m.GetEquippedNumber(id) and not account.private then
                m:EmitClient('phone:twitter:newtweet', id, row)
            end
        end

        for _, follow in ipairs(follows:Filter(function(r)
            return r.followed == account.username and (r.notifications or CFG.BirdyNotifications == true)
        end)) do
            for _, login in ipairs(m.sv.SourcesOfLogin(APP, follow.follower)) do
                m.SendNotification(login.number, {
                    app = 'Twitter',
                    title = i18n('phone_backend_twitter_tweet', account.display_name or account.username),
                    content = content,
                    thumbnail = attachments and attachments[1] or nil,
                })
            end
        end
    end

    for mention in content:gmatch('@([%w_]+)') do
        local target = accountOf(mention)

        if target then
            notify(target.username, account.username, 'mention', post,
                i18n('phone_backend_twitter_tweet', account.display_name or account.username))
        end
    end

    return post.id
end, { default = false })

m.cb.Register('birdy:deletePost', function(source, number, id)
    local account = me(number)
    local post = posts:Get(tonumber(id))
    local player = SEED.GetPlayer(source)

    if not post or not ((account and post.username == account.username) or (player and player:IsStaff())) then
        return false
    end

    local parent = post.reply_to and posts:Get(post.reply_to)

    if parent then
        parent.reply_count = math.max(0, (parent.reply_count or 1) - 1)
        posts:Save(parent)
    end

    likes:DeleteWhere(function(row) return row.post_id == post.id end)
    reposts:DeleteWhere(function(row) return row.post_id == post.id end)
    notifs:DeleteWhere(function(row) return row.post_id == post.id end)
    posts:Delete(post.id)

    return true
end, { default = false })

m.cb.Register('birdy:pinPost', function(_, number, id)
    local account = me(number)

    if not account then
        return false
    end

    local post = id and posts:Get(tonumber(id))

    if id and (not post or post.username ~= account.username) then
        return false
    end

    account.pinned_post = post and post.id or nil
    accounts:Save(account)

    return true
end, { default = false })

m.cb.Register('birdy:toggleInteraction', function(_, number, kind, id, toggle)
    local account = me(number)
    local post = posts:Get(tonumber(id))

    if not account or not post or (kind ~= 'like' and kind ~= 'retweet') then
        return false
    end

    local store = kind == 'like' and likes or reposts
    local field = kind == 'like' and 'like_count' or 'retweet_count'
    local uiField = kind == 'like' and 'likes' or 'retweets'
    local existing = store:First(function(r) return r.username == account.username and r.post_id == post.id end)

    if toggle and not existing then
        store:Insert({ username = account.username, post_id = post.id, timestamp = m.sv.Now() })
        post[field] = (post[field] or 0) + 1
        posts:Save(post)
        broadcastPostData(post.id, uiField, true)

        local key = kind == 'like' and 'phone_backend_twitter_like' or 'phone_backend_twitter_retweet'
        notify(post.username, account.username, kind, post, i18n(key, account.display_name or account.username))
    elseif not toggle and existing then
        store:Delete(existing.id)
        post[field] = math.max(0, (post[field] or 1) - 1)
        posts:Save(post)
        broadcastPostData(post.id, uiField, false)
    end

    return toggle == true
end, { default = false })

local function feed(filter, viewer)
    filter = type(filter) == 'table' and filter or {}

    local kind = filter.type
    local username = type(filter.username) == 'string' and filter.username:lower() or nil
    local entries = {}

    local function visible(post)
        local author = accountOf(post.username)
        return author ~= nil and canSee(author, viewer)
    end

    if kind == 'replyTo' then
        local parentId = tonumber(filter.tweet_id)

        for _, post in ipairs(posts:Filter(function(p) return p.reply_to == parentId end)) do
            if visible(post) then
                entries[#entries + 1] = { post = post, at = post.timestamp }
            end
        end

        table.sort(entries, function(a, b) return a.at < b.at end)

        return entries
    end

    if kind == 'likes' then
        for _, like in ipairs(likes:Filter(function(r) return r.username == username end)) do
            local post = posts:Get(like.post_id)

            if post and visible(post) then
                entries[#entries + 1] = { post = post, at = like.timestamp or post.timestamp }
            end
        end
    else
        for _, post in pairs(posts:All()) do
            local keep

            if kind == 'user' then
                keep = post.username == username and not post.reply_to
            elseif kind == 'replies' then
                keep = post.username == username and post.reply_to ~= nil
            elseif kind == 'media' then
                keep = post.username == username and post.attachments ~= nil
            else
                keep = not post.reply_to
            end

            if keep and visible(post) then
                entries[#entries + 1] = { post = post, at = post.timestamp }
            end
        end

        if kind == nil or kind == 'user' then
            for _, repost in pairs(reposts:All()) do
                if kind == nil or repost.username == username then
                    local post = posts:Get(repost.post_id)

                    if post and visible(post) then
                        entries[#entries + 1] = { post = post, repost = repost, at = repost.timestamp or post.timestamp }
                    end
                end
            end
        end
    end

    table.sort(entries, function(a, b) return (a.at or 0) > (b.at or 0) end)

    return entries
end

m.cb.Register('birdy:getPosts', function(_, number, filter, page)
    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local list = {}

    for _, entry in ipairs(m.sv.Page(feed(filter, viewerName), page, PER_PAGE)) do
        list[#list + 1] = postRow(entry.post, viewerName, entry.repost)
    end

    return list
end, { default = {} })

m.cb.Register('birdy:getPost', function(_, number, id)
    local viewer = me(number)
    local post = posts:Get(tonumber(id))
    local author = post and accountOf(post.username)

    if not post or not author or not canSee(author, viewer and viewer.username) then
        return nil
    end

    return postRow(post, viewer and viewer.username)
end)

m.cb.Register('birdy:getAuthor', function(_, _, id)
    local post = posts:Get(tonumber(id))

    return post and post.username or false
end, { default = false })

m.cb.Register('birdy:searchTweets', function(_, number, query, page)
    local viewer = me(number)
    local viewerName = viewer and viewer.username

    query = type(query) == 'string' and query:lower():gsub('^#', '') or ''

    if query == '' then
        return {}
    end

    local rows = posts:Filter(function(post)
        local author = accountOf(post.username)

        if not author or not canSee(author, viewerName) then
            return false
        end

        for _, tag in ipairs(post.hashtags or {}) do
            if tag:lower() == query then
                return true
            end
        end

        return (post.content or ''):lower():find(query, 1, true) ~= nil
    end, true)

    local list = {}

    for _, post in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        list[#list + 1] = postRow(post, viewerName)
    end

    return list
end, { default = {} })

m.cb.Register('birdy:getRecentHashtags', function()
    local trending = CFG.BirdyTrending or {}

    if trending.Enabled == false then
        return {}
    end

    local since = m.sv.Now() - (tonumber(trending.Reset) or 168) * 3600 * 1000
    local counts, labels = {}, {}

    for _, post in pairs(posts:All()) do
        if (post.timestamp or 0) >= since then
            for _, tag in ipairs(post.hashtags or {}) do
                local key = tag:lower()
                counts[key] = (counts[key] or 0) + 1
                labels[key] = labels[key] or tag
            end
        end
    end

    local list = {}

    for key, uses in pairs(counts) do
        list[#list + 1] = { hashtag = labels[key], uses = uses }
    end

    table.sort(list, function(a, b) return a.uses > b.uses end)

    return m.sv.Page(list, 0, 10)
end, { default = {} })

m.cb.Register('birdy:promotePost', function(source, number, id)
    local promote = CFG.PromoteBirdy or {}
    local account = me(number)
    local post = posts:Get(tonumber(id))

    if not promote.Enabled or not account or not post or post.username ~= account.username or post.reply_to then
        return false
    end

    local cost = tonumber(promote.Cost) or 0

    if cost > 0 and not (m.sv.ChargeBank and m.sv.ChargeBank(source, cost, 'Birdy')) then
        return false
    end

    post.promoted_views = (post.promoted_views or 0) + (tonumber(promote.Views) or 100)
    posts:Save(post)

    return true
end, { default = false })

m.cb.Register('birdy:getRandomPromoted', function(_, number)
    local viewer = me(number)
    local list = posts:Filter(function(post)
        return (post.promoted_views or 0) > 0
    end)

    if #list == 0 then
        return nil
    end

    local post = list[math.random(#list)]
    post.promoted_views = post.promoted_views - 1
    posts:Save(post)

    return postRow(post, viewer and viewer.username)
end)

m.cb.Register('birdy:getNotifications', function(_, number, page)
    local account = me(number)

    if not account then
        return { notifications = {}, requests = 0 }
    end

    local rows = notifs:Filter(function(r) return r.username == account.username end, true)
    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 15)) do
        local from = accountOf(row.from)
        local post = row.post_id and posts:Get(row.post_id)

        if from then
            list[#list + 1] = {
                type = row.type,
                username = from.username,
                name = from.display_name,
                profile_picture = from.profile_image,
                verified = from.verified or false,
                tweet_id = post and post.id or nil,
                content = post and post.content or nil,
                attachments = post and post.attachments or nil,
                like_count = post and post.like_count or nil,
                reply_count = post and post.reply_count or nil,
                retweet_count = post and post.retweet_count or nil,
                timestamp = row.timestamp,
            }
        end
    end

    local pending = #requests:Filter(function(r) return r.requested == account.username end)

    return { notifications = list, requests = pending }
end, { default = { notifications = {}, requests = 0 } })

m.cb.Register('birdy:sendMessage', function(source, number, recipient, content, attachments)
    local account = me(number)
    local target = accountOf(recipient)

    content = m.sv.Str(content, 1000) or ''
    attachments = cleanAttachments(attachments)

    if not account or not target or target.username == account.username or (content == '' and not attachments) then
        return false
    end

    if m.sv.IsBlacklisted(source, content, 'Birdy') then
        return false
    end

    local row = dms:Insert({
        sender = account.username,
        recipient = target.username,
        content = content,
        attachments = attachments,
        timestamp = m.sv.Now(),
    })

    for _, login in ipairs(m.sv.SourcesOfLogin(APP, target.username)) do
        m:EmitClient('phone:twitter:newMessage', login.source, {
            id = row.id,
            sender = account.username,
            name = account.display_name,
            content = content,
            attachments = attachments or {},
            timestamp = row.timestamp,
        })

        m.SendNotification(login.number, {
            app = 'Twitter',
            title = account.display_name or account.username,
            content = content ~= '' and content or '📷',
            store = false,
        })
    end

    return true
end, { default = false })

m.cb.Register('birdy:getMessages', function(_, number, username, page)
    local account = me(number)
    username = type(username) == 'string' and username:lower() or nil

    if not account or not username then
        return {}
    end

    local rows = dms:Filter(function(r)
        return (r.sender == account.username and r.recipient == username)
            or (r.sender == username and r.recipient == account.username)
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 25)) do
        list[#list + 1] = {
            id = row.id,
            sender = row.sender,
            content = row.content,
            attachments = row.attachments or {},
            timestamp = row.timestamp,
        }
    end

    return list
end, { default = {} })

m.cb.Register('birdy:getRecentMessages', function(_, number, page)
    local account = me(number)

    if not account then
        return {}
    end

    local latest = {}

    for _, row in pairs(dms:All()) do
        local other = row.sender == account.username and row.recipient or (row.recipient == account.username and row.sender)

        if other and (not latest[other] or latest[other].id < row.id) then
            latest[other] = row
        end
    end

    local list = {}

    for other, row in pairs(latest) do
        local otherAccount = accountOf(other)

        if otherAccount then
            list[#list + 1] = {
                username = otherAccount.username,
                name = otherAccount.display_name,
                profile_picture = otherAccount.profile_image,
                verified = otherAccount.verified or false,
                content = row.content ~= '' and row.content or '📷',
                timestamp = row.timestamp,
            }
        end
    end

    table.sort(list, function(a, b) return a.timestamp > b.timestamp end)

    return m.sv.Page(list, page, 15)
end, { default = {} })

function m.SetBirdyVerified(username, tier)
    local account = accountOf(username)

    if not account then
        return false
    end

    account.verified = tier or false
    accounts:Save(account)

    return true
end
