--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

m.CHIPS = 'casino_chips'

m.ERR = {
    GENERIC = 0x1,
    MONEY = 0x2,
    CHIPS = 0x3,
    SEAT_TAKEN = 0x4,
    UNAVAILABLE = 0x5,
    BET_TOO_HIGH = 0x6,
    ALREADY_BET_RACE = 0x7,
    CLOSED = 0x8,
    BET_TOO_LOW = 0x9,
    ALREADY_BET = 0xA,
    CANNOT_PAY = 0xB,
    WHEEL_SPINNING = 0xC,
    WHEEL_COOLDOWN = 0xD,
    TABLE_CHIPS = 0xE,
    NOT_YOUR_TURN = 0xF,
    INVALID_ACTION = 0x10,
    INVALID_RAISE = 0x11
}

m.TABLE_REACH = 6.0
m.MAX_TABLE_BET = 1000000

local function toVec3(v)
    if type(v) == 'vector3' then
        return v
    end

    if type(v) == 'vector4' then
        return v.xyz
    end

    if type(v) == 'table' and v.x then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

m.ToVec3 = toVec3

function m.GetEditorRecords(nodeType)
    local editor = Modules.Get('world-editor')
    local list = {}

    for id, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == nodeType and not record.disabled and type(record.values) == 'table' then
            list[tostring(record.id or id)] = record.values
        end
    end

    return list
end

function m.GetCasinoValues(casinoId)
    return casinoId and m.GetEditorRecords('casinos')[tostring(casinoId)] or nil
end

function m.GetCasinoTable(casinoId, kind, index)
    local casino = m.GetCasinoValues(casinoId)
    local t = casino and type(casino[kind]) == 'table' and casino[kind][tonumber(index) or -1]

    if not t then
        return nil
    end

    return t, toVec3(t.coords), casino
end

function m.IsNear(player, coords, reach)
    local at = player and player:GetCoords()
    return at ~= nil and coords ~= nil and #(at - coords) <= (reach or m.TABLE_REACH)
end

function m.GetChips(player)
    return math.floor(tonumber(player:GetCurrency(m.CHIPS)) or 0)
end

function m.HasChips(player, amount)
    return amount >= 0 and m.GetChips(player) >= amount
end

function m.TakeChips(player, amount, reason)
    amount = math.floor(amount)

    if amount <= 0 then
        return true
    end

    if not m.HasChips(player, amount) then
        return false
    end

    return player:RemoveCurrency(m.CHIPS, amount, reason or 'casino') ~= false
end

function m.GiveChips(player, amount, reason)
    amount = math.floor(amount)

    if amount > 0 then
        player:AddCurrency(m.CHIPS, amount, reason or 'casino')
    end
end

local OWED <const> = 'casino_owed_chips'

function m.GiveChipsToCharacter(characterId, amount, reason)
    if not characterId or amount <= 0 then
        return
    end

    local player = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(characterId)

    if player then
        m.GiveChips(player, amount, reason)
        return
    end

    local owed = DB.Get(OWED, tostring(characterId)) or { amount = 0 }
    owed.amount = (owed.amount or 0) + math.floor(amount)
    DB.Set(OWED, tostring(characterId), owed)
end

SEED.On('player:characterSelected', function(player, character)
    if not character or not character.id then
        return
    end

    local owed = DB.Get(OWED, tostring(character.id))

    if owed and (owed.amount or 0) > 0 then
        DB.Delete(OWED, tostring(character.id))
        m.GiveChips(player, owed.amount, 'casino_owed')
        player:Notify(('Le casino vous a rendu %d jetons.'):format(owed.amount))
    end
end)

local tableEvents = {}

function m.GetTableEvent(id, coords, defaultState)
    local event = tableEvents[id]

    if event and not event.destroyed then
        return event
    end

    local ne = Modules.Get('net-event')

    if not ne or not coords then
        return nil
    end

    event = ne.NetEvent(id, coords, defaultState, {}, 100.0)
    tableEvents[id] = event

    return event
end

function m.SetTableState(id, state, data)
    local event = tableEvents[id]

    if event then
        event:SetState(state, data or {})
    end
end

m.PlayerSeats = {}

local lobbies = {}

function m.TakeSeat(lobbyId, playerId, seatsCount, wantedSeat)
    local seats = lobbies[lobbyId] or {}
    lobbies[lobbyId] = seats

    local current = m.PlayerSeats[playerId]

    if current then
        if current.lobbyId == lobbyId then
            return current.seat
        end

        return nil
    end

    local seat

    if wantedSeat and wantedSeat >= 1 and wantedSeat <= seatsCount and not seats[wantedSeat] then
        seat = wantedSeat
    else
        for i = 1, seatsCount do
            if not seats[i] or not GetPlayerName(seats[i]) then
                seat = i
                break
            end
        end
    end

    if not seat then
        return nil
    end

    seats[seat] = playerId
    m.PlayerSeats[playerId] = { lobbyId = lobbyId, seat = seat }

    return seat
end

function m.GetLobbyPlayers(lobbyId)
    return lobbies[lobbyId] or {}
end

local leaveHandlers = {}

function m.OnLobbyLeft(prefix, handler)
    leaveHandlers[prefix] = handler
end

function m.LeaveSeat(playerId)
    local current = m.PlayerSeats[playerId]

    if not current then
        return
    end

    m.PlayerSeats[playerId] = nil

    local seats = lobbies[current.lobbyId]

    if seats and seats[current.seat] == playerId then
        seats[current.seat] = nil
    end

    for prefix, handler in pairs(leaveHandlers) do
        if current.lobbyId:sub(1, #prefix) == prefix then
            local ok, err = pcall(handler, playerId, current.seat, current.lobbyId)

            if not ok then
                IO.Warn(('casino: leave %s: %s'):format(current.lobbyId, tostring(err)))
            end
        end
    end
end

m:OnNet('leftLobbyTable', function(playerId)
    m.LeaveSeat(playerId)
end)

SEED.On('player:dropped', function(player)
    if player then
        m.LeaveSeat(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    m.LeaveSeat(source)
end)

function m.ShuffledDeck(size, copies)
    local deck = {}

    for _ = 1, copies or 1 do
        for i = 1, size do
            deck[#deck + 1] = i
        end
    end

    for i = #deck, 2, -1 do
        local j = math.random(1, i)
        deck[i], deck[j] = deck[j], deck[i]
    end

    return deck
end

m:OnStop(function()
    for _, event in pairs(tableEvents) do
        if event.Destroy then
            event:Destroy()
        end
    end
end)
