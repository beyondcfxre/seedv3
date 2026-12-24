--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local Timeline = m.Timeline
local Errors = m.MANAGE_ERRORS

local function actorOf(actor)
    if not actor then
        return '', 'Console'
    end

    return tostring(actor.source), actor:GetFullName() or actor:GetName()
end

local UI_ACTIONS <const> = {
    save = 'edit',
    paste = 'create',
    undo = 'restore',
}

local function uiAction(action)
    local verb = tostring(action or ''):match('%.(%w+)$') or tostring(action or '')

    return UI_ACTIONS[verb] or verb
end

local function toClientRow(row)
    local targetLabel = type(row.target) == 'table' and row.target.label or ''

    return {
        row.seq,
        row.at,
        uiAction(row.action),
        targetLabel,
        row.actorName or false,
        false,
        false,
        false,
        row.count or false,
    }
end

function Timeline.Add(actor, action, target, meta)
    local actorId, actorName = actorOf(actor)

    local row = {
        seq = m.Store.NextSequence(),
        at = os.time(),
        actorId = actorId,
        actorName = actorName,
        action = action,
        target = target,
        meta = meta,
        version = 1,
        count = 1,
    }

    m.Store.AddTimelineRow(row)

    local rowToUi = toClientRow(row)
    local playerIds = {}

    for playerId in pairs(m.Sessions.active) do
        playerIds[#playerIds + 1] = playerId
    end

    if #playerIds > 0 then
        m:EmitClients('timelineAdded', playerIds, { rowToUi }, false)
    end

    return row
end

local PAGE_SIZE <const> = 50

local function matches(row, query)
    local target = type(row.target) == 'table' and row.target or {}

    if query.before and row.seq >= query.before then
        return false
    end

    if query.target and target.kind ~= query.target then
        return false
    end

    if query.targetId and target.id ~= query.targetId then
        return false
    end

    if query.folderId and target.id ~= query.folderId and target.folderId ~= query.folderId then
        return false
    end

    if query.action and uiAction(row.action) ~= query.action then
        return false
    end

    if query.text and query.text ~= '' then
        local needle = query.text:lower()

        if not (tostring(target.label or ''):lower():find(needle, 1, true) or tostring(row.actorName or ''):lower():find(needle, 1, true)) then
            return false
        end
    end

    return true
end

function Timeline.Get(query)
    query = type(query) == 'table' and query or {}
    query.before = tonumber(query.before)

    local out, more = {}, false

    for _, row in ipairs(m.Store.GetTimelineRows()) do
        if matches(row, query) then
            if #out == PAGE_SIZE then
                more = true
                break
            end

            out[#out + 1] = row
        end
    end

    local rows = {}

    for i = 1, #out do
        rows[i] = toClientRow(out[i])
    end

    return { rows = rows, cursor = more and out[#out].seq or nil }
end

function Timeline.GetRow(seq)
    return m.Store.timeline[tonumber(seq) or -1] or m.Store.timeline[tostring(seq)]
end

function Timeline.GetEntry(seq, offset)
    local row = Timeline.GetRow(seq)

    if not row then
        return nil, Errors.TIMELINE_ENTRY_NOT_FOUND
    end

    local previous = row.meta and row.meta.previous
    local restorable = type(previous) == 'table' and previous.nodeId ~= nil and m.Store.nodes[previous.nodeId] ~= nil

    return {
        info = {},
        rows = {},
        total = 0,
        labels = {},
        restore = restorable and { ok = true } or { ok = false, why = Errors.TIMELINE_NOT_RESTORABLE },
        open = type(row.target) == 'table' and { kind = row.target.kind, id = row.target.id } or nil,
    }
end

function Timeline.GetLine(seq)
    local row = Timeline.GetRow(seq)

    if not row then
        return nil, Errors.TIMELINE_ENTRY_NOT_FOUND
    end

    return {
        seq = row.seq,
        text = ('%s %s'):format(uiAction(row.action), type(row.target) == 'table' and row.target.label or ''),
    }
end

function Timeline.Restore(seq, options, actor)
    local row = Timeline.GetRow(seq)

    if not row then
        return nil, Errors.TIMELINE_ENTRY_NOT_FOUND
    end

    local previous = row.meta and row.meta.previous

    if type(previous) ~= 'table' or not previous.nodeId then
        return nil, Errors.TIMELINE_NOT_RESTORABLE
    end

    local record = m.Store.nodes[previous.nodeId]

    if not record then
        return nil, Errors.TIMELINE_TARGET_MISSING
    end

    record.values = previous.values or record.values
    record.label = previous.label or record.label
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = tostring(actor.source)

    m.Store.SaveNode(record)
    m.Sync.Nodes({ record }, nil, actor)

    Timeline.Add(actor, 'timeline.restore', {
        kind = 'node',
        id = record.id,
        label = record.label,
    }, { restoredFrom = seq })

    return {
        label = record.label,
        warnings = {},
        nodeIds = { record.id },
    }
end

m.TimelineApi = Timeline
