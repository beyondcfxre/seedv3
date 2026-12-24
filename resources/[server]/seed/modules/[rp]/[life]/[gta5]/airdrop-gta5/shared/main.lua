--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("airdrop-gta5")

local OFF_MAP_MARGIN <const> = 1600.0
local PARALLEL_EPSILON <const> = 1e-9

m.Limits = {
    radius = { min = 50.0, max = 1500.0 },
    speed = { min = 30.0, max = 200.0 },
    altitude = { min = 150.0, max = 1000.0 },
    dropDelay = { min = 60, max = 1800 },
    descent = { min = 15, max = 600 },
    entries = 30,
}

m.MapBounds = { minX = -4500.0, maxX = 5800.0, minY = -6000.0, maxY = 8600.0 }

m.SYNC_MARGIN = 1500.0

local function getDirection(headingDegrees)
    local radians <const> = math.rad(headingDegrees)
    return -math.sin(radians), math.cos(radians)
end

local function distanceToBound(position, direction, minimum, maximum)
    if direction > PARALLEL_EPSILON then
        return (maximum - position) / direction
    end

    if direction < -PARALLEL_EPSILON then
        return (minimum - position) / direction
    end

    return math.huge
end

local function distanceToMapEdge(x, y, dx, dy)
    local bounds <const> = m.MapBounds
    local distance <const> = math.min(distanceToBound(x, dx, bounds.minX, bounds.maxX), distanceToBound(y, dy, bounds.minY, bounds.maxY))
    return math.max(0.0, distance)
end

function m.MakeFlightPath(centerX, centerY, headingDegrees, speed, altitude, before, flightMs)
    local dx <const>, dy <const> = getDirection(headingDegrees)

    return {
        startX = centerX - dx * before,
        startY = centerY - dy * before,
        altitude = altitude,
        dx = dx,
        dy = dy,
        speed = speed,
        flightMs = flightMs,
    }
end

function m.BuildFlightPath(centerX, centerY, headingDegrees, landing, altitude, dropDelayMs)
    local dx <const>, dy <const> = getDirection(headingDegrees)
    local offMapDistance <const> = math.floor(distanceToMapEdge(centerX, centerY, -dx, -dy) + OFF_MAP_MARGIN)
    local after <const> = math.floor(distanceToMapEdge(centerX, centerY, dx, dy) + OFF_MAP_MARGIN)
    local releaseOffset <const> = (landing.x - centerX) * dx + (landing.y - centerY) * dy
    local dropSeconds <const> = dropDelayMs / 1000.0
    local speed <const> = Utils.Math.LimitWithinRange((offMapDistance + releaseOffset) / dropSeconds, m.Limits.speed.min, m.Limits.speed.max)
    local before <const> = math.max(offMapDistance, math.floor(speed * dropSeconds - releaseOffset))
    local flight <const> = m.MakeFlightPath(centerX, centerY, headingDegrees, speed, altitude, before, math.floor((before + after) / speed * 1000.0))

    flight.heading = headingDegrees
    flight.before = before
    flight.dropMs = math.max(0, math.floor((before + releaseOffset) / speed * 1000.0))
    flight.release = vec3(centerX + dx * releaseOffset, centerY + dy * releaseOffset, altitude)

    return flight
end

function m.NetEventId(airdropId)
    return ("airdrop_%d"):format(airdropId)
end

function m.GetPlanePosition(path, elapsedMs)
    local distance <const> = path.speed * elapsedMs / 1000.0
    return vec3(path.startX + path.dx * distance, path.startY + path.dy * distance, path.altitude)
end

function m.GetCrateTransform(release, landing, elapsedMs, descentMs)
    local progress <const> = descentMs > 0 and Utils.Math.LimitWithinRange(elapsedMs / descentMs, 0.0, 1.0) or 1.0
    local remaining <const> = 1.0 - progress
    local horizontal <const> = 1.0 - remaining * remaining
    local startZ <const> = release.z - 4.0

    return vec3(
        Utils.Math.Lerp(release.x, landing.x, horizontal),
        Utils.Math.Lerp(release.y, landing.y, horizontal),
        Utils.Math.Lerp(startZ, landing.z, progress)
    ), math.sin(elapsedMs / 650.0) * remaining * 6.0, math.cos(elapsedMs / 900.0) * remaining * 4.0
end