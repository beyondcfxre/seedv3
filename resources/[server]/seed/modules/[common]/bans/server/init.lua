--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

BAN = BAN or {}

BAN.COLLECTION = 'bans'

BAN.PERMANENT = 0

BAN.DEFAULT_REASON = 'Banni du serveur'

function BAN.GetIdentifiers(playerId, endpoint)
    local values = {
        license = nil,
        license2 = nil,
        discord = nil,
        steam = nil,
        xbl = nil,
        live = nil,
        fivem = nil,
        ip = endpoint,
    }

    for _, identifier in ipairs(GetPlayerIdentifiers(playerId) or {}) do
        local kind, value = identifier:match('^([^:]+):(.+)$')

        if kind then
            if kind == 'ip' then
                values.ip = value
            else
                values[kind] = identifier
            end
        end
    end

    return values
end

function BAN.ComputeId(identifiers)
    for _, key in ipairs({ 'license', 'license2', 'discord', 'steam', 'fivem', 'xbl', 'live' }) do
        local value = identifiers[key]

        if value and value ~= '' then
            return ('%s:%s'):format(key, Crypto.hash64(value))
        end
    end

    return ('ip:%s'):format(Crypto.hash64(identifiers.ip or Utils.String.GetRandom(16)))
end

function BAN.IsExpired(ban, now)
    return (ban.expiresAt or 0) > 0 and (ban.expiresAt or 0) <= (now or os.time())
end
