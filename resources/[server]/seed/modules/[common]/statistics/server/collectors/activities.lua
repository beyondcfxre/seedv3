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

local MAX_AMOUNT <const> = 1000000000

local allowances = {}

local function allow(playerId)
    local now = GetGameTimer()
    local entry = allowances[playerId]

    if not entry or now - entry.at > 60000 then
        allowances[playerId] = { at = now, count = 1 }
        return true
    end

    if entry.count >= 30 then
        return false
    end

    entry.count = entry.count + 1
    return true
end

function m.RecordAction(player, sourceId, amount, meta)
    if not player or type(sourceId) ~= 'string' then
        return nil
    end

    local source = m.ResolveSource(sourceId:sub(1, 64))

    if not source then
        return nil
    end

    amount = tonumber(amount) or 1
    if amount ~= amount then
        amount = 1
    end
    amount = math.max(-MAX_AMOUNT, math.min(MAX_AMOUNT, amount))

    local coords = player:GetCoords()

    return m.Record(m.EventKind.ACTION, {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        source = source.id,
        domain = source.domain,
        flow = source.flow,
        amount = amount,
        meta = meta,
        x = coords and coords.x or nil,
        y = coords and coords.y or nil,
        z = coords and coords.z or nil,
    })
end

m.RecordAction = m.RecordAction

SEED.On('statistics:action', function(player, sourceId, amount, meta)
    if player then
        m.RecordAction(player, sourceId, amount, meta)
    end
end)

m:OnNet('action', function(playerId, sourceId, amount, meta)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    if not allow(playerId) then
        return
    end

    if type(sourceId) ~= 'string' or type(meta) ~= 'table' and meta ~= nil then
        return
    end

    m.RecordAction(player, sourceId, amount, meta)
end)

AddEventHandler('playerDropped', function()
    allowances[source] = nil
end)
