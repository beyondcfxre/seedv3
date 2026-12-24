--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('failed-xmas-event-gta5')

local ERR_GENERIC <const> = 0x1
local ERR_ALREADY_CHOSEN <const> = 0x4
local ERR_TEAM_FULL <const> = 0x5

local MAX_TEAM_SHARE <const> = 0.6

local teams = {}

local function state()
    return GlobalState.FailedXmasEvent
end

local function setState(value)
    GlobalState.FailedXmasEvent = value
end

local function teamCounts()
    local counts = { [m.eTEAMS.ELF] = 0, [m.eTEAMS.SNOWMAN] = 0 }

    for _, teamId in pairs(teams) do
        counts[teamId] = (counts[teamId] or 0) + 1
    end

    return counts
end

m:OnNetCb('chooseTeam', function(playerId, reply, teamId)
    local player = SEED.GetPlayer(playerId)
    local charId = player and player:GetCharacterId()

    if not state() or not charId or (teamId ~= m.eTEAMS.ELF and teamId ~= m.eTEAMS.SNOWMAN) then
        return reply(ERR_GENERIC)
    end

    if teams[charId] then
        return reply(ERR_ALREADY_CHOSEN)
    end

    local counts = teamCounts()
    local total = counts[m.eTEAMS.ELF] + counts[m.eTEAMS.SNOWMAN] + 1

    if counts[teamId] + 1 > math.ceil(total * MAX_TEAM_SHARE) + 2 then
        return reply(ERR_TEAM_FULL)
    end

    teams[charId] = teamId
    reply(nil)
end)

SEED.On('player:characterSelected', function(player)
    if not state() then
        return
    end

    local charId = player:GetCharacterId()
    local teamId = charId and teams[charId]

    if teamId then
        m:EmitClient('setTeam', player.source, teamId)
    else
        m:EmitClient('askChooseTeam', player.source)
    end
end)

local function canRun(source)
    if source == 0 then
        return true
    end

    local player = SEED.GetPlayer(source)
    return player ~= nil and (player:HasPermission('owner') or player:HasPermission('access_admin_menu'))
end

local function reply(source, text)
    if source == 0 then
        print(text)
    else
        local player = SEED.GetPlayer(source)
        if player then player:Notify(text) end
    end
end

RegisterCommand('xmasevent', function(source, args)
    if not canRun(source) then
        return
    end

    local action = (args[1] or ''):lower()
    local current = state()

    if action == 'start' then
        teams = {}
        setState({
            Start = true,
            ElfObjective = 'Retrouvez les cadeaux du traîneau et sauvez Noël.',
            SnowmanObjective = 'Empêchez les lutins de récupérer les cadeaux.',
        })
        reply(source, 'Événement de Noël lancé.')
    elseif action == 'stop' then
        setState(nil)
        teams = {}
        reply(source, 'Événement de Noël terminé.')
    elseif (action == 'elf' or action == 'snowman') and current then
        local text = table.concat(args, ' ', 2)

        if text == '' then
            return reply(source, 'Usage : /xmasevent ' .. action .. ' <objectif>')
        end

        local updated = { Start = false, ElfObjective = current.ElfObjective, SnowmanObjective = current.SnowmanObjective }

        if action == 'elf' then
            updated.ElfObjective = text
        else
            updated.SnowmanObjective = text
        end

        setState(updated)
        reply(source, 'Objectif mis à jour.')
    else
        reply(source, 'Usage : /xmasevent start | stop | elf <objectif> | snowman <objectif>')
    end
end, false)

m:OnStop(function()
    setState(nil)
end)
