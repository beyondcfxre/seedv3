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
local APP <const> = 'Instagram'

local accounts = m.Store('instapic_accounts')
local posts = m.Store('instapic_posts')
local comments = m.Store('instapic_comments')
local likes = m.Store('instapic_likes')
local follows = m.Store('instapic_follows')
local requests = m.Store('instapic_requests')
local notifs = m.Store('instapic_notifications')
local dms = m.Store('instapic_messages')
local stories = m.Store('instapic_stories')

local STORY_TTL <const> = 24 * 3600 * 1000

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

local function canSee(author, viewer)
    return not author.private or author.username == viewer or (viewer ~= nil and followOf(viewer, author.username) ~= nil)
end

local function userData(account)
    return {
        username = account.username,
        name = account.display_name,
        avatar = account.profile_image,
        verified = account.verified == true,
        private = account.private == true,
    }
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
        m.SendNotification(login.number, { app = 'Instagram', title = text, store = false })
    end
end

local function pushProfile(username, field, increment)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient('phone:instagram:updateProfileData', id, username, field, increment)
        end
    end
end

local function pushPost(postId, field, increment)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient('phone:instagram:updatePostData', id, postId, field, increment)
        end
    end
end

m.cb.Register('instagram:isLoggedIn', function(_, number)
    local account = me(number)

    if not account then
        return false
    end

    local data = userData(account)
    data.bio = account.bio

    return data
end, { default = false })

m.cb.Register('instagram:createAccount', function(source, number, name, username, password)
    username = type(username) == 'string' and username:lower() or nil
    name = m.sv.Str(name, 30)

    local pattern = CFG.UsernameFilter and CFG.UsernameFilter.LuaPattern or '^[%w]+$'

    if not username or #username < 3 or #username > 20 or not username:match(pattern)
        or m.sv.IsBlacklisted(source, username .. ' ' .. (name or ''), 'InstaPic') then
        return { success = false, error = 'USERNAME_NOT_ALLOWED' }
    end

    if not name or name == '' or type(password) ~= 'string' or #password < 3 then
        return { success = false, error = 'phone.apps.instagram.error' }
    end

    if accountOf(username) then
        return { success = false, error = 'phone.apps.instagram.username_taken' }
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

    if auto and auto.Enabled and auto.InstaPic and auto.InstaPic.Enabled then
        for _, other in ipairs(auto.InstaPic.Accounts or {}) do
            if accountOf(other) then
                follows:Insert({ follower = username, followed = other:lower() })
            end
        end
    end

    return { success = true }
end, { default = { success = false } })

m.cb.Register('instagram:logIn', function(_, number, username, password)
    local account = accountOf(username)

    if not account then
        return { success = false, error = 'phone.apps.instagram.invalid_username' }
    end

    if type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return { success = false, error = 'phone.apps.instagram.incorrect_password' }
    end

    m.sv.SetLogin(number, APP, account.username)

    local data = userData(account)
    data.bio = account.bio

    return { success = true, account = data }
end, { default = { success = false } })

m.cb.Register('instagram:signOut', function(_, number)
    m.sv.SetLogin(number, APP, nil)

    return true
end, { default = false })

m.cb.Register('instagram:changePassword', function(_, number, oldPassword, newPassword)
    local account = me(number)

    if not account or not (CFG.ChangePassword or {}).InstaPic
        or type(oldPassword) ~= 'string' or not VerifyPasswordHash(oldPassword, account.password)
        or type(newPassword) ~= 'string' or #newPassword < 3 then
        return false
    end

    account.password = GetPasswordHash(newPassword)
    accounts:Save(account)
    m.sv.LogoutEverywhere(APP, account.username, number, 'instagram')

    return true
end, { default = false })

m.cb.Register('instagram:deleteAccount', function(_, number, password)
    local account = me(number)

    if not account or not (CFG.DeleteAccount or {}).InstaPic
        or type(password) ~= 'string' or not VerifyPasswordHash(password, account.password) then
        return false
    end

    local username = account.username

    posts:DeleteWhere(function(row) return row.username == username end)
    comments:DeleteWhere(function(row) return row.username == username end)
    likes:DeleteWhere(function(row) return row.username == username end)
    follows:DeleteWhere(function(row) return row.follower == username or row.followed == username end)
    requests:DeleteWhere(function(row) return row.requester == username or row.requested == username end)
    notifs:DeleteWhere(function(row) return row.username == username or row.from == username end)
    dms:DeleteWhere(function(row) return row.sender == username or row.recipient == username end)
    stories:DeleteWhere(function(row) return row.username == username end)
    accounts:Delete(account.id)

    m.sv.LogoutEverywhere(APP, username, nil, 'instagram')

    return true
end, { default = false })

m.cb.Register('instagram:updateProfile', function(source, number, data)
    local account = me(number)

    if not account or type(data) ~= 'table' then
        return false
    end

    local name = m.sv.Str(data.name, 30)
    local bio = m.sv.Str(data.bio, 150)

    if not name or name == '' or m.sv.IsBlacklisted(source, name .. ' ' .. (bio or ''), 'InstaPic') then
        return false
    end

    local avatar = m.sv.Str(data.avatar, 500)

    account.display_name = name
    account.bio = bio
    account.profile_image = avatar and m.media.IsMediaLinkAllowed(avatar) and avatar or nil

    if account.private and data.private == false then
        for _, request in ipairs(requests:Filter(function(r) return r.requested == account.username end)) do
            follows:Insert({ follower = request.requester, followed = account.username })
            requests:Delete(request.id)
        end
    end

    account.private = data.private == true
    accounts:Save(account)

    return true
end, { default = false })

local function activeStories(username)
    local since = m.sv.Now() - STORY_TTL

    return stories:Filter(function(row)
        return row.username == username and (row.timestamp or 0) >= since
    end)
end

m.cb.Register('instagram:getProfile', function(_, number, username)
    local account = accountOf(username)

    if not account then
        return false
    end

    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local data = userData(account)
    local count = { posts = 0, followers = 0, following = 0 }

    for _, post in pairs(posts:All()) do
        if post.username == account.username then
            count.posts = count.posts + 1
        end
    end

    for _, row in pairs(follows:All()) do
        if row.followed == account.username then
            count.followers = count.followers + 1
        end

        if row.follower == account.username then
            count.following = count.following + 1
        end
    end

    data.bio = account.bio
    data.posts = count.posts
    data.followers = count.followers
    data.following = count.following
    data.isFollowing = viewerName ~= nil and followOf(viewerName, account.username) ~= nil
    data.requested = viewerName ~= nil and requests:First(function(r)
        return r.requester == viewerName and r.requested == account.username
    end) ~= nil
    data.story = canSee(account, viewerName) and #activeStories(account.username) > 0 or nil

    return data
end, { default = false })

m.cb.Register('instagram:search', function(_, _, query, page)
    query = type(query) == 'string' and query:lower() or ''

    if query == '' then
        return {}
    end

    local rows = accounts:Filter(function(row)
        return row.username:find(query, 1, true) ~= nil or (row.display_name or ''):lower():find(query, 1, true) ~= nil
    end)

    table.sort(rows, function(a, b) return a.username < b.username end)

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 25)) do
        list[#list + 1] = userData(row)
    end

    return list
end, { default = {} })

m.cb.Register('instagram:toggleFollow', function(_, number, username, following)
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

                for _, login in ipairs(m.sv.SourcesOfLogin(APP, target.username)) do
                    m.SendNotification(login.number, {
                        app = 'Instagram',
                        title = i18n('phone_backend_instagram_new_follow_request_title'),
                        content = i18n('phone_backend_instagram_new_follow_request_description', account.display_name, account.username),
                    })
                end
            end

            return true
        end

        follows:Insert({ follower = account.username, followed = target.username })
        pushProfile(target.username, 'followers', true)
        notify(target.username, account.username, 'follow', i18n('phone_backend_instagram_new_follower', account.username))
    elseif follow then
        follows:Delete(follow.id)
        pushProfile(target.username, 'followers', false)
    end

    return true
end, { default = false })

m.cb.Register('instagram:getFollowRequests', function(_, number, page)
    local account = me(number)

    if not account then
        return {}
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(requests:Filter(function(r) return r.requested == account.username end, true), page, 15)) do
        local requester = accountOf(row.requester)

        if requester then
            list[#list + 1] = userData(requester)
        end
    end

    return list
end, { default = {} })

m.cb.Register('instagram:handleFollowRequest', function(_, number, username, accept)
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
        follows:Insert({ follower = username, followed = account.username })

        for _, login in ipairs(m.sv.SourcesOfLogin(APP, username)) do
            m.SendNotification(login.number, {
                app = 'Instagram',
                title = i18n('phone_backend_instagram_follow_request_accepted_title'),
                content = i18n('phone_backend_instagram_follow_request_accepted_description', account.display_name, account.username),
            })
        end
    end

    return true
end, { default = false })

m.cb.Register('instagram:getData', function(_, number, kind, data)
    data = type(data) == 'table' and data or {}

    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local names = {}

    if kind == 'followers' or kind == 'following' then
        local target = accountOf(data.username)

        if not target or not canSee(target, viewerName) then
            return {}
        end

        for _, row in ipairs(follows:Filter(function(r)
            return (kind == 'followers' and r.followed == target.username) or (kind == 'following' and r.follower == target.username)
        end, true)) do
            names[#names + 1] = kind == 'followers' and row.follower or row.followed
        end
    elseif kind == 'likes' then
        local postId = tonumber(data.postId or data.id)
        local isComment = data.isComment == true

        for _, row in ipairs(likes:Filter(function(r) return r.target == postId and (r.comment == true) == isComment end, true)) do
            names[#names + 1] = row.username
        end
    end

    local list = {}

    for _, username in ipairs(m.sv.Page(names, data.page, 20)) do
        local account = accountOf(username)

        if account then
            local entry = userData(account)
            entry.isFollowing = viewerName ~= nil and followOf(viewerName, account.username) ~= nil
            list[#list + 1] = entry
        end
    end

    return list
end, { default = {} })

local function postRow(post, viewer)
    local author = accountOf(post.username) or {}

    return {
        id = post.id,
        username = author.username,
        name = author.display_name,
        avatar = author.profile_image,
        verified = author.verified == true,
        caption = post.caption,
        media = json.encode(post.media or {}),
        location = post.location,
        like_count = post.like_count or 0,
        comment_count = post.comment_count or 0,
        timestamp = post.timestamp,
        liked = viewer ~= nil and likes:First(function(r)
            return r.username == viewer and r.target == post.id and not r.comment
        end) ~= nil,
    }
end

m.cb.Register('instagram:createPost', function(source, number, images, caption, location)
    local account = me(number)

    if not account then
        return false
    end

    if type(images) == 'string' then
        local ok, decoded = pcall(json.decode, images)
        images = ok and decoded or nil
    end

    local media = {}

    for _, link in ipairs(type(images) == 'table' and images or {}) do
        if type(link) == 'table' then
            link = link.src
        end

        if type(link) == 'string' and #media < 10 and m.media.IsMediaLinkAllowed(link) then
            media[#media + 1] = link
        end
    end

    caption = m.sv.Str(caption, 2200) or ''

    if #media == 0 or m.sv.IsBlacklisted(source, caption, 'InstaPic') then
        return false
    end

    local post = posts:Insert({
        username = account.username,
        media = media,
        caption = caption,
        location = m.sv.Str(location, 50),
        like_count = 0,
        comment_count = 0,
        timestamp = m.sv.Now(),
    })

    pushProfile(account.username, 'posts', true)

    return post.id
end, { default = false })

m.cb.Register('instagram:deletePost', function(source, number, id)
    local account = me(number)
    local post = posts:Get(tonumber(id))
    local player = SEED.GetPlayer(source)

    if not post or not ((account and post.username == account.username) or (player and player:IsStaff())) then
        return false
    end

    local commentIds = {}

    for _, row in ipairs(comments:Filter(function(r) return r.post_id == post.id end)) do
        commentIds[row.id] = true
        comments:Delete(row.id)
    end

    likes:DeleteWhere(function(r)
        return (not r.comment and r.target == post.id) or (r.comment and commentIds[r.target])
    end)
    notifs:DeleteWhere(function(r) return r.post_id == post.id end)
    posts:Delete(post.id)
    pushProfile(post.username, 'posts', false)

    return true
end, { default = false })

m.cb.Register('instagram:getPosts', function(_, number, filters, page)
    filters = type(filters) == 'table' and filters or {}

    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local perPage = filters.profile and 15 or 25
    local followed

    if filters.following and viewerName then
        followed = { [viewerName] = true }

        for _, row in ipairs(follows:Filter(function(r) return r.follower == viewerName end)) do
            followed[row.followed] = true
        end
    end

    local username = type(filters.username) == 'string' and filters.username:lower() or nil

    local rows = posts:Filter(function(post)
        if filters.profile and post.username ~= username then
            return false
        end

        if followed and not followed[post.username] then
            return false
        end

        local author = accountOf(post.username)

        return author ~= nil and canSee(author, viewerName)
    end, true)

    local list = {}

    for _, post in ipairs(m.sv.Page(rows, page, perPage)) do
        list[#list + 1] = postRow(post, viewerName)
    end

    return list
end, { default = {} })

m.cb.Register('instagram:getPost', function(_, number, id)
    local viewer = me(number)
    local post = posts:Get(tonumber(id))
    local author = post and accountOf(post.username)

    if not post or not author or not canSee(author, viewer and viewer.username) then
        return false
    end

    return postRow(post, viewer and viewer.username)
end, { default = false })

m.cb.Register('instagram:toggleLike', function(_, number, id, toggle, isComment)
    local account = me(number)
    id = tonumber(id)
    isComment = isComment == true

    local target = id and (isComment and comments:Get(id) or posts:Get(id))

    if not account or not target then
        return false
    end

    local existing = likes:First(function(r)
        return r.username == account.username and r.target == id and (r.comment == true) == isComment
    end)

    if toggle and not existing then
        likes:Insert({ username = account.username, target = id, comment = isComment, timestamp = m.sv.Now() })
        target.like_count = (target.like_count or 0) + 1

        if isComment then
            comments:Save(target)
            notify(target.username, account.username, 'like_comment',
                i18n('phone_backend_instagram_liked_comment', account.username), { post_id = target.post_id, comment = target.comment })
        else
            posts:Save(target)
            pushPost(target.id, 'like_count', true)
            notify(target.username, account.username, 'like_photo',
                i18n('phone_backend_instagram_liked_photo', account.username), { post_id = target.id })
        end
    elseif not toggle and existing then
        likes:Delete(existing.id)
        target.like_count = math.max(0, (target.like_count or 1) - 1)

        if isComment then
            comments:Save(target)
        else
            posts:Save(target)
            pushPost(target.id, 'like_count', false)
        end
    end

    if isComment then
        for _, playerId in ipairs(GetPlayers()) do
            local pid = tonumber(playerId)

            if m.GetEquippedNumber(pid) and (toggle and not existing or not toggle and existing) then
                m:EmitClient('phone:instagram:updateCommentLikes', pid, id, toggle == true)
            end
        end
    end

    return toggle == true
end, { default = false })

m.cb.Register('instagram:getComments', function(_, number, postId, page)
    local viewer = me(number)
    local viewerName = viewer and viewer.username
    postId = tonumber(postId)

    local rows = comments:Filter(function(r) return r.post_id == postId end, true)
    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, 25)) do
        local author = accountOf(row.username) or {}

        list[#list + 1] = {
            id = row.id,
            username = author.username,
            profile_image = author.profile_image,
            verified = author.verified == true,
            comment = row.comment,
            timestamp = row.timestamp,
            like_count = row.like_count or 0,
            liked = viewerName ~= nil and likes:First(function(r)
                return r.username == viewerName and r.target == row.id and r.comment == true
            end) ~= nil,
        }
    end

    return list
end, { default = {} })

m.cb.Register('instagram:postComment', function(source, number, postId, comment)
    local account = me(number)
    local post = posts:Get(tonumber(postId))
    comment = m.sv.Str(comment, 500)

    if not account or not post or not comment or comment == '' or m.sv.IsBlacklisted(source, comment, 'InstaPic') then
        return false
    end

    local row = comments:Insert({
        post_id = post.id,
        username = account.username,
        comment = comment,
        like_count = 0,
        timestamp = m.sv.Now(),
    })

    post.comment_count = (post.comment_count or 0) + 1
    posts:Save(post)
    pushPost(post.id, 'comment_count', true)
    notify(post.username, account.username, 'comment',
        i18n('phone_backend_instagram_commented', account.username), { post_id = post.id, comment = comment })

    return row.id
end, { default = false })

m.cb.Register('instagram:getNotifications', function(_, number, page)
    local account = me(number)

    if not account then
        return { notifications = {} }
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(notifs:Filter(function(r) return r.username == account.username end, true), page, 15)) do
        local from = accountOf(row.from)
        local post = row.post_id and posts:Get(row.post_id)

        if from then
            list[#list + 1] = {
                type = row.type,
                username = from.username,
                name = from.display_name,
                avatar = from.profile_image,
                verified = from.verified == true,
                postId = post and post.id or nil,
                photo = post and post.media and post.media[1] or nil,
                comment = row.comment,
                isFollowing = followOf(account.username, from.username) ~= nil,
                timestamp = row.timestamp,
            }
        end
    end

    local pending = #requests:Filter(function(r) return r.requested == account.username end)

    return { notifications = list, requests = pending }
end, { default = { notifications = {} } })

m.cb.Register('instagram:sendMessage', function(source, number, username, message)
    local account = me(number)
    local target = accountOf(username)

    if not account or not target or target.username == account.username or type(message) ~= 'table' then
        return false
    end

    local content = m.sv.Str(message.content, 1000) or ''
    local attachments = {}

    for _, link in ipairs(type(message.attachments) == 'table' and message.attachments or {}) do
        if type(link) == 'string' and #attachments < 4 and m.media.IsMediaLinkAllowed(link) then
            attachments[#attachments + 1] = link
        end
    end

    if (content == '' and #attachments == 0) or m.sv.IsBlacklisted(source, content, 'InstaPic') then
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
        m:EmitClient('phone:instagram:newMessage', login.source, {
            id = row.id,
            sender = account.username,
            recipient = target.username,
            content = content,
            attachments = attachments,
            timestamp = row.timestamp,
        })

        m.SendNotification(login.number, {
            app = 'Instagram',
            title = account.username,
            content = content ~= '' and content or '📷',
            store = false,
        })
    end

    return true
end, { default = false })

m.cb.Register('instagram:getMessages', function(_, number, username, page)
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
            recipient = row.recipient,
            content = row.content,
            attachments = row.attachments or {},
            timestamp = row.timestamp,
        }
    end

    return list
end, { default = {} })

m.cb.Register('instagram:getRecentMessages', function(_, number, page)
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
                id = row.id,
                username = otherAccount.username,
                name = otherAccount.display_name,
                avatar = otherAccount.profile_image,
                verified = otherAccount.verified == true,
                content = row.content ~= '' and row.content or '📷',
                timestamp = row.timestamp,
            }
        end
    end

    table.sort(list, function(a, b) return a.timestamp > b.timestamp end)

    return m.sv.Page(list, page, 25)
end, { default = {} })

m.cb.Register('instagram:canCreateStory', function(_, number)
    return me(number) ~= nil
end, { default = false })

m.cb.Register('instagram:addToStory', function(_, number, media, metadata)
    local account = me(number)
    media = m.sv.Str(media, 500)

    if not account or not media or not m.media.IsMediaLinkAllowed(media) then
        return false
    end

    return stories:Insert({
        username = account.username,
        image = media,
        metadata = type(metadata) == 'table' and metadata or nil,
        viewers = {},
        timestamp = m.sv.Now(),
    }).id
end, { default = false })

m.cb.Register('instagram:removeFromStory', function(_, number, id)
    local account = me(number)
    local row = stories:Get(tonumber(id))

    if not account or not row or row.username ~= account.username then
        return false
    end

    stories:Delete(row.id)

    return true
end, { default = false })

m.cb.Register('instagram:getStories', function(_, number)
    local viewer = me(number)
    local viewerName = viewer and viewer.username

    if not viewerName then
        return {}
    end

    local followed = { [viewerName] = true }

    for _, row in ipairs(follows:Filter(function(r) return r.follower == viewerName end)) do
        followed[row.followed] = true
    end

    local byUser = {}

    for _, row in pairs(stories:All()) do
        if followed[row.username] and (row.timestamp or 0) >= m.sv.Now() - STORY_TTL then
            local entry = byUser[row.username]

            if not entry then
                local author = accountOf(row.username)

                if author then
                    entry = { id = author.id, username = author.username, avatar = author.profile_image, verified = author.verified == true, seen = 1 }
                    byUser[row.username] = entry
                end
            end

            if entry and not (row.viewers or {})[viewerName] and row.username ~= viewerName then
                entry.seen = 0
            end
        end
    end

    local list = {}

    for _, entry in pairs(byUser) do
        list[#list + 1] = entry
    end

    return list
end, { default = {} })

m.cb.Register('instagram:getStory', function(_, number, username)
    local viewer = me(number)
    local viewerName = viewer and viewer.username
    local author = accountOf(username)

    if not author or not canSee(author, viewerName) then
        return {}
    end

    local rows = activeStories(author.username)
    table.sort(rows, function(a, b) return a.id < b.id end)

    local list = {}

    for _, row in ipairs(rows) do
        local views = 0

        for _ in pairs(row.viewers or {}) do
            views = views + 1
        end

        list[#list + 1] = {
            id = row.id,
            image = row.image,
            metadata = row.metadata,
            timestamp = row.timestamp,
            seen = viewerName ~= nil and (row.viewers or {})[viewerName] ~= nil,
            views = author.username == viewerName and views or nil,
        }
    end

    return list
end, { default = {} })

m.cb.Register('instagram:viewedStory', function(_, number, id)
    local viewer = me(number)
    local row = stories:Get(tonumber(id))

    if not viewer or not row or row.username == viewer.username then
        return false
    end

    row.viewers = type(row.viewers) == 'table' and row.viewers or {}

    if not row.viewers[viewer.username] then
        row.viewers[viewer.username] = m.sv.Now()
        stories:Save(row)
    end

    return true
end, { default = false })

m.cb.Register('instagram:getViewers', function(_, number, id, page)
    local account = me(number)
    local row = stories:Get(tonumber(id))

    if not account or not row or row.username ~= account.username then
        return {}
    end

    local names = {}

    for username, at in pairs(row.viewers or {}) do
        names[#names + 1] = { username = username, at = at }
    end

    table.sort(names, function(a, b) return a.at > b.at end)

    local list = {}

    for _, entry in ipairs(m.sv.Page(names, page, 15)) do
        local viewer = accountOf(entry.username)

        if viewer then
            list[#list + 1] = userData(viewer)
        end
    end

    return list
end, { default = {} })

CreateThread(function()
    while true do
        Wait(10 * 60 * 1000)

        local limit = m.sv.Now() - STORY_TTL

        stories:DeleteWhere(function(row)
            return (row.timestamp or 0) < limit
        end)
    end
end)

local lives = {}

local liveOf = {}

local guestOf = {}

local function livesPayload()
    local payload = {}

    for username, live in pairs(lives) do
        local account = accountOf(username) or {}
        local participants = {}

        for guest, info in pairs(live.guests) do
            local guestAccount = accountOf(guest) or {}

            participants[#participants + 1] = {
                username = guest,
                name = guestAccount.display_name,
                avatar = guestAccount.profile_image,
                verified = guestAccount.verified == true,
                id = info.id,
            }

            payload[guest] = { participant = username }
        end

        local viewers = 0

        for _ in pairs(live.viewers) do
            viewers = viewers + 1
        end

        payload[username] = {
            name = account.display_name,
            avatar = account.profile_image,
            verified = account.verified == true,
            id = live.id,
            participants = participants,
            viewers = viewers,
        }
    end

    return payload
end

local function broadcastLives()
    local payload = livesPayload()

    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)

        if m.GetEquippedNumber(id) then
            m:EmitClient('phone:instagram:updateLives', id, payload)
        end
    end
end

local function streamerSources(live)
    local list = { live.source }

    for _, info in pairs(live.guests) do
        list[#list + 1] = info.source
    end

    return list
end

local function pushViewers(live)
    local count = 0

    for _ in pairs(live.viewers) do
        count = count + 1
    end

    for _, source in ipairs(streamerSources(live)) do
        m:EmitClient('phone:instagram:updateViewers', source, live.username, count)
    end

    for viewer in pairs(live.viewers) do
        m:EmitClient('phone:instagram:updateViewers', viewer, live.username, count)
    end
end

local function stopViewing(live, viewer)
    if not live.viewers[viewer] then
        return
    end

    live.viewers[viewer] = nil

    for _, source in ipairs(streamerSources(live)) do
        m:EmitClient('phone:phone:removeVoiceTarget', source, { viewer })
    end

    pushViewers(live)
end

local function endLive(username)
    local live = lives[username]

    if not live then
        return
    end

    lives[username] = nil
    liveOf[live.source] = nil

    for guest, info in pairs(live.guests) do
        guestOf[guest] = nil
        liveOf[info.source] = nil
        m:EmitClient('phone:instagram:removedLive', info.source)
    end

    local streamers = streamerSources(live)

    for viewer in pairs(live.viewers) do
        for _, source in ipairs(streamers) do
            m:EmitClient('phone:phone:removeVoiceTarget', source, { viewer })
        end

        m:EmitClient('phone:instagram:endLive', viewer, username)
    end

    broadcastLives()
end

local function leaveLive(host, guest)
    local live = lives[host]
    local info = live and live.guests[guest]

    if not info then
        return
    end

    live.guests[guest] = nil
    guestOf[guest] = nil
    liveOf[info.source] = nil

    for viewer in pairs(live.viewers) do
        m:EmitClient('phone:phone:removeVoiceTarget', info.source, { viewer })
        m:EmitClient('phone:instagram:leftLive', viewer, host, guest, info.source)
    end

    for _, source in ipairs(streamerSources(live)) do
        m:EmitClient('phone:instagram:leftLive', source, host, guest, info.source)
    end

    broadcastLives()
end

m.cb.Register('instagram:getLives', function()
    return livesPayload()
end, { default = {} })

m.cb.Register('instagram:canGoLive', function(_, number)
    local account = me(number)

    return account ~= nil and lives[account.username] == nil and guestOf[account.username] == nil
end, { default = false })

m.cb.Register('instagram:startLive', function(source, number, id)
    local account = me(number)

    if not account or lives[account.username] or liveOf[source] or id == nil then
        return false
    end

    lives[account.username] = {
        username = account.username,
        source = source,
        id = id,
        guests = {},
        viewers = {},
        invited = {},
    }

    liveOf[source] = account.username
    broadcastLives()

    local everyone = CFG.InstaPicLiveNotifications == true
    local text = i18n('phone_backend_instagram_started_live', account.username)

    for _, playerId in ipairs(GetPlayers()) do
        local target = tonumber(playerId)
        local targetNumber = target ~= source and m.GetEquippedNumber(target)
        local login = targetNumber and m.sv.GetLogin(targetNumber, APP)

        if login and (everyone or followOf(login, account.username)) then
            m.SendNotification(targetNumber, { app = 'Instagram', title = text, store = false })
        end
    end

    return true
end, { default = false })

m.cb.Register('instagram:endLive', function(source)
    local username = liveOf[source]

    if not username then
        return true
    end

    if lives[username] and lives[username].source == source then
        endLive(username)
    elseif guestOf[username] then
        leaveLive(guestOf[username], username)
    end

    return true
end, { default = true, noPhone = true, locked = true })

m.cb.Register('instagram:viewLive', function(source, number, username)
    local live = type(username) == 'string' and lives[username:lower()]
    local viewer = me(number)

    if not live or not viewer then
        return false
    end

    for _, other in pairs(lives) do
        stopViewing(other, source)
    end

    live.viewers[source] = viewer.username

    local sources = {}

    for _, info in pairs(live.guests) do
        sources[#sources + 1] = info.source
    end

    for _, streamer in ipairs(streamerSources(live)) do
        m:EmitClient('phone:phone:addVoiceTarget', streamer, { sources = { source } })
    end

    pushViewers(live)

    local count = 0

    for _ in pairs(live.viewers) do
        count = count + 1
    end

    return { host = live.source, sources = sources, viewers = count }
end, { default = false })

m.cb.Register('instagram:stopViewing', function(source, _, username)
    local live = type(username) == 'string' and lives[username:lower()]

    if live then
        stopViewing(live, source)
    end

    return true
end, { default = true, noPhone = true, locked = true })

m.cb.Register('instagram:getLiveViewers', function(_, _, username)
    local live = type(username) == 'string' and lives[username:lower()]
    local list = {}

    for _, viewerName in pairs(live and live.viewers or {}) do
        local account = accountOf(viewerName)

        if account then
            list[#list + 1] = userData(account)
        end
    end

    return list
end, { default = {} })

m.cb.Register('instagram:joinLive', function(source, number, host, streamId)
    local account = me(number)
    local live = type(host) == 'string' and lives[host:lower()]

    if not account or not live or not live.invited[account.username] or liveOf[source] or streamId == nil then
        return false
    end

    live.invited[account.username] = nil
    live.viewers[source] = nil
    live.guests[account.username] = { source = source, id = streamId }
    guestOf[account.username] = live.username
    liveOf[source] = account.username

    local guest = {
        host = live.username,
        username = account.username,
        name = account.display_name,
        avatar = account.profile_image,
        verified = account.verified == true,
        id = streamId,
        source = source,
    }

    local viewers = {}

    for viewer in pairs(live.viewers) do
        viewers[#viewers + 1] = viewer
        m:EmitClient('phone:instagram:joinedLive', viewer, guest)
    end

    if #viewers > 0 then
        m:EmitClient('phone:phone:addVoiceTarget', source, { sources = viewers })
    end

    for _, streamer in ipairs(streamerSources(live)) do
        if streamer ~= source then
            m:EmitClient('phone:instagram:joinedLive', streamer, guest)
        end
    end

    broadcastLives()

    return true
end, { default = false })

m:OnNet('phone:instagram:inviteLive', function(source, username)
    local host = liveOf[source]
    local live = host and lives[host]
    local target = accountOf(username)

    if not live or live.source ~= source or not target then
        return
    end

    live.invited[target.username] = true

    for _, login in ipairs(m.sv.SourcesOfLogin(APP, target.username)) do
        m:EmitClient('phone:instagram:invitedLive', login.source, live.username)
    end
end)

m:OnNet('phone:instagram:removeLive', function(source, username)
    local host = liveOf[source]
    local live = host and lives[host]

    if live and live.source == source and type(username) == 'string' then
        leaveLive(live.username, username:lower())
    end
end)

m:OnNet('phone:instagram:sendLiveMessage', function(source, data)
    if type(data) ~= 'table' or type(data.live) ~= 'string' then
        return
    end

    local live = lives[data.live:lower()]
    local number = m.GetEquippedNumber(source)
    local account = number and me(number)
    local content = m.sv.Str(data.content, 200)

    if not live or not account or not content or content == '' or m.sv.IsBlacklisted(source, content, 'InstaPic') then
        return
    end

    local message = {
        user = userData(account),
        live = live.username,
        content = content,
    }

    local targets = streamerSources(live)

    for viewer in pairs(live.viewers) do
        targets[#targets + 1] = viewer
    end

    for _, target in ipairs(targets) do
        m:EmitClient('phone:instagram:addLiveMessage', target, message)
    end
end)

m:OnNet('phone:instagram:addCall', function() end)

function m.sv.SharesLive(a, b)
    for _, live in pairs(lives) do
        local inA, inB = live.viewers[a] ~= nil, live.viewers[b] ~= nil

        for _, streamer in ipairs(streamerSources(live)) do
            inA = inA or streamer == a
            inB = inB or streamer == b
        end

        if inA and inB then
            return true
        end
    end

    return false
end

local function viewersOf(host)
    local live = type(host) == 'string' and (lives[host:lower()] or lives[guestOf[host:lower()] or ''])
    local list = {}

    for viewer in pairs(live and live.viewers or {}) do
        list[#list + 1] = viewer
    end

    return list
end

m:OnNet('phone:instagram:enteredLiveProximity', function(source, host)
    local viewers = viewersOf(host)

    if #viewers > 0 then
        m:EmitClient('phone:phone:addVoiceTarget', source, { sources = viewers })
    end
end)

m:OnNet('phone:instagram:leftLiveProximity', function(source, host)
    local viewers = viewersOf(host)

    if #viewers > 0 then
        m:EmitClient('phone:phone:removeVoiceTarget', source, viewers)
    end
end)

local function dropFromLives(source)
    local username = liveOf[source]

    if username then
        if lives[username] and lives[username].source == source then
            endLive(username)
        elseif guestOf[username] then
            leaveLive(guestOf[username], username)
        end
    end

    for _, live in pairs(lives) do
        stopViewing(live, source)
    end
end

AddEventHandler('playerDropped', function()
    dropFromLives(source)
end)

m:On('phoneChanged', function(source)
    dropFromLives(source)
end)
