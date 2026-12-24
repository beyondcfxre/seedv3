--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('guide-paths')

local CELL_SIZE <const> = 0.25
local MARGIN <const> = 15.0
local PROBE_HEIGHT <const> = 0.6
local MAX_STEP <const> = 0.35
local MAX_EXPANSIONS <const> = 30000
local CALLS_PER_FRAME <const> = 300
local SHAPE_FLAGS <const> = rageE.TraceFlags.IntersectWorld
local NEIGHBOURS <const> = {
    { 1, 0, 1.0 }, { -1, 0, 1.0 }, { 0, 1, 1.0 }, { 0, -1, 1.0 },
    { 1, 1, 1.4142 }, { 1, -1, 1.4142 }, { -1, 1, 1.4142 }, { -1, -1, 1.4142 },
}

local BAKE_FOLDER <const> = "data/walk"
local BAKE_Z_STEP <const> = 0.02
local BAKE_CHAR <const> = 48
local ROOMY_BIT <const> = 1 << 8

local function parseBake(text)
    local minIx, minIy, width, height, baseZ, cells = text:match("^SWG1 (%-?%d+) (%-?%d+) (%d+) (%d+) (%-?[%d%.]+)\n(.*)$")

    if not cells or #cells ~= tonumber(width) * tonumber(height) * 4 then
        return nil
    end

    return {
        minX = tonumber(minIx) * CELL_SIZE,
        minY = tonumber(minIy) * CELL_SIZE,
        width = tonumber(width),
        height = tonumber(height),
        baseZ = tonumber(baseZ),
        cells = cells,
    }
end

local bakes = nil

local function getBakes()
    if bakes then
        return bakes
    end

    bakes = {}

    local folder = ("%s/%s"):format(m:GetPath(), BAKE_FOLDER)
    local names = json.decode(LoadResourceFile(CURRENT_RESOURCE, folder .. "/index.json") or "[]")

    for _, name in ipairs(names) do
        local text = LoadResourceFile(CURRENT_RESOURCE, ("%s/%s.swg"):format(folder, name))

        bakes[name] = text and parseBake(text)
    end

    return bakes
end

local function isInBake(bake, point)
    return point.x >= bake.minX and point.y >= bake.minY and point.x < bake.minX + bake.width * CELL_SIZE and point.y < bake.minY + bake.height * CELL_SIZE
end

local function findBake(from, to)
    for _, bake in pairs(getBakes()) do
        if isInBake(bake, from) and isInBake(bake, to) then
            return bake
        end
    end
end

local function readBakeCell(bake, key)
    local i = key * 4 + 1
    local z1, z2, b1, b2 = bake.cells:byte(i, i + 3)
    local height = (z1 - BAKE_CHAR) | ((z2 - BAKE_CHAR) << 6)

    return height > 0 and bake.baseZ + (height - 1) * BAKE_Z_STEP, (b1 - BAKE_CHAR) | ((b2 - BAKE_CHAR) << 6)
end

local function getDirection(dx, dy)
    for dir, offset in ipairs(NEIGHBOURS) do
        if offset[1] == dx and offset[2] == dy then
            return dir
        end
    end
end

local function spendCall(grid)
    grid.calls += 1

    if grid.calls % grid.callsPerFrame == 0 then
        Wait(0)
    end
end

local function getCellGround(grid, key, x, y, fromZ)
    if grid.bake then
        local z = readBakeCell(grid.bake, key)

        return z and math.abs(z - fromZ) <= MAX_STEP and z
    end

    local cached = grid.ground[key]

    if cached ~= nil then
        return cached and math.abs(cached - fromZ) <= MAX_STEP and cached
    end

    spendCall(grid)

    local found, z = GetGroundZFor_3dCoord(x, y, fromZ + 1.0, false)

    grid.ground[key] = found and z or false

    return found and math.abs(z - fromZ) <= MAX_STEP and z
end

local function isClear(grid, ax, ay, az, bx, by, bz)
    spendCall(grid)

    local handle = StartExpensiveSynchronousShapeTestLosProbe(ax, ay, az + PROBE_HEIGHT, bx, by, bz + PROBE_HEIGHT, SHAPE_FLAGS, grid.ped, rageE.TraceOptionFlags.OptionIgnoreNoCollision)
    local _, hit = GetShapeTestResult(handle)

    return hit ~= true and hit ~= 1
end

local CLEARANCE <const> = 0.35

local function isRoomy(grid, key, x, y, z)
    if grid.bake then
        local _, bits = readBakeCell(grid.bake, key)

        return bits & ROOMY_BIT ~= 0
    end

    local cached = grid.roomy[key]

    if cached ~= nil then
        return cached
    end

    local roomy = true

    for _, offset in ipairs(NEIGHBOURS) do
        local length = CLEARANCE / offset[3]

        if not isClear(grid, x, y, z, x + offset[1] * length, y + offset[2] * length, z) then
            roomy = false
            break
        end
    end

    grid.roomy[key] = roomy

    return roomy
end

local function isBakedLine(grid, a, b)
    local count = math.ceil(#(b.xy - a.xy) / (CELL_SIZE * 0.5))
    local ix = math.floor((a.x - grid.minX) / CELL_SIZE)
    local iy = math.floor((a.y - grid.minY) / CELL_SIZE)

    for i = 1, count do
        local point = a + (b - a) * (i / count)
        local nextIx = math.floor((point.x - grid.minX) / CELL_SIZE)
        local nextIy = math.floor((point.y - grid.minY) / CELL_SIZE)

        if nextIx ~= ix or nextIy ~= iy then
            local _, bits = readBakeCell(grid.bake, iy * grid.width + ix)
            local nextKey = nextIy * grid.width + nextIx
            local _, nextBits = readBakeCell(grid.bake, nextKey)

            if bits & (1 << (getDirection(nextIx - ix, nextIy - iy) - 1)) == 0 then
                return false
            end

            if not grid.onPath[nextKey] and nextBits & ROOMY_BIT == 0 then
                return false
            end

            ix, iy = nextIx, nextIy
        end
    end

    return true
end

local function isWalkableLine(grid, a, b)
    if grid.bake then
        return isBakedLine(grid, a, b)
    end

    if not isClear(grid, a.x, a.y, a.z, b.x, b.y, b.z) then
        return false
    end

    local count = math.ceil(#(b.xy - a.xy) / CELL_SIZE)
    local z = a.z

    for i = 1, count - 1 do
        local point = a + (b - a) * (i / count)

        spendCall(grid)

        local found, groundZ = GetGroundZFor_3dCoord(point.x, point.y, z + 1.0, false)

        if not found or math.abs(groundZ - z) > MAX_STEP then
            return false
        end

        z = groundZ

        local ix = math.floor((point.x - grid.minX) / CELL_SIZE)
        local iy = math.floor((point.y - grid.minY) / CELL_SIZE)
        local key = iy * grid.width + ix

        if not grid.onPath[key] and not isRoomy(grid, key, grid.minX + (ix + 0.5) * CELL_SIZE, grid.minY + (iy + 0.5) * CELL_SIZE, z) then
            return false
        end
    end

    return true
end

local function heapPush(heap, item)
    heap[#heap + 1] = item

    local i = #heap

    while i > 1 do
        local parent = i // 2

        if heap[parent].f <= heap[i].f then
            break
        end

        heap[parent], heap[i] = heap[i], heap[parent]
        i = parent
    end
end

local function heapPop(heap)
    local top = heap[1]
    local last = table.remove(heap)

    if #heap == 0 then
        return top
    end

    heap[1] = last

    local i = 1

    while true do
        local left, right, smallest = i * 2, i * 2 + 1, i

        if heap[left] and heap[left].f < heap[smallest].f then
            smallest = left
        end

        if heap[right] and heap[right].f < heap[smallest].f then
            smallest = right
        end

        if smallest == i then
            return top
        end

        heap[smallest], heap[i] = heap[i], heap[smallest]
        i = smallest
    end
end

local CROWDED_COST <const> = 1.5

local function canStep(grid, fromKey, dir, cell, x, y, z)
    if grid.bake then
        local _, bits = readBakeCell(grid.bake, fromKey)

        return bits & (1 << (dir - 1)) ~= 0
    end

    return isClear(grid, cell.x, cell.y, cell.z, x, y, z)
end

local function findWalkPath(from, to, approach, live)
    local bake = not live and findBake(from, to) or nil
    local minX = bake and bake.minX or math.min(from.x, to.x) - MARGIN
    local minY = bake and bake.minY or math.min(from.y, to.y) - MARGIN

    local grid = {
        minX = minX,
        minY = minY,
        width = bake and bake.width or math.ceil((math.max(from.x, to.x) + MARGIN - minX) / CELL_SIZE),
        height = bake and bake.height or math.ceil((math.max(from.y, to.y) + MARGIN - minY) / CELL_SIZE),
        ped = PlayerPedId(),
        calls = 0,
        callsPerFrame = CALLS_PER_FRAME,
        bake = bake,
        ground = {},
        roomy = {},
        onPath = {},
    }

    local startX = math.floor((from.x - minX) / CELL_SIZE)
    local startY = math.floor((from.y - minY) / CELL_SIZE)
    local startKey = startY * grid.width + startX
    local cells = { [startKey] = { x = from.x, y = from.y, z = from.z, g = 0.0 } }
    local open = {}
    local closed = {}

    heapPush(open, { key = startKey, ix = startX, iy = startY, f = #(from.xy - to.xy) })

    local goal = nil
    local expansions = 0

    while #open > 0 and expansions < MAX_EXPANSIONS do
        local current = heapPop(open)
        local cell = cells[current.key]

        if not closed[current.key] then
            closed[current.key] = true
            expansions += 1

            if #(vector2(cell.x, cell.y) - to.xy) <= approach then
                goal = current.key
                break
            end

            for dir, offset in ipairs(NEIGHBOURS) do
                local ix, iy = current.ix + offset[1], current.iy + offset[2]
                local key = iy * grid.width + ix

                if ix >= 0 and iy >= 0 and ix < grid.width and iy < grid.height and not closed[key] then
                    local x = minX + (ix + 0.5) * CELL_SIZE
                    local y = minY + (iy + 0.5) * CELL_SIZE
                    local z = getCellGround(grid, key, x, y, cell.z)
                    local g = z and cell.g + offset[3] * CELL_SIZE + (isRoomy(grid, key, x, y, z) and 0 or CROWDED_COST)

                    if z and (not cells[key] or g < cells[key].g) and canStep(grid, current.key, dir, cell, x, y, z) then
                        cells[key] = { x = x, y = y, z = z, g = g, parent = current.key }

                        heapPush(open, { key = key, ix = ix, iy = iy, f = g + #(vector2(x, y) - to.xy) })
                    end
                end
            end
        end
    end

    if not goal and bake then
        return findWalkPath(from, to, approach, true)
    end

    if not goal then
        return nil
    end

    local reversed = {}
    local key = goal

    while key do
        local cell = cells[key]

        reversed[#reversed + 1] = vector3(cell.x, cell.y, cell.z)
        grid.onPath[key] = true
        key = cell.parent
    end

    local path = {}

    for i = #reversed, 1, -1 do
        path[#path + 1] = reversed[i]
    end

    local smoothed = { path[1] }
    local i = 1

    while i < #path do
        local j = #path

        while j > i + 1 and not isWalkableLine(grid, path[i], path[j]) do
            j -= 1
        end

        smoothed[#smoothed + 1] = path[j]
        i = j
    end

    return smoothed
end

local stands = {}

local function getStand(side, target, approach)
    local key = ("%.2f:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f"):format(side.x, side.y, side.z, target.x, target.y, target.z, approach)
    local stand = stands[key] or findWalkPath(side, target, approach)

    stands[key] = stand

    return stand
end

function m.RenderGuideWalk(from, targets, approach, side)
    local pending = {}

    m.pendingGuideWalk = pending

    m:Thread(function()
        local points = { from }

        for _, target in ipairs(targets) do
            local stand = side and getStand(side, target, approach)
            local path = nil

            if stand and #stand > 1 then
                path = findWalkPath(points[#points], stand[#stand], CELL_SIZE)
            else
                path = findWalkPath(points[#points], target, approach)
            end

            if m.pendingGuideWalk ~= pending or not path then
                break
            end

            for i = 2, #path do
                points[#points + 1] = path[i]
            end
        end

        if m.pendingGuideWalk ~= pending then
            return
        end

        if #points < 2 then
            m.HideCurrentGuidePath()

            return
        end

        m.RenderGuideLine(points)
    end)
end

local BAKE_CALLS_PER_FRAME <const> = 2000

function m.BakeWalkGrid(name, center, radius)
    local minIx = math.floor((center.x - radius) / CELL_SIZE)
    local minIy = math.floor((center.y - radius) / CELL_SIZE)
    local size = math.ceil(radius * 2 / CELL_SIZE)
    local baseZ = center.z - 40.0

    local grid = {
        minX = minIx * CELL_SIZE,
        minY = minIy * CELL_SIZE,
        width = size,
        height = size,
        ped = PlayerPedId(),
        calls = 0,
        callsPerFrame = BAKE_CALLS_PER_FRAME,
        ground = {},
        roomy = {},
        onPath = {},
    }

    local startKey = (math.floor(center.y / CELL_SIZE) - minIy) * size + math.floor(center.x / CELL_SIZE) - minIx
    local heights = { [startKey] = center.z }
    local bits = {}
    local done = {}
    local queue = { startKey }
    local head = 1

    while head <= #queue do
        local key = queue[head]
        local ix, iy = key % size, key // size
        local x = grid.minX + (ix + 0.5) * CELL_SIZE
        local y = grid.minY + (iy + 0.5) * CELL_SIZE
        local z = heights[key]
        local cellBits = bits[key] or 0

        head += 1
        done[key] = true

        if isRoomy(grid, key, x, y, z) then
            cellBits |= ROOMY_BIT
        end

        for dir, offset in ipairs(NEIGHBOURS) do
            local nextIx, nextIy = ix + offset[1], iy + offset[2]
            local nextKey = nextIy * size + nextIx

            if nextIx >= 0 and nextIy >= 0 and nextIx < size and nextIy < size and not done[nextKey] then
                local nextX = grid.minX + (nextIx + 0.5) * CELL_SIZE
                local nextY = grid.minY + (nextIy + 0.5) * CELL_SIZE
                local nextZ = getCellGround(grid, nextKey, nextX, nextY, z)

                if nextZ and isClear(grid, x, y, z, nextX, nextY, nextZ) then
                    cellBits |= 1 << (dir - 1)
                    bits[nextKey] = (bits[nextKey] or 0) | (1 << (getDirection(-offset[1], -offset[2]) - 1))

                    if not heights[nextKey] then
                        heights[nextKey] = nextZ
                        queue[#queue + 1] = nextKey
                    end
                end
            end
        end

        bits[key] = cellBits
    end

    local chars = {}

    for key = 0, size * size - 1 do
        local z = heights[key]
        local height = z and math.max(1, math.min(4095, math.floor((z - baseZ) / BAKE_Z_STEP + 0.5) + 1)) or 0
        local cellBits = bits[key] or 0

        chars[key + 1] = string.char(BAKE_CHAR + (height & 63), BAKE_CHAR + (height >> 6), BAKE_CHAR + (cellBits & 63), BAKE_CHAR + (cellBits >> 6))
    end

    local text = ("SWG1 %d %d %d %d %.2f\n"):format(minIx, minIy, size, size, baseZ) .. table.concat(chars)

    getBakes()[name] = parseBake(text)

    return text, #queue
end
