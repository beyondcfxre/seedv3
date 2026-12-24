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

local Resolve = {}
m.core.resolve = Resolve

local reported = setmetatable({}, { __mode = 'k' })
local warnedNoReason = setmetatable({}, { __mode = 'k' })

local function report(owner, what, fn, err)
    if not reported[fn] then
        reported[fn] = true
        IO.Warn(('target: %s of %s raised an error, it is treated as false: %s'):format(what, tostring(owner), tostring(err)))
    end
end

local function safeCall(owner, what, fn, ctx)
    local ok, first, second = pcall(fn, ctx, owner)

    if ok then
        return true, first, second
    end

    report(owner, what, fn, first)

    return false
end

local function passes(fn, owner, what, ctx)
    if not fn then
        return true
    end

    local ok, value = pcall(fn, ctx, owner)

    if ok then
        return value and true or false
    end

    report(owner, what, fn, value)

    return false
end

local function before(a, b)
    local orderA, orderB = a.option.order, b.option.order

    if orderA ~= orderB then
        return orderA < orderB
    end

    return a.option.seq < b.option.seq
end

local function sortNodes(nodes)
    for i = 2, #nodes do
        if before(nodes[i], nodes[i - 1]) then
            table.sort(nodes, before)

            return
        end
    end
end

local function hide(trace, owner, why, ...)
    trace[#trace + 1] = { owner = owner, why = select('#', ...) > 0 and why:format(...) or why }
end

local function evalOption(option, target, ctx, parent, trace, hintOnly)
    if option.removed then
        if trace then hide(trace, option, 'removed') end

        return nil
    end

    if not option.visible then
        if trace then hide(trace, option, 'SetVisible(false)') end

        return nil
    end

    local distance = option.distance or (parent and parent.distance or target.distance)

    if not hintOnly and (ctx.distance or 0) > distance then
        if trace then hide(trace, option, 'too far: %.2f > %.2f', ctx.distance, distance) end

        return nil
    end

    if not passes(option.showFn, option, 'ShowWhen', ctx) then
        if trace then hide(trace, option, 'ShowWhen is false') end

        return nil
    end

    local node = {
        option = option,
        level = parent and parent.level + 1 or 0,
        distance = distance,
        label = false,
        icon = option.icon,
        locked = (parent and parent.locked or option.locked) and true or false,
        reason = (option.locked and option.lockReason) or (parent and parent.reason),
        folder = false
    }

    if not node.locked and option.unlockFn then
        local ok, unlocked, reason = safeCall(option, 'UnlockWhen', option.unlockFn, ctx)

        if not ok or not unlocked then
            node.locked = true
            node.reason = (ok and reason) or option.lockReason

            if ok and not node.reason and not warnedNoReason[option.unlockFn] then
                warnedNoReason[option.unlockFn] = true
                IO.Warn(('target: UnlockWhen of %s locked it without a reason, return one: return false, "what is needed"'):format(tostring(option)))
            end
        end
    end

    local children = option.children

    if children and #children > 0 then
        local shown = {}

        for i = 1, #children do
            local child = evalOption(children[i], target, ctx, node, trace, hintOnly)

            if child then
                shown[#shown + 1] = child
            end
        end

        if #shown == 0 then
            if trace then hide(trace, option, 'no sub-option is shown') end

            return nil
        end

        sortNodes(shown)
        node.children, node.folder = shown, true
    end

    return node
end

local function labelOf(option, ctx)
    local label = option.label

    if type(label) == 'string' then
        return label
    end

    if type(label) == 'function' then
        local ok, value = safeCall(option, 'SetLabel', label, ctx)
        label = ok and value or nil
    end

    return label ~= nil and tostring(label) or '?'
end

local function flatten(nodes, out, ctx)
    for i = 1, #nodes do
        local node = nodes[i]
        local children = node.children

        node.label = labelOf(node.option, ctx)
        node.children = nil
        out[#out + 1] = node

        if children then
            flatten(children, out, ctx)
        end
    end
end

local function pickTitle(nodes, ctx)
    local best = nil

    for i = 1, #nodes do
        local target = nodes[i].option.target

        if target.title ~= nil and (not best or target.seq < best.seq) then
            best = target
        end
    end

    if not best then
        return nil
    end

    local title = best.title

    if type(title) == 'function' then
        local ok, value = safeCall(best, 'SetTitle', title, ctx)

        return ok and value ~= nil and tostring(value) or nil
    end

    return title
end

local EMPTY_ENTRIES <const> = {}

function Resolve.Run(targets, ctx, trace, hintOnly)
    local nodes = nil

    for i = 1, #targets do
        local target = targets[i]

        if target.destroyed then
            if trace then hide(trace, target, 'destroyed') end
        elseif target.paused then
            if trace then hide(trace, target, 'paused') end
        elseif target:_excludes(ctx) then
            if trace then hide(trace, target, 'excluded: own ped, or not on the aimed bone (%s)', tostring(ctx.bone)) end
        elseif not passes(target.showFn, target, 'ShowWhen', ctx) then
            if trace then hide(trace, target, 'target ShowWhen is false') end
        else
            local options = target.options

            for j = 1, #options do
                local node = evalOption(options[j], target, ctx, nil, trace, hintOnly)

                if node then
                    if not nodes then
                        nodes = {}
                    end
                    nodes[#nodes + 1] = node
                end
            end
        end
    end

    if not nodes then
        return EMPTY_ENTRIES, nil
    end

    sortNodes(nodes)

    for i = 1, #nodes do
        if nodes[i].option.exclusive then
            if trace then
                for j = 1, #nodes do
                    if j ~= i then
                        hide(trace, nodes[j].option, 'replaced by the exclusive option %s', tostring(nodes[i].option))
                    end
                end
            end

            nodes = { nodes[i] }
            break
        end
    end

    local entries = {}
    flatten(nodes, entries, ctx)

    return entries, pickTitle(nodes, ctx)
end

local HIDDEN <const> = { enabled = false, text = '' }

Resolve.Hidden = HIDDEN

function Resolve.Prompt(entries, title)
    local roots, firstUnlocked = 0, nil

    for i = 1, #entries do
        local entry = entries[i]

        if entry.level == 0 then
            roots = roots + 1

            if not entry.locked and not firstUnlocked then
                firstUnlocked = entry
            end
        end
    end

    if not firstUnlocked then
        return HIDDEN
    end

    local direct = nil

    if roots == 1 and not firstUnlocked.folder then
        direct = firstUnlocked.option
    end

    return { enabled = true, text = title or firstUnlocked.label, direct = direct }
end

Resolve.Gate = passes
