--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local HORSES <const> = 6
local SCREEN_REACH <const> = 3.0
local RESULTS_MS <const> = 20000

local NAMES <const> = {
    'Tonnerre de Brest', 'Pégase Pressé', 'Dernière Chance', 'Vent du Sud', 'Gros Lot', 'Sabot d\'Or', 'Éclair Noir',
    'Petit Malin', 'Roi du Turf', 'Belle de Nuit', 'Comète', 'Pas de Chance', 'Fortune', 'Cavalier Seul', 'Mistral',
    'Coup de Poker', 'Jackpot', 'Tornade', 'Nuit Blanche', 'Grand Prix', 'Rouge Impair', 'Fer à Cheval'
}

local function newHorses()
    local horses, used = {}, {}

    while #horses < HORSES do
        local name = NAMES[math.random(1, #NAMES)]

        if not used[name] then
            used[name] = true
            horses[#horses + 1] = { name = name, presetIndex = math.random(1, #m.InsideTrackHorsesPresets) }
        end
    end

    return horses
end

local function raceOrder()
    local order = {}

    for i = 1, HORSES do
        order[i] = i
    end

    for i = HORSES, 2, -1 do
        local j = math.random(1, i)
        order[i], order[j] = order[j], order[i]
    end

    return order
end

local function screenOf(casinoId, index)
    local casino = m.GetCasinoValues(casinoId)
    local screens = casino and type(casino.insideTrackScreens) == 'table' and casino.insideTrackScreens

    return screens and m.ToVec3(screens[tonumber(index) or -1]) or nil, casino
end

local function validBet(horseIndex, bet)
    horseIndex = math.tointeger(tonumber(horseIndex))
    bet = math.tointeger(tonumber(bet))

    if not horseIndex or horseIndex < 1 or horseIndex > HORSES or not bet then
        return nil, nil, m.ERR.GENERIC
    end

    if bet < 1 then
        return nil, nil, m.ERR.BET_TOO_LOW
    end

    if bet > m.MAX_TABLE_BET then
        return nil, nil, m.ERR.BET_TOO_HIGH
    end

    return horseIndex, bet
end

local screenUsers = {}
local playerScreens = {}

local function leaveScreen(playerId)
    local key = playerScreens[playerId]

    if key and screenUsers[key] == playerId then
        screenUsers[key] = nil
    end

    playerScreens[playerId] = nil
end

m:OnNetCb('insideTrack:isChairAvailable', function(playerId, reply, casinoId, index)
    local player = SEED.GetPlayer(playerId)
    local coords = screenOf(casinoId, index)

    if not player or not coords then
        return reply(m.ERR.UNAVAILABLE)
    end

    if not m.IsNear(player, coords, SCREEN_REACH) then
        return reply(m.ERR.GENERIC)
    end

    local key = ('%s:%s'):format(casinoId, index)
    local user = screenUsers[key]

    if user and user ~= playerId and GetPlayerName(user) then
        return reply(m.ERR.SEAT_TAKEN)
    end

    leaveScreen(playerId)
    screenUsers[key] = playerId
    playerScreens[playerId] = key

    reply(nil)
end)

local soloRaces = {}

local function settleSolo(playerId, early)
    local race = soloRaces[playerId]

    if not race then
        return
    end

    if early and GetGameTimer() < race.endsAt - 2000 then
        return
    end

    soloRaces[playerId] = nil

    if race.gain > 0 then
        local player = SEED.GetPlayer(playerId)

        if player and player:GetCharacterId() == race.characterId then
            m.GiveChips(player, race.gain, 'casino_inside_track')
        else
            m.GiveChipsToCharacter(race.characterId, race.gain, 'casino_inside_track')
        end
    end
end

m:OnNetCb('insideTrack:startSolo', function(playerId, reply, horseIndex, bet, casinoId, index)
    local player = SEED.GetPlayer(playerId)
    local err

    horseIndex, bet, err = validBet(horseIndex, bet)

    if not player or err then
        return reply(err or m.ERR.GENERIC)
    end

    if playerScreens[playerId] ~= ('%s:%s'):format(casinoId, index) or soloRaces[playerId] then
        return reply(m.ERR.GENERIC)
    end

    if not m.TakeChips(player, bet, 'casino_inside_track_bet') then
        return reply(m.ERR.CHIPS)
    end

    local order = raceOrder()
    local duration = (CFG.InsideTrackRaceDuration or 60) * 1000

    soloRaces[playerId] = {
        characterId = player:GetCharacterId(),
        gain = order[1] == horseIndex and bet * (CFG.InsideTrackBetMultiplier or 3) or 0,
        endsAt = GetGameTimer() + duration
    }

    SetTimeout(duration + 15000, function()
        settleSolo(playerId, false)
    end)

    reply(nil, order)
end)

m:OnNet('insideTrack:soloRaceDone', function(playerId)
    settleSolo(playerId, true)
end)

m:OnNet('insideTrack:leftChair', function(playerId)
    leaveScreen(playerId)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    leaveScreen(playerId)
    settleSolo(playerId, false)
end)

local globalRaces = {}

m:OnNetCb('insideTrack:sendGlobalRaceBet', function(playerId, reply, horseIndex, bet, casinoId, index)
    local player = SEED.GetPlayer(playerId)
    local race = globalRaces[tostring(casinoId)]
    local err

    horseIndex, bet, err = validBet(horseIndex, bet)

    if not player or err then
        return reply(err or m.ERR.GENERIC)
    end

    if not race or race.state ~= m.InsideTrackStates.READY then
        return reply(m.ERR.CLOSED)
    end

    if playerScreens[playerId] ~= ('%s:%s'):format(casinoId, index) then
        return reply(m.ERR.GENERIC)
    end

    local characterId = player:GetCharacterId()

    if race.bets[characterId] then
        return reply(m.ERR.ALREADY_BET_RACE)
    end

    if not m.TakeChips(player, bet, 'casino_inside_track_bet') then
        return reply(m.ERR.CHIPS)
    end

    race.bets[characterId] = { horseIndex = horseIndex, bet = bet }

    reply(nil)
end)

local function runGlobalRace(casinoId, coords)
    local event = m.GetTableEvent(('casino_%s:inside_track'):format(casinoId), coords, m.InsideTrackStates.NOT_READY)

    if not event then
        return
    end

    local race = { event = event, bets = {}, state = m.InsideTrackStates.NOT_READY }
    globalRaces[casinoId] = race

    m:Thread(function()
        while globalRaces[casinoId] == race do
            race.bets = {}
            race.horses = newHorses()
            race.state = m.InsideTrackStates.READY
            event:SetState(race.state, { horses = race.horses, timeSinceTimerBeginning = 0 })

            Wait(CFG.InsideTrackTimeBeforeRace or 300000)

            local order = raceOrder()

            race.state = m.InsideTrackStates.IN_PROGRESS
            event:SetState(race.state, { horses = race.horses, horsesOrder = order })

            Wait((CFG.InsideTrackRaceDuration or 60) * 1000 + 3000)

            for characterId, betData in pairs(race.bets) do
                if betData.horseIndex == order[1] then
                    m.GiveChipsToCharacter(characterId, betData.bet * (CFG.InsideTrackBetMultiplier or 3), 'casino_inside_track')
                end
            end

            race.state = m.InsideTrackStates.DONE
            event:SetState(race.state, { horses = race.horses, horsesOrder = order })

            Wait(RESULTS_MS)
        end
    end)
end

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(5000)

        for casinoId, casino in pairs(m.GetEditorRecords('casinos')) do
            local anchor = type(casino.insideTrackScreens) == 'table' and m.ToVec3(casino.insideTrackScreens[1]) or m.ToVec3(casino.insideCoords)

            if anchor then
                runGlobalRace(casinoId, anchor)
            end
        end
    end)
end)
