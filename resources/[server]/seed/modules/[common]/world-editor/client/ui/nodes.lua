--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local Fields = m.Fields
local Markers = m.Markers
local Placement = m.Placement
local Preview = m.Preview
local UiReceivers = Editor.UiReceivers

local DEFAULT_NODE_ICON <const> = 'insert_drive_file'

UiReceivers['worldEditor_getNodeTypes'] = function(_, cb)
    local nodeTypes = {}
    for nodeType, manager in pairs(m.nodeManagers) do
        local nodeClass = manager.nodeClass

        local fields = {}
        for _, field in ipairs(nodeClass.GetEditorFields()) do
            fields[#fields + 1] = Fields.BuildEditorField(field)
        end

        local props = nodeClass.GetEditorProperties()
        nodeTypes[#nodeTypes + 1] = {
            type = nodeType,
            label = props.label or nodeType,
            icon = props.icon or DEFAULT_NODE_ICON,
            description = props.description or '',
            markerStyle = props.markerStyle,
            markerLabel = props.markerLabel,
            moduleName = manager.moduleName,
            settingsLink = props.settingsLink,
            retypeFamily = nodeClass.RetypeFamily,
            fields = fields,
        }
    end

    table.sort(nodeTypes, function(a, b) return a.label < b.label end)
    cb(nodeTypes)
end

UiReceivers['worldEditor_getNodeDefaults'] = function(data, cb)
    local manager = m.GetNodeManager(data.nodeType)
    if not manager then
        cb(nil)
        return
    end

    local point = rawtype(data.spawnCoords) == 'table' and data.spawnCoords
    local valid = point and type(point.x) == 'number' and type(point.y) == 'number' and type(point.z) == 'number'

    cb({ fieldValues = Editor.ToUiValue(Fields.BuildDefaults(manager.nodeClass, Placement.GetEditorSpawnCoords(valid and point or nil))) })
end

UiReceivers['worldEditor_requestNode'] = Editor.ServerCbReceiver('getWorldEditorNode', {
    args = function(data)
        return data.nodeId, data.withPosition == true
    end,
    onError = function()
        return { node = nil, fieldValues = {} }
    end,
    onSuccess = function(_, node, fieldValues, position, labels)
        return { node = node, fieldValues = Editor.ToUiValue(fieldValues), position = position, labels = labels }
    end,
})

Editor.AccessNode = Editor.LatentCbReceiver('accessWorldEditorNode', 'worldEditorNodeAccess', {
    args = function(data)
        return data.nodeId, data.withNode == true, data.loadedFolders
    end,
    onSuccess = function(_, reveal, listings, load)
        reveal.listings = listings

        if load then
            load.fieldValues = Editor.ToUiValue(load.fieldValues)
            reveal.load = load
        end

        return { reveal = reveal }
    end,
})

UiReceivers['worldEditor_accessNode'] = Editor.AccessNode

UiReceivers['worldEditor_requestNodes'] =Editor.ServerCbReceiver('getWorldEditorNodes', {
    args = function(data)
        return Editor.RecordsOf(data.nodeIds)
    end,
    notifyError = true,
    onError = function()
        return { nodes = {} }
    end,
    onSuccess = function(_, nodes)
        for _, entry in pairs(nodes) do
            entry.fieldValues = Editor.ToUiValue(entry.fieldValues)
        end

        return { nodes = nodes }
    end,
})

UiReceivers['worldEditor_renameNode'] = Editor.ServerCbReceiver('renameWorldEditorNode', {
    args = { 'id', 'name' },
    notifyError = true,
    onSuccess = function(data, label)
        return { id = data.id, label = label }
    end,
})

UiReceivers['worldEditor_deleteNode'] = Editor.ServerCbReceiver('deleteWorldEditorNode', {
    args = { 'id' },
    notifyError = true,
    onSuccess = function(data, peek)
        return { id = data.id, folderId = data.folderId, peek = Editor.PeekToUi(peek) }
    end,
})

UiReceivers['worldEditor_setNodePreview'] = function(data, cb)
    local position = Markers.ResolvePosition(data.nodeType, data.fields)
    cb({ success = Preview.Set(data.previewId, data.nodeType, data.fields), position = position })
end

UiReceivers['worldEditor_clearNodePreview'] = Editor.WithoutPermission(function(data, cb)
    Preview.Clear(data.previewId)
    cb({ success = true })
end)

UiReceivers['worldEditor_stopNodeEditPreview'] = Editor.WithoutPermission(function(data, cb)
    cb({ success = Preview.StopEdit(data.nodeId, data.nodeType, data.restoreFields) })
end)

UiReceivers['worldEditor_setNodeVisualization'] = function(data, cb)
    cb({ success = Preview.SetVisualization(data.nodeId, data.nodeType, data.fields) })
end

UiReceivers['worldEditor_clearNodeVisualization'] = Editor.WithoutPermission(function(data, cb)
    Preview.ClearVisualization(data.nodeId)
    cb({ success = true })
end)