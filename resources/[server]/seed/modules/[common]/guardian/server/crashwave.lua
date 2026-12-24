--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local SCFG = m.ServerConfig or {}
local WINDOW_MS <const> = SCFG.CrashWindowMs or (30 * 1000)
local THRESHOLD <const> = SCFG.CrashWaveThreshold or 12

local drops = {}

local lastWaveAt = 0

local function recentCount()
    local now = GetGameTimer()
    local count = 0

    for i = #drops, 1, -1 do
        if now - drops[i].at > WINDOW_MS then
            break
        end

        count = count + 1
    end

    return count
end

function m.GetCrashWaveStats()
    return {
        count = recentCount(),
        windowMs = WINDOW_MS,
        threshold = THRESHOLD,
        lastAlertAt = lastWaveAt,
        recent = table.clone(drops),
    }
end

AddEventHandler('playerDropped', function(reason)
    local now = GetGameTimer()

    drops[#drops + 1] = {
        at = now,
        name = GetPlayerName(source) or 'unknown',
        reason = tostring(reason or ''):sub(1, 200),
    }

    while #drops > 100 do
        table.remove(drops, 1)
    end

    while #drops > 0 and now - drops[1].at > WINDOW_MS do
        table.remove(drops, 1)
    end

    local count = #drops

    if count >= THRESHOLD and now - lastWaveAt > WINDOW_MS then
        lastWaveAt = now

        local logs = Modules.Get('logs')

        if logs and logs.Write then
            logs.Write('guardian.crashwave', 'Crash wave: ${count} disconnections in ${window}s', {
                count = count,
                window = math.floor(WINDOW_MS / 1000),
            })
        end

        for _, staff in pairs(SEED.GetPlayers()) do
            if staff:HasPermission(SCFG.StaffPermission or 'guardian') then
                staff:Notify(('Guardian : vague de %d déconnexions en %ds'):format(count, math.floor(WINDOW_MS / 1000)))
            end
        end

        SEED.Emit('guardian:crashwave', count, m.GetCrashWaveStats())
    end
end)
