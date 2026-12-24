--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local forward <const> = {
    getUsername = { 'darkchat:getUsername' },
    setPassword = { 'darkchat:setPassword', 'password' },
    login = { 'darkchat:login', 'username', 'password' },
    logout = { 'darkchat:logout' },
    changePassword = { 'darkchat:changePassword', 'oldPassword', 'newPassword' },
    deleteAccount = { 'darkchat:deleteAccount', 'password' },
    register = { 'darkchat:register', 'username', 'password' },
    getChannels = { 'darkchat:getChannels' },
    createChannel = { 'darkchat:createChannel', 'channel', 'password' },
    joinChannel = { 'darkchat:joinChannel', 'channel', 'password' },
    getMessages = { 'darkchat:getMessages', 'channel', 'lastId' },
    sendMessage = { 'darkchat:sendMessage', 'channel', 'content' },
    leaveChannel = { 'darkchat:leaveChannel', 'channel' },
}

m.UI.On('DarkChat', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local route = forward[data.action]
    if not route then
        return
    end

    if data.action == 'sendMessage' and not m.impl.CanInteract() then
        return cb(false)
    end

    local args = {}
    for i = 2, #route do
        args[i - 1] = data[route[i]]
    end

    m.TriggerCallback(route[1], cb, table.unpack(args, 1, #route - 1))
end)

m:OnNet('phone:darkChat:newMessage', function(channel, sender, content)
    m.UI.Send('darkChat:newMessage', { channel = channel, sender = sender, content = content })
end)

m:OnNet('phone:darkChat:updateChannel', function(channel, username, action)
    m.UI.Send('darkChat:updateChannel', { action = action, channel = channel, username = username })
end)

m:OnNet('phone:darkChat:joinChannel', function(channel)
    m.UI.Send('darkChat:addChannel', channel)
end)

m:OnNet('phone:darkChat:leaveChannel', function(channel)
    m.UI.Send('darkChat:leaveChannel', channel)
end)
