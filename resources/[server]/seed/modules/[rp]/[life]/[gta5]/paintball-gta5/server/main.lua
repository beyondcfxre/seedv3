--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('paintball-gta5')
local CFG = m:CFG()

local PARTY_TYPE <const> = 'paintball'
local HIT_COOLDOWN <const> = 400
local ERR <const> = {
    GENERIC = 0x1,
    ALREADY_IN_GAME = 0x2,
    FULL = 0x3,
    STARTED = 0x4,
    NO_GAME = 0x5,
    ALREADY_WAITING = 0x6,
    NEED_TWO = 0x7
}

local match = nil

local function parties()
    return Modules.Get('player-parties')
end

local function toVec4(c)
    local x, y, z = c and tonumber(c.x), c and tonumber(c.y), c and tonumber(c.z)
    return x and y and z and vector4(x, y, z, tonumber(c.w or c.heading) or 0.0) or nil
end

local function getArena()
    local editor = Modules.Get('world-editor')

    for _, node in pairs(editor and editor.GetNodesOfType and editor.GetNodesOfType('paintball-arenas') or {}) do
        if not node.nodeDisabled then
            return {
                teams = type(node.teams) == 'table' and #node.teams > 0 and node.teams or CFG.Teams or {},
                weapons = type(node.weapons) == 'table' and #node.weapons > 0 and node.weapons or CFG.Weapons or {},
                roundDuration = tonumber(node.roundDuration) or CFG.RoundDuration or 180,
                maxRounds = tonumber(node.maxRounds) or CFG.MaxRounds or 3,
                exitPoint = toVec4(node.exitPoint) or m.DefaultExitPoint
            }
        end
    end

    return nil
end

local function capacity(arena)
    local total = 0

    for _, team in ipairs(arena.teams) do
        total = total + #(team.spawns or {})
    end

    return total
end

local function waitingParty()
    local p = parties()

    if not p then
        return nil
    end

    for _, party in pairs(SEED.Classes.PlayerParty and SEED.Classes.PlayerParty.List or {}) do
        if party.type == PARTY_TYPE and not party.destroyed then
            return party
        end
    end

    return nil
end

local function isMarker(arena, weaponHash)
    for _, name in ipairs(arena.weapons) do
        if (GetHashKey(name) & 0xFFFFFFFF) == (weaponHash & 0xFFFFFFFF) then
            return true
        end
    end

    return false
end

m:OnNetCb('canJoinLobby', function(playerId, reply)
    local party = waitingParty()
    local arena = getArena()
    local p = parties()

    reply(party ~= nil and arena ~= nil and party.state == 1 and party:Count() < capacity(arena) and not (p and p.GetParty(playerId)))
end)

m:OnNetCb('createLobby', function(playerId, reply, rounds, weapon, ffa)
    local p = parties()
    local arena = getArena()

    if not p or not arena then
        return reply(ERR.GENERIC)
    end

    if p.GetParty(playerId) then
        return reply(ERR.ALREADY_IN_GAME)
    end

    local existing = waitingParty()

    if existing then
        return reply(existing.state == 1 and ERR.ALREADY_WAITING or ERR.STARTED)
    end

    weapon = tonumber(weapon)

    if not weapon or not isMarker(arena, weapon) then
        weapon = GetHashKey(arena.weapons[1] or 'weapon_paintball')
    end

    rounds = math.max(1, math.min(arena.maxRounds, math.floor(tonumber(rounds) or arena.maxRounds)))

    if not p.CreateParty(playerId, PARTY_TYPE, { rounds = rounds, weapon = weapon, ffa = ffa == true }) then
        return reply(ERR.GENERIC)
    end

    reply(nil)
end)

m:OnNetCb('joinLobby', function(playerId, reply)
    local p = parties()
    local party = waitingParty()
    local arena = getArena()

    if not p or not party or not arena then
        return reply(ERR.NO_GAME)
    end

    if p.GetParty(playerId) then
        return reply(ERR.ALREADY_IN_GAME)
    end

    if party.state ~= 1 then
        return reply(ERR.STARTED)
    end

    if party:Count() >= capacity(arena) then
        return reply(ERR.FULL)
    end

    if not p.AddPlayerToParty(party, playerId) then
        return reply(ERR.GENERIC)
    end

    reply(nil)
end)

local function scores()
    local list = {}

    for playerId, team in pairs(match.teams) do
        local player = SEED.GetPlayer(playerId)

        list[#list + 1] = {
            serverId = playerId,
            name = player and (player:GetFullName() or player:GetName()) or GetPlayerName(playerId) or '?',
            team = team,
            points = match.points[playerId] or 0
        }
    end

    table.sort(list, function(a, b)
        return a.points > b.points
    end)

    return list
end

local function emitMatch(eventName, ...)
    for playerId in pairs(match.teams) do
        if GetPlayerName(playerId) then
            m:EmitClient(eventName, playerId, ...)
        end
    end
end

local function placePlayers()
    local used = {}

    for playerId, team in pairs(match.teams) do
        local spawnTeam = match.ffa and ((team - 1) % #match.arena.teams) + 1 or team
        local spawns = match.arena.teams[spawnTeam] and match.arena.teams[spawnTeam].spawns or {}
        used[spawnTeam] = (used[spawnTeam] or 0) + 1
        local spawn = toVec4(spawns[((used[spawnTeam] - 1) % math.max(1, #spawns)) + 1])
        local ped = GetPlayerPed(playerId)

        if spawn and ped ~= 0 then
            SetEntityCoords(ped, spawn.x, spawn.y, spawn.z, false, false, false, false)
            SetEntityHeading(ped, spawn.w)
        end
    end
end

local function endMatch()
    if not match then
        return
    end

    local final = scores()
    local current = match
    match = nil

    local exit = current.arena.exitPoint

    for playerId in pairs(current.teams) do
        if GetPlayerName(playerId) then
            m:EmitClient('matchEnded', playerId, final)

            local ped = GetPlayerPed(playerId)

            if ped ~= 0 and exit then
                SetEntityCoords(ped, exit.x, exit.y, exit.z, false, false, false, false)
            end
        end
    end

    local p = parties()

    if p and not current.party.destroyed then
        p.SetPartyState(current.party, 1)
    end
end

local function startMatch(party)
    local arena = getArena()
    local players = party:GetPlayers()
    local p = parties()

    if not arena or match then
        return false
    end

    if #players < 2 then
        local host = SEED.GetPlayer(party.playerHostServerId)

        if host then
            host:Notify(m.Errors[ERR.NEED_TWO])
        end

        if p then
            p.SetPartyState(party, 1)
        end

        return false
    end

    local extra = party.extra or {}
    local teams = {}

    for i, playerId in ipairs(players) do
        teams[playerId] = extra.ffa and i or ((i - 1) % math.max(1, #arena.teams)) + 1
    end

    match = {
        party = party,
        arena = arena,
        teams = teams,
        points = {},
        lastHit = {},
        ffa = extra.ffa == true,
        rounds = math.max(1, math.min(arena.maxRounds, tonumber(extra.rounds) or arena.maxRounds)),
        weapon = tonumber(extra.weapon) or GetHashKey(arena.weapons[1] or 'weapon_paintball'),
        round = 0
    }

    emitMatch('matchStarted', arena.roundDuration, match.rounds, match.weapon, match.ffa, teams)

    local current = match

    m:Thread(function()
        Wait(1500)

        for round = 1, current.rounds do
            if match ~= current then
                return
            end

            current.round = round
            placePlayers()
            emitMatch('roundStarted', round)
            emitMatch('scores', scores())

            local endsAt = GetGameTimer() + current.arena.roundDuration * 1000

            while match == current and GetGameTimer() < endsAt do
                Wait(500)
            end

            if match ~= current then
                return
            end

            Wait(3000)
        end

        endMatch()
    end)

    return true
end

SEED.On('party:stateChanged', function(party, state)
    if party.type == PARTY_TYPE and state == 2 then
        startMatch(party)
    end
end)

local function playerOfPed(entity)
    if not match then
        return nil
    end

    for playerId in pairs(match.teams) do
        if GetPlayerPed(playerId) == entity then
            return playerId
        end
    end

    return nil
end

AddEventHandler('weaponDamageEvent', function(sender, data)
    sender = tonumber(sender)

    if not match or not sender or not match.teams[sender] or match.round == 0 then
        return
    end

    if ((tonumber(data.weaponType) or 0) & 0xFFFFFFFF) ~= (match.weapon & 0xFFFFFFFF) then
        return
    end

    local ids = data.hitGlobalIds or { data.hitGlobalId }

    for _, netId in ipairs(ids) do
        local entity = netId and NetworkGetEntityFromNetworkId(netId) or 0
        local victim = entity ~= 0 and playerOfPed(entity)

        if victim and victim ~= sender and (match.ffa or match.teams[victim] ~= match.teams[sender]) then
            local key = sender .. ':' .. victim
            local t = GetGameTimer()

            if not match.lastHit[key] or t - match.lastHit[key] >= HIT_COOLDOWN then
                match.lastHit[key] = t
                match.points[sender] = (match.points[sender] or 0) + 1
                emitMatch('scores', scores())
            end
        end
    end
end)

local function leave(playerId)
    if not match or not match.teams[playerId] then
        return
    end

    match.teams[playerId] = nil

    local left = 0

    for _ in pairs(match.teams) do
        left = left + 1
    end

    if left < 2 then
        endMatch()
    else
        emitMatch('scores', scores())
    end
end

SEED.On('party:playerLeft', function(_, playerId)
    leave(playerId)
end)

AddEventHandler('playerDropped', function()
    leave(source)
end)

m:OnStart(function()
  m:Thread(function()
    while true do
        Wait(2000)

        if match then
            local p = parties()

            for playerId in pairs(match.teams) do
                if not GetPlayerName(playerId) or (p and p.GetParty(playerId) ~= match.party) then
                    leave(playerId)

                    if not match then
                        break
                    end
                end
            end
        end
    end
end)
end)
