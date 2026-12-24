--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local History = m.History
local Errors = m.MANAGE_ERRORS

function History.Peek(playerId)
    return m.Sessions.Peek(playerId)
end

function History.Push(player, action)
    m.Sessions.PushHistory(player.source, action)
end

function History.Snapshot(record)
    return {
        kind = 'node',
        id = record.id,
        nodeType = record.nodeType,
        folderId = record.folderId,
        label = record.label,
        disabled = record.disabled,
        values = Utils.Table.DeepClone(record.values or {}),
    }
end

function History.PushSnapshots(player, label, snapshots)
    History.Push(player, { label = label, snapshots = snapshots })
end

local function restore(snapshot, player, changed)
    if snapshot.kind == 'created' then
        local record = m.Store.nodes[snapshot.id]

        if record then
            m.Store.DeleteNodeRecord(snapshot.id)
            m.Init.Invalidate(record.nodeType)
            m.Sync.Nodes(nil, { { id = record.id, nodeType = record.nodeType, folderId = record.folderId } }, player)
            changed.reloadTree = true
        end

        return
    end

    local record = m.Store.nodes[snapshot.id]

    if record then
        record.values = snapshot.values or record.values
        record.label = snapshot.label or record.label
        record.folderId = snapshot.folderId or record.folderId
        record.disabled = snapshot.disabled == true
        record.version = (record.version or 1) + 1
        record.updatedAt = os.time()
        record.lastActor = tostring(player.source)

        m.Store.SaveNode(record)
        m.Sync.Nodes({ record }, nil, player)
    else
        record = {
            id = snapshot.id,
            nodeType = snapshot.nodeType,
            folderId = snapshot.folderId or 'root',
            label = snapshot.label or snapshot.id,
            disabled = snapshot.disabled == true,
            version = 1,
            values = snapshot.values or {},
            createdAt = os.time(),
            updatedAt = os.time(),
        }

        m.Store.SaveNode(record)
        m.Sync.Nodes({ record }, nil, player)
        changed.reloadTree = true
    end

    changed.nodeIds[#changed.nodeIds + 1] = snapshot.id
end

function History.Undo(player)
    local action = m.Sessions.PopHistory(player.source)

    if not action then
        return nil, Errors.NODE_NOT_FOUND
    end

    local changed = { nodeIds = {}, reloadTree = false }
    local snapshots = action.snapshots or { action.snapshot }

    for i = #snapshots, 1, -1 do
        restore(snapshots[i], player, changed)
    end

    m.Timeline.Add(player, 'history.undo', {
        kind = 'node',
        id = snapshots[1] and snapshots[1].id or '',
        label = action.label or '',
    })

    return {
        label = action.label or '',
        peek = History.Peek(player.source),
        nodeIds = changed.nodeIds,
        reloadTree = changed.reloadTree,
    }
end

function History.WithSnapshot(player, nodeId, label, fn)
    local record = nodeId and m.Store.nodes[nodeId] or nil
    local snapshot = record and History.Snapshot(record) or nil
    local result = fn()

    if snapshot then
        History.Push(player, { label = label, snapshots = { snapshot } })
    end

    return result
end
