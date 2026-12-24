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
local MAX_BUFFER <const> = 1000
local MAX_META_STRING <const> = 512

local buffer = {}

m.Rollups = m.Rollups or {}

m.Recent = m.Recent or {}

local function compact(value, depth)
    if value == nil then
        return nil
    end

    if type(value) == 'string' then
        if #value > MAX_META_STRING then
            return value:sub(1, MAX_META_STRING)
        end

        return value
    end

    if type(value) ~= 'table' then
        return value
    end

    if (depth or 0) >= 2 then
        return nil
    end

    local copy = {}

    for key, entry in pairs(value) do
        if type(key) == 'string' or type(key) == 'number' then
            copy[key] = compact(entry, (depth or 0) + 1)
        end
    end

    return copy
end

local function rollup(doc)
    if not doc.domain then
        return
    end

    local day = os.date('!%Y-%m-%d', doc.at)
    local domain = m.Rollups[day]

    if not domain then
        domain = {}
        m.Rollups[day] = domain
    end

    local entry = domain[doc.domain]

    if not entry then
        entry = { count = 0, volume = 0.0, faucet = 0.0, sink = 0.0, transfer = 0.0 }
        domain[doc.domain] = entry
    end

    entry.count = entry.count + 1

    if doc.amount then
        entry.volume = entry.volume + math.abs(doc.amount)

        if doc.flow == m.Flow.FAUCET then
            entry.faucet = entry.faucet + doc.amount
        elseif doc.flow == m.Flow.SINK then
            entry.sink = entry.sink + math.abs(doc.amount)
        elseif doc.flow == m.Flow.TRANSFER then
            entry.transfer = entry.transfer + math.abs(doc.amount)
        end
    end
end

function m.Record(kind, data)
    if CFG.Enabled == false or not kind then
        return nil
    end

    data = data or {}

    if type(data.at) ~= 'number' then
        data.at = os.time()
    end

    local doc = {
        id = DB.GenerateId(),
        kind = kind,
        at = math.floor(data.at),
        characterId = data.characterId,
        accountId = data.accountId,
        source = compact(data.source),
        domain = compact(data.domain),
        flow = data.flow,
        currency = compact(data.currency),
        amount = tonumber(data.amount),
        itemName = compact(data.itemName),
        quantity = tonumber(data.quantity),
        zone = compact(data.zone),
        x = tonumber(data.x),
        y = tonumber(data.y),
        z = tonumber(data.z),
        meta = compact(data.meta),
    }

    buffer[#buffer + 1] = doc

    if #buffer > MAX_BUFFER then
        table.remove(buffer, 1)
    end

    m.Recent[#m.Recent + 1] = doc

    if #m.Recent > 200 then
        table.remove(m.Recent, 1)
    end

    rollup(doc)
    return doc
end

function m.RecordRaw(kind, source, data)
    data = data or {}
    data.source = source
    data.domain = data.domain or (source:match('^([^:]+)') or 'other')

    return m.Record(kind, data)
end

function m.GetBufferedCount()
    return #buffer
end

function m.FlushLedger()
    if not DB.IsReady() then
        return 0
    end

    local written = 0

    while #buffer > 0 do
        local doc = table.remove(buffer, 1)

        if DB.Set('stats_ledger', doc.id, doc) then
            written = written + 1
        else
            table.insert(buffer, 1, doc)
            break
        end
    end

    if written > 0 then
        m.Metric('ledger.written', written, 'counter')
    end

    return written
end

function m.Prune(days, limit)
    if not DB.IsReady() then
        return 0
    end

    local cutoff = os.time() - (days * 24 * 60 * 60)
    local removed = 0

    for id, doc in pairs(DB.All('stats_ledger')) do
        if (doc.at or 0) < cutoff then
            DB.Delete('stats_ledger', id)
            removed = removed + 1

            if removed >= (limit or 2000) then
                break
            end
        end
    end

    return removed
end

function m.GetRecent()
    return table.clone(m.Recent)
end

function m.ToCashValue(currency, amount)
    local definition = currency and GlobalCFG.Currencies[currency]
    local rate = definition and definition.cashValue

    if not rate or rate == 1 then
        return amount
    end

    return amount * rate
end
