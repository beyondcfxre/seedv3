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

local channels = m.Store('message_channels')
local membersStore = m.Store('message_members')
local messages = m.Store('message_messages')

local PER_PAGE <const> = 25
local CONTENT_MAX <const> = 2000
local NAME_MAX <const> = 50

local function membersOf(channelId)
    return membersStore:Filter(function(row)
        return row.channel_id == channelId
    end)
end

local function memberOf(channelId, number)
    return membersStore:First(function(row)
        return row.channel_id == channelId and row.phone_number == number
    end)
end

local function findDirect(a, b)
    for _, channel in pairs(channels:All()) do
        if not channel.is_group and memberOf(channel.id, a) and memberOf(channel.id, b) then
            return channel
        end
    end

    return nil
end

local function createChannel(numbers, group, owner, name)
    local channel = channels:Insert({
        is_group = group,
        name = name,
        last_message = '',
        last_message_timestamp = m.sv.Now(),
    })

    for _, number in ipairs(numbers) do
        membersStore:Insert({
            channel_id = channel.id,
            phone_number = number,
            is_owner = group and number == owner or false,
            unread = 0,
            deleted = false,
            muted = false,
        })
    end

    return channel
end

local function emitTo(number, event, ...)
    local source = m.GetSourceFromNumber(number)

    if source then
        m:EmitClient(event, source, ...)
    end
end

local function emitToMembers(channel, event, ...)
    for _, member in ipairs(membersOf(channel.id)) do
        emitTo(member.phone_number, event, ...)
    end
end

local function cleanAttachments(attachments)
    if type(attachments) ~= 'string' or attachments == '' then
        return nil
    end

    local ok, list = pcall(json.decode, attachments)

    if not ok or type(list) ~= 'table' or #list == 0 then
        return nil
    end

    local kept = {}

    for i = 1, math.min(#list, 10) do
        local link = list[i]

        if type(link) == 'string' and m.media.IsMediaLinkAllowed(link) then
            kept[#kept + 1] = link
        end
    end

    return #kept > 0 and json.encode(kept) or nil
end

local function post(channel, sender, content, attachments, replyTo)
    local reply = replyTo and messages:Get(replyTo)

    if reply and reply.channel_id ~= channel.id then
        reply = nil
    end

    local message = messages:Insert({
        channel_id = channel.id,
        sender = sender,
        content = content,
        attachments = attachments,
        reply_to = reply and reply.id or nil,
        timestamp = m.sv.Now(),
    })

    channel.last_message = content ~= '' and content or (attachments and '📷' or '')
    channel.last_message_timestamp = message.timestamp
    channels:Save(channel)

    local replyData = reply and { sender = reply.sender, content = reply.content, attachments = reply.attachments } or nil

    for _, member in ipairs(membersOf(channel.id)) do
        local number = member.phone_number

        if number ~= sender then
            member.unread = (tonumber(member.unread) or 0) + 1
        end

        member.deleted = false
        membersStore:Save(member)

        if number == sender or not m.sv.IsBlocked(number, sender) then
            emitTo(number, 'phone:messages:newMessage', channel.id, message.id, sender, content, attachments, replyData)
        end

        if number ~= sender and not member.muted and not m.sv.IsBlocked(number, sender) then
            local title = channel.is_group and (channel.name or i18n('phone_backend_services_new_message'))
                or (m.sv.ContactName(number, sender) or sender)

            m.SendNotification(number, {
                app = 'Messages',
                title = title,
                content = content ~= '' and content or '📷',
                thumbnail = attachments and (json.decode(attachments) or {})[1] or nil,
                customData = { replyChannelId = channel.id },
            })
        end
    end

    return message
end

local function accessible(channelId, number)
    local channel = channels:Get(tonumber(channelId))
    local member = channel and memberOf(channel.id, number)

    if not member then
        return nil
    end

    return channel, member
end

function m.SendMessage(from, to, content, attachments)
    if type(from) ~= 'string' or type(to) ~= 'string' or from == to then
        return nil
    end

    local channel = findDirect(from, to) or createChannel({ from, to }, false)
    local encoded = attachments and #attachments > 0 and json.encode(attachments) or nil

    return post(channel, from, m.sv.Str(content, CONTENT_MAX) or '', encoded).id
end

m.cb.Register('messages:sendMessage', function(source, number, to, content, attachments, replyTo, channelId)
    content = m.sv.Str(content, CONTENT_MAX) or ''
    attachments = cleanAttachments(attachments)

    if content == '' and not attachments then
        return false
    end

    if m.sv.IsBlacklisted(source, content, 'Messages') then
        return false
    end

    local channel

    if channelId then
        channel = accessible(channelId, number)
    end

    if not channel then
        to = m.sv.Str(to, 20)

        if not to or to == '' or to == number then
            return false
        end

        channel = findDirect(number, to) or createChannel({ number, to }, false)
    end

    local message = post(channel, number, content, attachments, tonumber(replyTo))

    return { messageId = message.id, channelId = channel.id }
end, { default = false })

m.cb.Register('messages:createGroup', function(source, number, members, content, attachments)
    if type(members) ~= 'table' then
        return false
    end

    content = m.sv.Str(content, CONTENT_MAX) or ''
    attachments = cleanAttachments(attachments)

    if m.sv.IsBlacklisted(source, content, 'Messages') then
        return false
    end

    local numbers, seen = { number }, { [number] = true }
    local limit = tonumber(CFG.GroupMessageMemberLimit) or 30

    for _, member in ipairs(members) do
        local other = m.sv.Str(member, 20)

        if other and other ~= '' and not seen[other] and #numbers < limit then
            seen[other] = true
            numbers[#numbers + 1] = other
        end
    end

    if #numbers < 3 then
        return false
    end

    local channel = createChannel(numbers, true, number)

    for _, other in ipairs(numbers) do
        if other ~= number then
            local list = {}

            for i, n in ipairs(numbers) do
                list[i] = { number = n, isOwner = n == number }
            end

            emitTo(other, 'phone:messages:newChannel', {
                id = channel.id,
                isGroup = true,
                members = list,
                lastMessage = content,
                timestamp = m.sv.Now(),
                unread = true,
            })
        end
    end

    if content ~= '' or attachments then
        post(channel, number, content, attachments)
    end

    return { channelId = channel.id }
end, { default = false })

m.cb.Register('messages:renameGroup', function(_, number, channelId, name)
    local channel = accessible(channelId, number)

    if not channel or not channel.is_group then
        return false
    end

    channel.name = m.sv.Str(name, NAME_MAX)
    channels:Save(channel)
    emitToMembers(channel, 'phone:messages:renameGroup', channel.id, channel.name)

    return true
end, { default = false })

m.cb.Register('messages:setGroupPhoto', function(_, number, channelId, photo)
    local channel = accessible(channelId, number)

    if not channel or not channel.is_group then
        return false
    end

    photo = m.sv.Str(photo, 500)

    if photo and not m.media.IsMediaLinkAllowed(photo) then
        return false
    end

    channel.photo = photo
    channels:Save(channel)
    emitToMembers(channel, 'phone:messages:setGroupPhoto', channel.id, photo)

    return true
end, { default = false })

m.cb.Register('messages:getRecentMessages', function(_, number)
    local rows = {}

    for _, member in ipairs(membersStore:Filter(function(row) return row.phone_number == number end)) do
        local channel = channels:Get(member.channel_id)

        if channel then
            for _, row in ipairs(membersOf(channel.id)) do
                rows[#rows + 1] = {
                    channel_id = channel.id,
                    is_group = channel.is_group == true,
                    name = channel.name,
                    photo = channel.photo,
                    last_message = channel.last_message,
                    last_message_timestamp = channel.last_message_timestamp,
                    phone_number = row.phone_number,
                    is_owner = row.is_owner == true,
                    unread = row.unread or 0,
                    deleted = row.deleted == true,
                }
            end
        end
    end

    table.sort(rows, function(a, b)
        return (a.last_message_timestamp or 0) > (b.last_message_timestamp or 0)
    end)

    return rows
end, { default = {} })

m.cb.Register('messages:getMuted', function(_, number)
    local list = {}

    for _, member in ipairs(membersStore:Filter(function(row) return row.phone_number == number and row.muted end)) do
        list[#list + 1] = member.channel_id
    end

    return list
end, { default = {} })

m.cb.Register('messages:setMuted', function(_, number, channelId, muted)
    local _, member = accessible(channelId, number)

    if not member then
        return false
    end

    member.muted = muted == true
    membersStore:Save(member)

    return true
end, { default = false })

local function reactionsFor(message, number)
    if type(message.reactions) ~= 'table' then
        return nil
    end

    local result

    for emoji, reactors in pairs(message.reactions) do
        local count = 0

        for _ in pairs(reactors) do
            count = count + 1
        end

        if count > 0 then
            result = result or {}
            result[emoji] = { reactions = count, reacted = reactors[number] == true }
        end
    end

    return result
end

m.cb.Register('messages:getMessages', function(_, number, channelId, lastId)
    local channel = accessible(channelId, number)

    if not channel then
        return {}
    end

    local rows = messages:Filter(function(row)
        return row.channel_id == channel.id
    end, true)

    local list = {}

    for _, row in ipairs(m.sv.After(rows, lastId, PER_PAGE)) do
        local reply = row.reply_to and messages:Get(row.reply_to)

        list[#list + 1] = {
            id = row.id,
            sender = row.sender,
            content = row.content,
            attachments = row.attachments,
            timestamp = row.timestamp,
            reply_to = reply and reply.id or nil,
            reply_sender = reply and reply.sender or nil,
            reply_message = reply and reply.content or nil,
            reply_attachment = reply and reply.attachments ~= nil or nil,
            reactions = reactionsFor(row, number),
        }
    end

    return list
end, { default = {} })

m.cb.Register('messages:markRead', function(_, number, channelId)
    local _, member = accessible(channelId, number)

    if not member then
        return false
    end

    member.unread = 0
    membersStore:Save(member)

    return true
end, { default = false })

m.cb.Register('messages:deleteMessage', function(_, number, messageId, channelId)
    local message = messages:Get(tonumber(messageId))

    if not message or message.sender ~= number or (channelId and tonumber(channelId) ~= message.channel_id) then
        return false
    end

    local channel = channels:Get(message.channel_id)
    messages:Delete(message.id)

    if not channel then
        return true
    end

    local latest = messages:Filter(function(row) return row.channel_id == channel.id end, true)[1]
    local isLast = latest == nil or latest.id < message.id

    if isLast then
        channel.last_message = latest and latest.content or ''
        channel.last_message_timestamp = latest and latest.timestamp or channel.last_message_timestamp
        channels:Save(channel)
    end

    if channel.pinned_message_id == message.id then
        channel.pinned_message_id = nil
        channels:Save(channel)
    end

    emitToMembers(channel, 'phone:messages:messageDeleted', channel.id, message.id, isLast)

    return true
end, { default = false })

m.cb.Register('messages:deleteConversations', function(_, number, list)
    if type(list) ~= 'table' then
        return false
    end

    for _, channelId in ipairs(list) do
        local _, member = accessible(channelId, number)

        if member then
            member.deleted = true
            member.unread = 0
            membersStore:Save(member)
        end
    end

    return true
end, { default = false })

local function removeMember(channel, number)
    local member = memberOf(channel.id, number)

    if not member then
        return
    end

    emitToMembers(channel, 'phone:messages:memberRemoved', channel.id, number)
    membersStore:Delete(member.id)

    local rest = membersOf(channel.id)

    if #rest == 0 then
        messages:DeleteWhere(function(row) return row.channel_id == channel.id end)
        channels:Delete(channel.id)
        return
    end

    if member.is_owner then
        rest[1].is_owner = true
        membersStore:Save(rest[1])
        emitToMembers(channel, 'phone:messages:ownerChanged', channel.id, rest[1].phone_number)
    end
end

m.cb.Register('messages:addMember', function(_, number, channelId, other)
    local channel, member = accessible(channelId, number)
    other = m.sv.Str(other, 20)

    if not channel or not channel.is_group or not member.is_owner or not other or other == '' then
        return false
    end

    if memberOf(channel.id, other) or #membersOf(channel.id) >= (tonumber(CFG.GroupMessageMemberLimit) or 30) then
        return false
    end

    membersStore:Insert({
        channel_id = channel.id,
        phone_number = other,
        is_owner = false,
        unread = 0,
        deleted = false,
        muted = false,
    })

    emitToMembers(channel, 'phone:messages:memberAdded', channel.id, other)

    return true
end, { default = false })

m.cb.Register('messages:removeMember', function(_, number, channelId, other)
    local channel, member = accessible(channelId, number)

    if not channel or not channel.is_group or not member.is_owner or other == number then
        return false
    end

    removeMember(channel, other)

    return true
end, { default = false })

m.cb.Register('messages:leaveGroup', function(_, number, channelId)
    local channel = accessible(channelId, number)

    if not channel or not channel.is_group then
        return false
    end

    removeMember(channel, number)

    return true
end, { default = false })

m.cb.Register('messages:toggleReaction', function(_, number, messageId, reaction, toggle)
    local message = messages:Get(tonumber(messageId))
    local channel = message and accessible(message.channel_id, number)

    if not channel or type(reaction) ~= 'string' or #reaction > 32 then
        return false
    end

    message.reactions = type(message.reactions) == 'table' and message.reactions or {}

    local reactors = message.reactions[reaction] or {}
    reactors[number] = toggle == true or nil
    message.reactions[reaction] = next(reactors) and reactors or nil

    messages:Save(message)

    emitToMembers(channel, 'phone:messages:toggleReaction', {
        channelId = channel.id,
        messageId = message.id,
        reaction = reaction,
        toggle = toggle == true,
        reactor = number,
    })

    return true
end, { default = false })

m.cb.Register('messages:getPinned', function(_, number, channelId)
    local channel = accessible(channelId, number)
    local message = channel and channel.pinned_message_id and messages:Get(channel.pinned_message_id)

    if not message then
        return nil
    end

    return {
        id = message.id,
        sender = message.sender,
        content = message.content,
        attachments = message.attachments,
        timestamp = message.timestamp,
    }
end)

m.cb.Register('messages:pinMessage', function(_, number, messageId, pinned)
    local message = messages:Get(tonumber(messageId))
    local channel = message and accessible(message.channel_id, number)

    if not channel then
        return false
    end

    channel.pinned_message_id = pinned and message.id or nil
    channels:Save(channel)

    emitToMembers(channel, 'phone:messages:pinChanged', channel.id, pinned and {
        id = message.id,
        sender = message.sender,
        content = message.content,
        attachments = message.attachments,
        timestamp = message.timestamp,
    } or nil)

    return true
end, { default = false })

m.sv.OnFactoryReset(function(number)
    membersStore:DeleteWhere(function(row)
        return row.phone_number == number
    end)
end)
