--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

m:OnNetCb('sendRadiusMessage', function(playerId, reply, message, radius)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('send_message_to_players') then
        return reply(0x1)
    end

    if type(message) ~= 'string' then
        return reply(0x1)
    end

    message = Utils.ValidateInputString(message, {
        minLength = 1,
        maxLength = 240,
        allowAllCharacters = true,
    })

    if not message then
        return reply(0x1)
    end

    local distance = tonumber(radius)

    if not distance or distance <= 0 or distance > (m.GetMaxMessageRadius and m.GetMaxMessageRadius() or 500) then
        return reply(0x1)
    end

    local origin = player:GetCoords()
    local recipients = {}

    for _, target in pairs(SEED.GetPlayers()) do
        if #(target:GetCoords() - origin) <= distance then
            recipients[#recipients + 1] = target
        end
    end

    for _, target in ipairs(recipients) do
        target:RPC('Notification', message, nil, 1)
        SEED.SendChatMessage(target.source, message, 'ANNONCE')
    end

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('environment.radiusMessage', '${actor} a envoyé une annonce locale: ${message}', {
            actor = player,
            message = message,
            radius = distance,
        })
    end

    reply(nil)
end)
