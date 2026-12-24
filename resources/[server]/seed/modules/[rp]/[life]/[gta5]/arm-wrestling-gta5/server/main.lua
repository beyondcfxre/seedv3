--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('arm-wrestling-gta5')
local CFG = m:CFG()

local PARTY_TYPE <const> = 'arm_wrestling'
local ERR <const> = { GENERIC = 0x1, ALREADY_IN_PARTY = 0x2, PLAYER_IN_PARTY = 0x3, TABLE_BUSY = 0x4 }
local MAX_PUSHES_PER_SECOND <const> = 14
local ENTRANCE_MS <const> = 18000
local MATCH_TIMEOUT_MS <const> = 90000

local partyOfTable = {}
local matches = {}

local function parties()
    return Modules.Get('player-parties')
end

local function tableCoords(nodeId)
    local editor = Modules.Get('world-editor')
    local node = editor and type(nodeId) == 'string' and editor.GetNode(nodeId)

    if not node or node.nodeType ~= 'arm-wrestlings' or node.nodeDisabled or type(node.coords) ~= 'table' and type(node.coords) ~= 'vector3' then
        return nil
    end

    return vector3(node.coords.x + 0.0, node.coords.y + 0.0, node.coords.z + 0.0)
end

m:OnNetCb('createOrJoinArmWrestlingSession', function(playerId, reply, nodeId, heading)
    local p = parties()
    local coords = tableCoords(nodeId)

    if not p or not coords then
        return reply(ERR.GENERIC)
    end

    local ped = GetPlayerPed(playerId)

    if ped == 0 or #(GetEntityCoords(ped) - coords) > 6.0 then
        return reply(ERR.GENERIC)
    end

    if p.GetParty(playerId) then
        return reply(ERR.ALREADY_IN_PARTY)
    end

    local party = partyOfTable[nodeId]

    if party and party.destroyed then
        partyOfTable[nodeId] = nil
        party = nil
    end

    if not party then
        party = p.CreateParty(playerId, PARTY_TYPE, { tableHeading = tonumber(heading) or 0.0, nodeId = nodeId })

        if not party then
            return reply(ERR.GENERIC)
        end

        partyOfTable[nodeId] = party
        return reply(nil)
    end

    if party.state ~= 1 or party:Count() >= 2 then
        return reply(ERR.TABLE_BUSY)
    end

    if not p.AddPlayerToParty(party, playerId) then
        return reply(ERR.PLAYER_IN_PARTY)
    end

    reply(nil)
end)

local function closeParty(party)
    local p = parties()
    matches[party] = nil

    for nodeId, other in pairs(partyOfTable) do
        if other == party then
            partyOfTable[nodeId] = nil
        end
    end

    if p and not party.destroyed then
        for _, playerId in ipairs(party:GetPlayers()) do
            p.LeaveParty(playerId)
        end
    end
end

local function startMatch(party)
    local players = party:GetPlayers()

    if #players < 2 then
        return
    end

    local champion = party.playerHostServerId
    local challenger = players[1] == champion and players[2] or players[1]

    local match = {
        party = party,
        champion = champion,
        challenger = challenger,
        delta = 0,
        scores = {},
        startsAt = GetGameTimer() + ENTRANCE_MS,
        endsAt = GetGameTimer() + ENTRANCE_MS + MATCH_TIMEOUT_MS
    }

    matches[party] = match

    for _, playerId in ipairs(players) do
        m:EmitClient('startArmWrestling', playerId, party.extra.nodeId, champion, challenger)
    end
end

SEED.On('party:stateChanged', function(party, state)
    if party.type == PARTY_TYPE and state == 2 and not matches[party] then
        startMatch(party)
    end
end)

m:OnNet('updateScore', function(playerId, score)
    local p = parties()
    local party = p and p.GetParty(playerId)
    local match = party and matches[party]

    if not match or match.finished or GetGameTimer() < match.startsAt - 2000 then
        return
    end

    score = math.max(0, math.min(MAX_PUSHES_PER_SECOND, math.floor(tonumber(score) or 0)))
    match.scores[playerId] = (match.scores[playerId] or 0) + score
end)

local function resolve(match)
    local a = match.scores[match.champion] or 0
    local b = match.scores[match.challenger] or 0
    match.scores = {}

    if a == b then
        return
    end

    local strongest = a > b and match.champion or match.challenger
    local strongestType = strongest == match.champion and 'champion' or 'challenger'
    match.delta = match.delta + (strongest == match.champion and 1 or -1)

    local rounds = CFG.NbRounds or 10
    local winner = math.abs(match.delta) >= rounds

    for _, playerId in ipairs({ match.champion, match.challenger }) do
        if GetPlayerName(playerId) then
            m:EmitClient('roundResult', playerId, strongest, strongestType, winner)
        end
    end

    if winner then
        match.finished = true

        for _, playerId in ipairs({ match.champion, match.challenger }) do
            if GetPlayerName(playerId) then
                m:EmitClient('matchEnd', playerId, strongestType)
            end
        end

        SetTimeout(7000, function()
            closeParty(match.party)
        end)
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(1000)

            local t = GetGameTimer()

            for party, match in pairs(matches) do
                if party.destroyed or not GetPlayerName(match.champion) or not GetPlayerName(match.challenger) then
                    closeParty(party)
                elseif not match.finished and t >= match.startsAt then
                    if t >= match.endsAt then
                        match.finished = true

                        for _, playerId in ipairs({ match.champion, match.challenger }) do
                            m:EmitClient('matchEnd', playerId, nil)
                        end

                        closeParty(party)
                    else
                        resolve(match)
                    end
                end
            end

            for nodeId, party in pairs(partyOfTable) do
                if party.destroyed then
                    partyOfTable[nodeId] = nil
                end
            end
        end
    end)
end)
