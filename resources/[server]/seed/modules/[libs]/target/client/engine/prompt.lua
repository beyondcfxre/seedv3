--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')

local Context = m.Context
local Registry = m.core.registry
local Resolve = m.core.resolve
local Validate = m.core.validate
Validate.Own()

local Prompts = {}
m.core.prompt = Prompts

local player = CPlayer()

local SYNC_MS <const> = 250

local EVALUATE_MS <const> = 100
local HINT_EVALUATE_MS <const> = 250

local ENTITY_HINT_FACTOR <const> = 2.5
local ZONE_HINT_FACTOR <const> = 4.0

local ENTER_MARGIN <const> = 40.0
local LEAVE_MARGIN <const> = 80.0

local MODEL_SCAN_MOVE <const> = 3.0
local MODEL_SCAN_MS <const> = 5000

local slots = {}

local promptModels = {}

local modelEntities = {}

local function bySeq(a, b)
    return a.seq < b.seq
end

local function farthest(options, reach)
    for i = 1, #options do
        local option = options[i]
        local distance = option.distance

        if distance and distance > reach then
            reach = distance
        end

        if option.children then
            reach = farthest(option.children, reach)
        end
    end

    return reach
end

local function reachOf(target)
    return farthest(target.options, target.distance)
end

local ORIGIN <const> = { x = 0.0, y = 0.0, z = 0.0 }

local ZONE_PROMPT_OFFSET <const> = { x = 0.0, y = 0.0, z = 1.0 }

local function zoneAnchor(zone)
    local coords, offset = zone.shape.coords, zone.promptOffset or ZONE_PROMPT_OFFSET

    return vec3(coords.x + offset.x, coords.y + offset.y, coords.z + offset.z)
end

local function evaluate(slot, prompt, distance)
    local version, now = Registry.version, GetGameTimer()
    local hintOnly = distance > (prompt.range or slot.reach)
    local ttl = hintOnly and HINT_EVALUATE_MS or EVALUATE_MS

    if slot.state and slot.hintOnly == hintOnly and slot.evaluatedVersion == version and now - slot.evaluatedAt < ttl then
        return slot.state.enabled
    end

    slot.evaluatedVersion, slot.evaluatedAt = version, now
    slot.hintOnly = hintOnly

    local entity = slot.entity or 0

    if m.IsPaused() or (slot.zone and slot.zone.helpPaused) or (slot.entity and not DoesEntityExist(entity)) then
        slot.state = Resolve.Hidden

        return false
    end

    local coords = slot.entity and GetEntityCoords(entity) or slot.anchor
    local isSelf = entity ~= 0 and entity == player.Ped
    local ctx = slot.ctx
    if ctx then
        ctx.entity = entity
        ctx.coords = coords
        ctx.distance = distance
        ctx.isSelf = isSelf
        ctx.target = nil
        ctx.option = nil
    else
        ctx = Context.New({
            entity = entity,
            coords = coords,
            distance = distance,
            isSelf = isSelf
        })
        slot.ctx = ctx
    end

    local entries, title = Resolve.Run(slot.targets, ctx, nil, hintOnly)
    local state = Resolve.Prompt(entries, title)

    slot.entries, slot.title, slot.state = entries, title, state
    prompt:SetText(state.text)

    return state.enabled
end

local function interact(slot)
    local state = slot.state

    if not state or not state.enabled or slot.hintOnly or player.Dead then
        return
    end

    if state.direct then
        local c = slot.ctx
        state.direct:Select(Context.New({
            entity = c.entity,
            coords = c.coords,
            distance = c.distance,
            isSelf = c.isSelf,
        }))
    else
        m.OpenMenu(slot.entries, slot.title, slot.entity or 0, slot.ctx.coords)
    end
end

local function refresh(slot)
    local reach, hint = 0, 0

    for i = 1, #slot.targets do
        local target = slot.targets[i]
        local targetReach = reachOf(target)

        reach = math.max(reach, targetReach)
        hint = math.max(hint, target.hintDistance or targetReach * (slot.zone and ZONE_HINT_FACTOR or ENTITY_HINT_FACTOR))
    end

    local primary = slot.targets[1]

    slot.reach, slot.hint, slot.control, slot.flat = reach, hint, primary.promptControl, primary.promptFlat == true
    slot.driverDistance = primary.promptDriverDistance

    if slot.zone then
        slot.anchor = zoneAnchor(slot.zone)
    else
        slot.bone = primary.promptBone
    end

    local prompt = slot.prompt

    if prompt then
        prompt.distance, prompt.hintDistance, prompt.flat = reach, hint, slot.flat
        prompt.driverDistance = slot.driverDistance

        if prompt.control ~= slot.control then
            prompt:SetControl(slot.control)
        end

        if slot.zone then
            prompt.coords = slot.anchor
        end
    end
end

local function createSlot(anchor)
    return { key = anchor.key, entity = anchor.entity, zone = anchor.zone, offset = anchor.offset, targets = anchor.targets }
end

local function createPrompt(slot)
    local options = {
        text = '',
        control = slot.control,
        distance = slot.reach,
        hintDistance = slot.hint,
        flat = slot.flat,
        driverDistance = slot.driverDistance,
        bone = slot.bone,
        offset = slot.offset,
        enabled = function(prompt, distance)
            return evaluate(slot, prompt, distance)
        end,
        onInteract = function()
            interact(slot)
        end
    }

    if slot.entity then
        options.entity = slot.entity
    else
        options.coords = slot.anchor
    end

    return GAME.AddPrompt3D(options)
end

local function isNear(slot, playerX, playerY, playerZ)
    local x, y, z = nil, nil, nil

    if slot.zone then
        local anchor = slot.anchor

        x, y, z = anchor.x, anchor.y, anchor.z
    elseif DoesEntityExist(slot.entity) then
        local entityCoords = GetEntityCoords(slot.entity)

        x, y, z = entityCoords.x, entityCoords.y, entityCoords.z
    end

    if not x then
        return false
    end

    local range = slot.hint + (slot.prompt and LEAVE_MARGIN or ENTER_MARGIN)
    local dx, dy, dz = playerX - x, playerY - y, playerZ - z

    return (dx * dx) + (dy * dy) + (dz * dz) <= range * range
end

local shown = {}

local function makePrompts(candidates, playerX, playerY, playerZ)
    for slot in pairs(candidates) do
        if not slot.prompt and isNear(slot, playerX, playerY, playerZ) then
            slot.prompt = createPrompt(slot)
            shown[slot] = true
        end
    end
end

local entitySlots = {}

local CELL_SIZE <const> = 100.0

local zoneCells = {}

local function cellOf(cellX, cellY)
    return cellX * 4096 + cellY
end

local NO_SLOTS <const> = {}

local function cull()
    local coords = player.Coords
    local playerX, playerY, playerZ = coords.x, coords.y, coords.z

    for slot in pairs(shown) do
        if not isNear(slot, playerX, playerY, playerZ) then
            slot.prompt:Remove()
            slot.prompt = nil
            shown[slot] = nil
        end
    end

    makePrompts(entitySlots, playerX, playerY, playerZ)

    local cell = zoneCells[cellOf(math.floor(playerX / CELL_SIZE), math.floor(playerY / CELL_SIZE))]

    makePrompts(cell or NO_SLOTS, playerX, playerY, playerZ)
end

local function entityKey(entity, bone, offset)
    if not bone and not offset then
        return entity
    end

    offset = offset or ORIGIN

    return ('%d:%s:%.3f:%.3f:%.3f'):format(entity, tostring(bone), offset.x, offset.y, offset.z)
end

local function addEntityAnchor(anchors, target, entity)
    local offset = target.promptOffset

    if type(offset) == 'function' then
        offset = offset(entity)
    end

    local key = entityKey(entity, target.promptBone, offset)
    local anchor = anchors[key]

    if not anchor then
        anchor = { key = key, entity = entity, offset = offset, targets = {} }
        anchors[key] = anchor
    end

    anchor.targets[#anchor.targets + 1] = target
end

local function anchorsOf(target)
    local anchors = {}

    if target.destroyed or target.mode == 'eye' or not Registry.Targets()[target] then
        return anchors
    end

    if target.kind == 'entity' then
        for entity in pairs(target.entities) do
            addEntityAnchor(anchors, target, entity)
        end
    elseif target.kind == 'model' then
        for entity, model in pairs(modelEntities) do
            if target.models[model] then
                addEntityAnchor(anchors, target, entity)
            end
        end
    elseif target.kind == 'zone' then
        anchors[target] = { key = target, zone = target, targets = { target } }
    end

    return anchors
end

local function removeTarget(list, target)
    for i = #list, 1, -1 do
        if list[i] == target then
            table.remove(list, i)

            return
        end
    end
end

local slotKeysOf = {}

local function leaveCells(slot)
    local cells = slot.cells or NO_SLOTS

    for i = 1, #cells do
        zoneCells[cells[i]][slot] = nil
    end

    slot.cells = nil
end

local function place(slot)
    if not slot.zone then
        entitySlots[slot] = true

        return
    end

    leaveCells(slot)

    local anchor, range = slot.anchor, slot.hint + ENTER_MARGIN
    local cells = {}

    for cellX = math.floor((anchor.x - range) / CELL_SIZE), math.floor((anchor.x + range) / CELL_SIZE) do
        for cellY = math.floor((anchor.y - range) / CELL_SIZE), math.floor((anchor.y + range) / CELL_SIZE) do
            local key = cellOf(cellX, cellY)
            local cell = zoneCells[key] or {}

            cell[slot] = true
            zoneCells[key] = cell
            cells[#cells + 1] = key
        end
    end

    slot.cells = cells
end

local function syncSlots(changed)
    local touchedKeys = {}

    for target in pairs(changed) do
        local keys = slotKeysOf[target]

        if keys then
            for i = 1, #keys do
                removeTarget(slots[keys[i]].targets, target)
                touchedKeys[keys[i]] = true
            end
        end

        keys = {}

        for key, anchor in pairs(anchorsOf(target)) do
            local slot = slots[key]

            if slot then
                slot.targets[#slot.targets + 1] = target
            else
                slots[key] = createSlot(anchor)
            end

            keys[#keys + 1] = key
            touchedKeys[key] = true
        end

        slotKeysOf[target] = keys[1] and keys or nil
    end

    for key in pairs(touchedKeys) do
        local slot = slots[key]

        if slot.targets[1] then
            table.sort(slot.targets, bySeq)
            refresh(slot)
            place(slot)
        else
            if slot.prompt then
                slot.prompt:Remove()
            end

            leaveCells(slot)
            entitySlots[slot] = nil
            shown[slot] = nil
            slots[key] = nil
        end
    end
end

local function wantedModels()
    local models = {}

    for target in pairs(Registry.Targets()) do
        if target.kind == 'model' and not target.destroyed and target.mode ~= 'eye' then
            for model in pairs(target.models) do
                models[model] = true
            end
        end
    end

    return models
end

local function scanModels()
    if next(promptModels) == nil or not SEED.ShouldRescanObjects('targetPrompts', player.Coords, MODEL_SCAN_MOVE, MODEL_SCAN_MS) then
        return false
    end

    local objects <const> = SEED.GetStaticObjects(4000, player.Coords)
    local found, changed = {}, false

    for i = 1, #objects do
        local object <const> = objects[i]
        local model <const> = GetEntityModel(object)

        if promptModels[model] then
            found[object] = model
            changed = changed or not modelEntities[object]
        end
    end

    for entity in pairs(modelEntities) do
        changed = changed or not found[entity]
    end

    modelEntities = found

    return changed
end

function Prompts.Sync()
    local changed = Registry.TakeChanged()

    if changed then
        promptModels = wantedModels()
    end

    if scanModels() then
        changed = changed or {}

        for target in pairs(Registry.Targets()) do
            if target.kind == 'model' then
                changed[target] = true
            end
        end
    end

    if changed then
        syncSlots(changed)
    end

    cull()
end

function Prompts.Describe(entity)
    local lines = {}

    for _, slot in pairs(slots) do
        if slot.entity == entity then
            local prompt = slot.prompt or {}

            lines[#lines + 1] = ('slot: %d target(s), reach %s, hint %s, bone %s, offset %s, evaluatedAt %s, enabled %s, text "%s" | driver prompt: %s, shown %s, reachable %s, presence %s, drawCoords %s'):format(
                #slot.targets, tostring(slot.reach), tostring(slot.hint), tostring(slot.bone), tostring(slot.offset), tostring(slot.evaluatedAt), tostring(slot.state and slot.state.enabled), slot.state and slot.state.text or '-',
                tostring(slot.prompt ~= nil), tostring(prompt.shown), tostring(prompt.reachable), tostring(prompt.presence), tostring(prompt.drawCoords)
            )
        end
    end

    return lines
end

function m.HasPrompt()
    for slot in pairs(shown) do
        if slot.prompt.focused then
            return true
        end
    end

    return false
end

m:Thread(function()
    while true do
        Prompts.Sync()
        Wait(SYNC_MS)
    end
end)
