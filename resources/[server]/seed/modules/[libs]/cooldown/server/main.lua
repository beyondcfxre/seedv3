--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('cooldown')

if not m then
    return
end

local cooldowns = {}

local function identityOf(playerOrId)
    if type(playerOrId) == 'Player' then
        return playerOrId:GetCharacterId() or playerOrId:GetAccountId() or ('src:%s'):format(playerOrId.source)
    end

    if type(playerOrId) == 'number' then
        local player = SEED.GetPlayer(playerOrId)

        if player then
            return identityOf(player)
        end

        return ('src:%s'):format(playerOrId)
    end

    return tostring(playerOrId)
end

local function remainingOf(playerOrId, key)
    local identity = identityOf(playerOrId)
    local entry = cooldowns[identity] and cooldowns[identity][key]

    if not entry then
        return 0
    end

    return math.max(0, entry.expiresAt - GetGameTimer())
end

function m.Set(playerOrId, key, durationMs, label)
    assert(type(key) == 'string' and #key > 0, 'cooldown.Set expects a key')

    local identity = identityOf(playerOrId)

    if not cooldowns[identity] then
        cooldowns[identity] = {}
    end

    local expiresAt = GetGameTimer() + math.max(0, math.floor(durationMs or 0))

    cooldowns[identity][key] = {
        expiresAt = expiresAt,
        label = label,
        createdAt = os.time(),
    }

    return expiresAt
end

function m.IsReady(playerOrId, key)
    return remainingOf(playerOrId, key) <= 0
end

m.IsOnCooldown = function(playerOrId, key)
    return not m.IsReady(playerOrId, key)
end

function m.GetRemaining(playerOrId, key)
    return remainingOf(playerOrId, key)
end

function m.Clear(playerOrId, key)
    local identity = identityOf(playerOrId)

    if not cooldowns[identity] or not cooldowns[identity][key] then
        return false
    end

    cooldowns[identity][key] = nil
    return true
end

function m.ClearAll(playerOrId)
    cooldowns[identityOf(playerOrId)] = nil
end

function m.GetAll(playerOrId)
    local identity = identityOf(playerOrId)
    local entries = cooldowns[identity]
    local list = {}

    if not entries then
        return list
    end

    local now = GetGameTimer()

    for key, entry in pairs(entries) do
        if entry.expiresAt > now then
            list[#list + 1] = {
                key = key,
                label = entry.label,
                expiresAt = entry.expiresAt,
                remaining = entry.expiresAt - now,
            }
        end
    end

    table.sort(list, function(a, b)
        return a.expiresAt < b.expiresAt
    end)

    return list
end

function m.Get(playerOrId, key)
    local identity = identityOf(playerOrId)
    return cooldowns[identity] and cooldowns[identity][key] or nil
end

local function canManage(playerId)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and (player:IsOwner() or player:HasPermission('manage_players_cooldowns'))
end

m:OnNetCb('getCooldowns', function(playerId, reply, targetServerId)
    local targetId = tonumber(targetServerId) or playerId

    if targetId ~= playerId and not canManage(playerId) then
        return reply({})
    end

    local target = SEED.GetPlayer(targetId)

    if not target then
        return reply({})
    end

    reply(m.GetAll(target))
end)

m:OnNetCb('resetCooldown', function(playerId, reply, targetServerId, key)
    local target = SEED.GetPlayer(tonumber(targetServerId))

    if not target or not canManage(playerId) or (key ~= nil and type(key) ~= 'string') then
        return reply(false)
    end

    if key then
        reply(m.Clear(target, key))
    else
        m.ClearAll(target)
        reply(true)
    end
end)

CreateThread(function()
    while true do
        Wait(60 * 1000)

        local now = GetGameTimer()

        for identity, entries in pairs(cooldowns) do
            local empty = true

            for key, entry in pairs(entries) do
                if entry.expiresAt <= now then
                    entries[key] = nil
                else
                    empty = false
                end
            end

            if empty then
                cooldowns[identity] = nil
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local player = SEED.GetPlayer(src)

    if player and not player:GetCharacterId() and not player:GetAccountId() then
        cooldowns[identityOf(player)] = nil
    end
end)

m:OnStart(function()
    IO.Debug('cooldown: ready')
end)

COOLDOWN = m
exports('Set', m.Set)
exports('IsReady', m.IsReady)
exports('GetRemaining', m.GetRemaining)
exports('Clear', m.Clear)
