--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local interactive <const> = { sendMessage = true, createGroup = true, renameGroup = true }

local function toChannels(rows, me, muted)
    local channels, indexOf = {}, {}
    local mutedSet = {}
    for i = 1, #(muted or {}) do
        mutedSet[muted[i]] = true
    end

    for i = 1, #rows do
        local row = rows[i]
        local index = indexOf[row.channel_id]
        local isGroup = m.util.bool(row.is_group)

        if isGroup then
            local member = { isOwner = m.util.bool(row.is_owner), number = row.phone_number }

            if index then
                local members = channels[index].members
                members[#members + 1] = member
            else
                channels[#channels + 1] = {
                    id = row.channel_id,
                    lastMessage = row.last_message,
                    timestamp = row.last_message_timestamp,
                    name = row.name,
                    isGroup = true,
                    avatar = row.photo,
                    members = { member },
                }
                indexOf[row.channel_id] = #channels
            end
        elseif not index and row.phone_number ~= me then
            channels[#channels + 1] = {
                id = row.channel_id,
                lastMessage = row.last_message,
                timestamp = row.last_message_timestamp,
                number = row.phone_number,
                isGroup = false,
            }
            indexOf[row.channel_id] = #channels
        end
    end

    for i = 1, #rows do
        local row = rows[i]
        local index = indexOf[row.channel_id]

        if index and row.phone_number == me then
            channels[index].deleted = m.util.bool(row.deleted)
            channels[index].unread = (tonumber(row.unread) or 0) > 0
            channels[index].muted = mutedSet[row.channel_id] == true
        end
    end

    return channels
end

m.UI.On('Messages', function(data, cb)
    local me = m.phoneState.number
    if not me or type(data) ~= 'table' then
        return
    end

    local action = data.action

    if interactive[action] and not m.impl.CanInteract() then
        return cb(false)
    end

    if type(data.attachments) == 'table' and #data.attachments > 0 then
        data.attachments = json.encode(data.attachments)
    else
        data.attachments = nil
    end

    if action == 'sendMessage' then
        m.TriggerCallback('messages:sendMessage', cb, data.number, data.content, data.attachments, data.replyTo, data.id)
    elseif action == 'createGroup' then
        local members = {}
        for i = 1, #(data.members or {}) do
            members[i] = data.members[i].number
        end
        m.TriggerCallback('messages:createGroup', cb, members, data.content, data.attachments)
    elseif action == 'renameGroup' then
        m.TriggerCallback('messages:renameGroup', cb, data.id, data.name)
    elseif action == 'setGroupAvatar' then
        m.TriggerCallback('messages:setGroupPhoto', cb, data.id, data.avatar)
    elseif action == 'removeGroupAvatar' then
        m.TriggerCallback('messages:setGroupPhoto', cb, data.id)
    elseif action == 'getRecentMessages' then
        m.TriggerCallback('messages:getRecentMessages', function(rows)
            m.TriggerCallback('messages:getMuted', function(muted)
                cb(toChannels(rows or {}, me, muted))
            end)
        end)
    elseif action == 'getMessages' then
        m.TriggerCallback('messages:getMessages', function(messages)
            messages = messages or {}

            for i = 1, #messages do
                local message = messages[i]
                message.attachments = m.util.decodeMaybe(message.attachments)

                if message.reply_sender then
                    message.reply = {
                        id = message.reply_to,
                        sender = message.reply_sender,
                        message = message.reply_message,
                        attachment = m.util.bool(message.reply_attachment),
                    }
                    message.reply_to, message.reply_sender, message.reply_message, message.reply_attachment = nil, nil, nil, nil
                end
            end

            cb(messages)
        end, data.id, data.lastId)
    elseif action == 'deleteMessage' then
        if not m:CFG().DeleteMessages then
            return cb(false)
        end
        m.TriggerCallback('messages:deleteMessage', cb, data.id, data.channel)
    elseif action == 'addMember' then
        m.TriggerCallback('messages:addMember', cb, data.id, data.number)
    elseif action == 'removeMember' then
        m.TriggerCallback('messages:removeMember', cb, data.id, data.number)
    elseif action == 'leaveGroup' then
        m.TriggerCallback('messages:leaveGroup', cb, data.id)
    elseif action == 'markRead' then
        m.TriggerCallback('messages:markRead', cb, data.id)
    elseif action == 'deleteConversations' then
        m.TriggerCallback('messages:deleteConversations', cb, data.channels)
    elseif action == 'toggleReaction' then
        m.TriggerCallback('messages:toggleReaction', cb, data.messageId, data.reaction, data.toggle)
    elseif action == 'getPinned' then
        m.TriggerCallback('messages:getPinned', function(message)
            if message then
                message.attachments = m.util.decodeMaybe(message.attachments)
            end

            cb(message or false)
        end, data.id)
    elseif action == 'pinMessage' then
        m.TriggerCallback('messages:pinMessage', cb, data.messageId, data.pinned)
    elseif action == 'setMuted' then
        m.TriggerCallback('messages:setMuted', cb, data.id, data.muted)
    end
end)

m:OnNet('phone:messages:newMessage', function(channelId, messageId, sender, content, attachments, reply)
    m.UI.Send('messages:newMessage', {
        channelId = channelId,
        messageId = messageId,
        sender = sender,
        content = content,
        attachments = m.util.decodeMaybe(attachments) or {},
        reply = reply and {
            sender = reply.sender,
            message = reply.content,
            attachment = reply.attachments ~= nil,
        } or nil,
    })
end)

m:OnNet('phone:messages:messageDeleted', function(channelId, messageId, isLastMessage)
    m.UI.Send('messages:messageDeleted', { channelId = channelId, messageId = messageId, isLastMessage = isLastMessage })
end)

m:OnNet('phone:messages:renameGroup', function(channelId, name)
    m.UI.Send('messages:renameGroup', { channelId = channelId, name = name })
end)

m:OnNet('phone:messages:setGroupPhoto', function(channelId, avatar)
    m.UI.Send('messages:setGroupAvatar', { channelId = channelId, avatar = avatar })
end)

m:OnNet('phone:messages:memberAdded', function(channelId, number)
    m.UI.Send('messages:addMember', { channelId = channelId, number = number })
end)

m:OnNet('phone:messages:memberRemoved', function(channelId, number)
    m.UI.Send('messages:removeMember', { channelId = channelId, number = number })
end)

m:OnNet('phone:messages:ownerChanged', function(channelId, number)
    m.UI.Send('messages:changeOwner', { channelId = channelId, number = number })
end)

m:OnNet('phone:messages:newChannel', function(channel)
    m.UI.Send('messages:newChannel', channel)
end)

m:OnNet('phone:messages:toggleReaction', function(reaction)
    m.UI.Send('messages:toggleReaction', reaction)
end)

m:OnNet('phone:messages:pinChanged', function(channelId, message)
    if message then
        message.attachments = m.util.decodeMaybe(message.attachments)
    end

    m.UI.Send('messages:pinChanged', { channelId = channelId, message = message or false })
end)
