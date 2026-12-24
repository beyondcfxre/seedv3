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

local lastCurrency = {}

local function recordCurrency(player, currency, amount, reason)
    if CFG.Enabled == false then
        return
    end

    local playerId = player.source
    local balances = lastCurrency[playerId]

    if not balances then
        balances = {}
        lastCurrency[playerId] = balances
    end

    local previous = balances[currency]
    balances[currency] = amount

    if previous == nil then
        return
    end

    local delta = amount - previous

    if delta == 0 then
        return
    end

    local source, exact = m.ResolveSource(reason or 'economy:?')

    if not source then
        source, exact = m.ResolveSource('economy:?')
    end

    m.Record(m.EventKind.MONEY, {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        source = source and source.id or (reason or 'economy:?'),
        domain = source and source.domain or 'economy',
        flow = source and source.flow or nil,
        currency = currency,
        amount = delta,
        meta = {
            exact = exact,
            reason = reason,
            cashValue = m.ToCashValue(currency, delta),
        },
    })
end

SEED.On('player:currencyUpdated', function(player, currency, amount, reason)
    if player then
        recordCurrency(player, currency, amount, reason)
    end
end)

SEED.On('player:characterSelected', function(player, character)
    lastCurrency[player.source] = {}

    for currency, entry in pairs(character.currencies or {}) do
        lastCurrency[player.source][currency] = entry.amount or 0
    end
end)

SEED.On('player:itemAdded', function(player, item)
    if not player or not item then
        return
    end

    m.Record(m.EventKind.ITEM, {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        source = 'inventory:item_added',
        domain = 'inventory',
        itemName = item.name,
        quantity = item.amount,
        meta = { id = item.id },
    })
end)

SEED.On('player:itemRemoved', function(player, name, amount)
    if not player then
        return
    end

    m.Record(m.EventKind.ITEM, {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        source = 'inventory:item_removed',
        domain = 'inventory',
        itemName = name,
        quantity = -(tonumber(amount) or 1),
    })
end)

AddEventHandler('playerDropped', function()
    lastCurrency[source] = nil
end)
