--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local REELS <const> = 3
local SYMBOLS <const> = 6
local JACKPOT_SYMBOL <const> = 5
local MACHINE_REACH <const> = 4.0

local machineUsers = {}

local sessions = {}

local function machineCoords(uniqueId)
    local x, y, z = tostring(uniqueId):match('(-?[%d%.]+)[^%d%-]+(-?[%d%.]+)[^%d%-]+(-?[%d%.]+)')
    x, y, z = tonumber(x), tonumber(y), tonumber(z)

    return x and vector3(x, y, z) or nil
end

local function pay(playerId)
    local session = sessions[playerId]

    if not session or not session.pending then
        return
    end

    local gain = session.pending
    session.pending = nil

    local player = SEED.GetPlayer(playerId)

    if player and gain > 0 then
        m.GiveChips(player, gain, 'casino_slots')
    end
end

local function leave(playerId)
    pay(playerId)

    local session = sessions[playerId]

    if session then
        if machineUsers[session.machineId] == playerId then
            machineUsers[session.machineId] = nil
        end

        sessions[playerId] = nil
    end
end

m:OnNetCb('useSlotMachine', function(playerId, reply, uniqueId, casinoId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uniqueId) ~= 'string' and type(uniqueId) ~= 'number' then
        return reply(m.ERR.GENERIC)
    end

    uniqueId = tostring(uniqueId)

    local user = machineUsers[uniqueId]

    if user and user ~= playerId and GetPlayerName(user) then
        return reply(m.ERR.SEAT_TAKEN)
    end

    local coords = machineCoords(uniqueId)

    if coords and not m.IsNear(player, coords, MACHINE_REACH) then
        return reply(m.ERR.GENERIC)
    end

    leave(playerId)

    machineUsers[uniqueId] = playerId
    sessions[playerId] = { machineId = uniqueId, coords = coords, spinning = false }

    reply(nil)
end)

local function draw()
    local symbols = {}

    for i = 1, REELS do
        symbols[i] = math.random(1, SYMBOLS)
    end

    local first, same, jackpots = symbols[1], true, 0

    for i = 1, REELS do
        if symbols[i] ~= first then
            same = false
        end

        if symbols[i] == JACKPOT_SYMBOL then
            jackpots = jackpots + 1
        end
    end

    if same and first == JACKPOT_SYMBOL then
        return symbols, m.SlotMachineResult.JACKPOT, 60
    elseif same then
        return symbols, m.SlotMachineResult.WIN, 20
    elseif jackpots == 2 then
        return symbols, m.SlotMachineResult.WIN, 3
    end

    return symbols, m.SlotMachineResult.LOSE, 0
end

m:OnNetCb('spinSlotMachine', function(playerId, reply, bet)
    local player = SEED.GetPlayer(playerId)
    local session = sessions[playerId]

    bet = math.tointeger(tonumber(bet))

    if not player or not session or not bet then
        return reply(m.ERR.GENERIC)
    end

    if bet < 1 then
        return reply(m.ERR.BET_TOO_LOW)
    end

    if bet > (CFG.MaxSlotsMachineBet or 1000) then
        return reply(m.ERR.BET_TOO_HIGH)
    end

    pay(playerId)

    if not m.TakeChips(player, bet, 'casino_slots_bet') then
        return reply(m.ERR.CHIPS)
    end

    local symbols, result, multiplier = draw()

    session.pending = bet * multiplier

    reply(nil, symbols, result)
end)

m:OnNet('getSlotMachineGains', function(playerId)
    pay(playerId)
end)

m:OnNet('leftSlotMachine', function(playerId)
    leave(playerId)
end)

AddEventHandler('playerDropped', function()
    leave(source)
end)
