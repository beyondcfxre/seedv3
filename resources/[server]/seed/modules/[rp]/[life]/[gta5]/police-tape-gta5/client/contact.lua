--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('police-tape-gta5')

local CFG = m:CFG()

local PHYSICS <const> = CFG.Physics

local sqrt, max, min, abs = math.sqrt, math.max, math.min, math.abs

local PED_MARGIN <const> = 2.0
local VEHICLE_MARGIN <const> = 12.0

local PED_BELOW <const> = 1.0
local PED_ABOVE <const> = 0.9

local MOVING <const> = 0.5

local TOUCH <const> = 0.05

local MIN_FLAT_LENGTH <const> = 0.3

local TEAR_END_MARGIN <const> = 0.1

local watched = {}

local vehicleDimensions = {}

local pointX, pointY = {}, {}
local hullX, hullY = {}, {}

local function dimensionsOf(model)
    local dimensions = vehicleDimensions[model]

    if not dimensions then
        dimensions = { GetModelDimensions(model) }
        vehicleDimensions[model] = dimensions
    end

    return dimensions[1], dimensions[2]
end

local function frameOf(shape)
    if shape.flat then
        return
    end

    local flat <const> = sqrt(shape.dx * shape.dx + shape.dy * shape.dy)

    shape.flat = flat
    shape.fx, shape.fy = flat > 1e-3 and shape.dx / flat or 1.0, flat > 1e-3 and shape.dy / flat or 0.0

    local xs <const> = {}

    for i = 1, shape.tiles + 1 do
        xs[i] = (shape.px[i] - shape.ax) * shape.fx + (shape.py[i] - shape.ay) * shape.fy
    end

    shape.xs = xs
end

local function tapeZ(shape, x)
    local t <const> = x / shape.flat
    return shape.az + shape.dz * t - shape.sag * 4.0 * t * (1.0 - t)
end

local function sideOf(shape, entity, across, clearance)
    if abs(across) <= clearance then
        local velocity <const> = GetEntityVelocity(entity)
        local toward <const> = velocity.x * shape.sx + velocity.y * shape.sy

        if abs(toward) > MOVING then
            return toward > 0.0 and -1 or 1
        end
    end

    return across >= 0.0 and 1 or -1
end

local function pressAlong(shape, count, side, cap)
    for i = 2, count do
        local x, y = pointX[i], pointY[i]
        local j = i - 1

        while j > 0 and pointX[j] > x do
            pointX[j + 1], pointY[j + 1] = pointX[j], pointY[j]
            j = j - 1
        end

        pointX[j + 1], pointY[j + 1] = x, y
    end

    local n = 1
    hullX[1], hullY[1] = 0.0, 0.0

    for i = 1, count + 1 do
        local x <const> = i <= count and pointX[i] or shape.flat
        local y <const> = i <= count and pointY[i] or 0.0

        while n >= 2 and (hullX[n] - hullX[n - 1]) * (y - hullY[n - 1]) - (hullY[n] - hullY[n - 1]) * (x - hullX[n - 1]) >= 0.0 do
            n = n - 1
        end

        n = n + 1
        hullX[n], hullY[n] = x, y
    end

    local ox = shape.ox
    local xs <const> = shape.xs
    local segment = 1

    for k = 1, shape.tiles + 1 do
        local x <const> = xs[k]

        while segment < n - 1 and hullX[segment + 1] < x do
            segment = segment + 1
        end

        local x0 <const>, x1 <const> = hullX[segment], hullX[segment + 1]
        local u <const> = x1 > x0 and max(0.0, min(1.0, (x - x0) / (x1 - x0))) or 0.0
        local y = hullY[segment] + (hullY[segment + 1] - hullY[segment]) * u

        if cap and y > cap then
            y = cap
        end

        if y > 0.0 then
            if not ox then
                ox = shape.oxBuffer or {}
                shape.oxBuffer = ox

                for i = 1, shape.tiles + 1 do
                    ox[i] = nil
                end

                shape.ox = ox
            end

            local offset <const> = -side * y
            local current <const> = ox[k]

            if not current or abs(offset) > abs(current) then
                ox[k] = offset
            end
        end
    end
end

local function press(shape, entity, isVehicle, myPed)
    local coords <const> = GetEntityCoords(entity)
    local relX <const>, relY <const> = coords.x - shape.ax, coords.y - shape.ay
    local along <const> = relX * shape.fx + relY * shape.fy
    local across <const> = relX * shape.sx + relY * shape.sy
    local flat <const> = shape.flat

    local count = 0
    local below, above

    if isVehicle then
        local minimum <const>, maximum <const> = dimensionsOf(GetEntityModel(entity))
        local forward <const>, right <const> = GetEntityMatrix(entity)

        below, above = coords.z + minimum.z, coords.z + maximum.z

        local side = shape.sides[entity]

        if not side then
            side = sideOf(shape, entity, across, (maximum.x - minimum.x) * 0.5)
        end

        for cx = 1, 2 do
            local sideways <const> = cx == 1 and minimum.x or maximum.x

            for cy = 1, 2 do
                local lengthways <const> = cy == 1 and minimum.y or maximum.y
                local x <const> = relX + right.x * sideways + forward.x * lengthways
                local y <const> = relY + right.y * sideways + forward.y * lengthways
                local cornerAlong <const> = x * shape.fx + y * shape.fy

                if cornerAlong > 0.0 and cornerAlong < flat then
                    count = count + 1
                    pointX[count], pointY[count] = cornerAlong, -side * (x * shape.sx + y * shape.sy)
                end
            end
        end

        shape.sides[entity] = side
    else
        local radius <const> = PHYSICS.PedRadius

        below, above = coords.z - PED_BELOW, coords.z + PED_ABOVE

        if along > 0.0 and along < flat then
            local side <const> = shape.sides[entity] or sideOf(shape, entity, across, radius)
            local front <const> = -side * across

            shape.sides[entity] = side

            pointX[1], pointY[1] = along - radius * 0.7, front + radius * 0.7
            pointX[2], pointY[2] = along, front + radius
            pointX[3], pointY[3] = along + radius * 0.7, front + radius * 0.7
            count = 3
        end
    end

    local side <const> = shape.sides[entity]

    local firstSeen <const> = not shape.seen[entity]
    shape.seen[entity] = true

    local z <const> = count > 0 and tapeZ(shape, max(0.0, min(flat, along)))

    if count == 0 or z < below or z > above then
        shape.sides[entity] = nil
        shape.slipped[entity] = nil
        return
    end

    local depth, depthAt = 0.0, along
    local rear = math.huge

    for i = 1, count do
        if pointY[i] > depth then
            depth, depthAt = pointY[i], pointX[i]
        end

        rear = min(rear, pointY[i])
    end

    if not isVehicle then
        rear = -side * across - PHYSICS.PedRadius
    end

    if shape.slipped[entity] then
        if rear > 0.0 then
            shape.slipped[entity] = nil
            shape.sides[entity] = nil
        end

        return
    end

    if depth <= 0.0 then
        shape.sides[entity] = nil
        return
    end

    if firstSeen then
        shape.slipped[entity] = true
        return
    end

    local limit <const> = isVehicle and PHYSICS.VehiclePush or PHYSICS.PedPush
    local fast <const> = isVehicle and depth > TOUCH and GetEntitySpeed(entity) * 3.6 >= PHYSICS.TearSpeedKmh
    local cap, tearAt = nil, nil

    if depth > limit or fast then
        local driver <const> = isVehicle and GetPedInVehicleSeat(entity, -1) or entity
        local mine <const> = driver == myPed
        local byPlayer <const> = driver ~= 0 and IsPedAPlayer(driver)

        if PHYSICS.Tear and mine then
            if not shape.tearSent then
                tearAt = max(TEAR_END_MARGIN, min(1.0 - TEAR_END_MARGIN, depthAt / flat))
            end
        elseif PHYSICS.Tear and byPlayer then
            cap = limit
        else
            shape.slipped[entity] = true
            return
        end
    end

    pressAlong(shape, count, side, cap)

    if tearAt then
        shape.tearSent = true
        m:EmitServer('tear', shape.id, tearAt)

        m.TearTape(shape.id, tearAt)
    end
end

function m.PressTape(shape, myPed)
    shape.ox = nil

    local peds <const>, vehicles <const> = shape.peds, shape.vehicles

    if peds then
        for i = 1, #peds do
            local ped <const> = peds[i]

            if DoesEntityExist(ped) then
                press(shape, ped, false, myPed)
            end
        end
    end

    if vehicles then
        for i = 1, #vehicles do
            local vehicle <const> = vehicles[i]

            if DoesEntityExist(vehicle) then
                press(shape, vehicle, true, myPed)
            end
        end
    end
end

local function forget(shape)
    shape.peds, shape.vehicles, shape.ox = nil, nil, nil
end

function m.WatchTapes(shapes)
    local kept <const> = {}

    for i = 1, #shapes do
        kept[shapes[i]] = true
    end

    for i = 1, #watched do
        local shape <const> = watched[i]

        if not kept[shape] then
            forget(shape)
        end
    end

    watched = {}

    if not PHYSICS.Enabled then
        return
    end

    for i = 1, #shapes do
        local shape <const> = shapes[i]

        frameOf(shape)

        if shape.flat >= MIN_FLAT_LENGTH then
            watched[#watched + 1] = shape
            shape.peds, shape.vehicles = nil, nil
            shape.sides = shape.sides or {}
            shape.slipped = shape.slipped or {}
            shape.seen = shape.seen or {}
        else
            forget(shape)
        end
    end

    if not watched[1] then
        return
    end

    local function gather(pool, isVehicle, margin)
        for i = 1, #pool do
            local entity <const> = pool[i]

            if isVehicle or not IsPedInAnyVehicle(entity, false) then
                local coords <const> = GetEntityCoords(entity)

                for j = 1, #watched do
                    local shape <const> = watched[j]
                    local reach <const> = shape.radius + margin
                    local dx <const>, dy <const> = coords.x - shape.cx, coords.y - shape.cy

                    if dx * dx + dy * dy <= reach * reach and abs(coords.z - shape.cz) <= reach then
                        local key <const> = isVehicle and 'vehicles' or 'peds'
                        local list = shape[key]

                        if not list then
                            list = {}
                            shape[key] = list
                        end

                        list[#list + 1] = entity
                    end
                end
            end
        end
    end

    gather(GetGamePool('CPed'), false, PED_MARGIN)
    gather(GetGamePool('CVehicle'), true, VEHICLE_MARGIN)

    for i = 1, #watched do
        local shape <const> = watched[i]
        local around = {}

        for _, list in ipairs({ shape.peds or {}, shape.vehicles or {} }) do
            for j = 1, #list do
                around[list[j]] = true
            end
        end

        for entity in pairs(shape.sides) do
            if not around[entity] then
                shape.sides[entity] = nil
            end
        end

        for entity in pairs(shape.slipped) do
            if not around[entity] then
                shape.slipped[entity] = nil
            end
        end

        for entity in pairs(shape.seen) do
            if not around[entity] then
                shape.seen[entity] = nil
            end
        end
    end
end
