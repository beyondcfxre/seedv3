--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local PARKING_Z_MARGIN <const> = 3.0

function m.GetParkingPoints(zone)
    local points = {}

    for _, point in ipairs(zone or {}) do
        if point.x ~= 0.0 or point.y ~= 0.0 or point.z ~= 0.0 then
            points[#points + 1] = point
        end
    end

    return points
end

function m.IsInParkingZone(zone, coords)
    local points = m.GetParkingPoints(zone)
    if #points < 3 then
        return false
    end

    local minZ, maxZ = math.huge, -math.huge

    for i = 1, #points do
        minZ, maxZ = math.min(minZ, points[i].z), math.max(maxZ, points[i].z)
    end

    return coords.z >= minZ - PARKING_Z_MARGIN
        and coords.z <= maxZ + PARKING_Z_MARGIN
        and Utils.Math.IsPointInPolygon(coords, points)
end
