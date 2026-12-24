--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('police-tape-gta5')

local CFG = m:CFG()

local sqrt, max, min, floor, ceil, exp = math.sqrt, math.max, math.min, math.floor, math.ceil, math.exp

local REPEAT <const> = CFG.Tape.Repeat

local SEGMENT <const> = 0.3
local MAX_POINTS <const> = 40

local DT <const> = 1 / 60
local MAX_STEPS_PER_FRAME <const> = 4
local ITERATIONS <const> = 6
local GRAVITY <const> = 9.0
local DAMPING <const> = 0.985
local GROUND_FRICTION <const> = 0.5
local GROUND_LIFT <const> = 0.006

local QUIET_MOVE <const> = 0.0015
local QUIET_STEPS <const> = 45

local SETTLE_STEPS <const> = 600

local REGROUND <const> = 0.4

local TIE_HEIGHT_GUESS <const> = 1.0

local RECOIL_PER_STRAIN <const> = 25.0
local MAX_RECOIL <const> = 8.0

local KICK_REACH <const> = 1.5
local KICK_PRESSER_DISTANCE <const> = 4.0

local function groundAt(x, y, z)
    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(x, y, z + 0.5, false)
    return found and groundZ or nil
end

local function updateBounds(c)
    local n <const> = c.n

    c.ax, c.ay, c.az = c.x[1], c.y[1], c.z[1]
    c.dx, c.dy, c.dz = c.x[n] - c.x[1], c.y[n] - c.y[1], c.z[n] - c.z[1]
    c.cx, c.cy, c.cz = c.ax + c.dx * 0.5, c.ay + c.dy * 0.5, c.az + c.dz * 0.5

    c.radius = c.restLength * 0.5 + 0.2
end

local function reground(c, all)
    local x, y, z, ground, gx, gy = c.x, c.y, c.z, c.ground, c.gx, c.gy

    for i = 2, c.n do
        local dx <const>, dy <const> = x[i] - (gx[i] or 1e9), y[i] - (gy[i] or 1e9)

        if all or dx * dx + dy * dy >= REGROUND * REGROUND then
            local groundZ <const> = groundAt(x[i], y[i], z[i])

            if groundZ then
                ground[i], gx[i], gy[i] = groundZ, x[i], y[i]
            end
        end
    end
end

local function step(c)
    local n <const> = c.n
    local x, y, z, qx, qy, qz = c.x, c.y, c.z, c.qx, c.qy, c.qz
    local rest, ground, post = c.rest, c.ground, c.post
    local fall <const> = GRAVITY * DT * DT

    for i = 2, n do
        local xi <const>, yi <const>, zi <const> = x[i], y[i], z[i]

        x[i] = xi + (xi - qx[i]) * DAMPING
        y[i] = yi + (yi - qy[i]) * DAMPING
        z[i] = zi + (zi - qz[i]) * DAMPING - fall
        qx[i], qy[i], qz[i] = xi, yi, zi
    end

    for iteration = 1, ITERATIONS do
        local from <const>, to <const>, by <const> = iteration % 2 == 1 and 1 or n - 1, iteration % 2 == 1 and n - 1 or 1,
            iteration % 2 == 1 and 1 or -1

        for j = from, to, by do
            local k <const> = j + 1
            local dx <const>, dy <const>, dz <const> = x[k] - x[j], y[k] - y[j], z[k] - z[j]
            local lengthSquared <const> = dx * dx + dy * dy + dz * dz
            local length <const> = rest[j]

            if lengthSquared > length * length then
                local d <const> = sqrt(lengthSquared)
                local pull <const> = (d - length) / d

                if j == 1 then
                    x[k], y[k], z[k] = x[k] - dx * pull, y[k] - dy * pull, z[k] - dz * pull
                else
                    local half <const> = pull * 0.5

                    x[j], y[j], z[j] = x[j] + dx * half, y[j] + dy * half, z[j] + dz * half
                    x[k], y[k], z[k] = x[k] - dx * half, y[k] - dy * half, z[k] - dz * half
                end
            end
        end

        for i = 2, n do
            if post and z[i] > post.bottom and z[i] < post.top then
                local u <const> = (z[i] - post.bottom) / (post.top - post.bottom)
                local radius <const> = post.bottomRadius + (post.topRadius - post.bottomRadius) * u + 0.01
                local dx, dy = x[i] - post.x, y[i] - post.y
                local d = sqrt(dx * dx + dy * dy)

                if d < radius then
                    if d < 1e-4 then
                        dx, dy, d = c.hx, c.hy, 1.0
                    end

                    x[i], y[i] = post.x + dx / d * radius, post.y + dy / d * radius
                end
            end

            local floor_ <const> = ground[i] + GROUND_LIFT

            if z[i] < floor_ then
                z[i] = floor_
            end
        end
    end

    local moved = 0.0

    for i = 2, n do
        if z[i] <= ground[i] + GROUND_LIFT + 1e-3 then
            qx[i] = x[i] - (x[i] - qx[i]) * (1.0 - GROUND_FRICTION)
            qy[i] = y[i] - (y[i] - qy[i]) * (1.0 - GROUND_FRICTION)
            qz[i] = z[i]
        end

        local dx <const>, dy <const>, dz <const> = x[i] - qx[i], y[i] - qy[i], z[i] - qz[i]
        moved = max(moved, dx * dx + dy * dy + dz * dz)
    end

    c.quiet = moved < QUIET_MOVE * QUIET_MOVE and c.quiet + 1 or 0

    if c.quiet >= QUIET_STEPS then
        c.awake = false
    end
end

function m.StepChain(c, frameTime)
    c.acc = min(c.acc + frameTime, DT * MAX_STEPS_PER_FRAME)

    while c.acc >= DT and c.awake do
        c.acc = c.acc - DT
        step(c)
    end

    reground(c, false)
    updateBounds(c)
    c.widthsDirty = true
end

local function settle(c)
    for i = 1, SETTLE_STEPS do
        if i % 10 == 1 then
            reground(c, false)
        end

        step(c)

        if not c.awake then
            break
        end
    end

    c.awake = false
    updateBounds(c)
    c.widthsDirty = true
end

local function spanPoint(shape, t)
    local x <const> = shape.ax + shape.dx * t
    local y <const> = shape.ay + shape.dy * t
    local z <const> = shape.az + shape.dz * t - shape.sag * 4.0 * t * (1.0 - t)
    local ox <const> = shape.ox

    if not ox then
        return x, y, z
    end

    local ts <const> = shape.ts
    local k = 1

    while k < shape.tiles and ts[k + 1] < t do
        k = k + 1
    end

    local u <const> = ts[k + 1] > ts[k] and (t - ts[k]) / (ts[k + 1] - ts[k]) or 0.0
    local offset <const> = (ox[k] or 0.0) + ((ox[k + 1] or 0.0) - (ox[k] or 0.0)) * u

    return x + shape.sx * offset, y + shape.sy * offset, z
end

local function presserSpeed(shape, x, y, z)
    local best, bestDistance = nil, KICK_PRESSER_DISTANCE

    for _, list in ipairs({ shape.vehicles or {}, shape.peds or {} }) do
        for i = 1, #list do
            local entity <const> = list[i]

            if DoesEntityExist(entity) then
                local coords <const> = GetEntityCoords(entity)
                local d <const> = #(coords - vector3(x, y, z))

                if d < bestDistance then
                    best, bestDistance = entity, d
                end
            end
        end
    end

    return best and GetEntityVelocity(best) or nil
end

local function newHalf(shape, from, at, strain, kick, post)
    local length <const> = shape.length
    local halfLength <const> = length * math.abs(at - from)
    local n <const> = min(MAX_POINTS, max(2, ceil(halfLength / SEGMENT))) + 1
    local tearS <const> = at * length

    local c <const> = {
        chain = true,
        style = shape.style,
        n = n,
        x = {}, y = {}, z = {}, qx = {}, qy = {}, qz = {},
        s = {}, rest = {}, ground = {}, gx = {}, gy = {},
        awake = true, quiet = 0, acc = 0.0,
        widthsDirty = true,
        post = post,
    }

    local restLength = 0.0
    local previousX, previousY, previousZ

    for i = 1, n do
        local t <const> = from + (at - from) * (i - 1) / (n - 1)
        local x, y, z = spanPoint(shape, t)

        c.s[i] = t * length

        local restX <const>, restY <const> = shape.ax + shape.dx * t, shape.ay + shape.dy * t
        local restZ <const> = shape.az + shape.dz * t - shape.sag * 4.0 * t * (1.0 - t)

        if i > 1 then
            local dx <const>, dy <const>, dz <const> = restX - previousX, restY - previousY, restZ - previousZ
            c.rest[i - 1] = sqrt(dx * dx + dy * dy + dz * dz)
            restLength = restLength + c.rest[i - 1]
        end

        previousX, previousY, previousZ = restX, restY, restZ

        if i == 1 and post then
            local u <const> = max(0.0, min(1.0, (z - post.bottom) / (post.top - post.bottom)))
            local radius <const> = post.bottomRadius + (post.topRadius - post.bottomRadius) * u
            local hx <const>, hy <const> = shape.dx * (from == 0 and 1 or -1), shape.dy * (from == 0 and 1 or -1)
            local h <const> = max(sqrt(hx * hx + hy * hy), 1e-4)

            x, y = x + hx / h * radius, y + hy / h * radius
        end

        c.x[i], c.y[i], c.z[i] = x, y, z
        c.qx[i], c.qy[i], c.qz[i] = x, y, z
    end

    local tieGround <const> = groundAt(c.x[1], c.y[1], c.z[1]) or c.z[1] - TIE_HEIGHT_GUESS

    for i = 1, n do
        c.ground[i] = tieGround
    end

    c.restLength = restLength

    local hx <const>, hy <const> = c.x[n] - c.x[1], c.y[n] - c.y[1]
    local h <const> = max(sqrt(hx * hx + hy * hy), 1e-4)
    c.hx, c.hy = hx / h, hy / h

    local recoil <const> = min(MAX_RECOIL, max(0.0, (strain - 1.0) * RECOIL_PER_STRAIN)) * DT

    for i = 2, n do
        local vx, vy, vz = 0.0, 0.0, 0.0

        if recoil > 0.0 then
            local dx <const>, dy <const>, dz <const> = c.x[i - 1] - c.x[i], c.y[i - 1] - c.y[i], c.z[i - 1] - c.z[i]
            local d <const> = sqrt(dx * dx + dy * dy + dz * dz)

            if d > 1e-5 then
                local share <const> = recoil * (i - 1) / (n - 1) / d
                vx, vy, vz = dx * share, dy * share, dz * share
            end
        end

        if kick then
            local near <const> = exp(-math.abs(c.s[i] - tearS) / KICK_REACH) * DT
            vx, vy, vz = vx + kick.x * near, vy + kick.y * near, vz + kick.z * near
        end

        c.qx[i], c.qy[i], c.qz[i] = c.x[i] - vx, c.y[i] - vy, c.z[i] - vz
    end

    local minS <const>, maxS <const> = min(c.s[1], c.s[n]), max(c.s[1], c.s[n])
    c.tiles = (n - 1) + max(0, ceil(maxS / REPEAT - 1e-6) - 1 - floor(minS / REPEAT))

    reground(c, true)
    updateBounds(c)

    return c
end

function m.NewTornHalves(shape, at, animate, postA, postB)
    local strain, kick = 1.0, nil

    if animate then
        local bent, previousX, previousY, previousZ = 0.0, spanPoint(shape, 0.0)

        for k = 2, shape.tiles + 1 do
            local x <const>, y <const>, z <const> = spanPoint(shape, shape.ts[k])
            local dx <const>, dy <const>, dz <const> = x - previousX, y - previousY, z - previousZ

            bent = bent + sqrt(dx * dx + dy * dy + dz * dz)
            previousX, previousY, previousZ = x, y, z
        end

        strain = bent / max(shape.length, 1e-3)
        kick = presserSpeed(shape, spanPoint(shape, at))
    else
        shape.ox = nil
    end

    local halves <const> = {
        newHalf(shape, 0.0, at, strain, kick, postA),
        newHalf(shape, 1.0, at, strain, kick, postB),
    }

    if not animate then
        settle(halves[1])
        settle(halves[2])
    end

    return halves
end
