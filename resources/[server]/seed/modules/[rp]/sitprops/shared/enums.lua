--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sitprops')

m.Errors = {
    GENERIC = 0x1,
    TOO_FAR = 0x2,
    NOT_CUFFED = 0x3,
    SEAT_TAKEN = 0x4,
    ATTACHED = 0x5,
    NOT_ATTACHED = 0x6,
    SELF_CUFFED = 0x7,
    TARGET_IN_VEHICLE = 0x8,
    TARGET_BUSY = 0x9
}

m.SeatGap = 0.1

function m.SpreadSeats(from, to, width)
    local count = math.floor((to - from - m.SeatGap) / (width + m.SeatGap))
    local first = (from + to) * 0.5 - (count - 1) * (width + m.SeatGap) * 0.5
    local spots = {}

    for k = 0, count - 1 do
        spots[#spots + 1] = first + k * (width + m.SeatGap)
    end

    return spots
end

local function getFreeSpots(aim, bodies)
    local width = aim.width
    local spots = {}

    table.sort(bodies, function(a, b)
        return a.x < b.x
    end)

    local function fill(from, to)
        for _, x in ipairs(m.SpreadSeats(from, to, width)) do
            spots[#spots + 1] = x
        end
    end

    local cursor = aim.min
    for i = 1, #bodies do
        fill(cursor, bodies[i].x - bodies[i].width * 0.5)

        cursor = math.max(cursor, bodies[i].x + bodies[i].width * 0.5)
    end

    fill(cursor, aim.max)

    return spots
end

function m.PickBenchSpot(aim, bodies)
    local edge = aim.width * 0.5 + m.SeatGap
    local from, to = aim.min + edge, aim.max - edge
    local aimX = from <= to and math.min(math.max(aim.x, from), to) or (aim.min + aim.max) * 0.5

    if aim.lay then
        return #bodies == 0 and aimX or nil
    end

    local best, bestDistance = nil, math.huge
    local spots = getFreeSpots(aim, bodies)

    for i = 1, #spots do
        local distance = math.abs(spots[i] - aimX)

        if distance < bestDistance then
            best, bestDistance = spots[i], distance
        end
    end

    return best
end
