--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local THROTTLED <const> = { createAccount = true, saveProfile = true, sendMessage = true }

local function getMatches(withMessages, page)
    local rows = m.AwaitCallback('spark:getMatches', withMessages, page) or {}
    local matches = {}

    for i = 1, #rows do
        local row = rows[i]
        local match = {
            name = row.name,
            number = row.phone_number,
            photos = m.util.decodeMaybe(row.photos),
            dob = row.dob,
            bio = row.bio,
            isMale = m.util.bool(row.is_male),
            timestamp = row.latest_message_timestamp,
            unread = m.util.bool(row.unread),
        }

        if row.latest_message then
            match.lastMessage = row.latest_message
            match.lastSender = row.latest_sender
        end

        matches[i] = match
    end

    return matches
end

local actions <const> = {
    createAccount = function(data, cb)
        m.TriggerCallback('spark:createAccount', cb, data.data)
    end,
    deleteAccount = function(_, cb)
        m.TriggerCallback('spark:deleteAccount', cb)
    end,
    saveProfile = function(data, cb)
        m.TriggerCallback('spark:updateAccount', cb, data.data)
    end,
    isLoggedIn = function(_, cb)
        cb(m.AwaitCallback('spark:isLoggedIn') or false)
    end,
    getFeed = function(data, cb)
        local rows = m.AwaitCallback('spark:getFeed', data.page) or {}
        local profiles = {}

        for i = 1, #rows do
            local row = rows[i]
            profiles[i] = { name = row.name, dob = row.dob, bio = row.bio, photos = m.util.decodeMaybe(row.photos), number = row.phone_number }
        end

        cb(profiles)
    end,
    swipe = function(data, cb)
        m.TriggerCallback('spark:swipe', cb, data.number, data.like)
    end,
    getNewMatchesCount = function(_, cb)
        m.TriggerCallback('spark:getNewMatchesCount', cb)
    end,
    getMatches = function(data, cb)
        cb(getMatches(false, data.page))
    end,
    getRecentMessages = function(data, cb)
        cb(getMatches(true, data.page))
    end,
    sendMessage = function(data, cb)
        local message = data.data or {}
        local attachments = message.attachments

        if type(attachments) ~= 'table' or #attachments == 0 then
            attachments = nil
        end

        m.TriggerCallback('spark:sendMessage', cb, message.recipient, message.content, attachments)
    end,
    getMessages = function(data, cb)
        local messages = m.AwaitCallback('spark:getMessages', data.number, data.lastId) or {}

        for i = 1, #messages do
            messages[i].attachments = m.util.decodeMaybe(messages[i].attachments) or {}
        end

        cb(messages)
    end,
    markAsRead = function(data, cb)
        m.TriggerCallback('spark:markAsRead', cb, data.number)
    end,
}

m.UI.On('Tinder', function(data, cb)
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

m:OnNet('phone:spark:newMessage', function(message)
    message.attachments = message.attachments or {}
    m.UI.Send('tinder:newMessage', message)
end)
