--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local ERRORS = m.DELIVERY_ERRORS

local Rules = {}

Rules.RearDoors = { 2, 3, 5 }

local PARCEL <const> = { x = 0.6, y = 0.6, z = 0.348 }
local CARGO_MARGIN <const> = 0.1

local CARGO_LENGTH_SHARE <const> = 0.65
local RAISED_FLOOR <const> = 0.8
local ROOF_MARGIN <const> = 0.1
local PED_HEAD_OVER_ROOT <const> = 0.9

local STAND_BACK <const> = 0.4
local PED_ROOT_HEIGHT <const> = 1.0
local STACK_MAX <const> = 3

local LAYOUT_COLUMNS <const> = 3

Rules.Reach = 1.8
Rules.PromptLift = 0.45
Rules.ParcelHeight = PARCEL.z

local WAREHOUSE_EVENT <const> = 'delivery:warehouse:'
local GROUND_EVENT <const> = 'delivery:ground:'

local GROUND_GAP <const> = 0.5
local GROUND_CLEARANCE <const> = 0.45

local ALIVE <const> = { point = true, carried = true, ground = true, truck = true }

local STARTED <const> = { carried = true, ground = true, truck = true, stored = true, lost = true }

function Rules.Distance2D(a, b)
    local dx, dy = a.x - b.x, a.y - b.y

    return math.sqrt(dx * dx + dy * dy)
end

function Rules.WeightOf(lines)
    local weight = 0.0

    for i = 1, #lines do
        weight = weight + (tonumber(lines[i].weight) or 0.0) * lines[i].qty
    end

    return weight
end

function Rules.ValidateLines(lines, catalog, limits)
    if type(lines) ~= 'table' or #lines == 0 then
        return nil, ERRORS.INVALID
    end

    if #lines > limits.maxLines then
        return nil, ERRORS.TOO_MANY_LINES
    end

    local merged, byName = {}, {}
    local weight = 0.0

    for i = 1, #lines do
        local line = lines[i]

        if type(line) ~= 'table' or type(line.name) ~= 'string' then
            return nil, ERRORS.INVALID
        end

        local item = catalog[line.name]

        if not item then
            return nil, ERRORS.UNKNOWN_ITEM
        end

        local qty = type(line.qty) == 'number' and math.tointeger(line.qty) or nil

        if not qty or qty < 1 then
            return nil, ERRORS.BAD_QUANTITY
        end

        local entry = byName[line.name]

        if not entry then
            entry = { name = line.name, qty = 0 }
            byName[line.name] = entry
            merged[#merged + 1] = entry
        end

        if entry.qty + qty > (item.isUnique and 20 or limits.maxQty) then
            return nil, ERRORS.BAD_QUANTITY
        end

        entry.qty = entry.qty + qty
        weight = weight + (tonumber(item.weight) or 0.0) * qty
    end

    if limits.maxWeight and weight > limits.maxWeight then
        return nil, ERRORS.TOO_HEAVY
    end

    return merged
end

function Rules.Quote(lines, distance, fee)
    local subtotal = 0

    for i = 1, #lines do
        subtotal = subtotal + lines[i].price * lines[i].qty
    end

    local feeTotal = fee.base + math.ceil(math.max(distance, 0.0) / 1000.0 * fee.perKm - 1e-6)

    return subtotal, feeTotal, subtotal + feeTotal
end

function Rules.Reward(total, percent)
    percent = math.max(0, math.min(tonumber(percent) or 0, 100))

    return math.min(total, math.floor(total * percent / 100))
end

function Rules.Gross(lines, fee)
    local gross = {}
    local share = #lines > 0 and math.floor(fee / #lines) or 0

    for i = 1, #lines do
        gross[i] = lines[i].price * lines[i].qty + share
    end

    if #lines > 0 then
        gross[#lines] = gross[#lines] + (fee - share * #lines)
    end

    return gross
end

function Rules.GoodsOf(line)
    return line.price * line.qty
end

function Rules.FeeShareOf(line)
    return line.gross - Rules.GoodsOf(line)
end

function Rules.CartonKey(orderId, line)
    return ('%s:%d'):format(orderId, line)
end

function Rules.CartonOfKey(key)
    local orderId, line = key:match('^(.+):(%d+)$')
    return orderId, tonumber(line)
end

function Rules.WarehouseEventId(societyId)
    return WAREHOUSE_EVENT .. tostring(societyId)
end

function Rules.WarehouseSocietyId(id)
    return id:sub(#WAREHOUSE_EVENT + 1)
end

function Rules.IsWarehouseEvent(id)
    return type(id) == 'string' and id:sub(1, #WAREHOUSE_EVENT) == WAREHOUSE_EVENT
end

function Rules.GroundEventId(group)
    return GROUND_EVENT .. tostring(group)
end

function Rules.IsGroundEvent(id)
    return type(id) == 'string' and id:sub(1, #GROUND_EVENT) == GROUND_EVENT
end

function Rules.Enclosing(points)
    local x, y, z = 0.0, 0.0, 0.0
    for i = 1, #points do
        x, y, z = x + points[i].x, y + points[i].y, z + points[i].z
    end

    local center = { x = x / #points, y = y / #points, z = z / #points }
    local radius = 0.0

    for i = 1, #points do
        local dx, dy, dz = points[i].x - center.x, points[i].y - center.y, points[i].z - center.z

        radius = math.max(radius, math.sqrt(dx * dx + dy * dy + dz * dz))
    end

    return center, radius
end

function Rules.Layout(count, spacing)
    local columns = math.min(count, LAYOUT_COLUMNS)
    local rows = math.ceil(count / LAYOUT_COLUMNS)
    local offsets = {}

    for i = 1, count do
        local at = i - 1

        offsets[i] = {
            x = ((at % LAYOUT_COLUMNS) - (columns - 1) / 2) * spacing,
            y = ((at // LAYOUT_COLUMNS) - (rows - 1) / 2) * spacing
        }
    end

    return offsets
end

local GROUND_SPOTS <const> = Rules.Layout(9, GROUND_GAP)

table.sort(GROUND_SPOTS, function(a, b)
    local da, db = a.x * a.x + a.y * a.y, b.x * b.x + b.y * b.y
    if da ~= db then
        return da < db
    end

    if a.x ~= b.x then
        return a.x < b.x
    end

    return a.y < b.y
end)

local function isGroundFree(taken, x, y)
    for _, other in pairs(taken) do
        local dx, dy = other.x - x, other.y - y
        if dx * dx + dy * dy < GROUND_CLEARANCE * GROUND_CLEARANCE then
            return false
        end
    end

    return true
end

function Rules.GroundSpot(taken, at)
    for i = 1, #GROUND_SPOTS do
        local x, y = at.x + GROUND_SPOTS[i].x, at.y + GROUND_SPOTS[i].y

        if isGroundFree(taken, x, y) then
            return { x = x, y = y, z = at.z }
        end
    end

    return { x = at.x, y = at.y, z = at.z }
end

function Rules.IsAlive(parcels)
    for i = 1, #parcels do
        if ALIVE[parcels[i].state] then
            return true
        end
    end

    return false
end

function Rules.CountAtPoint(parcels)
    local count = 0

    for i = 1, #parcels do
        if parcels[i].state == 'point' then
            count = count + 1
        end
    end

    return count
end

function Rules.HasStarted(parcels)
    for i = 1, #parcels do
        if STARTED[parcels[i].state] then
            return true
        end
    end

    return false
end

function Rules.PointValue(gross, parcels)
    local value = 0

    for i = 1, #parcels do
        if parcels[i].state == 'point' then
            value = value + gross[i]
        end
    end

    return value
end

local function rowsInReach(height, level, gap)
    local rise = height + PARCEL.z * (level + 0.5) + Rules.PromptLift - PED_ROOT_HEIGHT
    local flat = Rules.Reach * Rules.Reach - rise * rise
    if flat <= 0 then
        return 0
    end

    return math.max(0, math.floor((math.sqrt(flat) - STAND_BACK - gap) / PARCEL.y + 0.5))
end

local function vanLayout(dims, floor, levels, rear, front)
    local deepest = math.floor((front - rear - CARGO_MARGIN) / PARCEL.y)
    local gap = rear - dims.min.y
    local bestRows, bestLevels, bestPlaces = 1, 1, 0

    for level = 1, levels do
        local rows = math.min(deepest, rowsInReach(floor - dims.min.z, level - 1, gap))

        if rows * level > bestPlaces then
            bestRows, bestLevels, bestPlaces = rows, level, rows * level
        end
    end

    return bestRows, bestLevels
end

local function snapped(value)
    return Utils.Math.Round(value / 0.05) * 0.05
end

local function medianOf(values)
    local count = #values
    if count == 0 then
        return nil
    end

    table.sort(values)

    local half = count // 2
    if count % 2 == 1 then
        return values[half + 1]
    end

    return (values[half] + values[half + 1]) / 2
end

local function averageOf(values)
    if #values == 0 then
        return nil
    end

    local sum = 0.0

    for i = 1, #values do
        sum = sum + values[i]
    end

    return sum / #values
end

function Rules.CargoAnchors(dims, probe)
    local length = dims.max.y - dims.min.y
    local lights, seatsY, seatsZ, wheels = {}, {}, {}, {}

    for i = 1, #probe.lights do
        local y = probe.lights[i]

        if y > dims.min.y - 0.05 and y < dims.min.y + length * 0.4 then
            lights[#lights + 1] = y
        end
    end

    for i = 1, #probe.seats do
        local seat = probe.seats[i]

        if seat.y > dims.min.y and seat.y < dims.max.y and seat.z > dims.min.z and seat.z < dims.max.z then
            seatsY[#seatsY + 1], seatsZ[#seatsZ + 1] = seat.y, seat.z
        end
    end

    for i = 1, #probe.wheels do
        local x = math.abs(probe.wheels[i])

        if x > 0.3 and x < (dims.max.x - dims.min.x) / 2 + 0.1 then
            wheels[#wheels + 1] = x
        end
    end

    local dome = probe.dome and probe.dome > dims.min.z and probe.dome < dims.max.z and probe.dome or nil
    local rear, seatY, seatZ, track = medianOf(lights), averageOf(seatsY), averageOf(seatsZ), averageOf(wheels)

    return {
        rear = rear and snapped(rear),
        seatY = seatY and snapped(seatY),
        seatZ = seatZ and snapped(seatZ),
        track = track and snapped(track),
        roofZ = dome and snapped(dome)
    }
end

function Rules.CargoGrid(dims, anchors, floorHeight)
    local floor = anchors.seatZ and anchors.seatZ - 0.42 or dims.min.z + floorHeight
    local roof = anchors.roofZ and anchors.roofZ + 0.15 or dims.max.z - 0.3
    local rear = anchors.rear and anchors.rear + 0.2 or dims.min.y + 0.5
    local front = anchors.seatY and anchors.seatY - 0.4 or dims.min.y + (dims.max.y - dims.min.y) * 0.6
    local halfTrack = anchors.track or (dims.max.x - dims.min.x) / 2 - 0.3
    local cols = math.max(1, math.floor((2 * halfTrack - 0.4) / PARCEL.x))
    local levels = math.max(1, math.min(STACK_MAX, math.floor((roof - CARGO_MARGIN - floor) / PARCEL.z)))
    local rows, reachLevels = vanLayout(dims, floor, levels, rear, front)

    return {
        cols = cols,
        rows = rows,
        levels = reachLevels,
        left = (anchors.track and 0 or (dims.min.x + dims.max.x) / 2) - cols * PARCEL.x / 2,
        rear = rear,
        floor = floor
    }
end

function Rules.GridCapacity(grid)
    return grid.cols * grid.rows * grid.levels
end

function Rules.CellOffset(grid, col, row, level)
    return {
        x = grid.left + PARCEL.x * (col + 0.5),
        y = grid.rear + PARCEL.y * (row + 0.5),
        z = grid.floor + PARCEL.z * (level + 0.5)
    }
end

function Rules.SlotCell(grid, slot)
    local at = slot - 1
    local perLevel = grid.cols * grid.rows
    return at % grid.cols, (at % perLevel) // grid.cols, at // perLevel
end

function Rules.IsInsideCargo(dims, at, slack)
    local cargoEnd = dims.min.y + (dims.max.y - dims.min.y) * CARGO_LENGTH_SHARE

    return at.x >= dims.min.x - slack and at.x <= dims.max.x + slack
        and at.y >= dims.min.y - slack and at.y <= cargoEnd + slack
        and at.z - PED_ROOT_HEIGHT >= dims.min.z + RAISED_FLOOR - slack
        and at.z + PED_HEAD_OVER_ROOT <= dims.max.z - ROOF_MARGIN + slack
end

function Rules.RestingHeight(cargo, x, y)
    local highest = nil

    for i = 1, #cargo do
        local entry = cargo[i]

        if entry.x and math.abs(entry.x - x) < PARCEL.x and math.abs(entry.y - y) < PARCEL.y and (not highest or entry.z > highest) then
            highest = entry.z
        end
    end

    return highest
end

function Rules.PlacementAt(cargo, at)
    local floor = at.z - PED_ROOT_HEIGHT
    local resting = Rules.RestingHeight(cargo, at.x, at.y)
    local z = resting and resting + PARCEL.z or floor + PARCEL.z / 2

    if z + PARCEL.z / 2 > floor + STACK_MAX * PARCEL.z + 0.01 then
        return nil
    end

    return { x = at.x, y = at.y, z = z }
end

function Rules.DropAbove(cargo, gone)
    for i = 1, #cargo do
        local entry = cargo[i]

        if entry.x and math.abs(entry.x - gone.x) < PARCEL.x and math.abs(entry.y - gone.y) < PARCEL.y and entry.z > gone.z then
            entry.z = entry.z - PARCEL.z
        end
    end
end

function Rules.FirstFreeSlot(used, max)
    local taken = {}

    for i = 1, #used do
        taken[used[i]] = true
    end

    for slot = 1, max do
        if not taken[slot] then
            return slot
        end
    end

    return nil
end

local function linesView(order)
    local lines = {}

    for i = 1, #order.lines do
        local line = order.lines[i]
        local parcel = order.parcels[i]

        lines[i] = { name = line.name, label = line.label, qty = line.qty, state = parcel.state, refund = parcel.refund, paid = parcel.refund and line.gross or nil }
    end

    return lines
end

function Rules.BuyerView(order, opts)
    return {
        id = order.id,
        status = order.status,
        buyer = order.payer.label,
        lines = linesView(order),
        subtotal = order.subtotal,
        fee = order.fee,
        total = order.total,
        weight = order.weight,
        point = order.point,
        queue = opts.queue,
        createdAt = order.createdAt,
        expiresAt = order.expiresAt,
        customer = order.customer.name,
        assignee = order.assignee and order.assignee.name or nil,
        canCancel = opts.cancel or nil
    }
end

function Rules.AgentView(order, opts)
    local assignee = order.assignee
    local mine = assignee ~= nil and assignee.characterId == opts.me

    return {
        id = order.id,
        status = order.status,
        buyer = order.payer.label,
        cartons = #order.lines,
        lines = mine and linesView(order) or nil,
        weight = order.weight,
        dest = mine and { x = order.dest.x, y = order.dest.y } or nil,
        point = order.point,
        queue = opts.queue,
        createdAt = order.createdAt,
        expiresAt = order.expiresAt,
        assignee = assignee and assignee.name or nil,
        assignedToMe = mine or nil,
        canAccept = opts.accept or nil,
        canRelease = mine and not Rules.HasStarted(order.parcels) or nil
    }
end

local function lowerFirst(a, b)
    return a:lower() < b:lower()
end

local function sortedUnique(labels)
    table.sort(labels, lowerFirst)

    local unique = {}

    for i = 1, #labels do
        if labels[i] ~= unique[#unique] then
            unique[#unique + 1] = labels[i]
        end
    end

    return unique
end

local function categoryOf(node)
    return type(node.category) == 'string' and node.category:match('^%s*(.-)%s*$') or ''
end

function Rules.AssembleCatalog(nodes, getItem, scale)
    local ordered, list, byName, labels = {}, {}, {}, {}

    for i = 1, #nodes do
        ordered[i] = nodes[i]
    end

    table.sort(ordered, function(a, b)
        return tostring(a.id) < tostring(b.id)
    end)

    for _, node in ipairs(ordered) do
        local category = categoryOf(node)
        local label = category ~= '' and (labels[category:lower()] or category) or nil

        if label then
            labels[label:lower()] = label
        end

        for i = 1, #node.items do
            local entry = node.items[i]
            local item = type(entry.name) == 'string' and getItem(entry.name)

            if item then
                local price = scale(tonumber(entry.price) or 0)
                local line = byName[entry.name]

                if not line then
                    line = {
                        name = entry.name,
                        label = item.label or entry.name,
                        price = price,
                        weight = tonumber(item.weight) or 0.0,
                        isUnique = item.isUnique and true or nil,
                        categories = {}
                    }

                    byName[entry.name] = line
                    list[#list + 1] = line
                end

                line.price = math.min(line.price, price)

                if label then
                    line.categories[#line.categories + 1] = label
                end
            end
        end
    end

    table.sort(list, function(a, b)
        return a.label < b.label
    end)

    for i = 1, #list do
        local categories = sortedUnique(list[i].categories)

        list[i].categories = #categories > 0 and categories or nil
    end

    local names = {}

    for _, label in pairs(labels) do
        names[#names + 1] = label
    end

    return list, byName, sortedUnique(names)
end

m.DeliveryRules = Rules
