--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bans')

if not m then
    return
end

AddEventHandler('playerConnecting', function(_name, _setKickReason, deferrals)
    local src = source

    deferrals.defer()
    Wait(0)

    local deadline = GetGameTimer() + 5000
    while not DB.IsReady() and GetGameTimer() < deadline do
        Wait(50)
    end
    local identifiers = BAN.GetIdentifiers(src, GetPlayerEndpoint(src) or '')
    local ban, remaining = m.IsBanned(identifiers)

    if not ban then
        deferrals.done()
        return
    end

    deferrals.done(BAN.FormatKickMessage(ban, remaining))
end)

SEED.On('ban:added', function(ban)
    if not ban or not ban.identifiers then
        return
    end

    for _, player in pairs(SEED.GetPlayers()) do
        local identifiers = BAN.GetIdentifiers(player.source, player:GetEndpoint())

        for _, key in ipairs({ 'license', 'license2', 'discord', 'steam', 'fivem', 'xbl', 'live', 'ip' }) do
            if identifiers[key] and ban.identifiers[key] == identifiers[key] then
                player:Kick(BAN.FormatKickMessage(ban, BAN.Remaining(ban)))
                break
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(10 * 60 * 1000)

        local now = os.time()

        for _, ban in pairs(DB.All(BAN.COLLECTION)) do
            if ban.active ~= false and BAN.IsExpired(ban, now) then
                ban.active = false
                DB.Set(BAN.COLLECTION, ban.id, ban)
            end
        end
    end
end)
