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

local logsCategory <const> = 'ban.sanction'

function m.BanIdentifiers(identifiers, name, reason, durationSeconds, staff)
    if type(identifiers) ~= 'table' or next(identifiers) == nil then
        return nil
    end

    durationSeconds = tonumber(durationSeconds) or 0
    if durationSeconds ~= durationSeconds or durationSeconds == math.huge then
        durationSeconds = 0
    end
    durationSeconds = math.min(durationSeconds, 10 * 365 * 86400)
    name = name ~= nil and tostring(name):sub(1, 100) or nil

    local existing = BAN.FindActive(identifiers)
    local ban = BAN.Upsert(identifiers, existing)

    ban.name = name or (existing and existing.name)
    ban.reason = tostring(reason or BAN.DEFAULT_REASON):sub(1, 255)
    ban.expiresAt = (durationSeconds and durationSeconds > 0) and (os.time() + math.floor(durationSeconds)) or BAN.PERMANENT
    ban.staff = staff and {
        accountId = staff:GetAccountId(),
        name = staff:GetFullName() or staff:GetName(),
    } or nil

    DB.Set(BAN.COLLECTION, ban.id, ban)

    local logs = Modules.Get('logs')

    if logs then
        logs.Write(logsCategory, '${actor} a banni ${name} (${reason})', {
            actor = staff,
            name = name or 'unknown',
            reason = ban.reason,
            duration = durationSeconds,
            identifiers = identifiers,
        })
    end

    SEED.Emit('ban:added', ban)
    return ban
end

function m.Ban(player, reason, durationSeconds, staff)
    local identifiers = BAN.GetIdentifiers(player.source, player:GetEndpoint())

    local ban = m.BanIdentifiers(identifiers, player:GetFullName() or player:GetName(), reason, durationSeconds, staff)

    player:Kick(BAN.FormatKickMessage(ban, BAN.Remaining(ban)))

    return ban
end

m.banPlayer = m.Ban
m.banId = function(identifiers, reason, durationSeconds, staff)
    return m.BanIdentifiers(identifiers, nil, reason, durationSeconds, staff)
end

function m.Unban(identifier)
    if type(identifier) ~= 'string' then
        return false
    end

    local ban = BAN.Get(identifier)

    if not ban then
        local hashed = BAN.ComputeId({ license = identifier })
        ban = BAN.Get(hashed)

        if ban then
            identifier = hashed
        end
    end

    if not ban then
        return false
    end

    BAN.Remove(identifier)

    local logs = Modules.Get('logs')
    if logs then
        logs.Write(logsCategory, 'Ban levé : ${name}', { name = ban.name or identifier })
    end

    SEED.Emit('ban:removed', ban)
    return true
end

m.unban = m.Unban

function m.IsBanned(identifiers)
    local ban = BAN.FindActive(identifiers)

    if not ban then
        return nil, 0
    end

    return ban, BAN.Remaining(ban)
end

m.isBanned = m.IsBanned

function m.GetBan(id)
    return BAN.Get(id)
end

m.getBan = m.GetBan

function m.GetBans()
    return BAN.GetAll()
end

function m.KickBannedPlayer(player)
    local identifiers = BAN.GetIdentifiers(player.source, player:GetEndpoint())
    local ban, remaining = m.IsBanned(identifiers)

    if not ban then
        return false
    end

    player:Kick(BAN.FormatKickMessage(ban, remaining))
    return true
end

m:OnNet('tktk', function(playerId, localToken, kvpToken)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local token = type(localToken) == 'string' and localToken or kvpToken

    if type(token) == 'string' and #token > 0 and #token <= 256 then
        player:SetSession('clientToken', token)
    end
end)

m:OnStart(function()
    IO.Debug('bans: ready')
end)

exports('Ban', m.Ban)
exports('BanIdentifiers', m.BanIdentifiers)
exports('Unban', m.Unban)
exports('IsBanned', m.IsBanned)
exports('GetBans', m.GetBans)
