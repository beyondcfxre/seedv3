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

local COL_NODES <const> = 'we_nodes'
local COL_FOLDERS <const> = 'we_folders'
local COL_SETTINGS <const> = 'we_settings'
local COL_TIMELINE <const> = 'we_timeline'
local COL_META <const> = 'we_meta'

local Store = {
    ready = false,
    nodes = {},
    folders = {},
    settings = {},
    timeline = {},
    meta = {},
    nodeRemovals = {},
}

local function ensureNodeManager(nodeType)
    return m.GetNodeManager(nodeType)
end

local function serializeValues(nodeType, values, lenient)
    local manager = ensureNodeManager(nodeType)

    if not manager then
        return false, nil
    end

    local ok, serialized = m.SerializeNodeFields(manager.nodeClass, values or {}, lenient == true)

    if not ok then
        return false, serialized
    end

    return true, serialized
end

Store.SerializeValues = serializeValues

function Store.ResolveCoords(record)
    local manager = ensureNodeManager(record.nodeType)

    if manager and m.Positions and m.Positions.ResolveNode then
        local ok, coords = pcall(m.Positions.ResolveNode, manager.nodeClass, record.values or {})

        if ok and coords then
            return coords
        end
    end

    local values = record.values or {}

    for _, key in ipairs({ 'coords', 'position', 'spawnCoords' }) do
        local value = values[key]

        if type(value) == 'table' and type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number' then
            return vector3(value.x, value.y, value.z)
        end
    end

    return nil
end

local function giveChildIds(nodeClass, values, parentId)
    local ok, fields = pcall(nodeClass.GetEditorFields)

    if not ok or type(fields) ~= 'table' then
        return
    end

    for _, fieldDef in ipairs(fields) do
        local value = values[fieldDef.name]

        if fieldDef.type == 'node' and type(value) == 'table' then
            local childManager = ensureNodeManager(fieldDef.nodeType)
            local items = fieldDef.isArray and value or { value }

            for index, item in ipairs(items) do
                if type(item) == 'table' then
                    local childId = fieldDef.isArray and ('%s:%s:%d'):format(parentId, fieldDef.name, index)
                        or ('%s:%s'):format(parentId, fieldDef.name)

                    item.nodeId = item.nodeId or item.id or childId
                    item.nodeType = item.nodeType or fieldDef.nodeType

                    if childManager then
                        giveChildIds(childManager.nodeClass, item, item.nodeId)
                    end
                end
            end
        end
    end
end

function Store.BuildClientData(record)
    local data = {
        nodeId = record.id,
        nodeType = record.nodeType,
        nodeLabel = record.label or record.id,
        nodeDisabled = record.disabled == true,
        folderId = record.folderId or 'root',
        version = record.version or 1,
    }

    local manager = ensureNodeManager(record.nodeType)

    if manager then
        local refs = {}

        for id, other in pairs(Store.nodes) do
            refs[id] = other.nodeType
        end

        local okCall, ok, values, detail = pcall(m.Fields.WithPendingRefs, refs, m.SerializeNodeFields, manager.nodeClass, record.values or {}, true)

        if not okCall or not ok then
            local reason = not okCall and ok or detail or values
            if type(reason) == 'table' then
                reason = json.encode(reason)
            end

            IO.Warn(('World editor: node %s (%s) sent as stored, its values do not validate: %s'):format(tostring(record.id), tostring(record.nodeType), tostring(reason)))
            ok, values = true, Utils.Table.DeepClone(record.values or {})
        end

        if ok and type(values) == 'table' then
            giveChildIds(manager.nodeClass, values, record.id)

            for key, value in pairs(values) do
                data[key] = value
            end
        end
    end

    return data
end

local function markerLabel(nodeType, record)
    local manager = ensureNodeManager(nodeType)
    local props = manager and manager.nodeClass.GetEditorProperties() or {}

    if props.markerLabel then
        local value = (record.values or {})[props.markerLabel]

        if value ~= nil and value ~= '' then
            return tostring(value)
        end
    end

    return record.label or record.id
end

function Store.GetMarkers(filter)
    local groups = {}

    for _, record in pairs(Store.nodes) do
        if not filter or filter(record) then
            local coords = Store.ResolveCoords(record)

            if coords then
                local group = groups[record.nodeType]

                if not group then
                    group = {}
                    groups[record.nodeType] = group
                end

                group[#group + 1] = record.id
                group[#group + 1] = markerLabel(record.nodeType, record)
                group[#group + 1] = math.floor(coords.x * 10.0 + 0.5)
                group[#group + 1] = math.floor(coords.y * 10.0 + 0.5)
                group[#group + 1] = math.floor(coords.z * 10.0 + 0.5)
                group[#group + 1] = record.disabled and 1 or 0
            end
        end
    end

    return groups
end

function Store.GetNodeList()
    local list = {}

    for _, record in pairs(Store.nodes) do
        list[#list + 1] = record
    end

    table.sort(list, function(a, b)
        return (a.createdAt or 0) < (b.createdAt or 0)
    end)

    return list
end

function Store.GetNodesOfType(nodeType)
    local list = {}

    for _, record in pairs(Store.nodes) do
        if record.nodeType == nodeType then
            list[#list + 1] = record
        end
    end

    return list
end

function Store.GetFolders()
    return Store.folders
end

function Store.GetFolder(folderId)
    if not folderId or folderId == 'root' then
        return nil
    end

    return Store.folders[folderId]
end

function Store.NextSequence()
    local meta = Store.meta.timeline or { value = 0 }
    meta.value = (meta.value or 0) + 1
    Store.meta.timeline = meta

    DB.Set(COL_META, 'timeline', { value = meta.value })

    return meta.value
end

function Store.SaveNode(record)
    Store.nodes[record.id] = record
    DB.Set(COL_NODES, record.id, record)
end

function Store.DeleteNodeRecord(nodeId)
    Store.nodes[nodeId] = nil
    DB.Delete(COL_NODES, nodeId)
end

function Store.SaveFolderRecord(record)
    Store.folders[record.id] = record
    DB.Set(COL_FOLDERS, record.id, record)
end

function Store.DeleteFolderRecord(folderId)
    Store.folders[folderId] = nil
    DB.Delete(COL_FOLDERS, folderId)
end

function Store.GetSettings(settingsId)
    return Store.settings[settingsId] or { settingsId = settingsId, values = {} }
end

function Store.SaveSettings(settingsId, values, actor)
    local record = {
        settingsId = settingsId,
        values = values,
        updatedAt = os.time(),
        updatedBy = actor and tostring(actor:GetAccountId()) or nil,
    }

    Store.settings[settingsId] = record
    DB.Set(COL_SETTINGS, settingsId, record)
end

function Store.AddTimelineRow(row)
    Store.timeline[row.seq] = row
    DB.Set(COL_TIMELINE, tostring(row.seq), row)
end

function Store.GetTimelineRows()
    local rows = {}

    for _, row in pairs(Store.timeline) do
        rows[#rows + 1] = row
    end

    table.sort(rows, function(a, b)
        return (a.seq or 0) > (b.seq or 0)
    end)

    return rows
end

function Store.QueueNodeRemoval(nodeId)
    Store.nodeRemovals[nodeId] = (Store.nodeRemovals[nodeId] or 0) + 1
end

function Store.TakeNodeRemovals()
    local removals = Store.nodeRemovals
    Store.nodeRemovals = {}
    return removals
end

function Store.Fingerprint(nodeType)
    local list = Store.GetNodesOfType(nodeType)
    local parts = { 'format:2' }

    for i = 1, #list do
        local record = list[i]
        parts[#parts + 1] = ('%s:%s'):format(record.id, tostring(record.version or 0))
    end

    table.sort(parts)

    return Crypto.hash64(table.concat(parts, '|'))
end

function Store.SettingsFingerprint()
    local parts = {}

    for settingsId, record in pairs(Store.settings) do
        parts[#parts + 1] = ('%s:%s'):format(settingsId, Crypto.hash64(json.encode(record.values or {})))
    end

    table.sort(parts)

    return Crypto.hash64(table.concat(parts, '|'))
end

function Store.Load()
    if Store.ready then
        return true
    end

    local nodes = DB.All(COL_NODES)
    local folders = DB.All(COL_FOLDERS)
    local settings = DB.All(COL_SETTINGS)
    local timeline = DB.All(COL_TIMELINE)
    local meta = DB.All(COL_META)

    Store.nodes = nodes
    Store.folders = folders
    Store.settings = settings
    Store.timeline = timeline
    Store.meta = meta

    Store.ready = true

    m.Init.Invalidate()

    IO.Debug(('world-editor: loaded %d node(s), %d folder(s), %d setting(s), %d timeline row(s)'):format(
        #Store.GetNodeList(),
        (function()
            local count = 0
            for _ in pairs(folders) do count = count + 1 end
            return count
        end)(),
        (function()
            local count = 0
            for _ in pairs(settings) do count = count + 1 end
            return count
        end)(),
        (function()
            local count = 0
            for _ in pairs(timeline) do count = count + 1 end
            return count
        end)()
    ))

    return true
end

m.Store = Store
