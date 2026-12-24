--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('golf-gta5')
local CFG = m:CFG()

local PARTY_TYPE <const> = 'golf'
local HOLES <const> = #CFG.GolfingZones.circuits
local TURN_TIMEOUT_MS <const> = 3 * 60 * 1000

local ERR_GENERIC <const> = 0x1
local ERR_ALREADY_IN_GAME <const> = 0x2

local games = {}
local gameByPlayer = {}
local holeOwner = {}

local function parties()
    return Modules.Get('player-parties')
end

local function emitGame(game, event, ...)
    for i = 1, #game.order do
        m:EmitClient(event, game.order[i], ...)
    end
end

local function playerName(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and (player:GetFullName() or player:GetName()) or GetPlayerName(playerId) or '?'
end

local function activeGames()
    local count = 0

    for _ in pairs(games) do
        count = count + 1
    end

    return count
end

local function endGame(game)
    if game.ended then
        return
    end

    game.ended = true
    games[game.id] = nil

    if game.hole and holeOwner[game.hole] == game.id then
        holeOwner[game.hole] = nil
    end

    for i = 1, #game.order do
        gameByPlayer[game.order[i]] = nil
    end

    emitGame(game, 'gameOver')

    local p = parties()

    if p and game.party and not game.party.destroyed then
        p.SetPartyState(game.party, 1)
    end
end

local releaseHole

local function nextTurn(game)
    local count = #game.order

    if count == 0 then
        return endGame(game)
    end

    local startIdx = game.turnIdx or 0

    for step = 1, count do
        local idx = ((startIdx + step - 1) % count) + 1
        local playerId = game.order[idx]

        if not game.finished[playerId] then
            game.turnIdx = idx
            game.turn = playerId
            game.turnAt = GetGameTimer()

            local ball = game.balls[playerId]
            emitGame(game, 'nextPlayer', playerId, nil, ball, playerName(playerId))
            return
        end
    end

    releaseHole(game)
end

local function startHole(game, hole)
    game.hole = hole
    game.waiting = false
    game.finished = {}
    game.balls = {}
    game.strokes = {}
    game.turnIdx = 1
    game.turn = game.order[1]
    game.turnAt = GetGameTimer()
    holeOwner[hole] = game.id
end

function releaseHole(game)
    local done = game.hole

    if done and holeOwner[done] == game.id then
        holeOwner[done] = nil
    end

    local nextHole = (done or 0) + 1

    if nextHole > HOLES then
        SetTimeout(5000, function()
            endGame(game)
        end)
    elseif holeOwner[nextHole] then
        game.hole = nil
        game.waitingFor = nextHole
        game.waiting = true
        emitGame(game, 'inWaitingList')
    else
        startHole(game, nextHole)
        emitGame(game, 'nextPlayer', game.turn, nextHole, nil, playerName(game.turn))
    end

    if done then
        for _, other in pairs(games) do
            if other ~= game and other.waiting and other.waitingFor == done and not holeOwner[done] then
                startHole(other, done)
                emitGame(other, 'nextPlayer', other.turn, done, nil, playerName(other.turn))
                break
            end
        end
    end
end

local function holeOut(game, playerId, strokes)
    game.finished[playerId] = true
    game.leaderboard[playerId].holes[game.hole] = strokes
    game.leaderboard[playerId].totalStrokes = game.leaderboard[playerId].totalStrokes + strokes

    emitGame(game, 'ballIn', playerId, strokes)
end

local function removePlayer(game, playerId)
    gameByPlayer[playerId] = nil

    for i = #game.order, 1, -1 do
        if game.order[i] == playerId then
            table.remove(game.order, i)

            if game.turnIdx and i <= game.turnIdx then
                game.turnIdx = game.turnIdx - 1
            end
        end
    end

    game.leaderboard[playerId] = nil

    if #game.order == 0 then
        return endGame(game)
    end

    if not game.waiting and game.turn == playerId then
        nextTurn(game)
    end
end

local function startGame(party)
    if games[party.id] then
        return
    end

    local order = party:GetPlayers()

    if #order == 0 then
        return
    end

    local game = {
        id = party.id,
        party = party,
        order = order,
        leaderboard = {},
        finished = {},
        balls = {},
        strokes = {},
    }

    for i = 1, #order do
        local playerId = order[i]
        local previous = gameByPlayer[playerId]

        if previous then
            removePlayer(previous, playerId)
        end

        gameByPlayer[playerId] = game
        game.leaderboard[playerId] = { displayName = playerName(playerId), holes = {}, totalStrokes = 0, score = 0 }
    end

    games[game.id] = game

    local waiting = holeOwner[1] ~= nil

    if waiting then
        game.waiting = true
        game.waitingFor = 1
    else
        startHole(game, 1)
    end

    emitGame(game, 'golfSessionStarted', order[1], game.leaderboard, waiting)
end

m:OnNetCb('createGolfSession', function(playerId, reply)
    local p = parties()

    if not p then
        return reply(ERR_GENERIC)
    end

    if p.GetParty(playerId) or gameByPlayer[playerId] then
        return reply(ERR_ALREADY_IN_GAME)
    end

    if activeGames() >= (CFG.MaxSimultaneousGames or 9) then
        return reply(ERR_GENERIC)
    end

    local npc = CFG.GolfingZones.npcCoords

    if #(GetEntityCoords(GetPlayerPed(playerId)) - npc.xyz) > 10.0 then
        return reply(ERR_GENERIC)
    end

    reply(p.CreateParty(playerId, PARTY_TYPE) and nil or ERR_GENERIC)
end)

m:OnNetCb('stroke', function(playerId, reply, power, heading)
    local game = gameByPlayer[playerId]

    if not game or game.waiting or game.turn ~= playerId or game.finished[playerId] then
        return reply()
    end

    power = math.min(1.0, math.max(0.0, tonumber(power) or 0.0))
    heading = (tonumber(heading) or 0.0) % 360.0

    game.strokes[playerId] = (game.strokes[playerId] or 0) + 1
    game.turnAt = GetGameTimer()

    for i = 1, #game.order do
        if game.order[i] ~= playerId then
            m:EmitClient('replicateStroke', game.order[i], power, heading)
        end
    end

    reply()
end)

m:OnNet('strokeDone', function(playerId, isInHole, coords, heading)
    local game = gameByPlayer[playerId]

    if not game or game.waiting or game.turn ~= playerId or game.finished[playerId] then
        return
    end

    local circuit = CFG.GolfingZones.circuits[game.hole]
    local strokes = game.strokes[playerId] or 0

    if type(coords) == 'vector3' or type(coords) == 'table' then
        local pos = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)

        isInHole = #(pos.xy - circuit.holeCoords.xy) <= CFG.DistanceFromHoleToWin * (isInHole and 2 or 1)

        game.balls[playerId] = { pos = pos, heading = tonumber(heading) or 0.0 }
    else
        isInHole = false
    end

    if isInHole and strokes > 0 then
        holeOut(game, playerId, strokes)
    elseif strokes >= CFG.MaxAttempts then
        holeOut(game, playerId, CFG.MaxAttempts + 1)
    end

    local ball = game.balls[playerId]

    if ball then
        for i = 1, #game.order do
            if game.order[i] ~= playerId then
                m:EmitClient('setBallCoords', game.order[i], ball.pos, ball.heading)
            end
        end
    end

    SetTimeout(isInHole and 4500 or 1000, function()
        if not game.ended and not game.waiting then
            nextTurn(game)
        end
    end)
end)

m:OnNet('setGolfClub', function()
end)

SEED.On('party:stateChanged', function(party, state)
    if party.type == PARTY_TYPE and state == 2 then
        startGame(party)
    end
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(2000)

            local nowMs = GetGameTimer()

            for _, game in pairs(games) do
                for i = #game.order, 1, -1 do
                    local playerId = game.order[i]

                    if not GetPlayerName(playerId) or game.party.destroyed or not game.party:HasPlayer(playerId) then
                        removePlayer(game, playerId)
                    end
                end

                if not game.ended and not game.waiting and game.turn and nowMs - (game.turnAt or nowMs) > TURN_TIMEOUT_MS then
                    holeOut(game, game.turn, CFG.MaxAttempts + 1)
                    nextTurn(game)
                end
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local game = gameByPlayer[playerId]

    if game then
        removePlayer(game, playerId)
    end
end)
