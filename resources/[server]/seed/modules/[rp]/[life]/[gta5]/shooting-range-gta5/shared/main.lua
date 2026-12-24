--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("shooting-range-gta5")
local CFG = m:CFG()

m.Errors = {
    [0x1] = "generic_error",
    [0x2] = "shooting_range_err_not_on_duty",
    [0x3] = "shooting_range_err_lane_busy",
    [0x4] = "shooting_range_err_already_shooting",
    [0x5] = "shooting_range_err_too_far",
    [0x6] = "shooting_range_err_busy",
}

local function isInsidePolygon(polygon, x, z)
    local inside = false
    local count = #polygon
    local previous = polygon[count]

    for i = 1, count do
        local point = polygon[i]

        if (point[2] > z) ~= (previous[2] > z)
            and x < (previous[1] - point[1]) * (z - point[2]) / (previous[2] - point[2]) + point[1] then
            inside = not inside
        end

        previous = point
    end

    return inside
end

local function isInsideRing(ring, dx, dz)
    local straight = ring.b - ring.a

    if dz <= straight then
        return dx <= ring.a
    end

    local overEnd = dz - straight

    return dx * dx + overEnd * overEnd <= ring.a * ring.a
end

function m.FindHitZone(isCivilian, x, z)
    local face = CFG.TargetFaces[isCivilian and "civilian" or "threat"]
    local head = face.head
    local headX, headZ = (x - head.x) / head.radiusX, (z - head.z) / head.radiusZ

    if headX * headX + headZ * headZ <= 1.0 then
        return "head"
    end

    if not isInsidePolygon(face.figure, x, z) then
        return "paper"
    end

    local dx, dz = math.abs(x - face.rings.x), math.abs(z - face.rings.z)

    for i = 1, #CFG.TargetRings do
        if isInsideRing(CFG.TargetRings[i], dx, dz) then
            return CFG.TargetRings[i].id
        end
    end

    return "body"
end
