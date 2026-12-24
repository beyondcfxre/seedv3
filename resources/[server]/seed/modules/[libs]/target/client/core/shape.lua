--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')
m.core = m.core or {}

local Validate = m.core.validate
Validate.Own()

local Shape = {}
m.core.shape = Shape

local abs, rad, cos, sin = math.abs, math.rad, math.cos, math.sin

local DEFAULT_BELOW <const> = -2.0
local DEFAULT_ABOVE <const> = 2.0

local BOX_KEYS <const> = { 'coords', 'width', 'length', 'heading', 'z' }
local CIRCLE_KEYS <const> = { 'coords', 'radius', 'z' }
local SPHERE_KEYS <const> = { 'coords', 'radius' }
local POLYGON_KEYS <const> = { 'points', 'z' }

local function testSphere(shape, x, y, z)
    local dx, dy, dz = x - shape.x, y - shape.y, z - shape.z

    return (dx * dx) + (dy * dy) + (dz * dz) <= shape.radiusSquared
end

local function testCircle(shape, x, y, z)
    local dz = z - shape.z

    if dz < shape.below or dz > shape.above then
        return false
    end

    local dx, dy = x - shape.x, y - shape.y

    return (dx * dx) + (dy * dy) <= shape.radiusSquared
end

local function testBox(shape, x, y, z)
    local dz = z - shape.z

    if dz < shape.below or dz > shape.above then
        return false
    end

    local dx, dy = x - shape.x, y - shape.y
    local localX = (dx * shape.cos) + (dy * shape.sin)
    local localY = (dy * shape.cos) - (dx * shape.sin)

    return abs(localX) <= shape.halfWidth and abs(localY) <= shape.halfLength
end

local function testPolygon(shape, x, y, z)
    local dz = z - shape.z

    if dz < shape.below or dz > shape.above or x < shape.minX or x > shape.maxX or y < shape.minY or y > shape.maxY then
        return false
    end

    local xs, ys = shape.xs, shape.ys
    local count = #xs
    local previousX, previousY = xs[count], ys[count]
    local winding = 0

    for i = 1, count do
        local currentX, currentY = xs[i], ys[i]

        if previousY <= y then
            if currentY > y and ((currentX - previousX) * (y - previousY) - (x - previousX) * (currentY - previousY)) > 0 then
                winding = winding + 1
            end
        elseif currentY <= y and ((currentX - previousX) * (y - previousY) - (x - previousX) * (currentY - previousY)) < 0 then
            winding = winding - 1
        end

        previousX, previousY = currentX, currentY
    end

    return winding ~= 0
end

local function readZ(z, where)
    if z == nil then
        return DEFAULT_BELOW, DEFAULT_ABOVE
    end

    if type(z) ~= 'table' or type(z[1]) ~= 'number' or type(z[2]) ~= 'number' or z[1] > z[2] then
        Validate.Fail('%s: z must be { below, above } relative to coords with below <= above', where)
    end

    return z[1], z[2]
end

function Shape.Box(def)
    Validate.Type(def, 'table', 'Box shape')
    Validate.Keys(def, BOX_KEYS, 'Box')
    Validate.Point(def.coords, 'Box coords')
    Validate.Positive(def.width, 'Box width')
    Validate.Positive(def.length, 'Box length')

    if def.heading ~= nil then
        Validate.Type(def.heading, 'number', 'Box heading')
    end

    local below, above = readZ(def.z, 'Box')
    local heading = rad(def.heading or 0.0)
    local zExtent = math.max(math.abs(below), math.abs(above))

    return {
        kind = 'box',
        coords = def.coords,
        x = def.coords.x,
        y = def.coords.y,
        z = def.coords.z,
        width = def.width,
        length = def.length,
        halfWidth = def.width / 2,
        halfLength = def.length / 2,
        reach = math.sqrt((def.width / 2) ^ 2 + (def.length / 2) ^ 2 + zExtent ^ 2),
        cos = cos(heading),
        sin = sin(heading),
        below = below,
        above = above,
        test = testBox
    }
end

function Shape.Circle(def)
    Validate.Type(def, 'table', 'Circle shape')
    Validate.Keys(def, CIRCLE_KEYS, 'Circle')
    Validate.Point(def.coords, 'Circle coords')
    Validate.Positive(def.radius, 'Circle radius')

    local below, above = readZ(def.z, 'Circle')
    local zExtent = math.max(math.abs(below), math.abs(above))

    return {
        kind = 'circle',
        coords = def.coords,
        x = def.coords.x,
        y = def.coords.y,
        z = def.coords.z,
        radius = def.radius,
        reach = math.sqrt(def.radius ^ 2 + zExtent ^ 2),
        radiusSquared = def.radius * def.radius,
        below = below,
        above = above,
        test = testCircle
    }
end

function Shape.Sphere(def)
    Validate.Type(def, 'table', 'Sphere shape')
    Validate.Keys(def, SPHERE_KEYS, 'Sphere')
    Validate.Point(def.coords, 'Sphere coords')
    Validate.Positive(def.radius, 'Sphere radius')

    return {
        kind = 'sphere',
        coords = def.coords,
        x = def.coords.x,
        y = def.coords.y,
        z = def.coords.z,
        radius = def.radius,
        reach = def.radius,
        radiusSquared = def.radius * def.radius,
        test = testSphere
    }
end

function Shape.Polygon(def)
    Validate.Type(def, 'table', 'Polygon shape')
    Validate.Keys(def, POLYGON_KEYS, 'Polygon')
    Validate.Type(def.points, 'table', 'Polygon points')

    if #def.points < 3 then
        Validate.Fail('Polygon points: 3 points minimum, got %d', #def.points)
    end

    local xs, ys = {}, {}
    local minX, maxX, minY, maxY, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge

    for i = 1, #def.points do
        local point = def.points[i]
        Validate.Point(point, ('Polygon point %d'):format(i))

        xs[i], ys[i] = point.x, point.y
        minX, maxX = math.min(minX, point.x), math.max(maxX, point.x)
        minY, maxY = math.min(minY, point.y), math.max(maxY, point.y)
        minZ, maxZ = math.min(minZ, point.z), math.max(maxZ, point.z)
    end

    local x, y = (minX + maxX) / 2, (minY + maxY) / 2
    local below, above = DEFAULT_BELOW, (maxZ - minZ) + DEFAULT_ABOVE

    if def.z ~= nil then
        below, above = readZ(def.z, 'Polygon')
    end

    local radius = 0.0

    for i = 1, #xs do
        radius = math.max(radius, math.sqrt((xs[i] - x) ^ 2 + (ys[i] - y) ^ 2))
    end

    return {
        kind = 'polygon',
        coords = vec3(x, y, minZ),
        x = x,
        y = y,
        z = minZ,
        xs = xs,
        ys = ys,
        minX = minX,
        maxX = maxX,
        minY = minY,
        maxY = maxY,
        radius = radius,
        reach = math.sqrt(radius ^ 2 + math.max(abs(below), abs(above)) ^ 2),
        below = below,
        above = above,
        test = testPolygon
    }
end

function Shape.Contains(shape, point)
    return shape.test(shape, point.x, point.y, point.z)
end

function Shape.MarkerScale(shape)
    if shape.kind == 'box' then
        return vec3(shape.width, shape.length, 0.2)
    end

    return vec3(shape.radius * 2, shape.radius * 2, 0.2)
end
