--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('usermisconfigs')

if not m then
    return
end

local COLLECTION <const> = 'usermisconfigs'
local MAX_PROBLEMS <const> = 16
local REPORT_COOLDOWN <const> = 10 * 60 * 1000

local KNOWN <const> = {
    nui_useInProcessGpu = true,
    vid_budgetScale = true,
    voice = true,
    extended_distance_scaling = true,
}

local lastReportAt = {}

local function record(player, problems)
    if type(problems) ~= 'table' then
        return false
    end

    local accepted = {}

    for i = 1, math.min(#problems, MAX_PROBLEMS) do
        local name = problems[i]

        if type(name) == 'string' and KNOWN[name] and not accepted[name] then
            accepted[name] = true
        end
    end

    if not next(accepted) then
        return false
    end

    local count = 0
    local names = {}

    for name in pairs(accepted) do
        count = count + 1
        names[count] = name
    end

    table.sort(names)

    local document = {
        id = DB.GenerateId(),
        playerId = player.source,
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        problems = names,
        at = os.time(),
    }

    DB.Set(COLLECTION, document.id, document)

    IO.Debug(('usermisconfigs: %s has %d problem(s): %s'):format(player:GetName(), count, table.concat(names, ', ')))

    return true
end

function m.Report(playerId, problems)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return false
    end

    local now = GetGameTimer()

    if lastReportAt[playerId] and now - lastReportAt[playerId] < REPORT_COOLDOWN then
        return false
    end

    lastReportAt[playerId] = now

    return record(player, problems)
end

m:OnNet('report', function(playerId, problems)
    m.Report(playerId, problems)
end)

function m.GetStats()
    local stats = {}

    for _, document in pairs(DB.All(COLLECTION)) do
        for _, problem in ipairs(document.problems or {}) do
            stats[problem] = (stats[problem] or 0) + 1
        end
    end

    return stats
end

AddEventHandler('playerDropped', function()
    lastReportAt[source] = nil
end)

exports('report', m.Report)
exports('getStats', m.GetStats)
