--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local apps <const> = { Twitter = true, Instagram = true, TikTok = true, Mail = true, DarkChat = true }

m.UI.On('AccountSwitcher', function(data, cb)
    if type(data) ~= 'table' or not m.phoneState.number or not apps[data.app] then
        return cb(false)
    end

    if data.action == 'switch' then
        m.TriggerCallback('accountSwitcher:switchAccount', cb, data.app, data.account)
    elseif data.action == 'getAccounts' then
        m.TriggerCallback('accountSwitcher:getAccounts', function(rows)
            if not rows then
                return cb(false)
            end

            local usernames = {}
            for i = 1, #rows do
                usernames[i] = rows[i].username
            end

            cb(usernames)
        end, data.app)
    end
end)

m:OnNet('phone:logoutFromApp', function(data)
    if type(data) ~= 'table' or type(data.app) ~= 'string' or (data.number and data.number == m.phoneState.number) then
        return
    end

    m.UI.Send(data.app .. ':logout', data.username)
end)
