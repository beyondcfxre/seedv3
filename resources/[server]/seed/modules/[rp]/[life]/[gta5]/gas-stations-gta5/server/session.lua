--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()
local Fuel = setmetatable({}, { __index = function(_, key) return m.Fuel[key] end })

local PETROL_CAN <const> = 'weapon_petrolcan'
local BATTERY <const> = 'vehicle_battery'

local HOSE_STATE <const> = 'fuelHose'
local STUCK_STATE <const> = 'fuelNozzle'
local DROP_STATE <const> = 'fuelNozzleDrop'

local NOZZLE_STATE_KEY <const> = 'netAttachedEntity:2'
local NOZZLE_ID_BASE <const> = 0x46000000
local NOZZLE_GROUP <const> = GetHashKey('fuel_nozzle')

local TAKE_REACH <const> = (CFG.NozzleReach or 1.8) + 2.5
local PLUG_REACH <const> = (CFG.HoseMaxLength or 7.0) + 3.0
local RIP_DISTANCE <const> = (CFG.HoseMaxLength or 7.0) + 2.5

local MAX_TANK <const> = 100.0
local TICK_MS <const> = 250
local FLOW_RANGE <const> = 40.0
local BUY_COOLDOWN_MS <const> = 2000
local DEBTS_TABLE <const> = 'gas_station_rip_debts'

local sessions = {}

local slots = {}

local lastBuy = {}
local flowSeq = 0

local debts = {}

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function literPrice()
    return eco.SA(CFG.LiterPrice, eco.AT.LIFE_COSTS)
end

local function flowRate()
    return 1000.0 / math.max(50, CFG.TimeToRefuelALitter or 350)
end

local function playerCoords(playerId)
    local ped = GetPlayerPed(playerId)

    if not ped or ped == 0 then
        return nil
    end

    return GetEntityCoords(ped)
end

local function vehicleOf(netId)
    netId = tonumber(netId)

    if not netId or netId <= 0 then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    return entity
end

local function emitNear(coords, eventName, ...)
    for id, player in pairs(SEED.GetPlayers()) do
        local ok, at = pcall(player.GetCoords, player)

        if ok and at and #(at - coords) <= FLOW_RANGE then
            m:EmitClient(eventName, id, ...)
        end
    end
end

local function fundsOf(player)
    local bank = 0
    local banking = Modules.Get('banking-gta5')
    local character = player:GetCharacter()
    local account = banking and banking.GetCharacterMainAccount and character and banking.GetCharacterMainAccount(character.id)

    if account and not account.locked then
        bank = banking.GetBalance(account)
    end

    local cash = 0

    if player.GetCurrency then
        cash = tonumber(player:GetCurrency('cash')) or 0
    elseif player.HasEnoughCurrency then
        local low, high = 0, 1000000

        while low < high do
            local mid = math.floor((low + high + 1) / 2)

            if player:HasEnoughCurrency('cash', mid) then
                low = mid
            else
                high = mid - 1
            end
        end

        cash = low
    end

    return bank, cash
end

local function pay(player, amount, bankOnly)
    if amount <= 0 then
        return true
    end

    local banking = Modules.Get('banking-gta5')

    if banking and banking.ChargeCard then
        local paid = banking.ChargeCard(player, amount, i18n('gas_station'), 'fuel')

        if paid then
            return true
        end
    end

    if bankOnly then
        return false
    end

    if player:HasEnoughCurrency('cash', amount) then
        return player:RemoveCurrency('cash', amount, 'gas_station') ~= false
    end

    return false
end

local function payWhatCan(player, amount)
    if pay(player, amount) then
        return amount
    end

    local _, cash = fundsOf(player)
    local part = math.min(amount, math.floor(cash))

    if part > 0 and player:RemoveCurrency('cash', part, 'gas_station') ~= false then
        return part
    end

    return 0
end

local function stationKeyOf(pump)
    local station = m.FindStation(pump) or pump
    return Fuel.PumpKey(station)
end

local function characterIdOf(player)
    local character = player and player:GetCharacter()
    return character and tostring(character.id) or nil
end

local function hasDebt(player, station)
    local characterId = characterIdOf(player)
    return characterId ~= nil and debts[characterId] ~= nil and debts[characterId][station] == true
end

local function setDebt(player, station, value)
    local characterId = characterIdOf(player)

    if not characterId then
        return
    end

    debts[characterId] = debts[characterId] or {}
    debts[characterId][station] = value or nil

    if next(debts[characterId]) then
        DB.Set(DEBTS_TABLE, characterId, debts[characterId])
    else
        debts[characterId] = nil
        DB.Delete(DEBTS_TABLE, characterId)
    end
end

local function giveHandNozzle(playerId)
    local hand = CFG.NozzleHand

    Player(playerId).state:set(NOZZLE_STATE_KEY, SEED.PackNetAttachedEntity({
        id = NOZZLE_ID_BASE + playerId,
        type = 3,
        group = NOZZLE_GROUP,
        model = CFG.NozzleModel,
        state = 0,
        attach = {
            boneTag = hand.bone,
            offset = hand.offset,
            rotation = hand.rotation,
            rotOrder = hand.rotOrder or 0,
            detachWhenDead = true
        }
    }), true)
end

local function takeHandNozzle(playerId)
    if GetPlayerName(playerId) then
        Player(playerId).state:set(NOZZLE_STATE_KEY, nil, true)
    end
end

local function setHose(s)
    if not GetPlayerName(s.playerId) then
        return
    end

    Player(s.playerId).state:set(HOSE_STATE, { pump = s.pump, side = s.side, veh = s.state ~= 'held' and s.vehicleNetId or nil }, true)
end

local function flowData(s)
    return {
        key = s.slot,
        id = s.id,
        pump = s.pump,
        side = s.side,
        elapsed = GetGameTimer() - s.startedAt,
        price = s.price,
        rate = s.rate,
        limit = math.min(s.room, s.budget),
        flowing = s.state == 'flowing',
        liters = s.liters
    }
end

local function currentLiters(s)
    if s.state ~= 'flowing' then
        return s.liters
    end

    local liters = Fuel.Step({ liters = 0.0, rate = s.rate, room = s.room, budget = s.budget }, (GetGameTimer() - s.startedAt) / 1000.0)

    return liters
end

local function settle(s, reason, extraFee)
    if s.state ~= 'flowing' then
        return true
    end

    s.liters = Fuel.ClampLiters(currentLiters(s), math.min(s.room, s.budget))
    s.state, s.doneAt = 'done', GetGameTimer()

    local player = SEED.GetPlayer(s.playerId)

    if s.kind == 'nozzle' and s.vehicleNetId then
        if vehicleOf(s.vehicleNetId) then
            local vehicleMod = Modules.Get('vehicle')

            if vehicleMod and vehicleMod.SetVehicleFuelLevel then
                vehicleMod.SetVehicleFuelLevel(s.vehicleNetId, math.min(MAX_TANK, (s.startLevel or 0.0) + s.liters))
            end

            Entity(vehicleOf(s.vehicleNetId)).state:set('refueling', nil, true)
        end
    elseif s.kind == 'can' and player then
        local S = inventoryInternals()
        local inv = S and S.characterInventory(player)
        local record = inv and s.canUid and S.findRecord(inv, s.canUid)

        if record and record.name == PETROL_CAN then
            S.syncExtraChanges(inv)
            record.extra = record.extra or {}
            record.extra.litters = math.min(CFG.FuelCanLitters, math.floor(((tonumber(record.extra.litters) or 0) + s.liters) * 10 + 0.5) / 10)
            S.syncExtraChanges(inv)
            S.save(inv)
        else
            s.liters = 0.0
        end
    end

    local feePaid = true

    if player then
        local cost = Fuel.Cost(s.liters, s.price)

        if cost > 0 then
            payWhatCan(player, cost)
        end

        if extraFee and extraFee > 0 then
            feePaid = pay(player, extraFee, true)
        end

        if s.multiplier > 1 and s.liters > 0 then
            setDebt(player, s.station, nil)
        end
    end

    local data = flowData(s)
    data.flowing, data.liters = false, s.liters
    emitNear(s.pump, 'fuelFlow', data)

    if GetPlayerName(s.playerId) then
        m:EmitClient('fuelEnded', s.playerId, { reason = reason or 'stopped', liters = s.liters })
    end

    return feePaid
end

local function close(s, ripped)
    if sessions[s.playerId] ~= s then
        return
    end

    sessions[s.playerId] = nil

    if slots[s.slot] == s.playerId then
        slots[s.slot] = nil
    end

    local vehicle = vehicleOf(s.vehicleNetId)

    if vehicle then
        Entity(vehicle).state:set('refueling', nil, true)
    end

    takeHandNozzle(s.playerId)

    if GetPlayerName(s.playerId) then
        Player(s.playerId).state:set(HOSE_STATE, nil, true)
        m:EmitClient('fuelClosed', s.playerId)
    end

    emitNear(s.pump, 'fuelFlow', { key = s.slot, closed = true, ripped = ripped or nil, veh = ripped and s.vehicleNetId or nil })
end

local function rip(s)
    local player = SEED.GetPlayer(s.playerId)
    local fee = CFG.RipFee or 0
    local feePaid

    if s.state == 'flowing' then
        feePaid = settle(s, 'rip', fee)
    else
        feePaid = fee <= 0 or (player ~= nil and pay(player, fee, true))
    end

    if fee > 0 and player and not feePaid then
        setDebt(player, s.station, true)
    end

    local vehicle = vehicleOf(s.vehicleNetId)

    if vehicle then
        Entity(vehicle).state:set(STUCK_STATE, true, true)
    end

    if GetPlayerName(s.playerId) then
        m:EmitClient('fuelRip', s.playerId, feePaid and 'paid' or 'broke')
    end

    close(s, true)
end

local function checkRip(s)
    if s.kind ~= 'nozzle' or s.state == 'held' or not s.vehicleNetId then
        return false
    end

    local vehicle = vehicleOf(s.vehicleNetId)

    if not vehicle then
        settle(s, 'stopped')
        close(s)
        return true
    end

    if #(GetEntityCoords(vehicle) - s.pump) > RIP_DISTANCE then
        rip(s)
        return true
    end

    return false
end

local function open(playerId, pumpCoords, side, kind)
    local player = SEED.GetPlayer(playerId)
    local pump = m.ToVec3(pumpCoords)
    side = math.tointeger(tonumber(side))

    if not player or not pump or not side or side < 1 or side > 4 then
        return nil, 'generic'
    end

    if sessions[playerId] then
        return nil, 'session'
    end

    local at = playerCoords(playerId)

    if not at or #(at - pump) > TAKE_REACH then
        return nil, 'too_far'
    end

    if not m.FindStation(pump) then
        return nil, 'too_far'
    end

    if m.IsOutOfService(pump) then
        return nil, 'disabled'
    end

    local slot = Fuel.SlotKey(pump, side)
    local holder = slots[slot]

    if holder and sessions[holder] then
        return nil, 'busy'
    end

    local station = stationKeyOf(pump)
    local multiplier = hasDebt(player, station) and (CFG.RipPriceMultiplier or 1) or 1

    flowSeq = flowSeq + 1

    local s = {
        playerId = playerId,
        kind = kind,
        state = 'held',
        pump = pump,
        side = side,
        slot = slot,
        station = station,
        multiplier = multiplier,
        price = literPrice() * multiplier,
        id = flowSeq,
        rate = flowRate(),
        room = 0.0,
        budget = 0.0,
        liters = 0.0,
        startedAt = GetGameTimer(),
        takenAt = GetGameTimer()
    }

    return s
end

local function budgetOf(player, price)
    local bank, cash = fundsOf(player)
    return Fuel.Affordable(math.max(bank, cash), price)
end

m:OnNetCb('takeNozzle', function(playerId, reply, pumpCoords, side)
    local s, err = open(playerId, pumpCoords, side, 'nozzle')

    if not s then
        return reply(false, err)
    end

    sessions[playerId] = s
    slots[s.slot] = playerId

    giveHandNozzle(playerId)
    setHose(s)

    reply(true, { multiplier = s.multiplier })
end)

m:OnNetCb('plugNozzle', function(playerId, reply, netId, level, capacity)
    local s = sessions[playerId]
    local player = SEED.GetPlayer(playerId)

    if not s or not player or s.kind ~= 'nozzle' or s.state ~= 'held' then
        return reply(false, 'session')
    end

    local vehicle = vehicleOf(netId)

    if not vehicle then
        return reply(false, 'generic')
    end

    if #(GetEntityCoords(vehicle) - s.pump) > PLUG_REACH then
        return reply(false, 'too_far')
    end

    if Entity(vehicle).state.refueling or Entity(vehicle).state[STUCK_STATE] then
        return reply(false, 'busy')
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= 0 then
        return reply(false, 'driver')
    end

    capacity = Fuel.ClampLiters(capacity, MAX_TANK)

    local stateLevel = Entity(vehicle).state.fuelLevel
    local startLevel = Fuel.ClampLiters(type(stateLevel) == 'number' and stateLevel or level, capacity)
    local room = Fuel.ClampLiters(capacity - startLevel, capacity)

    if room < 0.5 then
        return reply(false, 'full')
    end

    local budget = budgetOf(player, s.price)

    if budget < 0.1 then
        return reply(false, 'funds')
    end

    s.state = 'flowing'
    s.vehicleNetId = math.tointeger(tonumber(netId))
    s.startLevel = startLevel
    s.room, s.budget, s.liters = room, budget, 0.0
    s.startedAt = GetGameTimer()

    Entity(vehicle).state:set('refueling', playerId, true)

    takeHandNozzle(playerId)
    setHose(s)

    local flow = flowData(s)
    emitNear(s.pump, 'fuelFlow', flow)

    reply(true, { flow = flow })
end)

m:OnNetCb('fillCan', function(playerId, reply, pumpCoords, side, uid)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uid) ~= 'string' then
        return reply(false, 'no_can')
    end

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)
    local record = inv and S.findRecord(inv, uid)

    if not record or record.name ~= PETROL_CAN then
        return reply(false, 'no_can')
    end

    local s, err = open(playerId, pumpCoords, side, 'can')

    if not s then
        return reply(false, err)
    end

    local litters = Fuel.ClampLiters(record.extra and record.extra.litters or 0, CFG.FuelCanLitters)
    local room = Fuel.ClampLiters(CFG.FuelCanLitters - litters, CFG.FuelCanLitters)

    if room < 0.1 then
        return reply(false, 'full')
    end

    local budget = budgetOf(player, s.price)

    if budget < 0.1 then
        return reply(false, 'funds')
    end

    s.state = 'flowing'
    s.canUid = uid
    s.room, s.budget, s.liters = room, budget, 0.0
    s.startedAt = GetGameTimer()

    sessions[playerId] = s
    slots[s.slot] = playerId

    giveHandNozzle(playerId)
    setHose(s)

    local flow = flowData(s)
    emitNear(s.pump, 'fuelFlow', flow)

    reply(true, { multiplier = s.multiplier, flow = flow })
end)

m:OnNet('returnNozzle', function(playerId)
    local s = sessions[playerId]

    if not s then
        m:EmitClient('fuelClosed', playerId)
        return
    end

    if checkRip(s) then
        return
    end

    settle(s, 'stopped')
    close(s)
end)

m:OnNet('abortFuel', function(playerId)
    local s = sessions[playerId]

    if s then
        settle(s, 'stopped')
        close(s)
    end
end)

m:OnNet('checkFuel', function(playerId)
    local s = sessions[playerId]

    if s then
        checkRip(s)
    end
end)

m:OnNetCb('dropNozzle', function(playerId, reply, netId)
    local vehicle = vehicleOf(netId)

    if not vehicle or not Entity(vehicle).state[STUCK_STATE] then
        return reply(false, 'generic')
    end

    local at = playerCoords(playerId)

    if not at or #(at - GetEntityCoords(vehicle)) > 6.0 then
        return reply(false, 'too_far')
    end

    Entity(vehicle).state:set(DROP_STATE, GetGameTimer(), true)
    Entity(vehicle).state:set(STUCK_STATE, nil, true)

    reply(true)
end)

local function buy(playerId, reply, pumpCoords, itemName, price, extra)
    local player = SEED.GetPlayer(playerId)
    local pump = m.ToVec3(pumpCoords)

    if not player or not pump then
        return reply(false, 'generic')
    end

    local now = GetGameTimer()

    if lastBuy[playerId] and now - lastBuy[playerId] < BUY_COOLDOWN_MS then
        return reply(false, 'cooldown')
    end

    local at = playerCoords(playerId)

    if not at or #(at - pump) > 5.0 or not m.FindStation(pump) then
        return reply(false, 'too_far')
    end

    if m.IsOutOfService(pump) then
        return reply(false, 'disabled')
    end

    if not SEED.GetItem(itemName) then
        return reply(false, 'generic')
    end

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    if not inv or not S.canHold(inv, itemName, 1, extra, nil, nil) then
        return reply(false, 'cannot_carry')
    end

    lastBuy[playerId] = now

    if not pay(player, price) then
        return reply(false, 'funds')
    end

    local record = S.addItem(inv, itemName, 1, extra, nil, nil, nil)

    if not record then
        player:AddCurrency('cash', price, 'gas_station_refund')
        return reply(false, 'cannot_carry')
    end

    reply(true)
end

m:OnNetCb('buyJerrycan', function(playerId, reply, pumpCoords)
    local price = eco.SA(CFG.FuelCanLitters * CFG.LiterPrice + (CFG.JerrycanContainerPrice or 0), eco.AT.LIFE_COSTS)
    buy(playerId, reply, pumpCoords, PETROL_CAN, price, { litters = CFG.FuelCanLitters })
end)

m:OnNetCb('buyBattery', function(playerId, reply, pumpCoords)
    local price = eco.SA(CFG.FuelCanLitters * CFG.LiterPrice, eco.AT.LIFE_COSTS)
    buy(playerId, reply, pumpCoords, BATTERY, price, { kw = 100.0 })
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        for characterId, stations in pairs(DB.All(DEBTS_TABLE) or {}) do
            if type(stations) == 'table' then
                debts[tostring(characterId)] = stations
            end
        end
    end)

    m:Thread(function()
        while true do
            Wait(TICK_MS)

            local now = GetGameTimer()

            for playerId, s in pairs(sessions) do
                if not GetPlayerName(playerId) then
                    settle(s, 'stopped')
                    close(s)
                elseif not checkRip(s) then
                    if s.state == 'flowing' then
                        local _, ended = Fuel.Step({ liters = 0.0, rate = s.rate, room = s.room, budget = s.budget }, (now - s.startedAt) / 1000.0)

                        if ended then
                            settle(s, ended)

                            if s.kind == 'can' then
                                close(s)
                            end
                        elseif now - s.startedAt > (CFG.MaxSessionDuration or 120000) then
                            settle(s, 'stopped')
                        end
                    elseif s.state == 'done' and s.doneAt and now - s.doneAt > (CFG.ReturnDelay or 45000) then
                        close(s)
                    elseif s.state == 'held' and now - s.takenAt > (CFG.MaxSessionDuration or 120000) then
                        close(s)
                    end
                end
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local s = sessions[playerId]

    if s then
        settle(s, 'stopped')
        close(s)
    end

    lastBuy[playerId] = nil
end)

m:OnStop(function()
    for _, s in pairs(sessions) do
        local vehicle = vehicleOf(s.vehicleNetId)

        if vehicle then
            Entity(vehicle).state:set('refueling', nil, true)
        end

        takeHandNozzle(s.playerId)

        if GetPlayerName(s.playerId) then
            Player(s.playerId).state:set(HOSE_STATE, nil, true)
        end
    end
end)
