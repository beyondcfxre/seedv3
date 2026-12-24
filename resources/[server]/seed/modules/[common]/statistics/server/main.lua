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
local LEDGER_FLUSH_MS <const> = 2 * 1000
local HEAT_FLUSH_MS <const> = 60 * 1000
local METRICS_FLUSH_MS <const> = 5 * 60 * 1000
local PRUNE_INTERVAL_MS <const> = 6 * 60 * 60 * 1000

local nextHeatFlush = 0
local nextMetricsFlush = 0
local nextPrune = 0

m:OnStart(function()
    IO.Info('statistics: ledger ready')

    CreateThread(function()
        while true do
            Wait(LEDGER_FLUSH_MS)

            local written = m.FlushLedger()
            m.Metric('ledger.flushes', 1, 'counter')

            if written > 0 then
                IO.Debug(('statistics: flushed %d record(s)'):format(written))
            end

            local now = GetGameTimer()

            if now >= nextHeatFlush then
                nextHeatFlush = now + HEAT_FLUSH_MS
                m.FlushHeat()
            end

            if now >= nextMetricsFlush then
                nextMetricsFlush = now + METRICS_FLUSH_MS
                m.FlushMetrics()
            end

            if now >= nextPrune then
                nextPrune = now + PRUNE_INTERVAL_MS

                local retention = GlobalCFG.LogRetentionDays or 30
                local removed = m.Prune(retention, 1000)

                if removed > 0 then
                    IO.Debug(('statistics: pruned %d record(s)'):format(removed))
                end
            end
        end
    end)
end)

m:OnStop(function()
    m.FlushLedger()
    m.FlushHeat()
    m.FlushMetrics()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == CURRENT_RESOURCE then
        m.FlushLedger()
        m.FlushHeat()
    end
end)

exports('record', function(kind, data)
    return m.Record(kind, data)
end)

exports('action', function(player, source, amount, meta)
    return m.RecordAction(player, source, amount, meta)
end)

exports('flush', function()
    return m.FlushLedger()
end)

exports('metrics', function()
    return m.GetMetrics()
end)

exports('query', function(request)
    return m.RunQuery(request or {})
end)
