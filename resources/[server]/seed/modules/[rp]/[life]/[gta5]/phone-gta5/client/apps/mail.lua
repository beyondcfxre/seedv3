--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local currentMail

local function format(mail)
    if type(mail) ~= 'table' then
        return false
    end

    mail.attachments = m.util.decodeMaybe(mail.attachments) or {}
    mail.actions = m.util.decodeMaybe(mail.actions) or {}

    return mail
end

m.UI.On('Mail', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action
    local form = type(data.data) == 'table' and data.data or {}

    if action == 'isLoggedIn' then
        m.TriggerCallback('mail:isLoggedIn', cb)
    elseif action == 'createMail' then
        m.TriggerCallback('mail:createAccount', cb, form.email, form.password)
    elseif action == 'changePassword' then
        m.TriggerCallback('mail:changePassword', cb, data.oldPassword, data.newPassword)
    elseif action == 'deleteAccount' then
        m.TriggerCallback('mail:deleteAccount', cb, data.password)
    elseif action == 'login' then
        m.TriggerCallback('mail:login', cb, form.email, form.password)
    elseif action == 'logout' then
        m.TriggerCallback('mail:logout', cb)
    elseif action == 'getMails' then
        m.TriggerCallback('mail:getMails', cb, { lastId = data.lastId })
    elseif action == 'getMail' then
        m.TriggerCallback('mail:getMail', function(mail)
            currentMail = format(mail)
            cb(currentMail)
        end, data.id)
    elseif action == 'search' then
        m.TriggerCallback('mail:getMails', cb, { search = data.query, lastId = data.lastId })
    elseif action == 'sendMail' then
        m.TriggerCallback('mail:sendMail', cb, data.data)
    elseif action == 'deleteMail' then
        m.TriggerCallback('mail:deleteMail', cb, data.id)
    elseif action == 'action' then
        if not currentMail or currentMail.id ~= data.id then
            IO.Debug('mail: wrong mail id for action')
            return
        end

        local entry = currentMail.actions[(tonumber(data.actionId) or 0) + 1]
        local mailAction = entry and entry.data

        if type(mailAction) ~= 'table' or type(mailAction.event) ~= 'string' then
            IO.Debug('mail: no action found')
            return
        end

        if mailAction.isServer then
            TriggerServerEvent(mailAction.event, data.id, mailAction.data)
        else
            TriggerEvent(mailAction.event, data.id, mailAction.data)
        end

        cb('ok')
    end
end)

m:OnNet('phone:mail:newMail', function(mail)
    m.UI.Send('mail:newMail', mail)
end)

m:OnNet('phone:mail:mailDeleted', function(id)
    m.UI.Send('mail:deleteMail', id)
end)
