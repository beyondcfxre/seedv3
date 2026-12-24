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
local APP <const> = 'TikTok'

local accounts = m.Store('trendy_accounts')
local videos = m.Store('trendy_videos')
local interactions = m.Store('trendy_interactions')
local comments = m.Store('trendy_comments')
local commentLikes = m.Store('trendy_comment_likes')
local follows = m.Store('trendy_follows')
local notifs = m.Store('trendy_notifications')
local channels = m.Store('trendy_channels')
local dms = m.Store('trendy_messages')

local MAX_PINNED <const> = 3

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

local function interactionOf(username, videoId, kind)
    return interactions:First(function(row)
        return row.username == username and row.video_id == videoId and row.kind == kind
    end)
end

local function countInteractions(videoId, kind)
    local count = 0

    for _, row in pairs(interactions:All()) do
        if row.video_id == videoId and row.kind == kind then
            count = count + 1
        end
    end

    return count
end

local function profileOf(account, viewer)
    local followers, following, likeCount, videoCount = 0, 0, 0, 0

    for _, row in pairs(follows:All()) do
        if row.followed == account.username then
            followers = followers + 1
        end

        if row.follower == account.username then
            following = following + 1
        end
    end

    local own = {}

    for _, video in pairs(videos:All()) do
        if video.username == account.username then
            videoCount = videoCount + 1
            own[video.id] = true
        end
    end

    for _, row in pairs(interactions:All()) do
        if row.kind == 'like' and own[row.video_id] then
            likeCount = likeCount + 1
        end
    end

    return {
        username = account.username,
        name = account.display_name,
        avatar = account.profile_image,
        bio = account.bio,
        twitter = account.twitter,
        instagram = account.instagram,
        show_likes = account.show_likes == true,
        verified = account.verified == true,
        follower_count = followers,
        following_count = following,
        like_count = likeCount,
        video_count = videoCount,
        isFollowing = viewer ~= nil and followOf(viewer, account.username) ~= nil,
        followsYou = viewer ~= nil and followOf(account.username, viewer) ~= nil,
    }
end

local function userItem(account, viewer)
    local data = profileOf(account, viewer)
    data.bio = nil

    return data
end

local function notify(username, from, kind, text, extra)
    if username == from then
        return
    end

    local row = { username = username, from = from, type = kind, timestamp = m.sv.Now() }

    for key, value in pairs(extra or {}) do
        row[key] = value
    end

    notifs:Insert(row)

    for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
        m.SendNotification(login.number, { app = 'TikTok', title = text, store = false })
    end
end

local function broadcast(event, ...)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient(event, id, ...)
        end
    end
end

m.cb.Register('tiktok:isLoggedIn', function(_, number)
    local account = me(number)

    return account and profileOf(account, account.username) or false
end, { default = false })

m.cb.Register('tiktok:signup', function(source, number, username, password, name)
    username = type(username) == 'string' and username:lower():gsub('%s', '') or nil
    name = m.sv.Str(name, 30)

    local pattern = CFG.UsernameFilter and CFG.UsernameFilter.LuaPattern or '^[%w]+$'

    if not username or #username < 3 or #username > 15 or not username:match(pattern)
        or m.sv.IsBlacklisted(source, username .. ' ' .. (name or ''), 'Trendy') then
        return { success = false, error = 'username_not_allowed' }
    end

    if not name or name == '' or type(password) ~= 'string' or #password < 3 then
        return { success = false, error = 'error' }
    end

    if accountOf(username) then
        return { success = false, error = 'username_taken' }
    end

    local account = accounts:Insert({
        username = username,
        display_name = name,
        password = GetPasswordHash(password),
        phone_number = number,
        verified = false,
        show_likes = true,
        date_joined = m.sv.Now(),
    })

    m.sv.SetLogin(number, APP, username)

    local auto = CFG.AutoFollow

    if auto and auto.Enabled and auto.Trendy and auto.Trendy.Enabled then
        for _, other in ipairs(auto.Trendy.Accounts or {}) do
            if accountOf(other) then
                follows:Insert({ follower = username, followed = other:lower() })
            end
        end
    end

    return { success = true, data = profileOf(account, username) }
end, { default = { success = false } })

m.cb.Register('tiktok:login', function(_, number, username, password)
    local account = accountOf(username)

    if not account then
        return { success = false, error = 'invalid_username' }
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return { success = false, error = 'incorrect_password' }
    end

    m.sv.SetLogin(number, APP, account.username)

    return { success = true, data = profileOf(account, account.username) }
end, { default = { success = false } })

m.cb.Register('tiktok:logout', function(_, number)
    m.sv.SetLogin(number, APP, nil)

    return true
end, { default = false })

m.cb.Register('tiktok:changePassword', function(_, number, oldPassword, newPassword)
    local account = me(number)

    if not account or not (CFG.ChangePassword or {}).Trendy
        or type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password)
        or type(newPassword) ~= 'string' or #newPassword < 3 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)
    m.sv.LogoutEverywhere(APP, account.username, number, 'tiktok')

    return true
end, { default = false })

m.cb.Register('tiktok:deleteAccount', function(_, number, password)
    local account = me(number)

    if not account or not (CFG.DeleteAccount or {}).Trendy
        or type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return false
    end

    local username = account.username
    local own = {}

    for _, video in ipairs(videos:Filter(function(r) return r.username == username end)) do
        own[video.id] = true
        videos:Delete(video.id)
    end

    interactions:DeleteWhere(function(r) return r.username == username or own[r.video_id] end)
    comments:DeleteWhere(function(r) return r.username == username or own[r.video_id] end)
    commentLikes:DeleteWhere(function(r) return r.username == username end)
    follows:DeleteWhere(function(r) return r.follower == username or r.followed == username end)
    notifs:DeleteWhere(function(r) return r.username == username or r.from == username end)
    accounts:Delete(account.id)

    m.sv.LogoutEverywhere(APP, username, nil, 'tiktok')

    return true
end, { default = false })

m.cb.Register('tiktok:updateProfile', function(source, number, data)
    local account = me(number)

    if not account or type(data) ~= 'table' then
        return { success = false, error = 'not_logged_in' }
    end

    local name = m.sv.Str(data.name, 30)
    local bio = m.sv.Str(data.bio, 80)

    if not name or name == '' or m.sv.IsBlacklisted(source, name .. ' ' .. (bio or ''), 'Trendy') then
        return { success = false, error = 'invalid_name' }
    end

    local phone = m.GetPhone(number)

    for field, app in pairs({ twitter = 'Twitter', instagram = 'Instagram' }) do
        local value = data[field]

        if value ~= nil and value ~= '' then
            local known = false

            for _, username in ipairs(phone and phone.known and phone.known[app] or {}) do
                if username == value then
                    known = true
                end
            end

            if not known then
                return { success = false, error = 'invalid_' .. field }
            end
        end
    end

    local avatar = m.sv.Str(data.avatar, 500)

    account.display_name = name
    account.bio = bio
    account.profile_image = avatar and m.media.IsMediaLinkAllowed(avatar) and avatar or nil
    account.twitter = data.twitter ~= '' and data.twitter or nil
    account.instagram = data.instagram ~= '' and data.instagram or nil
    account.show_likes = data.show_likes == true
    accounts:Save(account)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:getProfile', function(_, number, username)
    local account = accountOf(username)
    local viewer = me(number)

    return account and profileOf(account, viewer and viewer.username) or false
end, { default = false })

m.cb.Register('tiktok:searchAccounts', function(_, number, query, page)
    local viewer = me(number)
    query = type(query) == 'string' and query:lower() or ''

    if query == '' then
        return { success = true, accounts = {} }
    end

    local rows = accounts:Filter(function(row)
        return row.username:find(query, 1, true) ~= nil or (row.display_name or ''):lower():find(query, 1, true) ~= nil
    end)

    table.sort(rows, function(a, b) return a.username < b.username end)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 15)) do
        list[#list + 1] = userItem(row, viewer and viewer.username)
    end

    return { success = true, accounts = list }
end, { default = { success = false } })

m.cb.Register('tiktok:toggleFollow', function(_, number, username, follow)
    local account = me(number)
    local target = accountOf(username)

    if not account or not target or target.username == account.username then
        return { success = false, error = 'invalid_account' }
    end

    local existing = followOf(account.username, target.username)

    if follow and not existing then
        follows:Insert({ follower = account.username, followed = target.username, timestamp = m.sv.Now() })
        broadcast('phone:tiktok:updateFollowers', target.username, 'add')
        broadcast('phone:tiktok:updateFollowing', account.username, 'add')
        notify(target.username, account.username, 'follow', i18n('phone_backend_tiktok_follow', account.username))
    elseif not follow and existing then
        follows:Delete(existing.id)
        broadcast('phone:tiktok:updateFollowers', target.username, 'remove')
        broadcast('phone:tiktok:updateFollowing', account.username, 'remove')
    end

    return { success = true }
end, { default = { success = false } })

local function followList(field)
    return function(_, number, username, page)
        local viewer = me(number)
        local target = accountOf(username)

        if not target then
            return {}
        end

        local other = field == 'followed' and 'follower' or 'followed'
        local list = {}

        for _, row in ipairs(m.sv.Page(follows:Filter(function(r) return r[field] == target.username end, true), page, 15)) do
            local account = accountOf(row[other])

            if account then
                list[#list + 1] = userItem(account, viewer and viewer.username)
            end
        end

        return list
    end
end

m.cb.Register('tiktok:getFollowers', followList('followed'), { default = {} })
m.cb.Register('tiktok:getFollowing', followList('follower'), { default = {} })

local function videoRow(video, viewer)
    local author = accountOf(video.username) or {}

    return {
        id = video.id,
        src = video.src,
        caption = video.caption,
        music = video.music,
        metadata = video.metadata,
        pinned = video.pinned == true,
        timestamp = video.timestamp,
        username = author.username,
        name = author.display_name,
        avatar = author.profile_image,
        verified = author.verified == true,
        likes = countInteractions(video.id, 'like'),
        saves = countInteractions(video.id, 'save'),
        views = countInteractions(video.id, 'view'),
        comments = video.comment_count or 0,
        liked = viewer and interactionOf(viewer, video.id, 'like') and 1 or 0,
        saved = viewer and interactionOf(viewer, video.id, 'save') and 1 or 0,
        viewed = viewer and interactionOf(viewer, video.id, 'view') and 1 or 0,
    }
end

m.cb.Register('tiktok:uploadVideo', function(source, number, data)
    local account = me(number)

    if not account then
        return { success = false, error = 'not_logged_in' }
    end

    data = type(data) == 'table' and data or {}

    local src = m.sv.Str(data.src, 500)
    local caption = m.sv.Str(data.caption, 300) or ''

    if not src or not m.media.IsMediaLinkAllowed(src) then
        return { success = false, error = 'invalid_src' }
    end

    if m.sv.IsBlacklisted(source, caption, 'Trendy') then
        return { success = false, error = 'invalid_caption' }
    end

    local video = videos:Insert({
        username = account.username,
        src = src,
        caption = caption,
        music = type(data.music) == 'string' and #data.music < 1000 and data.music or nil,
        metadata = type(data.metadata) == 'string' and #data.metadata < 2000 and data.metadata or nil,
        comment_count = 0,
        pinned = false,
        timestamp = m.sv.Now(),
    })

    return { success = true, id = video.id }
end, { default = { success = false } })

m.cb.Register('tiktok:deleteVideo', function(source, number, id)
    local account = me(number)
    local video = videos:Get(tonumber(id))
    local player = SEED.GetPlayer(source)

    if not video or not ((account and video.username == account.username) or (player and player:IsStaff())) then
        return { success = false, error = 'not_allowed' }
    end

    local commentIds = {}

    for _, row in ipairs(comments:Filter(function(r) return r.video_id == video.id end)) do
        commentIds[row.id] = true
        comments:Delete(row.id)
    end

    commentLikes:DeleteWhere(function(r) return commentIds[r.comment_id] end)
    interactions:DeleteWhere(function(r) return r.video_id == video.id end)
    notifs:DeleteWhere(function(r) return r.video_id == video.id end)
    videos:Delete(video.id)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:togglePinnedVideo', function(_, number, id, toggle)
    local account = me(number)
    local video = videos:Get(tonumber(id))

    if not account or not video or video.username ~= account.username then
        return { success = false, error = 'not_allowed' }
    end

    if toggle then
        local pinned = #videos:Filter(function(r) return r.username == account.username and r.pinned end)

        if pinned >= MAX_PINNED then
            return { success = false, error = 'max_pinned' }
        end
    end

    video.pinned = toggle == true
    videos:Save(video)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:getVideos', function(_, number, data, page)
    data = type(data) == 'table' and data or {}

    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local kind = data.type or 'recent'
    local username = type(data.username) == 'string' and data.username:lower() or nil
    local rows

    if username then
        local target = accountOf(username)

        if not target then
            return {}
        end

        if kind == 'liked' or kind == 'saved' then
            if kind == 'saved' and username ~= viewerName then
                return {}
            end

            if kind == 'liked' and not target.show_likes and username ~= viewerName then
                return {}
            end

            local wanted = kind == 'liked' and 'like' or 'save'
            rows = {}

            for _, row in ipairs(interactions:Filter(function(r) return r.username == username and r.kind == wanted end, true)) do
                local video = videos:Get(row.video_id)

                if video then
                    rows[#rows + 1] = video
                end
            end
        else
            rows = videos:Filter(function(r) return r.username == username end, true)

            table.sort(rows, function(a, b)
                if (a.pinned == true) ~= (b.pinned == true) then
                    return a.pinned == true
                end

                return a.id > b.id
            end)
        end
    elseif kind == 'following' then
        local followed = {}

        for _, row in ipairs(follows:Filter(function(r) return r.follower == viewerName end)) do
            followed[row.followed] = true
        end

        rows = videos:Filter(function(r) return followed[r.username] == true end, true)
    else
        rows = videos:Filter(function() return true end, true)

        if viewerName then
            local seen = {}

            for _, row in ipairs(interactions:Filter(function(r) return r.username == viewerName and r.kind == 'view' end)) do
                seen[row.video_id] = true
            end

            table.sort(rows, function(a, b)
                if (seen[a.id] == true) ~= (seen[b.id] == true) then
                    return not seen[a.id]
                end

                return a.id > b.id
            end)
        end
    end

    local perPage = username and 25 or 5
    local list = {}

    for _, video in ipairs(m.sv.Page(rows, page, perPage)) do
        list[#list + 1] = videoRow(video, viewerName)
    end

    return list
end, { default = {} })

m.cb.Register('tiktok:getVideo', function(_, number, id)
    local viewer = me(number)
    local video = videos:Get(tonumber(id))

    if not video then
        return { error = 'video_not_found' }
    end

    return { video = videoRow(video, viewer and viewer.username) }
end, { default = false })

m:OnNet('phone:tiktok:setViewed', function(source, id)
    local number = m.GetEquippedNumber(source)
    local account = number and me(number)
    local video = videos:Get(tonumber(id))

    if account and video and not interactionOf(account.username, video.id, 'view') then
        interactions:Insert({ username = account.username, video_id = video.id, kind = 'view', timestamp = m.sv.Now() })
    end
end)

m.cb.Register('tiktok:toggleVideoAction', function(_, number, kind, id, toggle)
    local account = me(number)
    local video = videos:Get(tonumber(id))

    if not account or not video or (kind ~= 'like' and kind ~= 'save') then
        return { success = false, error = 'invalid' }
    end

    local existing = interactionOf(account.username, video.id, kind)

    if toggle and not existing then
        interactions:Insert({ username = account.username, video_id = video.id, kind = kind, timestamp = m.sv.Now() })
        broadcast('phone:tiktok:updateVideoStats', kind, video.id, 'add')
        notify(video.username, account.username, kind, i18n('phone_backend_tiktok_' .. kind, account.username), { video_id = video.id })
    elseif not toggle and existing then
        interactions:Delete(existing.id)
        broadcast('phone:tiktok:updateVideoStats', kind, video.id, 'remove')
    end

    return { success = true }
end, { default = { success = false } })

local function commentRow(row, viewer, creator)
    local author = accountOf(row.username) or {}
    local likeCount, liked, creatorLiked = 0, 0, 0

    for _, like in pairs(commentLikes:All()) do
        if like.comment_id == row.id then
            likeCount = likeCount + 1

            if like.username == viewer then
                liked = 1
            end

            if like.username == creator then
                creatorLiked = 1
            end
        end
    end

    local video = videos:Get(row.video_id)

    return {
        id = row.id,
        username = author.username,
        name = author.display_name,
        avatar = author.profile_image,
        verified = author.verified == true,
        comment = row.comment,
        timestamp = row.timestamp,
        likes = likeCount,
        liked = liked,
        creator_liked = creatorLiked,
        reply_count = row.reply_count or 0,
        replyTo = row.reply_to,
        pinned = video ~= nil and video.pinned_comment == row.id,
    }
end

m.cb.Register('tiktok:getComments', function(_, number, videoId, replyTo, _, page)
    local viewer = me(number)
    local video = videos:Get(tonumber(videoId))

    if not video then
        return { success = false, error = 'video_not_found' }
    end

    replyTo = tonumber(replyTo)

    local rows = comments:Filter(function(r)
        return r.video_id == video.id and r.reply_to == replyTo
    end, replyTo == nil)

    if replyTo then
        table.sort(rows, function(a, b) return a.id < b.id end)
    elseif video.pinned_comment then
        table.sort(rows, function(a, b)
            if (a.id == video.pinned_comment) ~= (b.id == video.pinned_comment) then
                return a.id == video.pinned_comment
            end

            return a.id > b.id
        end)
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, replyTo and 50 or 15)) do
        list[#list + 1] = commentRow(row, viewer and viewer.username, video.username)
    end

    return { success = true, comments = list }
end, { default = { success = false } })

m.cb.Register('tiktok:postComment', function(source, number, videoId, replyTo, comment)
    local account = me(number)
    local video = videos:Get(tonumber(videoId))
    comment = m.sv.Str(comment, 300)

    if not account or not video or not comment or comment == '' then
        return { success = false, error = 'invalid' }
    end

    if m.sv.IsBlacklisted(source, comment, 'Trendy') then
        return { success = false, error = 'blacklisted' }
    end

    local parent = replyTo and comments:Get(tonumber(replyTo))

    if parent and parent.video_id ~= video.id then
        parent = nil
    end

    local row = comments:Insert({
        video_id = video.id,
        username = account.username,
        comment = comment,
        reply_to = parent and parent.id or nil,
        reply_count = 0,
        timestamp = m.sv.Now(),
    })

    video.comment_count = (video.comment_count or 0) + 1
    videos:Save(video)
    broadcast('phone:tiktok:updateVideoStats', 'comment', video.id, 'add')

    if parent then
        parent.reply_count = (parent.reply_count or 0) + 1
        comments:Save(parent)
        broadcast('phone:tiktok:updateCommentStats', 'reply', parent.id, 'add')
        notify(parent.username, account.username, 'reply', i18n('phone_backend_tiktok_replied_comment', account.username),
            { video_id = video.id, comment = comment })
    end

    if not parent or parent.username ~= video.username then
        notify(video.username, account.username, 'comment', i18n('phone_backend_tiktok_comment', account.username),
            { video_id = video.id, comment = comment })
    end

    return { success = true, id = row.id }
end, { default = { success = false } })

m.cb.Register('tiktok:deleteComment', function(source, number, id, videoId)
    local account = me(number)
    local row = comments:Get(tonumber(id))
    local video = videos:Get(tonumber(videoId))
    local player = SEED.GetPlayer(source)

    if not row or not video or row.video_id ~= video.id then
        return { success = false, error = 'not_found' }
    end

    local allowed = (account and (row.username == account.username or video.username == account.username))
        or (player and player:IsStaff())

    if not allowed then
        return { success = false, error = 'not_allowed' }
    end

    local removed = { [row.id] = true }

    for _, reply in ipairs(comments:Filter(function(r) return r.reply_to == row.id end)) do
        removed[reply.id] = true
        comments:Delete(reply.id)
    end

    comments:Delete(row.id)
    commentLikes:DeleteWhere(function(r) return removed[r.comment_id] end)

    local count = 0

    for _ in pairs(removed) do
        count = count + 1
    end

    video.comment_count = math.max(0, (video.comment_count or count) - count)

    if video.pinned_comment and removed[video.pinned_comment] then
        video.pinned_comment = nil
    end

    videos:Save(video)

    local parent = row.reply_to and comments:Get(row.reply_to)

    if parent then
        parent.reply_count = math.max(0, (parent.reply_count or 1) - 1)
        comments:Save(parent)
        broadcast('phone:tiktok:updateCommentStats', 'reply', parent.id, 'remove')
    end

    broadcast('phone:tiktok:updateVideoStats', 'comment', video.id, 'remove', count)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:setPinnedComment', function(_, number, commentId, videoId)
    local account = me(number)
    local video = videos:Get(tonumber(videoId))

    if not account or not video or video.username ~= account.username then
        return { success = false, error = 'not_allowed' }
    end

    commentId = tonumber(commentId)

    local row = commentId and comments:Get(commentId)

    if commentId and (not row or row.video_id ~= video.id) then
        return { success = false, error = 'not_found' }
    end

    video.pinned_comment = video.pinned_comment ~= commentId and commentId or nil
    videos:Save(video)

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:toggleLikeComment', function(_, number, id, toggle)
    local account = me(number)
    local row = comments:Get(tonumber(id))

    if not account or not row then
        return { success = false, error = 'not_found' }
    end

    local existing = commentLikes:First(function(r)
        return r.comment_id == row.id and r.username == account.username
    end)

    if toggle and not existing then
        commentLikes:Insert({ comment_id = row.id, username = account.username })
        broadcast('phone:tiktok:updateCommentStats', 'like', row.id, 'add')
        notify(row.username, account.username, 'like_comment', i18n('phone_backend_tiktok_liked_comment', account.username),
            { video_id = row.video_id, comment = row.comment })
    elseif not toggle and existing then
        commentLikes:Delete(existing.id)
        broadcast('phone:tiktok:updateCommentStats', 'like', row.id, 'remove')
    end

    return { success = true }
end, { default = { success = false } })

m.cb.Register('tiktok:getNotifications', function(_, number, page)
    local account = me(number)

    if not account then
        return { success = false, error = 'not_logged_in' }
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(notifs:Filter(function(r) return r.username == account.username end, true), page, 25)) do
        local from = accountOf(row.from)
        local video = row.video_id and videos:Get(row.video_id)

        if from then
            list[#list + 1] = {
                type = row.type,
                username = from.username,
                name = from.display_name,
                avatar = from.profile_image,
                verified = from.verified == true,
                isFollowing = followOf(account.username, from.username) ~= nil,
                followsYou = followOf(from.username, account.username) ~= nil,
                commentText = row.comment,
                videoId = video and video.id or nil,
                videoSrc = video and video.src or nil,
                timestamp = row.timestamp,
            }
        end
    end

    return { success = true, data = list }
end, { default = { success = false } })

local function channelBetween(a, b)
    return channels:First(function(row)
        return (row.members[1] == a and row.members[2] == b) or (row.members[1] == b and row.members[2] == a)
    end)
end

local function isMember(channel, username)
    return channel.members[1] == username or channel.members[2] == username
end

m.cb.Register('tiktok:getChannelId', function(_, number, username)
    local account = me(number)
    local target = accountOf(username)
    local channel = account and target and channelBetween(account.username, target.username)

    return { id = channel and channel.id or nil }
end, { default = {} })

m.cb.Register('tiktok:sendMessage', function(source, number, data)
    local account = me(number)
    data = type(data) == 'table' and data or {}

    local target = accountOf(data.username)
    local content = m.sv.Str(data.content, 1000)

    if not account or not target or target.username == account.username or not content or content == '' then
        return { success = false, error = 'invalid' }
    end

    if m.sv.IsBlacklisted(source, content, 'Trendy') then
        return { success = false, error = 'blacklisted' }
    end

    local channel = channelBetween(account.username, target.username)

    if not channel then
        channel = channels:Insert({ members = { account.username, target.username }, unread = {} })
    end

    local row = dms:Insert({ channel_id = channel.id, sender = account.username, content = content, timestamp = m.sv.Now() })

    channel.last_message = content
    channel.timestamp = row.timestamp
    channel.unread = type(channel.unread) == 'table' and channel.unread or {}
    channel.unread[target.username] = (channel.unread[target.username] or 0) + 1
    channels:Save(channel)

    for _, login in ipairs(m.sv.SourcesOfLogin(APP, target.username)) do
        m:EmitClient('phone:tiktok:receivedMessage', login.source, {
            id = row.id,
            channelId = channel.id,
            sender = account.username,
            name = account.display_name,
            avatar = account.profile_image,
            content = content,
            timestamp = row.timestamp,
        })

        m.SendNotification(login.number, {
            app = 'TikTok',
            title = account.display_name or account.username,
            content = content:match('^<!SHARED%-VIDEO') and '🎬' or content,
            store = false,
        })
    end

    return { success = true, id = row.id, channelId = channel.id }
end, { default = { success = false } })

m.cb.Register('tiktok:getRecentMessages', function(_, number)
    local account = me(number)

    if not account then
        return { success = false, error = 'not_logged_in' }
    end

    local list = {}

    for _, channel in ipairs(channels:Filter(function(r) return isMember(r, account.username) end)) do
        local other = accountOf(channel.members[1] == account.username and channel.members[2] or channel.members[1])

        if other then
            local profile = profileOf(other, account.username)

            list[#list + 1] = {
                id = channel.id,
                username = other.username,
                name = other.display_name,
                avatar = other.profile_image,
                verified = other.verified == true,
                last_message = channel.last_message,
                unread_messages = (channel.unread or {})[account.username] or 0,
                follower_count = profile.follower_count,
                following_count = profile.following_count,
                isFollowing = profile.isFollowing,
                timestamp = channel.timestamp,
            }
        end
    end

    table.sort(list, function(a, b) return (a.timestamp or 0) > (b.timestamp or 0) end)

    return { success = true, channels = list }
end, { default = { success = false } })

m.cb.Register('tiktok:getMessages', function(_, number, id, page)
    local account = me(number)
    local channel = channels:Get(tonumber(id))

    if not account or not channel or not isMember(channel, account.username) then
        return { success = true, messages = {} }
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(dms:Filter(function(r) return r.channel_id == channel.id end, true), page, 25)) do
        list[#list + 1] = { id = row.id, sender = row.sender, content = row.content, timestamp = row.timestamp }
    end

    return { success = true, messages = list }
end, { default = { success = false } })

m.cb.Register('tiktok:getUnreadMessages', function(_, number)
    local account = me(number)
    local unread = 0

    if account then
        for _, channel in ipairs(channels:Filter(function(r) return isMember(r, account.username) end)) do
            unread = unread + ((channel.unread or {})[account.username] or 0)
        end
    end

    return { success = true, unread = unread }
end, { default = { success = false } })

m:OnNet('phone:tiktok:clearUnreadMessages', function(source, id)
    local number = m.GetEquippedNumber(source)
    local account = number and me(number)
    local channel = channels:Get(tonumber(id))

    if account and channel and isMember(channel, account.username) and channel.unread and channel.unread[account.username] then
        channel.unread[account.username] = nil
        channels:Save(channel)
    end
end)
