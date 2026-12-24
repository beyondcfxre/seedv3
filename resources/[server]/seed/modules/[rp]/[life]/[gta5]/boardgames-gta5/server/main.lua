--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('boardgames-gta5')
local CFG = m:CFG()

local ERR = m.Errors
local TYPES = m.GameTypes
local REASONS = m.GameEndReasons
local DUEL = m.DuelActions
local SERVER_BOT_AFTER <const> = 12
local PLACED <const> = 'boardgames_tables'

local tables = {}
local nextId = 0
local permanentIds = {}

local function now()
    return os.time()
end

local function nameOf(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and (player:GetFullName() or player:GetName()) or GetPlayerName(playerId) or '?'
end

local function near(playerId, coords, distance)
    local ped = GetPlayerName(playerId) and GetPlayerPed(playerId) or 0
    return ped ~= 0 and #(GetEntityCoords(ped) - coords) <= distance
end

local function duelRules(gameType)
    if gameType == TYPES.CHESS then
        return m.Chess, m.ChessBotMove, 'ChessBotDepth'
    elseif gameType == TYPES.CHECKERS then
        return m.Checkers, m.CheckersBotMove, 'CheckersBotDepth'
    elseif gameType == TYPES.CONNECT_FOUR then
        return m.ConnectFour, m.ConnectFourBotMove, 'ConnectFourBotDepth'
    end

    return nil
end

local function isDuel(gameType)
    return duelRules(gameType) ~= nil
end

local function snapshot(tbl)
    local seats = {}

    for seat, occupant in pairs(tbl.seats) do
        seats[seat] = { serverId = occupant.serverId, name = occupant.name, bot = occupant.bot or nil }
    end

    return {
        type = tbl.type,
        coords = tbl.coords,
        heading = tbl.heading,
        normal = tbl.normal,
        seats = seats,
        running = tbl.running,
        state = tbl.state,
        syncId = tbl.syncId,
        turnEndsAt = tbl.turnEndsAt,
        permanent = tbl.permanent,
        ownerId = tbl.ownerId,
        botHost = tbl.botHost
    }
end

local function pickBotHost(tbl)
    tbl.botHost = nil

    for seat = 1, #tbl.game.seats do
        local occupant = tbl.seats[seat]

        if occupant and not occupant.bot and GetPlayerName(occupant.serverId) then
            tbl.botHost = occupant.serverId
            return
        end
    end
end

local function currentSeat(tbl)
    if not tbl.running or not tbl.state then
        return nil
    end

    if isDuel(tbl.type) then
        return tbl.state.turn
    elseif tbl.type == TYPES.MONOPOLY then
        local player = tbl.state.players[tbl.state.current]
        return player and player.id
    end

    return nil
end

local function refreshTurn(tbl)
    tbl.turnEndsAt = nil
    tbl.turnStartedAt = now()

    local seat = currentSeat(tbl)
    local occupant = seat and tbl.seats[seat]

    if occupant and not occupant.bot and isDuel(tbl.type) then
        tbl.turnEndsAt = now() + (tonumber(CFG.TurnTimeout) or 60)
    end
end

local function sync(tbl, event)
    tbl.syncId = tbl.syncId + 1
    pickBotHost(tbl)

    local data = snapshot(tbl)

    if tbl.netEvent then
        tbl.netEvent.data = data
        tbl.netEvent:SendEvent('boardgames:update', tbl.id, data, event)
    end
end

local function notify(tbl, key, args)
    if tbl.netEvent then
        tbl.netEvent:SendEvent('boardgames:notify', tbl.id, key, args)
    end
end

local function finish(tbl, winnerSeat, reason, extra)
    tbl.running = false
    tbl.turnEndsAt = nil

    local event = extra or {}
    event.finished = true
    event.winnerSeat = winnerSeat
    event.reason = reason
    event.winnerName = winnerSeat and tbl.seats[winnerSeat] and tbl.seats[winnerSeat].name or nil

    sync(tbl, event)
end

local function seatedCount(tbl)
    local count = 0

    for _ in pairs(tbl.seats) do
        count = count + 1
    end

    return count
end

local function start(tbl)
    if tbl.running then
        return ERR.GAME_RUNNING
    end

    if tbl.game.minPlayers == 0 then
        return ERR.UNKNOWN
    end

    if seatedCount(tbl) < tbl.game.minPlayers then
        return ERR.NOT_ENOUGH_PLAYERS
    end

    local rules = duelRules(tbl.type)

    if rules then
        if not tbl.seats[1] or not tbl.seats[2] then
            return ERR.NOT_ENOUGH_PLAYERS
        end

        tbl.state = rules.New()
    elseif tbl.type == TYPES.MONOPOLY then
        local players = {}

        for seat = 1, #tbl.game.seats do
            local occupant = tbl.seats[seat]

            if occupant then
                players[#players + 1] = { id = seat, name = occupant.name }
            end
        end

        local ok, data = pcall(m.GetMonopolyData)

        if not ok or not data then
            IO.Warn(('[boardgames] monopoly data: %s'):format(tostring(data)))
            return ERR.UNKNOWN
        end

        tbl.monopolyData = data
        tbl.state = m.Monopoly.New(data, players, math.random)
    else
        return ERR.UNKNOWN
    end

    tbl.running = true
    refreshTurn(tbl)
    sync(tbl, { started = true })
    return nil
end

local function maybeAutoStart(tbl)
    if tbl.game.autoStart and not tbl.running and seatedCount(tbl) >= #tbl.game.seats then
        start(tbl)
    end
end

local function duelMove(tbl, seat, a, b, c)
    local rules = duelRules(tbl.type)
    local state = tbl.state

    if state.turn ~= seat then
        return ERR.NOT_YOUR_TURN
    end

    a, b, c = tonumber(a), tonumber(b), tonumber(c)

    if not a or not b then
        return ERR.INVALID_MOVE
    end

    local ok, info = pcall(rules.Play, state, a, b, c)

    if not ok or not info then
        return ERR.INVALID_MOVE
    end

    state.lastMove = { from = info.from or a, to = info.to or b }
    state.drawOffer = nil

    if info.over then
        local won = info.over == REASONS.CHECKMATE or info.over == REASONS.NO_MOVES or info.over == REASONS.FOUR_IN_A_ROW
        finish(tbl, won and seat or nil, info.over, { move = info })
        return nil
    end

    refreshTurn(tbl)
    sync(tbl, { move = info })
    return nil
end

local function monopolyIndex(tbl, seat)
    for index, player in ipairs(tbl.state.players) do
        if player.id == seat then
            return index
        end
    end

    return nil
end

local function afterMonopoly(tbl, events)
    local state = tbl.state

    if state.phase == m.MonopolyPhases.OVER then
        local winner = state.winner and state.players[state.winner]
        finish(tbl, winner and winner.id or nil, REASONS.BANKRUPTCY, { events = events })
        return
    end

    refreshTurn(tbl)
    sync(tbl, { events = events })
end

local function monopolyAct(tbl, seat, action, arg)
    local index = monopolyIndex(tbl, seat)

    if not index then
        return ERR.NOT_SEATED
    end

    local ok, result = m.Monopoly.Act(tbl.state, tbl.monopolyData, index, tonumber(action), tonumber(arg), math.random)

    if not ok then
        return result
    end

    afterMonopoly(tbl, result)
    return nil
end

local function spellDuration(spots)
    local ms = 0

    for _, spot in ipairs(spots) do
        ms = ms + (spot == m.OUIJA_PAUSE and 600 or 1100)
    end

    return ms
end

local function ouijaSpell(tbl, value)
    if tbl.busyUntil and GetGameTimer() < tbl.busyUntil then
        return ERR.BUSY
    end

    local spots

    if type(value) == 'number' then
        local spot = m.OuijaWordSpot(value)
        spots = spot and { spot } or {}
    elseif type(value) == 'string' then
        if #value > 1 and m.OuijaGeometry.Spot(value) then
            spots = { value }
        else
            spots = m.OuijaSpell(value, tonumber(CFG.OuijaMaxMessageLength) or 40)
        end
    end

    if not spots or #spots == 0 then
        return ERR.INVALID_MOVE
    end

    tbl.state = tbl.state or {}
    tbl.state.spot = spots[#spots] ~= m.OUIJA_PAUSE and spots[#spots] or tbl.state.spot
    tbl.busyUntil = GetGameTimer() + spellDuration(spots)
    sync(tbl, { spell = spots })
    return nil
end

local function seatOf(tbl, playerId)
    for seat, occupant in pairs(tbl.seats) do
        if occupant.serverId == playerId then
            return seat
        end
    end

    return nil
end

local function createTable(def)
    local ne = Modules.Get('net-event')
    local game = m.Game(def.type)

    if not ne or not ne.NetEvent or not game or not game.board then
        return nil
    end

    nextId = nextId + 1

    local tbl = {
        id = nextId,
        type = def.type,
        game = game,
        coords = def.coords,
        heading = def.heading or 0.0,
        normal = def.normal,
        permanent = def.permanent == true,
        ownerId = def.ownerId,
        nodeId = def.nodeId,
        seats = {},
        running = false,
        state = def.type == TYPES.OUIJA and { spot = 'REST' } or nil,
        syncId = 0
    }

    tables[tbl.id] = tbl
    tbl.netEvent = ne.NetEvent(m.NetEventId(tbl.id), tbl.coords, 0, snapshot(tbl), m.SYNC_DISTANCE + 10.0)

    if not tbl.permanent then
        tbl.dbId = def.dbId or DB.GenerateId()
        DB.Set(PLACED, tbl.dbId, {
            type = tbl.type,
            coords = { x = tbl.coords.x, y = tbl.coords.y, z = tbl.coords.z },
            heading = tbl.heading,
            normal = tbl.normal and { x = tbl.normal.x, y = tbl.normal.y, z = tbl.normal.z } or nil,
            ownerId = tbl.ownerId
        })
    end

    return tbl
end

local function destroyTable(tbl, keepSaved)
    tables[tbl.id] = nil

    if tbl.dbId and not keepSaved then
        DB.Delete(PLACED, tbl.dbId)
    end

    if tbl.netEvent and tbl.netEvent.Destroy then
        tbl.netEvent:Destroy()
    end
end

local function leaveSeat(tbl, playerId, silent)
    local seat = seatOf(tbl, playerId)

    if not seat then
        return
    end

    tbl.seats[seat] = nil

    if GetPlayerName(playerId) then
        m:EmitClient('seatLost', playerId, tbl.id)
    end

    if tbl.running then
        if isDuel(tbl.type) then
            local other = seat == 1 and 2 or 1
            finish(tbl, tbl.seats[other] and other or nil, REASONS.PLAYER_LEFT)
            return
        elseif tbl.type == TYPES.MONOPOLY then
            local index = monopolyIndex(tbl, seat)

            if index then
                afterMonopoly(tbl, m.Monopoly.Leave(tbl.state, index))
                return
            end
        end
    end

    local humans = false

    for _, occupant in pairs(tbl.seats) do
        if not occupant.bot then
            humans = true
        end
    end

    if not humans then
        tbl.seats = {}

        if tbl.running then
            tbl.running = false
            tbl.turnEndsAt = nil
        end
    end

    if not silent then
        sync(tbl)
    end
end

local function tableFor(playerId, id, distance)
    local tbl = tables[tonumber(id) or -1]

    if not tbl then
        return nil, ERR.UNKNOWN
    end

    if not near(playerId, tbl.coords, distance or (m.INTERACT_DISTANCE + 2.0)) then
        return nil, ERR.TOO_FAR
    end

    return tbl
end

m:OnNetCb('join', function(playerId, reply, id, seat)
    local tbl, err = tableFor(playerId, id)
    seat = tonumber(seat)

    if not tbl then
        return reply(err)
    end

    if not seat or not tbl.game.seats[seat] then
        return reply(ERR.UNKNOWN)
    end

    if tbl.running and tbl.game.minPlayers > 0 then
        return reply(ERR.GAME_RUNNING)
    end

    if tbl.seats[seat] then
        return reply(ERR.SEAT_TAKEN)
    end

    if seatOf(tbl, playerId) then
        return reply(ERR.ALREADY_SEATED)
    end

    for _, other in pairs(tables) do
        if other ~= tbl and seatOf(other, playerId) then
            leaveSeat(other, playerId)
        end
    end

    tbl.seats[seat] = { serverId = playerId, name = nameOf(playerId) }
    sync(tbl)
    maybeAutoStart(tbl)
    reply(nil)
end)

m:OnNetCb('addBot', function(playerId, reply, id, seat)
    local tbl, err = tableFor(playerId, id)
    seat = tonumber(seat)

    if not tbl then
        return reply(err)
    end

    if not tbl.game.bots or not seat or not tbl.game.seats[seat] then
        return reply(ERR.UNKNOWN)
    end

    if not seatOf(tbl, playerId) then
        return reply(ERR.NOT_SEATED)
    end

    if tbl.running then
        return reply(ERR.GAME_RUNNING)
    end

    if tbl.seats[seat] then
        return reply(ERR.SEAT_TAKEN)
    end

    tbl.seats[seat] = { serverId = -seat, name = 'Bot', bot = true }
    sync(tbl)
    maybeAutoStart(tbl)
    reply(nil)
end)

m:OnNetCb('removeBot', function(playerId, reply, id, seat)
    local tbl, err = tableFor(playerId, id)
    seat = tonumber(seat)

    if not tbl then
        return reply(err)
    end

    if tbl.running then
        return reply(ERR.GAME_RUNNING)
    end

    if not seat or not tbl.seats[seat] or not tbl.seats[seat].bot then
        return reply(ERR.UNKNOWN)
    end

    tbl.seats[seat] = nil
    sync(tbl)
    reply(nil)
end)

m:OnNetCb('start', function(playerId, reply, id)
    local tbl, err = tableFor(playerId, id)

    if not tbl then
        return reply(err)
    end

    if not seatOf(tbl, playerId) then
        return reply(ERR.NOT_SEATED)
    end

    reply(start(tbl))
end)

m:OnNet('leave', function(playerId, id)
    local tbl = tables[tonumber(id) or -1]

    if tbl then
        leaveSeat(tbl, playerId)
    end
end)

m:OnNetCb('action', function(playerId, reply, id, action, a, b, c)
    local tbl = tables[tonumber(id) or -1]

    if not tbl then
        return reply(ERR.UNKNOWN)
    end

    local seat = seatOf(tbl, playerId)

    if not seat then
        return reply(ERR.NOT_SEATED)
    end

    if tbl.type == TYPES.OUIJA then
        if tonumber(action) == m.OuijaActions.SPIRIT then
            local words = CFG.OuijaSpiritWords or {}
            return reply(ouijaSpell(tbl, words[math.random(math.max(1, #words))] or 'BONSOIR'))
        end

        return reply(ouijaSpell(tbl, a))
    end

    if not tbl.running then
        return reply(ERR.UNKNOWN)
    end

    if tbl.type == TYPES.MONOPOLY then
        return reply(monopolyAct(tbl, seat, action, a))
    end

    action = tonumber(action)

    if action == DUEL.MOVE then
        return reply(duelMove(tbl, seat, a, b, c))
    elseif action == DUEL.RESIGN then
        finish(tbl, seat == 1 and 2 or 1, REASONS.RESIGN)
        return reply(nil)
    elseif action == DUEL.OFFER_DRAW then
        local other = tbl.seats[seat == 1 and 2 or 1]

        if not other or other.bot then
            return reply(ERR.UNKNOWN)
        end

        tbl.state.drawOffer = seat
        sync(tbl)
        return reply(nil)
    elseif action == DUEL.ACCEPT_DRAW then
        if not tbl.state.drawOffer or tbl.state.drawOffer == seat then
            return reply(ERR.UNKNOWN)
        end

        finish(tbl, nil, REASONS.DRAW_AGREED)
        return reply(nil)
    end

    reply(ERR.UNKNOWN)
end)

local function botPlay(tbl, a, b, c)
    local seat = currentSeat(tbl)
    local occupant = seat and tbl.seats[seat]

    if not occupant or not occupant.bot then
        return
    end

    if isDuel(tbl.type) then
        duelMove(tbl, seat, a, b, c)
    elseif tbl.type == TYPES.MONOPOLY then
        monopolyAct(tbl, seat, a, b)
    end
end

m:OnNet('botMove', function(playerId, id, syncId, a, b, c)
    local tbl = tables[tonumber(id) or -1]

    if not tbl or not tbl.running or tbl.botHost ~= playerId or tbl.syncId ~= tonumber(syncId) then
        return
    end

    botPlay(tbl, a, b, c)
end)

local function serverBot(tbl)
    if isDuel(tbl.type) then
        local _, think, depthSetting = duelRules(tbl.type)
        local ok, a, b, c = pcall(think, tbl.state, math.max(1, (tonumber(CFG[depthSetting]) or 3) - 1))

        if ok and a then
            botPlay(tbl, a, b, c)
        end
    elseif tbl.type == TYPES.MONOPOLY then
        local ok, action, arg = pcall(m.MonopolyBotAction, tbl.state, tbl.monopolyData, tbl.state.current)

        if ok and action then
            botPlay(tbl, action, arg)
        end
    end
end

local function gameOfItem(itemName)
    for gameType, game in pairs(m.GetGames()) do
        if game.item == itemName then
            return gameType, game
        end
    end

    return nil
end

local placing = {}

m:OnNetCb('place', function(playerId, reply, coords, heading, normal)
    local gameType = placing[playerId]
    placing[playerId] = nil

    if not coords then
        return reply(nil)
    end

    local player = SEED.GetPlayer(playerId)
    local game = gameType and m.Game(gameType)

    if type(coords) ~= 'table' and type(coords) ~= 'vector3' or normal ~= nil and type(normal) ~= 'table' and type(normal) ~= 'vector3' then
        return reply(ERR.UNKNOWN)
    end

    if not player or not game then
        return reply(ERR.UNKNOWN)
    end

    coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)

    if not near(playerId, coords, m.PLACE_DISTANCE + 1.5) then
        return reply(ERR.TOO_FAR)
    end

    for _, tbl in pairs(tables) do
        if #(tbl.coords - coords) < 1.0 then
            return reply(ERR.BAD_SURFACE)
        end
    end

    if (player:GetItemCount(game.item) or 0) < 1 or not player:RemoveItem(game.item, 1) then
        return reply(ERR.NO_ITEM)
    end

    local n = normal and vector3(tonumber(normal.x) or 0.0, tonumber(normal.y) or 0.0, tonumber(normal.z) or 1.0) or nil
    local tbl = createTable({ type = gameType, coords = coords, heading = tonumber(heading) or 0.0, normal = n, ownerId = player:GetCharacterId() })

    if not tbl then
        player:AddItem(game.item, 1)
        return reply(ERR.UNKNOWN)
    end

    reply(nil)
end)

m:OnNetCb('pickUp', function(playerId, reply, id)
    local tbl, err = tableFor(playerId, id, m.PLACE_DISTANCE + 2.0)
    local player = SEED.GetPlayer(playerId)

    if not tbl or not player then
        return reply(err or ERR.UNKNOWN)
    end

    if tbl.permanent or tbl.ownerId ~= player:GetCharacterId() then
        return reply(ERR.NOT_OWNER)
    end

    if tbl.running then
        return reply(ERR.GAME_RUNNING)
    end

    if not player:AddItem(tbl.game.item, 1) then
        return reply(ERR.UNKNOWN)
    end

    for _, occupant in pairs(tbl.seats) do
        if not occupant.bot and GetPlayerName(occupant.serverId) then
            m:EmitClient('seatLost', occupant.serverId, tbl.id)
        end
    end

    destroyTable(tbl)
    reply(nil)
end)

local function syncPermanentTables()
    local editor = Modules.Get('world-editor')
    local present = {}

    for _, node in pairs(editor and editor.GetNodesOfType and editor.GetNodesOfType('boardgames-tables') or {}) do
        local c = node.coords

        if not node.nodeDisabled and node.nodeId and (type(c) == 'table' or type(c) == 'vector3') then
            present[node.nodeId] = true

            local existing = permanentIds[node.nodeId] and tables[permanentIds[node.nodeId]]

            if not existing then
                local tbl = createTable({
                    type = tonumber(node.gameType) or TYPES.CHESS,
                    coords = vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0),
                    heading = tonumber(node.heading) or 0.0,
                    permanent = true,
                    nodeId = node.nodeId
                })

                if tbl then
                    permanentIds[node.nodeId] = tbl.id
                end
            end
        end
    end

    for nodeId, id in pairs(permanentIds) do
        if not present[nodeId] then
            local tbl = tables[id]

            if tbl and not tbl.running then
                destroyTable(tbl)
                permanentIds[nodeId] = nil
            end
        end
    end
end

local function loadPlaced()
    for dbId, saved in pairs(DB.All(PLACED) or {}) do
        local c = type(saved) == 'table' and saved.coords
        local n = type(saved) == 'table' and saved.normal

        if type(c) == 'table' and tonumber(saved.type) then
            createTable({
                type = tonumber(saved.type),
                coords = vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0),
                heading = tonumber(saved.heading) or 0.0,
                normal = type(n) == 'table' and vector3(n.x + 0.0, n.y + 0.0, n.z + 0.0) or nil,
                ownerId = saved.ownerId,
                dbId = dbId
            })
        end
    end
end

local function tick()
    local t = now()

    for _, tbl in pairs(tables) do
        for seat, occupant in pairs(tbl.seats) do
            if not occupant.bot then
                if not GetPlayerName(occupant.serverId) then
                    leaveSeat(tbl, occupant.serverId)
                elseif not tbl.running and not near(occupant.serverId, tbl.coords, m.SYNC_DISTANCE) then
                    leaveSeat(tbl, occupant.serverId)
                end
            end
        end

        if tbl.running then
            local seat = currentSeat(tbl)
            local occupant = seat and tbl.seats[seat]

            if occupant and occupant.bot then
                if t - (tbl.turnStartedAt or t) >= SERVER_BOT_AFTER then
                    tbl.turnStartedAt = t
                    serverBot(tbl)
                end
            elseif tbl.turnEndsAt and t >= tbl.turnEndsAt and seat then
                notify(tbl, 'boardgames_err_not_your_turn', {})
                finish(tbl, seat == 1 and 2 or 1, REASONS.PLAYER_LEFT)
            end
        end
    end
end

m:OnStart(function()
    for _, game in pairs(m.GetGames()) do
        if game.item then
            local item = SEED.GetItem(game.item)

            if not item and SEED.RegisterItem then
                item = SEED.RegisterItem(game.item, i18n('boardgames_item_' .. game.item), {
                    category = 'misc',
                    icon = game.item,
                    weight = 1.0,
                    description = i18n('boardgames_item_' .. game.item .. '_desc')
                })
            end

            if item and item.Action then
                local gameType = game.type

                item:Action('use', i18n('use'), nil, function(player)
                    if player and player.source then
                        placing[player.source] = gameType
                        m:EmitClient('startPlacement', player.source, gameType)
                    end
                end)
            end
        end
    end

    m:Thread(function()
        Wait(3000)

        while not DB.IsReady or not DB.IsReady() do
            Wait(500)
        end

        local loaded, loadErr = pcall(loadPlaced)

        if not loaded then
            IO.Warn(('[boardgames] %s'):format(loadErr))
        end

        while true do
            local ok, err = pcall(syncPermanentTables)

            if not ok then
                IO.Warn(('[boardgames] %s'):format(err))
            end

            for _ = 1, 30 do
                local ok2, err2 = pcall(tick)

                if not ok2 then
                    IO.Warn(('[boardgames] %s'):format(err2))
                end

                Wait(1000)
            end
        end
    end)
end)

m:OnStop(function()
    for _, tbl in pairs(tables) do
        destroyTable(tbl, true)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    placing[playerId] = nil

    for _, tbl in pairs(tables) do
        if seatOf(tbl, playerId) then
            leaveSeat(tbl, playerId)
        end
    end
end)
