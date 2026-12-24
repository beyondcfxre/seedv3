--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ServerMath = {}

function ServerMath.VectorToTable(value)
    if type(value) == 'vector2' then
        return { x = value.x, y = value.y }
    end

    if type(value) == 'vector3' then
        return { x = value.x, y = value.y, z = value.z }
    end

    if type(value) == 'vector4' then
        return { x = value.x, y = value.y, z = value.z, w = value.w }
    end

    return value
end

function ServerMath.TableToVector3(value)
    if type(value) ~= 'table' then
        return vector3(0.0, 0.0, 0.0)
    end

    return vector3(tonumber(value.x) or 0.0, tonumber(value.y) or 0.0, tonumber(value.z) or 0.0)
end

function ServerMath.Distance(a, b)
    return #(a - b)
end

function ServerMath.Distance2D(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

function ServerMath.Clamp(value, min, max)
    if value < min then
        return min
    end

    if value > max then
        return max
    end

    return value
end

function ServerMath.PercentOf(amount, percent)
    return amount * (percent / 100.0)
end

function ServerMath.NormalizeHeading(degrees)
    return (degrees % 360.0 + 360.0) % 360.0
end

function ServerMath.IsInArea(coords, min, max)
    return coords.x >= math.min(min.x, max.x) and coords.x <= math.max(min.x, max.x)
        and coords.y >= math.min(min.y, max.y) and coords.y <= math.max(min.y, max.y)
        and coords.z >= math.min(min.z, max.z) and coords.z <= math.max(min.z, max.z)
end
