--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('crash_reporter')

if not m then
    return
end

local COLLECTION <const> = 'crash_reports'
local MAX_STORED <const> = 1000
local MAX_DETAILS_LENGTH <const> = 4000
local CLIENT_REPORT_COOLDOWN <const> = 60000
local lastClientReport = {}

local function store(player, reason, classification)
    local report = {
        id = DB.GenerateId(),
        source = player.source,
        name = player:GetName(),
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        license = player:GetIdentifier('license'),
        reason = tostring(reason or ''):sub(1, 300),
        kind = classification.kind,
        label = classification.label,
        suspicious = classification.suspicious,
        at = os.time(),
    }

    if classification.suspicious then
        IO.Warn(('crash_reporter: %s (%s) — %s'):format(report.name, report.kind, report.label))

        local logs = Modules.Get('logs')
        if logs then
            logs.Write('crash.client', '${player} a quitté après un crash (${reason})', {
                player = report.name,
                reason = report.label,
            })
        end
    else
        IO.Debug(('crash_reporter: %s (%s) — %s'):format(report.name, report.kind, report.label))
    end

    DB.Set(COLLECTION, report.id, report)

    return report
end

SEED.On('player:dropped', function(player, reason)
    lastClientReport[player and player.source or -1] = nil
    if not player then
        return
    end

    local classification = CrashReporter.Classify(reason)

    if classification.kind == 'quit' and not GetConvarBool('crash_reports_keepAll', false) then
        return
    end

    store(player, reason, classification)
end)

SEED.OnNet('crash_reporter:clientCrash', function(playerId, payload)
    local player = SEED.GetPlayer(playerId)

    if not player or type(payload) ~= 'table' then
        return
    end

    local now = GetGameTimer()
    if lastClientReport[playerId] and now - lastClientReport[playerId] < CLIENT_REPORT_COOLDOWN then
        return
    end

    lastClientReport[playerId] = now

    local details = {}

    for key, value in pairs(payload) do
        if type(key) == 'string' and (type(value) == 'string' or type(value) == 'number') then
            details[key] = type(value) == 'string' and value:sub(1, 500) or value
        end
    end

    local encoded = json.encode(details)

    local report = store(player, details.error or details.reason or 'client crash', {
        kind = 'crash',
        label = 'Client report',
        suspicious = true,
    })

    report.details = encoded:sub(1, MAX_DETAILS_LENGTH)
    DB.Set(COLLECTION, report.id, report)
end)

function m.GetRecent(limit)
    local reports = {}

    for _, report in pairs(DB.All(COLLECTION)) do
        reports[#reports + 1] = report
    end

    table.sort(reports, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    local sliced = {}

    for i = 1, math.min(#reports, limit or 50) do
        sliced[i] = reports[i]
    end

    return sliced
end

function m.GetStats()
    local stats = { crash = 0, timeout = 0, kick = 0, quit = 0, unknown = 0 }

    for _, report in pairs(DB.All(COLLECTION)) do
        stats[report.kind] = (stats[report.kind] or 0) + 1
    end

    return stats
end

m:OnStart(function()
    SEED.AddCommand('crashes', function(_playerId, _args, _player, reply)
        local stats = m.GetStats()
        reply(('Crashes: %d | Timeouts: %d | Kicks: %d'):format(stats.crash, stats.timeout, stats.kick))
    end, {
        help = 'Affiche le nombre de déconnexions anormales',
    }, { permission = 'view_crashes' })

    CreateThread(function()
        while true do
            Wait(60 * 60 * 1000)

            local reports = {}

            for id, report in pairs(DB.All(COLLECTION)) do
                reports[#reports + 1] = { id = id, at = report.at or 0 }
            end

            if #reports > MAX_STORED then
                table.sort(reports, function(a, b)
                    return a.at < b.at
                end)

                for i = 1, #reports - MAX_STORED do
                    DB.Delete(COLLECTION, reports[i].id)
                end
            end
        end
    end)
end)

exports('getRecent', m.GetRecent)
exports('getStats', m.GetStats)
