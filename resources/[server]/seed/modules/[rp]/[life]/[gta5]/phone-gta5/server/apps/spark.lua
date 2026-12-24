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

local profiles = m.Store('spark_profiles')
local swipes = m.Store('spark_swipes')
local matches = m.Store('spark_matches')
local messages = m.Store('spark_messages')

local function cleanPhotos(photos)
    local list = {}

    for _, link in ipairs(type(photos) == 'table' and photos or {}) do
        if type(link) == 'string' and #list < 6 and m.media.IsMediaLinkAllowed(link) then
            list[#list + 1] = link
        end
    end

    return list
end

local function cleanProfile(source, data)
    if type(data) ~= 'table' then
        return nil
    end

    local name = m.sv.Str(data.name, 30)
    local bio = m.sv.Str(data.bio, 500)
    local photos = cleanPhotos(data.photos)

    if not name or #name < 2 or not bio or #photos == 0 then
        return nil
    end

    if m.sv.IsBlacklisted(source, name .. ' ' .. bio, 'Spark') then
        return nil
    end

    return {
        name = name,
        bio = bio,
        photos = photos,
        dob = type(data.dob) == 'string' and data.dob:match('^%d%d%d%d%-%d%d%-%d%d$') and data.dob or nil,
        is_male = data.isMale == true,
        show_men = data.showMen == true,
        show_women = data.showWomen == true,
        active = data.active ~= false,
    }
end

local function accountData(profile)
    return {
        name = profile.name,
        bio = profile.bio,
        photos = profile.photos,
        dob = profile.dob,
        isMale = profile.is_male,
        showMen = profile.show_men,
        showWomen = profile.show_women,
        active = profile.active,
    }
end

local function matchOf(a, b)
    return matches:First(function(row)
        return (row.a == a and row.b == b) or (row.a == b and row.b == a)
    end)
end

m.cb.Register('spark:isLoggedIn', function(_, number)
    local profile = profiles:Get(number)

    return profile and accountData(profile) or false
end, { default = false })

m.cb.Register('spark:createAccount', function(source, number, data)
    if profiles:Get(number) then
        return false
    end

    local profile = cleanProfile(source, data)

    if not profile or not profile.dob then
        return false
    end

    profile.id = number
    profile.created_at = m.sv.Now()
    profiles:Save(profile)

    return true
end, { default = false })

m.cb.Register('spark:updateAccount', function(source, number, data)
    local current = profiles:Get(number)
    local profile = current and cleanProfile(source, data)

    if not profile then
        return false
    end

    profile.id = number
    profile.dob = profile.dob or current.dob
    profile.created_at = current.created_at
    profiles:Save(profile)

    return true
end, { default = false })

m.cb.Register('spark:deleteAccount', function(_, number)
    if not (CFG.DeleteAccount or {}).Spark or not profiles:Get(number) then
        return false
    end

    profiles:Delete(number)
    swipes:DeleteWhere(function(row) return row.from == number or row.to == number end)

    local removed = {}

    for _, row in ipairs(matches:Filter(function(r) return r.a == number or r.b == number end)) do
        removed[row.id] = true
        matches:Delete(row.id)
    end

    messages:DeleteWhere(function(row) return removed[row.match_id] end)

    return true
end, { default = false })

local function wants(viewer, other)
    return (other.is_male and viewer.show_men) or (not other.is_male and viewer.show_women)
end

m.cb.Register('spark:getFeed', function(_, number, page)
    local me = profiles:Get(number)

    if not me then
        return {}
    end

    local swiped = {}

    for _, row in ipairs(swipes:Filter(function(r) return r.from == number end)) do
        swiped[row.to] = true
    end

    local list = {}

    for id, profile in pairs(profiles:All()) do
        if id ~= number and not swiped[id] and profile.active ~= false and wants(me, profile) and wants(profile, me) then
            list[#list + 1] = profile
        end
    end

    table.sort(list, function(a, b) return (a.created_at or 0) > (b.created_at or 0) end)

    local rows = {}

    for _, profile in ipairs(m.sv.Page(list, page, 10)) do
        rows[#rows + 1] = {
            name = profile.name,
            dob = profile.dob,
            bio = profile.bio,
            photos = profile.photos,
            phone_number = profile.id,
        }
    end

    return rows
end, { default = {} })

m.cb.Register('spark:swipe', function(_, number, target, like)
    if not profiles:Get(number) or type(target) ~= 'string' or not profiles:Get(target) or target == number then
        return false
    end

    local existing = swipes:First(function(r) return r.from == number and r.to == target end)

    if existing then
        return false
    end

    swipes:Insert({ from = number, to = target, like = like == true, timestamp = m.sv.Now() })

    if not like then
        return false
    end

    local back = swipes:First(function(r) return r.from == target and r.to == number and r.like end)

    if not back or matchOf(number, target) then
        return false
    end

    matches:Insert({ a = number, b = target, timestamp = m.sv.Now(), unread = {}, seen = { [number] = true } })

    m.SendNotification(target, {
        app = 'Tinder',
        title = i18n('phone_backend_spark_new_match') ~= 'phone_backend_spark_new_match' and i18n('phone_backend_spark_new_match') or 'Spark',
        content = profiles:Get(number).name,
    })

    return true
end, { default = false })

m.cb.Register('spark:getNewMatchesCount', function(_, number)
    local count = 0

    for _, row in pairs(matches:All()) do
        if (row.a == number or row.b == number) and not (row.seen or {})[number] and not row.latest_message then
            count = count + 1
        end
    end

    return count
end, { default = 0 })

m.cb.Register('spark:getMatches', function(_, number, withMessages, page)
    local list = {}

    for _, row in pairs(matches:All()) do
        if (row.a == number or row.b == number) and ((row.latest_message ~= nil) == (withMessages == true)) then
            local other = profiles:Get(row.a == number and row.b or row.a)

            if other then
                list[#list + 1] = {
                    name = other.name,
                    phone_number = other.id,
                    photos = other.photos,
                    dob = other.dob,
                    bio = other.bio,
                    is_male = other.is_male,
                    latest_message = row.latest_message,
                    latest_sender = row.latest_sender,
                    latest_message_timestamp = row.latest_timestamp or row.timestamp,
                    unread = (row.unread or {})[number] == true,
                }
            end

            if not withMessages then
                row.seen = type(row.seen) == 'table' and row.seen or {}

                if not row.seen[number] then
                    row.seen[number] = true
                    matches:Save(row)
                end
            end
        end
    end

    table.sort(list, function(a, b) return (a.latest_message_timestamp or 0) > (b.latest_message_timestamp or 0) end)

    return m.sv.Page(list, page, 15)
end, { default = {} })

m.cb.Register('spark:sendMessage', function(source, number, recipient, content, attachments)
    local match = type(recipient) == 'string' and matchOf(number, recipient)
    content = m.sv.Str(content, 1000) or ''

    local kept = {}

    for _, link in ipairs(type(attachments) == 'table' and attachments or {}) do
        if type(link) == 'string' and #kept < 4 and m.media.IsMediaLinkAllowed(link) then
            kept[#kept + 1] = link
        end
    end

    if not match or (content == '' and #kept == 0) or m.sv.IsBlacklisted(source, content, 'Spark') then
        return false
    end

    local row = messages:Insert({
        match_id = match.id,
        sender = number,
        recipient = recipient,
        content = content,
        attachments = kept,
        timestamp = m.sv.Now(),
    })

    match.latest_message = content ~= '' and content or '📷'
    match.latest_sender = number
    match.latest_timestamp = row.timestamp
    match.unread = type(match.unread) == 'table' and match.unread or {}
    match.unread[recipient] = true
    matches:Save(match)

    local target = m.GetSourceFromNumber(recipient)

    if target then
        m:EmitClient('phone:spark:newMessage', target, {
            id = row.id,
            sender = number,
            recipient = recipient,
            content = content,
            attachments = kept,
            timestamp = row.timestamp,
        })
    end

    local me = profiles:Get(number)

    m.SendNotification(recipient, {
        app = 'Tinder',
        title = me and me.name or 'Spark',
        content = match.latest_message,
        store = false,
    })

    return row.id
end, { default = false })

m.cb.Register('spark:getMessages', function(_, number, other, lastId)
    local match = type(other) == 'string' and matchOf(number, other)

    if not match then
        return {}
    end

    local list = {}

    for _, row in ipairs(m.sv.After(messages:Filter(function(r) return r.match_id == match.id end, true), lastId, 25)) do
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

m.cb.Register('spark:markAsRead', function(_, number, other)
    local match = type(other) == 'string' and matchOf(number, other)

    if match and match.unread and match.unread[number] then
        match.unread[number] = nil
        matches:Save(match)
    end

    return true
end, { default = false })

m.sv.OnFactoryReset(function(number)
    profiles:Delete(number)
end)
