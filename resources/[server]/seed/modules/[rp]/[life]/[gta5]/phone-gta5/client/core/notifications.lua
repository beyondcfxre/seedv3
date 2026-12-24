--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local CLIENT_ID_PREFIX <const> = 'client-notification-'

local withButtons = {}

local function getNotifications()
    local notifications <const> = m.AwaitCallback('getNotifications') or {}

    for i = 1, #notifications do
        local notification <const> = notifications[i]

        if notification.content == nil then
            notification.content, notification.title = notification.title, nil
        end

        if notification.custom_data then
            local customData <const> = m.util.decodeMaybe(notification.custom_data)

            if customData and customData.buttons then
                notification.actions = customData.buttons
                withButtons[notification.id] = notification
            end

            if customData and customData.replyChannelId then
                notification.replyChannelId = customData.replyChannelId
            end

            notification.custom_data = nil
        end
    end

    return notifications
end

local function deleteNotification(id)
    if id == nil then
        return true
    end

    withButtons[id] = nil

    if type(id) ~= 'number' then
        return true
    end

    return m.AwaitCallback('deleteNotification', id)
end

local function clearNotifications(app)
    local cleared <const> = m.AwaitCallback('clearNotifications', app)

    if not cleared then
        return false
    end

    for id, notification in pairs(withButtons) do
        if notification.app == app then
            withButtons[id] = nil
        end
    end

    return cleared
end

local function pressButton(id, index)
    local notification <const> = withButtons[id]
    local button <const> = notification and notification.actions and notification.actions[index]

    if not button then
        IO.Debug(('phone: no button %s on notification %s'):format(tostring(index), tostring(id)))
        return false
    end

    if button.event then
        if button.server then
            TriggerServerEvent(button.event, button.data)
        else
            TriggerEvent(button.event, button.data)
        end
    end

    if button.remove then
        m.UI.Send('removeNotification', id)
        withButtons[id] = nil
    end

    if type(id) == 'number' then
        m.AwaitCallback('deleteNotification', id)
    end

    return true
end

local function showNotification(data)
    local state <const> = m.phoneState

    if not m.bridge.HasPhoneItem(state.number) or state.disabled then
        return
    end

    data.id = data.id or (CLIENT_ID_PREFIX .. math.random())

    if data.content == nil then
        data.content, data.title = data.title, nil
    end

    if data.customData then
        if data.customData.buttons then
            data.actions = data.customData.buttons
            withButtons[data.id] = data
        end

        if data.customData.replyChannelId then
            data.replyChannelId = data.customData.replyChannelId
        end

        data.customData = nil
    end

    m.UI.Send('newNotification', data)
end

function m.impl.SendNotification(data)
    assert(type(data) == 'table', 'SendNotification: data must be a table')

    data.id = CLIENT_ID_PREFIX .. math.random()
    showNotification(data)
end

m:OnNet('phone:sendNotification', function(data)
    if type(data) == 'table' then
        showNotification(data)
    end
end)

m.UI.On('Notifications', function(data, cb)
    local action <const> = type(data) == 'table' and data.action

    if action == 'getNotifications' then
        cb(getNotifications())
    elseif action == 'deleteNotification' then
        cb(deleteNotification(data.id))
    elseif action == 'clearNotifications' then
        cb(clearNotifications(data.app))
    elseif action == 'button' then
        cb(pressButton(data.id, (tonumber(data.buttonId) or 0) + 1))
    else
        IO.Warn(('phone: unknown Notifications action %s'):format(tostring(action)))
        cb(false)
    end
end)
