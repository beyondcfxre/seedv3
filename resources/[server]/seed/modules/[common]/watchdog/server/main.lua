--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('watchdog')

if not m then
    return
end

local CFG = m:CFG() or {}

local COLLECTION <const> = 'watchdog'
local MAX_SAMPLES <const> = math.max(10, tonumber(CFG.KeepSamples) or 120)

local history = {}

local resourceStates = {}

local lastWarningAt = 0
local lastLagWarningAt = 0
local lastMemoryWarningAt = 0
local lastPersistAt = 0

local function memoryMb()
    return math.floor(collectgarbage('count') / 1024)
end

local function stoppedWatchedResources()
    local stopped = {}

    for _, resourceName in ipairs(CFG.WatchResources or {}) do
        local state = GetResourceState(resourceName)
        local previous = resourceStates[resourceName]

        if previous == 'started' and state ~= 'started' and state ~= 'starting' then
            stopped[#stopped + 1] = resourceName
        end

        resourceStates[resourceName] = state
    end

    return stopped
end

local function warnOnce(sample)
    local now = GetGameTimer()

    if sample.lagMs >= (CFG.LagWarnMs or 250) and now - lastLagWarningAt >= (CFG.WarningCooldown or 60000) then
        lastLagWarningAt = now
        IO.Warn(('watchdog: main thread lag %dms (%d players, %dMB)'):format(
            math.floor(sample.lagMs), sample.players, sample.memoryMb
        ))

        local logs = Modules.Get('logs')
        if logs then
            logs.Write('watchdog.lag', 'Main thread lag ${lag}ms with ${players} players', {
                lag = math.floor(sample.lagMs),
                players = sample.players,
            })
        end
    end

    if sample.memoryMb >= (CFG.MemoryWarnMb or 384) and now - lastMemoryWarningAt >= (CFG.WarningCooldown or 60000) then
        lastMemoryWarningAt = now
        IO.Warn(('watchdog: Lua memory %dMB'):format(sample.memoryMb))
    end

    if #sample.stoppedResources > 0 and now - lastWarningAt >= (CFG.WarningCooldown or 60000) then
        lastWarningAt = now
        IO.Error(('watchdog: resource(s) stopped: %s'):format(table.concat(sample.stoppedResources, ', ')))
    end
end

local function store(sample)
    history[#history + 1] = sample

    if #history > MAX_SAMPLES then
        table.remove(history, 1)
    end

    local now = GetGameTimer()

    if now - lastPersistAt < 30000 then
        return
    end

    lastPersistAt = now

    DB.Set(COLLECTION, 'latest', {
        sample = sample,
        history = history,
        updatedAt = os.time(),
    })
end

local function sampleNow()
    local interval = math.max(250, tonumber(CFG.Interval) or 1000)
    local startedAt = GetGameTimer()

    Wait(interval)

    local elapsed = GetGameTimer() - startedAt

    local sample = {
        at = os.time(),
        lagMs = math.max(0, elapsed - interval),
        memoryMb = memoryMb(),
        players = SEED.GetPlayerCount(),
        uptime = os.time() - (SEED.BootAt or os.time()),
        stoppedResources = stoppedWatchedResources(),
    }

    store(sample)
    warnOnce(sample)
end

m:OnStart(function()
    for _, resourceName in ipairs(CFG.WatchResources or {}) do
        resourceStates[resourceName] = GetResourceState(resourceName)
    end

    CreateThread(function()
        while true do
            sampleNow()
        end
    end)

    if API and API.Register then
        API.Register('GET', '/api/watchdog', function(_req, res)
            API.SendJson(res, 200, m.GetStats())
        end)
    end

    SEED.AddCommand('watchdog', function(_playerId, _args, _player, reply)
        local stats = m.GetStats()
        reply(('Lag %dms | Mémoire %dMB | Joueurs %d | Uptime %ds'):format(
            math.floor(stats.latest and stats.latest.lagMs or 0),
            stats.latest and stats.latest.memoryMb or 0,
            stats.latest and stats.latest.players or 0,
            stats.latest and stats.latest.uptime or 0
        ))
    end, { help = 'Affiche l\'état du serveur (délai, mémoire, joueurs)' }, {
        permission = 'view_watchdog',
    })
end)

function m.GetStats()
    return {
        latest = history[#history],
        history = table.clone(history),
        resourceStates = table.clone(resourceStates),
    }
end

function m.GetHistory()
    return table.clone(history)
end

exports('getStats', m.GetStats)
exports('getHistory', m.GetHistory)
