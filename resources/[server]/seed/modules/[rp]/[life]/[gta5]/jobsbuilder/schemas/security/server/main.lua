--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local SCHEMA <const> = 'security'

local alertAt = {}

local function guardOf(playerId, jobId)
    local player = SEED.GetPlayer(playerId)
    local entry, society = player and m.CheckJob(player, jobId, SCHEMA, true)

    if not entry then
        return nil
    end

    return player, society
end

local function forEachGuard(fn)
    for _, member in ipairs(m.GetSchemaMembers(SCHEMA, true)) do
        fn(member)
    end
end

m:OnNet('security:groupingAlert', function(playerId, jobId)
    local player, society = guardOf(playerId, jobId)
    if not player or (alertAt[playerId] or 0) > os.time() then
        return
    end

    alertAt[playerId] = os.time() + 10
    local name, jobName = m.FullName(player), society and society.name or 'Sécurité'

    forEachGuard(function(member)
        m:EmitClient('police:groupingAlertPlayers', member.source, name, jobName)
    end)
end)

m:OnNet('security:reinforcementAlert', function(playerId, jobId, level)
    local player, society = guardOf(playerId, jobId)
    level = tonumber(level)

    if not player or not level or level < 1 or level > 3 or (alertAt[playerId] or 0) > os.time() then
        return
    end

    alertAt[playerId] = os.time() + 10

    local coords = m.PlayerCoords(playerId)
    local name, jobName = m.FullName(player), society and society.name or 'Sécurité'

    forEachGuard(function(member)
        m:EmitClient('police:reinforcementAlertPlayers', member.source, level, coords, name, jobName)
    end)
end)

m:OnNet('security:spawnHelicopter', function(playerId, jobId)
    local player = guardOf(playerId, jobId)
    if player then
        m.SpawnJobHelicopter(player, jobId, `frogger`, 'SECURITY')
    end
end)

SEED.On('player:dropped', function(player)
    if player then
        alertAt[player.source] = nil
    end
end)

IO.Info('jobsbuilder: security server ready')
