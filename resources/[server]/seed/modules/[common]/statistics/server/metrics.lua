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

local metrics = {}

function m.Metric(name, value, kind)
    if type(name) ~= 'string' or type(value) ~= 'number' or value ~= value then
        return
    end

    kind = kind or 'counter'
    value = math.max(-1e15, math.min(1e15, value))

    local entry = metrics[name]

    if not entry then
        entry = { type = kind, value = 0, updatedAt = GetGameTimer() }
        metrics[name] = entry
    end

    if kind == 'gauge' then
        entry.value = value
        entry.type = 'gauge'
    elseif kind == 'max' then
        if value > entry.value then
            entry.value = value
        end

        entry.type = 'max'
    else
        entry.value = entry.value + value
        entry.type = 'counter'
    end

    entry.updatedAt = GetGameTimer()
end

function m.GetMetrics()
    local snapshot = {}

    for name, entry in pairs(metrics) do
        snapshot[name] = entry.value
    end

    return snapshot
end

function m.FlushMetrics()
    if not DB.IsReady() then
        return false
    end

    local snapshot = m.GetMetrics()

    return DB.Set('stats_metrics', 'current', {
        id = 'current',
        at = os.time(),
        values = snapshot,
    })
end

function m.ResetMetrics()
    metrics = {}
end
