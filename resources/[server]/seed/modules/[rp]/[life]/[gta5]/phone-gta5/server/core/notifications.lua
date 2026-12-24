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

local notifications = m.Store('notifications')

local disabled = {}
for _, app in ipairs(CFG.DisabledNotifications or {}) do
    disabled[app] = true
end

local function listFor(number)
    return notifications:Filter(function(row)
        return row.phone_number == number
    end, true)
end

local function toClient(row)
    return {
        id = row.id,
        app = row.app,
        title = row.title,
        content = row.content,
        thumbnail = row.thumbnail,
        avatar = row.avatar,
        showAvatar = row.show_avatar,
        custom_data = row.custom_data,
        timestamp = row.timestamp,
    }
end

function m.SendNotification(number, data)
    if type(number) ~= 'string' or type(data) ~= 'table' or (data.app and disabled[data.app]) then
        return nil
    end

    local row = {
        phone_number = number,
        app = data.app,
        title = data.title,
        content = data.content,
        thumbnail = data.thumbnail,
        avatar = data.avatar,
        show_avatar = data.showAvatar == true,
        custom_data = data.customData and json.encode(data.customData) or nil,
        timestamp = m.sv.Now(),
    }

    if data.store ~= false then
        notifications:Insert(row)

        local list = listFor(number)
        local max = tonumber(CFG.MaxNotifications) or 20

        for i = max + 1, #list do
            notifications:Delete(list[i].id)
        end
    end

    local source = m.GetSourceFromNumber(number)

    if source then
        m:EmitClient('phone:sendNotification', source, {
            id = row.id,
            app = row.app,
            title = row.title,
            content = row.content,
            thumbnail = row.thumbnail,
            avatar = row.avatar,
            showAvatar = row.show_avatar,
            customData = data.customData,
            timestamp = row.timestamp,
        })
    end

    return row.id
end

m.impl.SendNotification = m.SendNotification

m.cb.Register('getNotifications', function(_, number)
    local list = listFor(number)
    local result = {}

    for i = 1, #list do
        result[i] = toClient(list[i])
    end

    return result
end, { default = {} })

m.cb.Register('deleteNotification', function(_, number, id)
    local row = notifications:Get(tonumber(id))

    if not row or row.phone_number ~= number then
        return false
    end

    notifications:Delete(row.id)

    return true
end, { default = false })

m.cb.Register('clearNotifications', function(_, number, app)
    notifications:DeleteWhere(function(row)
        return row.phone_number == number and (app == nil or row.app == app)
    end)

    return true
end, { default = false })

m.sv.OnFactoryReset(function(number)
    notifications:DeleteWhere(function(row)
        return row.phone_number == number
    end)
end)

CreateThread(function()
    local hours = tonumber(CFG.AutoDeleteNotifications)

    if not hours or hours <= 0 then
        return
    end

    while true do
        Wait(15 * 60 * 1000)

        local limit = m.sv.Now() - hours * 3600 * 1000

        notifications:DeleteWhere(function(row)
            return (tonumber(row.timestamp) or 0) < limit
        end)
    end
end)
