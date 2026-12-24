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

local Nodes = m.Nodes
local Errors = m.MANAGE_ERRORS
local Permissions = m.EditorPermissions

local function canModify(player)
    return m.HasEditorAccess(player)
end

local function bump(record, values, actor)
    record.values = values
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = actor and tostring(actor.source) or record.lastActor
end

function Nodes.Payload(record, withPosition)
    local node = {
        id = record.id,
        nodeId = record.id,
        nodeType = record.nodeType,
        nodeLabel = record.label,
        label = record.label,
        nodeDisabled = record.disabled == true,
        disabled = record.disabled == true,
        folderId = record.folderId or 'root',
        version = record.version or 1,
    }

    local position = nil

    if withPosition then
        local coords = m.Store.ResolveCoords(record)

        if coords then
            position = { x = coords.x, y = coords.y, z = coords.z }
        end
    end

    return node, record.values or {}, position, {}
end

function Nodes.Get(nodeId, withPosition)
    local record = m.Store.nodes[nodeId]

    if not record then
        return nil
    end

    return Nodes.Payload(record, withPosition == true)
end

function Nodes.GetMany(nodeIds)
    local out = {}

    for i = 1, #(nodeIds or {}) do
        local record = m.Store.nodes[nodeIds[i]]

        if record then
            local node, fields = Nodes.Payload(record, false)
            out[record.id] = { node = node, fieldValues = fields }
        end
    end

    return out
end

function Nodes.ApplyFields(record, fields, actor)
    local merged = Utils.Table.DeepClone(record.values or {})

    for key, value in pairs(fields) do
        merged[key] = value
    end

    local ok, values = m.Store.SerializeValues(record.nodeType, merged, false)

    if not ok then
        return false, Errors.INVALID_NODE_FIELD_VALUES
    end

    local label = values.label or values.name

    bump(record, values, actor)

    if type(label) == 'string' and label ~= '' then
        record.label = label:sub(1, m.MAX_NAME_LENGTH)
    end

    m.Store.SaveNode(record)

    return true, values
end

function Nodes.Create(nodeType, fields, folderId, actor, label)
    if not m.WorldRoot.nodeManagers[nodeType] then
        return nil, Errors.NODE_STATE_MISMATCH
    end

    if not canModify(actor) then
        return nil, Errors.INSUFFICIENT_PERMISSION
    end

    if folderId and folderId ~= 'root' and not m.Store.GetFolder(folderId) then
        return nil, Errors.DATABASE_ERROR_OR_DEST_FOLDER_NOT_FOUND
    end

    local ok, values = m.Store.SerializeValues(nodeType, fields or {}, false)

    if not ok then
        return nil, Errors.INVALID_NODE_FIELD_VALUES
    end

    local name = (type(label) == 'string' and label ~= '' and label) or values.label or values.name or nodeType
    local record = {
        id = DB.GenerateId(),
        nodeType = nodeType,
        folderId = folderId or 'root',
        label = tostring(name):sub(1, m.MAX_NAME_LENGTH),
        disabled = false,
        version = 1,
        values = values,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = tostring(actor:GetAccountId() or actor.source),
        lastActor = tostring(actor.source),
    }

    m.Store.SaveNode(record)
    return record
end

function Nodes.Rename(nodeId, label, actor)
    local record = m.Store.nodes[nodeId]

    if not record then
        return nil, Errors.NODE_NOT_FOUND
    end

    if not canModify(actor) then
        return nil, Errors.INSUFFICIENT_PERMISSION
    end

    label = m.Values.CleanName(label)

    if not label then
        return nil, Errors.INVALID_NAME
    end

    record.label = label
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = tostring(actor.source)

    m.Store.SaveNode(record)
    m.Timeline.Add(actor, 'node.rename', { kind = 'node', id = nodeId, label = label })
    m.Sync.Nodes({ record }, nil, actor)

    return label
end

function Nodes.Delete(nodeId, actor)
    local record = m.Store.nodes[nodeId]

    if not record then
        return false, Errors.NODE_NOT_FOUND
    end

    if not canModify(actor) then
        return false, Errors.INSUFFICIENT_PERMISSION
    end

    m.Store.DeleteNodeRecord(nodeId)
    m.Init.Invalidate(record.nodeType)
    m.Timeline.Add(actor, 'node.delete', { kind = 'node', id = nodeId, label = record.label })
    m.Sync.Nodes(nil, { { id = nodeId, nodeType = record.nodeType, folderId = record.folderId } }, actor)

    return true
end

function Nodes.Move(nodeId, folderId, actor)
    local record = m.Store.nodes[nodeId]

    if not record then
        return false, Errors.NODE_NOT_FOUND
    end

    if folderId and folderId ~= 'root' and not m.Store.GetFolder(folderId) then
        return false, Errors.DATABASE_ERROR_OR_DEST_FOLDER_NOT_FOUND
    end

    record.folderId = folderId or 'root'
    record.version = (record.version or 1) + 1
    record.updatedAt = os.time()
    record.lastActor = tostring(actor.source)

    m.Store.SaveNode(record)
    m.Timeline.Add(actor, 'node.move', { kind = 'node', id = nodeId, label = record.label })
    m.Sync.Nodes({ record }, nil, actor)

    return true
end

local function itemRef(item)
    if type(item) == 'table' then
        return item.kind == 'folder' and 'folder' or 'node', item.id or item.nodeId
    end

    return 'node', item
end

function Nodes.SetDisabled(items, disabled, actor)
    local errors, changed, failed, updated = {}, {}, {}, {}

    for _, item in ipairs(type(items) == 'table' and items or {}) do
        local kind, id = itemRef(item)

        if kind == 'folder' then
            local ok, err = m.Folders.SetDisabled(id, disabled, actor)

            if ok then
                changed[#changed + 1] = { kind = 'folder', id = id }
            else
                errors[#errors + 1] = err
            end
        else
            local record = type(id) == 'string' and m.Store.nodes[id] or nil

            if not record then
                failed[#failed + 1] = tostring(id)
                errors[#errors + 1] = Errors.NODE_NOT_FOUND
            else
                record.disabled = disabled == true
                record.version = (record.version or 1) + 1
                record.updatedAt = os.time()
                record.lastActor = tostring(actor.source)
                m.Store.SaveNode(record)
                m.Timeline.Add(actor, disabled and 'node.disable' or 'node.enable', { kind = 'node', id = id, label = record.label })
                updated[#updated + 1] = record
                changed[#changed + 1] = { kind = 'node', id = id }
            end
        end
    end

    m.Sync.Nodes(updated, nil, actor)

    return { changed = changed, failed = failed, errors = errors }
end

function Nodes.SaveBatch(batch, actor)
    local outcome = {
        nodes = {},
        creates = {},
        settings = {},
        errors = { nodes = {}, creates = {}, settings = {} },
        snapshots = {},
    }

    if not canModify(actor) then
        return { failure = Errors.INSUFFICIENT_PERMISSION }
    end

    local updated, removed = {}, {}

    for masterId, entry in pairs(type(batch.nodes) == 'table' and batch.nodes or {}) do
        local record = m.Store.nodes[masterId]
        local edit = type(entry) == 'table' and type(entry.edits) == 'table' and entry.edits[masterId] or nil
        local version = type(entry) == 'table' and tonumber(entry.version) or nil

        if not record then
            outcome.errors.nodes[masterId] = Errors.NODE_NOT_FOUND
        elseif version and version > 0 and version ~= (record.version or 1) then
            outcome.errors.nodes[masterId] = Errors.NODE_VERSION_STALE
        elseif type(edit) ~= 'table' or type(edit.fields) ~= 'table' then
            outcome.errors.nodes[masterId] = Errors.INVALID_NODE_FIELD_VALUES
        else
            local snapshot = m.History.Snapshot(record)
            local ok, values = Nodes.ApplyFields(record, edit.fields, actor)

            if not ok then
                outcome.errors.nodes[masterId] = values
            else
                outcome.snapshots[#outcome.snapshots + 1] = snapshot
                m.Timeline.Add(actor, 'node.save', { kind = 'node', id = masterId, label = record.label }, { previous = { nodeId = masterId, values = snapshot.values, label = snapshot.label } })
                updated[#updated + 1] = record

                local node = Nodes.Payload(record, false)
                outcome.nodes[masterId] = { version = record.version, node = node, fieldValues = values }
            end
        end
    end

    for _, create in ipairs(type(batch.creates) == 'table' and batch.creates or {}) do
        local ref = type(create) == 'table' and create.ref or nil
        local record, err = nil, Errors.INVALID_NODE_FIELD_VALUES

        if ref ~= nil then
            record, err = Nodes.Create(create.nodeType, create.fields, create.folderId, actor, create.label)
        end

        if ref ~= nil and not record then
            outcome.errors.creates[ref] = err
        elseif record then
            outcome.snapshots[#outcome.snapshots + 1] = { kind = 'created', id = record.id }
            m.Timeline.Add(actor, 'node.create', { kind = 'node', id = record.id, label = record.label })
            updated[#updated + 1] = record

            local replaced = type(create.replaces) == 'string' and m.Store.nodes[create.replaces] or nil

            if replaced then
                outcome.snapshots[#outcome.snapshots + 1] = m.History.Snapshot(replaced)
                m.Store.DeleteNodeRecord(replaced.id)
                m.Init.Invalidate(replaced.nodeType)
                removed[#removed + 1] = { id = replaced.id, nodeType = replaced.nodeType, folderId = replaced.folderId }
            end

            local node = Nodes.Payload(record, false)
            outcome.creates[ref] = { node = node, fieldValues = record.values, version = record.version }
        end
    end

    if next(batch.settings or {}) then
        local result = m.Settings.SaveBatch(batch.settings, actor)
        outcome.settings = result.settings
        outcome.errors.settings = result.errors
    end

    m.Sync.Nodes(updated, removed, actor)

    return outcome
end

function Nodes.Paste(items, mode, targetFolderId, overrides, actor)
    local result = { errors = {}, moved = {}, failed = {}, folders = {}, folderMap = {}, parentId = targetFolderId }

    for _, item in ipairs(type(items) == 'table' and items or {}) do
        local kind, id = itemRef(item)

        if mode == 'move' and kind == 'folder' then
            local info, err = m.Folders.Move(id, targetFolderId, actor)

            if info then
                result.moved[#result.moved + 1] = { kind = 'folder', id = id, oldParentId = info.previousParentId, newParentId = info.parentId }
            else
                result.errors[#result.errors + 1] = err
            end
        elseif mode == 'move' then
            local record = type(id) == 'string' and m.Store.nodes[id] or nil

            if not record then
                result.failed[#result.failed + 1] = tostring(id)
                result.errors[#result.errors + 1] = Errors.NODE_NOT_FOUND
            else
                local oldFolderId = record.folderId or 'root'
                local ok, err = Nodes.Move(id, targetFolderId, actor)

                if ok then
                    result.moved[#result.moved + 1] = { kind = 'node', id = id, oldFolderId = oldFolderId, newFolderId = targetFolderId or 'root' }
                else
                    result.failed[#result.failed + 1] = id
                    result.errors[#result.errors + 1] = err
                end
            end
        elseif kind == 'folder' then
            local record, err = m.Folders.Copy(id, targetFolderId, overrides, actor, result.folderMap)

            if record then
                result.folders[#result.folders + 1] = m.Folders.Entry(actor, record)
            else
                result.errors[#result.errors + 1] = err
            end
        end
    end

    return result
end

function Nodes.DeleteMany(items, actor)
    local result = { errors = {}, deleted = {} }
    local snapshots = {}

    for _, item in ipairs(type(items) == 'table' and items or {}) do
        local kind, id = itemRef(item)

        if kind == 'folder' then
            local ok, err = m.Folders.Delete(id, actor)

            if ok then
                result.deleted[#result.deleted + 1] = { kind = 'folder', id = id }
            else
                result.errors[#result.errors + 1] = err
            end
        else
            local record = type(id) == 'string' and m.Store.nodes[id] or nil

            if not record then
                result.errors[#result.errors + 1] = Errors.NODE_NOT_FOUND
            else
                local snapshot = m.History.Snapshot(record)
                local ok, err = Nodes.Delete(id, actor)

                if ok then
                    snapshots[#snapshots + 1] = snapshot
                    result.deleted[#result.deleted + 1] = { kind = 'node', id = id }
                else
                    result.errors[#result.errors + 1] = err
                end
            end
        end
    end

    if #snapshots > 0 then
        m.History.PushSnapshots(actor, #result.deleted == 1 and ('Deleted %s'):format(snapshots[1].label or snapshots[1].id) or ('Deleted %d item(s)'):format(#result.deleted), snapshots)
    end

    result.peek = m.History.Peek(actor.source)

    return result
end

function Nodes.TransformTargets(items)
    local seen, targets = {}, {}

    local function add(nodeId)
        if not seen[nodeId] then
            seen[nodeId] = true
            targets[#targets + 1] = nodeId
        end
    end

    for _, item in ipairs(type(items) == 'table' and items or {}) do
        local kind, id = itemRef(item)

        if kind == 'folder' then
            local inside = {}

            for _, folderId in ipairs(m.Folders.Descendants(id)) do
                inside[folderId] = true
            end

            for nodeId, record in pairs(m.Store.nodes) do
                if inside[record.folderId] then
                    add(nodeId)
                end
            end
        elseif type(id) == 'string' and m.Store.nodes[id] then
            add(id)
        end
    end

    return targets
end

function Nodes.Search(query, offset)
    return m.Folders.Search(query, offset)
end

function Nodes.Reveal(folderId, nodeId)
    local ids = m.Folders.PathIds(folderId)

    return {
        nodeId = nodeId,
        folderId = ids[#ids] or 'root',
        folders = ids,
        playerPerm = Permissions.MANAGE,
    }
end

m.NodesApi = Nodes
