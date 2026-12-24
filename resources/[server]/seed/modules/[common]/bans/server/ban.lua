--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local function hashed(value)
    return Crypto.hash64(value)
end

local function publicBan(ban)
    return {
        id = ban.id,
        name = ban.name,
        identifiers = ban.identifiers,
        reason = ban.reason,
        createdAt = ban.createdAt,
        expiresAt = ban.expiresAt,
        staff = ban.staff,
        active = ban.active ~= false,
    }
end

function BAN.FindActive(identifiers)
    local now = os.time()

    for _, ban in pairs(DB.All(BAN.COLLECTION)) do
        if ban.active ~= false and not BAN.IsExpired(ban, now) then
            for _, key in ipairs({ 'license', 'license2', 'discord', 'steam', 'fivem', 'xbl', 'live', 'ip' }) do
                local value = identifiers[key]

                if value and value ~= '' and ban.identifiers and ban.identifiers[key] == value then
                    return ban
                end
            end

            if ban.identifier then
                for _, value in pairs(identifiers) do
                    if value == ban.identifier then
                        return ban
                    end
                end
            end
        end
    end

    return nil
end

function BAN.Get(id)
    return DB.Get(BAN.COLLECTION, id)
end

function BAN.GetAll()
    local bans = {}

    for _, ban in pairs(DB.All(BAN.COLLECTION)) do
        bans[#bans + 1] = publicBan(ban)
    end

    table.sort(bans, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)

    return bans
end

function BAN.Upsert(identifiers, existing)
    local id = existing and existing.id or BAN.ComputeId(identifiers)

    local ban = {
        id = id,
        name = existing and existing.name or nil,
        identifiers = identifiers,
        reason = existing and existing.reason or BAN.DEFAULT_REASON,
        createdAt = existing and existing.createdAt or os.time(),
        expiresAt = existing and existing.expiresAt or BAN.PERMANENT,
        staff = existing and existing.staff or nil,
        active = true,
    }

    DB.Set(BAN.COLLECTION, id, ban)
    return ban
end

function BAN.Remove(id)
    if not DB.Get(BAN.COLLECTION, id) then
        return false
    end

    DB.Delete(BAN.COLLECTION, id)
    return true
end

function BAN.FormatKickMessage(ban, remainingMs)
    local reason = ban.reason or BAN.DEFAULT_REASON

    if (ban.expiresAt or 0) == 0 then
        return ('Vous êtes banni du serveur.\nRaison : %s'):format(reason)
    end

    local remaining = math.max(0, math.floor(remainingMs / 1000))
    local days = math.floor(remaining / 86400)
    local hours = math.floor((remaining % 86400) / 3600)
    local minutes = math.floor((remaining % 3600) / 60)

    local duration = days > 0 and ('%d j %d h'):format(days, hours)
        or hours > 0 and ('%d h %d min'):format(hours, minutes)
        or ('%d min'):format(minutes)

    return ('Vous êtes banni du serveur.\nRaison : %s\nTemps restant : %s'):format(reason, duration)
end

function BAN.Remaining(ban)
    if (ban.expiresAt or 0) == 0 then
        return 0
    end

    return math.max(0, ((ban.expiresAt or 0) - os.time()) * 1000)
end

BAN.Public = publicBan
