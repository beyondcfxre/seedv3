--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('sitprops')

if not m then
    return
end

local SEAT_GAP <const> = 0.1
local DEFAULT_WIDTH <const> = 0.6
local MAX_REQUEST_INDICES <const> = 32
local MAX_BLOCKED <const> = 32
local MAX_KEY_LENGTH <const> = 96

local occupancy = {}

local function normalizeKey(key)
    if type(key) ~= 'string' or key == '' or #key > MAX_KEY_LENGTH then
        return nil
    end

    return key
end

local function seatsOf(key)
    local seats = occupancy[key]

    if not seats then
        seats = {}
        occupancy[key] = seats
    end

    return seats
end

local function numberIn(value, minimum, maximum)
    value = tonumber(value)

    if not value or value ~= value or value == math.huge or value == -math.huge then
        return nil
    end

    if value < minimum or value > maximum then
        return nil
    end

    return value
end

local function spreadSeats(from, to, width)
    if to - from < width then
        return {}
    end

    local count = math.floor((to - from - SEAT_GAP) / (width + SEAT_GAP))
    local first = (from + to) * 0.5 - (count - 1) * (width + SEAT_GAP) * 0.5
    local spots = {}

    for k = 0, count - 1 do
        spots[#spots + 1] = first + k * (width + SEAT_GAP)
    end

    return spots
end

local function pickBenchSpot(aim, bodies)
    local width = aim.width
    local edge = width * 0.5 + SEAT_GAP
    local from, to = aim.min + edge, aim.max - edge

    if from > to then
        return nil
    end

    local aimX = math.min(math.max(aim.x, from), to)

    if aim.lay then
        return #bodies == 0 and aimX or nil
    end

    table.sort(bodies, function(a, b)
        return a.x < b.x
    end)

    local spots = {}
    local cursor = aim.min

    for i = 1, #bodies do
        local bodyFrom = cursor
        local bodyTo = bodies[i].x - bodies[i].width * 0.5

        for _, x in ipairs(spreadSeats(bodyFrom, bodyTo, width)) do
            spots[#spots + 1] = x
        end

        cursor = math.max(cursor, bodies[i].x + bodies[i].width * 0.5)
    end

    for _, x in ipairs(spreadSeats(cursor, aim.max, width)) do
        spots[#spots + 1] = x
    end

    local best, bestDistance = nil, math.huge

    for i = 1, #spots do
        local distance = math.abs(spots[i] - aimX)

        if distance < bestDistance then
            best, bestDistance = spots[i], distance
        end
    end

    return best
end

local function benchBodies(seats, exceptPlayerId)
    local bodies = {}

    for playerId, seat in pairs(seats) do
        if seat.benchX and playerId ~= exceptPlayerId then
            bodies[#bodies + 1] = { x = seat.benchX, width = seat.width }
        end
    end

    return bodies
end

function m.ReleaseSeat(playerId)
    local previousKey = nil

    for key, seats in pairs(occupancy) do
        if seats[playerId] then
            seats[playerId] = nil
            previousKey = key

            if next(seats) == nil then
                occupancy[key] = nil
            end
        end
    end

    return previousKey
end

function m.ReserveSeatFor(targetId, key, request)
    local seats = seatsOf(key)

    if seats[targetId] then
        return true, seats[targetId].benchX, seats[targetId].index
    end

    if type(request) == 'table' and type(request.indices) == 'table' then
        for i = 1, math.min(#request.indices, MAX_REQUEST_INDICES) do
            local index = math.tointeger(request.indices[i])

            if index and index >= 1 then
                local taken = false

                for _, seat in pairs(seats) do
                    if seat.index == index then
                        taken = true
                        break
                    end
                end

                if not taken then
                    seats[targetId] = { playerId = targetId, index = index, width = DEFAULT_WIDTH }
                    return true, nil, index
                end
            end
        end

        return false
    end

    seats[targetId] = { playerId = targetId, index = 1, width = DEFAULT_WIDTH }
    return true, nil, 1
end

local function readFixedRequest(request)
    if type(request) ~= 'table' or type(request.indices) ~= 'table' then
        return nil
    end

    local indices = {}

    for i = 1, math.min(#request.indices, MAX_REQUEST_INDICES) do
        local index = math.tointeger(request.indices[i])

        if index and index >= 1 and index <= 64 then
            indices[#indices + 1] = index
        end
    end

    return { indices = indices }
end

local function readBenchRequest(request)
    if type(request) ~= 'table' then
        return nil
    end

    local width = numberIn(request.width, 0.2, 5.0) or DEFAULT_WIDTH
    local aim = numberIn(request.x, -100.0, 100.0)
    local min = numberIn(request.min, -100.0, 100.0)
    local max = numberIn(request.max, -100.0, 100.0)

    if not aim or not min or not max or max <= min then
        return nil
    end

    local blocked = {}

    if type(request.blocked) == 'table' then
        for i = 1, math.min(#request.blocked, MAX_BLOCKED) do
            local body = request.blocked[i]

            if type(body) == 'table' then
                local x = numberIn(body.x, -100.0, 100.0)
                local bodyWidth = numberIn(body.width, 0.1, 5.0)

                if x and bodyWidth then
                    blocked[#blocked + 1] = { x = x, width = bodyWidth }
                end
            end
        end
    end

    return {
        x = aim,
        width = width,
        min = min,
        max = max,
        lay = request.lay == true,
        blocked = blocked,
    }
end

m:OnNetCb('enter', function(playerId, reply, key, request)
    key = normalizeKey(key)

    if not key then
        return reply(false)
    end

    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(false)
    end

    local previous = occupancy[key] and occupancy[key][playerId]

    for otherKey, otherSeats in pairs(occupancy) do
        if otherKey ~= key and otherSeats[playerId] then
            otherSeats[playerId] = nil

            if next(otherSeats) == nil then
                occupancy[otherKey] = nil
            end
        end
    end

    local seats = occupancy[key] or {}

    local fixed = readFixedRequest(request)
    local bench = not fixed and readBenchRequest(request)

    if fixed then
        for i = 1, #fixed.indices do
            local index = fixed.indices[i]
            local taken = false

            for otherId, seat in pairs(seats) do
                if otherId ~= playerId and seat.index == index then
                    taken = true
                    break
                end
            end

            if not taken then
                if previous then
                    seats[playerId] = nil
                end

                seats[playerId] = { playerId = playerId, index = index, width = DEFAULT_WIDTH }
                occupancy[key] = seats
                return reply(true, nil, index)
            end
        end

        return reply(false)
    end

    if bench then
        local bodies = bench.blocked

        for _, body in ipairs(benchBodies(seats, playerId)) do
            bodies[#bodies + 1] = body
        end

        local spot = pickBenchSpot(bench, bodies)

        if not spot then
            return reply(false)
        end

        occupancy[key] = seats
        seats[playerId] = {
            playerId = playerId,
            benchX = spot,
            width = bench.width,
            min = bench.min,
            max = bench.max,
            lay = bench.lay,
        }

        return reply(true, spot, nil)
    end

    local taken = false

    for otherId in pairs(seats) do
        if otherId ~= playerId then
            taken = true
            break
        end
    end

    if taken then
        return reply(false)
    end

    occupancy[key] = seats
    seats[playerId] = { playerId = playerId, index = 1, width = DEFAULT_WIDTH }
    reply(true, nil, 1)
end)

m:OnNetCb('resize', function(playerId, reply, width)
    width = numberIn(width, 0.2, 5.0) or DEFAULT_WIDTH

    local key = nil
    local seats = nil
    local seat = nil

    for seatKey, seatMap in pairs(occupancy) do
        if seatMap[playerId] then
            key, seats, seat = seatKey, seatMap, seatMap[playerId]
            break
        end
    end

    if not seat or not seat.benchX then
        return reply(false)
    end

    local bodies = benchBodies(seats, playerId)
    local spot = pickBenchSpot({
        x = seat.benchX,
        width = width,
        min = seat.min or -100.0,
        max = seat.max or 100.0,
        lay = false,
    }, bodies)

    if not spot then
        return reply(false)
    end

    seat.benchX = spot
    seat.width = width

    reply(true, spot)
end)

m:OnNet('leave', function(playerId)
    m.ReleaseSeat(playerId)
end)

AddEventHandler('playerDropped', function()
    m.ReleaseSeat(source)
end)

function m.GetSeatedCount()
    local count = 0

    for _, seats in pairs(occupancy) do
        for _ in pairs(seats) do
            count = count + 1
        end
    end

    return count
end
