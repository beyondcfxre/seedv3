--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

local CFG = m:CFG() or {}
local MIN_SECONDS <const> = CFG.MinDwellSeconds or 5
local MAX_SECONDS <const> = CFG.MaxDwellSeconds or (6 * 60 * 60)

local active = {}

local function keyOf(player)
    return player:GetCharacterId()
end

function m.StartDwell(player, zoneId, label, layer)
    if CFG.Enabled == false or not player then
        return nil
    end

    zoneId = tostring(zoneId or ''):sub(1, 64)

    if zoneId == '' then
        return nil
    end

    local characterId = keyOf(player)

    if not characterId then
        return nil
    end

    local existing = active[characterId]

    if existing and existing.zoneId == zoneId then
        return existing
    end

    if existing then
        m.EndDwell(player, 'zoneChanged')
    end

    local session = {
        characterId = characterId,
        accountId = player:GetAccountId(),
        zoneId = zoneId,
        label = type(label) == 'string' and label:sub(1, 64) or nil,
        layer = type(layer) == 'string' and layer:sub(1, 32) or nil,
        startedAt = os.time(),
    }

    active[characterId] = session
    SEED.Emit('statistics:dwellStarted', player, session)

    return session
end

function m.EndDwell(player, reason)
    local characterId = player and keyOf(player)

    if not characterId then
        return nil
    end

    local session = active[characterId]

    if not session then
        return nil
    end

    active[characterId] = nil

    local duration = os.time() - session.startedAt
    duration = math.min(MAX_SECONDS, math.max(0, duration))

    if duration < MIN_SECONDS then
        return nil
    end

    local record = m.Record(m.EventKind.DWELL, {
        characterId = session.characterId,
        accountId = session.accountId,
        source = 'dwell:' .. session.zoneId,
        domain = session.layer or 'dwell',
        zone = session.zoneId,
        amount = duration,
        meta = {
            label = session.label,
            reason = reason or 'left',
        },
    })

    SEED.Emit('statistics:dwellEnded', player, session, duration, reason)
    return record
end

function m.GetDwell(player)
    local characterId = player and keyOf(player)
    return characterId and active[characterId] or nil
end

function m.GetActiveDwells()
    return table.clone(active)
end

SEED.On('statistics:dwell:enter', function(player, zoneId, label, layer)
    if player then
        m.StartDwell(player, zoneId, label, layer)
    end
end)

SEED.On('statistics:dwell:leave', function(player, reason)
    if player then
        m.EndDwell(player, reason)
    end
end)

AddEventHandler('playerDropped', function()
    local player = SEED.GetPlayer(source)

    if player then
        m.EndDwell(player, 'disconnect')
    end
end)

SEED.On('player:characterUnloaded', function(player)
    m.EndDwell(player, 'characterUnloaded')
end)
