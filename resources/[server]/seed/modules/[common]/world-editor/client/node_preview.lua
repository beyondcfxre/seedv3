--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Errors = m.Errors
local Fields = m.Fields
local Nodes = m.Nodes
local OutfitPreview = m.OutfitPreview
local Placement = m.Placement
local Positions = m.Positions
local Preview = m.Preview
local Tree = m.Tree

local ui = Modules.Get('ui')

local CYLINDER_HEIGHT <const> = 1.0
local POLYGON_HEIGHT <const> = 1.5
local POLYGON_ALPHA <const> = 60
local FALLBACK_COLOR <const> = { r = 0, g = 200, b = 120 }

local MARKER_STYLES <const> = {
    sphere = {
        type = 28,
        alpha = 60,
        scale = function(radius)
            return radius, radius, radius
        end,
    },
    cylinder = {
        type = 1,
        alpha = 100,
        scale = function(radius)
            return radius * 2, radius * 2, CYLINDER_HEIGHT
        end,
    },
}

local markerGenerations = {}
local markerSets = {}
local markerSeq = 0

local previewNodes = {}

local activeVisualizations = {}

local getManager = m.GetNodeManager

local function hasNodeHook(nodeClass, hookName)
    return rawtype(nodeClass) == 'table' and rawtype(nodeClass[hookName]) == 'function'
end

local function callNodeHook(nodeClass, hookName, context, ...)
    if not hasNodeHook(nodeClass, hookName) then
        return nil
    end

    local ok, result = pcall(nodeClass[hookName], ...)
    if not ok then
        IO.Warn(('World editor: %s on %s failed: %s'):format(hookName, context, result))
        return false
    end

    return true, result
end

local function injectNodeIds(nodeClass, data, parentId, resolveChildId)
    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        if fieldDef.type == 'node' and fieldDef.nodeType then
            local manager = getManager(fieldDef.nodeType)
            local value = data[fieldDef.name]

            if manager and rawtype(value) == 'table' then
                local children = fieldDef.isArray and value or { value }

                for index, child in ipairs(children) do
                    if rawtype(child) == 'table' then
                        local childId = resolveChildId(child, parentId, fieldDef.name, fieldDef.isArray and index or nil)

                        if childId then
                            child.nodeId = childId
                            injectNodeIds(manager.nodeClass, child, childId, resolveChildId)
                        end
                    end
                end
            end
        end
    end
end

local function previewChildId(_, parentId, fieldName, index)
    if index then
        return ('%s:%s:%d'):format(parentId, fieldName, index)
    end

    return ('%s:%s'):format(parentId, fieldName)
end

local function realChildId(child)
    return child.id
end

local function missingChildField(nodeClass, values)
    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        local value = values[fieldDef.name]

        if fieldDef.type == 'node' and not fieldDef.optional and not fieldDef.isArray and value == nil then
            return fieldDef.name
        end

        local manager = fieldDef.type == 'node' and fieldDef.nodeType and getManager(fieldDef.nodeType)

        if manager and rawtype(value) == 'table' then
            local children = fieldDef.isArray and value or { value }

            for _, child in ipairs(children) do
                local missing = rawtype(child) == 'table' and missingChildField(manager.nodeClass, child)

                if missing then
                    return ('%s.%s'):format(fieldDef.name, missing)
                end
            end
        end
    end

    return nil
end

local function buildNodeData(nodeClass, nodeId, fieldValues, resolveChildId)
    local ok, serialized, detail = Fields.SerializeNode(nodeClass, fieldValues, true)
    if not ok then
        IO.Debug(('World editor: node preview %s has no valid data: %s'):format(nodeId, Errors.Text(detail or serialized)))
        return nil
    end

    local missing = missingChildField(nodeClass, serialized)
    if missing then
        IO.Debug(('World editor: node preview %s is missing its child node « %s »'):format(nodeId, missing))
        return nil
    end

    local data = { nodeId = nodeId }
    for name, value in pairs(serialized) do
        data[name] = value
    end

    injectNodeIds(nodeClass, data, nodeId, resolveChildId)

    return data
end

local function instantiateNode(nodeClass, nodeType, nodeId, data)
    local context = ('%s (%s)'):format(nodeId, nodeType)
    local ok, node = callNodeHook(nodeClass, 'FromClientData', context, data)

    if ok == nil then
        IO.Warn(('World editor: %s does not implement FromClientData'):format(nodeType))
        return nil
    end

    if not ok or not node then
        return nil
    end

    return node
end

local function canPreviewNodeType(manager)
    if not manager or manager.serverOnly then
        return false
    end

    local ok, props = callNodeHook(manager.nodeClass, 'GetEditorProperties', manager.name)

    return not (ok and rawtype(props) == 'table' and props.livePreview == false)
end

local function destroyPreview(previewId)
    local node = previewNodes[previewId]
    if not node then
        return
    end

    previewNodes[previewId] = nil

    Placement.ClearPickHover()

    local ok, err = pcall(Tree.Destroy, node)
    if not ok then
        IO.Warn(('World editor: node preview %s failed to destroy: %s'):format(previewId, err))
    end
end

local function takeChildEntities(previous, child, fieldDef, index)
    local value = previous[fieldDef.name]

    if index then
        value = rawtype(value) == 'table' and value[index]
    end

    if rawtype(value) == 'table' then
        Preview.TakeEntities(child, value)
    end
end

function Preview.TakeEntities(node, previous)
    if not previous then
        return
    end

    if rawtype(node.TakeEditorEntity) == 'function' and node.TakeEditorEntity == previous.TakeEditorEntity then
        node:TakeEditorEntity(previous)
    end

    Tree.EachChild(node, takeChildEntities, previous)
end

function Preview.Set(previewId, nodeType, fieldValues)
    local manager = getManager(nodeType)
    if not canPreviewNodeType(manager) then
        destroyPreview(previewId)
        return false
    end

    local nodeClass = manager.nodeClass
    local context = ('%s (%s)'):format(previewId, nodeType)

    local hookOk, data = callNodeHook(nodeClass, 'GetPreviewData', context, previewId, fieldValues or {})
    if hookOk == nil then
        data = buildNodeData(nodeClass, previewId, fieldValues or {}, previewChildId)
    elseif not hookOk then
        data = nil
    end

    if not data then
        return false
    end

    local preview = previewNodes[previewId]
    if preview and rawtype(preview.MoveEditorEntity) == 'function' and preview:MoveEditorEntity(data) then
        return true
    end

    local node = instantiateNode(nodeClass, nodeType, previewId, data)
    if not node then
        destroyPreview(previewId)
        return false
    end

    local realNode = manager:GetNode(previewId)

    Preview.TakeEntities(node, preview or realNode)
    destroyPreview(previewId)

    previewNodes[previewId] = node

    if realNode then
        Placement.ClearPickHover()
        Tree.UnregisterChildren(realNode)
        manager:RemoveNode(previewId)
    end

    Placement.RefreshLiveEntities()

    return true
end

function Preview.IsPreviewed(nodeId)
    return previewNodes[nodeId] ~= nil
end

local function entityPath(entity, node, fieldDef, index)
    local path

    if rawtype(node.GetEditorEntity) == 'function' and node:GetEditorEntity() == entity then
        path = {}
    else
        path = Tree.FindChild(node, entityPath, entity)
    end

    if path and fieldDef then
        table.insert(path, 1, { field = fieldDef.name, index = index })
    end

    return path
end

function Preview.FindIdByEntity(entity)
    for previewId, node in pairs(previewNodes) do
        local path = entityPath(entity, node)

        if path then
            return previewId, #path > 0 and path or nil
        end
    end

    return nil
end

function Preview.GetNodeInstance(nodeId)
    local preview = previewNodes[nodeId]
    if preview then
        return preview
    end

    for _, manager in pairs(m.nodeManagers) do
        local node = manager:GetNode(nodeId)

        if node then
            return node
        end
    end

    return nil
end

local function restoreFromFields(previewId, nodeType, fieldValues, previous)
    local manager = getManager(nodeType)
    if not canPreviewNodeType(manager) or manager:IsExist(previewId) then
        return false
    end

    local data = buildNodeData(manager.nodeClass, previewId, fieldValues, realChildId)
    if not data then
        return false
    end

    local node = instantiateNode(manager.nodeClass, nodeType, previewId, data)
    if not node then
        return false
    end

    Preview.TakeEntities(node, previous)
    manager:AddNode(node)
    Tree.RegisterChildren(node)

    return true
end

function Preview.Clear(previewId)
    local node = previewNodes[previewId]
    local nodeType = node and node.nodeType

    destroyPreview(previewId)

    if not Nodes.RestoreDeferred(previewId) then
        Nodes.RestoreTracked(previewId, nodeType)
    end
end

function Preview.StopEdit(previewId, nodeType, restoreFieldValues)
    local previous = previewNodes[previewId]

    local restored = Nodes.RestoreDeferred(previewId, previous)
        or (restoreFieldValues and restoreFromFields(previewId, nodeType, restoreFieldValues, previous))
        or Nodes.RestoreTracked(previewId, nodeType, previous)

    destroyPreview(previewId)

    return restored
end

function Preview.ClearAll()
    for previewId, node in pairs(previewNodes) do
        local nodeType = node.nodeType

        destroyPreview(previewId)

        if not Nodes.RestoreDeferred(previewId) then
            Nodes.RestoreTracked(previewId, nodeType)
        end
    end
end

local function getMarkerColor()
    local theme = SEED.GetTheme() or {}
    return theme['primary-r'] or FALLBACK_COLOR.r, theme['primary-g'] or FALLBACK_COLOR.g, theme['primary-b'] or FALLBACK_COLOR.b
end

m.GetPrimaryColor = getMarkerColor

local function toMarkerCoords(value)
    local t = rawtype(value)
    if t ~= 'table' and t ~= 'vector3' and t ~= 'vector4' then
        return nil
    end

    local x, y, z = tonumber(value.x), tonumber(value.y), tonumber(value.z)
    if not x or not y or not z or (x == 0 and y == 0 and z == 0) then
        return nil
    end

    return vector3(x, y, z)
end

local function normalizePolygon(marker)
    if rawtype(marker.points) ~= 'table' then
        return nil
    end

    local points = {}

    for _, point in ipairs(marker.points) do
        local coords = toMarkerCoords(point)

        if coords then
            points[#points + 1] = coords
        end
    end

    return #points >= 2 and { polygon = points } or nil
end

local function normalizePath(marker)
    local contour = normalizePolygon(marker)

    return contour and { path = contour.polygon }
end

local function normalizeMarker(marker)
    if rawtype(marker) ~= 'table' then
        return nil
    end

    if marker.type == 'polygon' then
        return normalizePolygon(marker)
    end

    if marker.type == 'path' then
        return normalizePath(marker)
    end

    local style = MARKER_STYLES[marker.type]
    local coords = toMarkerCoords(marker.coords)
    local radius = tonumber(marker.radius)

    if not style or not coords or not radius or radius <= 0 then
        return nil
    end

    return { type = style.type, alpha = style.alpha, coords = coords, scale = vector3(style.scale(radius)) }
end

local function collectNodeMarkers(nodeType, values, markers)
    local manager = getManager(nodeType)
    if not manager then
        return
    end

    local nodeClass = manager.nodeClass
    local ok, extra = callNodeHook(nodeClass, 'GetEditorMarkers', nodeType, values)

    if ok and rawtype(extra) == 'table' then
        for _, marker in ipairs(extra) do
            local normalized = normalizeMarker(marker)

            if normalized then
                markers[#markers + 1] = normalized
            end
        end
    end

    for _, fieldDef in ipairs(nodeClass.GetEditorFields()) do
        local value = values[fieldDef.name]

        if fieldDef.type == 'node' and rawtype(value) == 'table' then
            local items = fieldDef.isArray and value or { value }

            for _, item in ipairs(items) do
                if rawtype(item) == 'table' then
                    collectNodeMarkers(fieldDef.nodeType, item, markers)
                end
            end
        end
    end
end

local function drawPolygon(points, r, g, b)
    for i = 1, #points do
        local a, c = points[i], points[i % #points + 1]
        local ah, ch = a.z + POLYGON_HEIGHT, c.z + POLYGON_HEIGHT

        DrawPoly(a.x, a.y, a.z, c.x, c.y, c.z, c.x, c.y, ch, r, g, b, POLYGON_ALPHA)
        DrawPoly(a.x, a.y, a.z, c.x, c.y, ch, c.x, c.y, c.z, r, g, b, POLYGON_ALPHA)
        DrawPoly(a.x, a.y, a.z, c.x, c.y, ch, a.x, a.y, ah, r, g, b, POLYGON_ALPHA)
        DrawPoly(a.x, a.y, a.z, a.x, a.y, ah, c.x, c.y, ch, r, g, b, POLYGON_ALPHA)
        DrawLine(a.x, a.y, ah, c.x, c.y, ch, r, g, b, 255)
    end
end

local function drawPath(points, r, g, b)
    for i = 1, #points - 1 do
        local a, c = points[i], points[i + 1]

        DrawLine(a.x, a.y, a.z, c.x, c.y, c.z, r, g, b, 255)
    end
end

local function drawMarkers(markers)
    local r, g, b = getMarkerColor()
    for _, marker in ipairs(markers) do
        if marker.polygon then
            drawPolygon(marker.polygon, r, g, b)
        elseif marker.path then
            drawPath(marker.path, r, g, b)
        else
            local coords, scale = marker.coords, marker.scale
            DrawMarker(marker.type, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, scale.x, scale.y, scale.z, r, g, b, marker.alpha, false, false, 2, false, nil, nil, false)
        end
    end
end

local function stopMarkers(nodeId)
    markerGenerations[nodeId] = nil
    markerSets[nodeId] = nil
end

local function startMarkers(nodeId, markers)
    stopMarkers(nodeId)

    if #markers == 0 then
        return
    end

    markerSeq = markerSeq + 1

    local generation = markerSeq
    markerGenerations[nodeId] = generation
    markerSets[nodeId] = markers

    m:Thread(function()
        while markerGenerations[nodeId] == generation do
            drawMarkers(markerSets[nodeId] or markers)
            Wait(0)
        end
    end)
end

local function pushPoints(nodeId, points)
    ui.vueUi:SendMessage({ action = 'worldEditor_points', nodeId = nodeId, points = points })
end

local function previewServerOnlyChildren(nodeId, manager, values)
    local previewIds = {}

    if not manager.serverOnly then
        return previewIds
    end

    for _, fieldDef in ipairs(manager.nodeClass.GetEditorFields()) do
        local value = values[fieldDef.name]

        if fieldDef.type == 'node' and fieldDef.nodeType and rawtype(value) == 'table' then
            local children = fieldDef.isArray and value or { value }

            for index, child in ipairs(children) do
                local childId = previewChildId(nil, nodeId, fieldDef.name, fieldDef.isArray and index or nil)

                if rawtype(child) == 'table' and Preview.Set(childId, fieldDef.nodeType, child) then
                    previewIds[childId] = true
                end
            end
        end
    end

    return previewIds
end

local function releaseVisualization(nodeId, keptPreviews)
    local entry = activeVisualizations[nodeId]
    if not entry then
        return false
    end

    activeVisualizations[nodeId] = nil
    stopMarkers(nodeId)

    for _, object in ipairs(entry.objects) do
        GAME.DeleteEntity(object)
    end

    for previewId in pairs(entry.childPreviews) do
        if not (keptPreviews and keptPreviews[previewId]) then
            destroyPreview(previewId)
        end
    end

    OutfitPreview.Hide(nodeId)

    local manager = getManager(entry.nodeType)
    callNodeHook(manager and manager.nodeClass, 'OnEditorDeselected', ('%s (%s)'):format(nodeId, entry.nodeType), nodeId)

    return true
end

function Preview.ClearVisualization(nodeId)
    if not nodeId then
        for id in pairs(activeVisualizations) do
            Preview.ClearVisualization(id)
        end

        return
    end

    if releaseVisualization(nodeId) then
        pushPoints(nodeId, {})
    end
end

function Preview.GetFieldModel(nodeId, field)
    if rawtype(field.previewModel) ~= 'function' then
        return field.previewModel
    end

    local entry = activeVisualizations[nodeId]

    return field.previewModel(entry and entry.values or {})
end

local function spawnFieldObjects(nodeId, entry, nodeClass, values)
    m:Thread(function()
        for _, field in ipairs(nodeClass.GetEditorFields()) do
            local value = field.previewModel and values[field.name]
            local items = rawtype(value) == "table" and (field.isArray and value or { value }) or {}

            for _, item in ipairs(items) do
                local coords = toMarkerCoords(item)

                if coords then
                    local object = Placement.SpawnFieldModel(Preview.GetFieldModel(nodeId, field), vector4(coords.x, coords.y, coords.z, (tonumber(item.w) or 0.0) + 0.0), true)

                    if activeVisualizations[nodeId] ~= entry then
                        GAME.DeleteEntity(object)
                        return
                    end

                    SetEntityCollision(object, false, false)
                    FreezeEntityPosition(object, true)
                    SetEntityAlpha(object, 200, false)

                    entry.objects[#entry.objects + 1] = object
                end
            end
        end
    end)
end

local function showFieldOutfit(nodeId, nodeClass, values)
    for _, field in ipairs(nodeClass.GetEditorFields()) do
        if field.type == 'pedOutfit' then
            OutfitPreview.Show(nodeId, values[field.modelField], values[field.name])
            return
        end
    end
end

function Preview.SetVisualization(nodeId, nodeType, fieldValues)
    if not nodeId or not nodeType then
        return false
    end

    local manager = getManager(nodeType)
    if not manager then
        return false
    end

    local values = rawtype(fieldValues) == 'table' and fieldValues or {}
    local childPreviews = previewServerOnlyChildren(nodeId, manager, values)

    releaseVisualization(nodeId, childPreviews)

    local context = ('%s (%s)'):format(nodeId, nodeType)

    local markers = {}
    local collected, err = pcall(collectNodeMarkers, nodeType, values, markers)
    if not collected then
        IO.Warn(('World editor: markers of %s failed: %s'):format(context, err))
    end

    startMarkers(nodeId, markers)

    local listed, points = pcall(Positions.ListPoints, manager.nodeClass, values)
    if not listed then
        IO.Warn(('World editor: points of %s failed: %s'):format(context, points))
        points = {}
    end

    pushPoints(nodeId, points)

    local entry = { nodeType = nodeType, values = values, childPreviews = childPreviews, objects = {} }
    activeVisualizations[nodeId] = entry

    spawnFieldObjects(nodeId, entry, manager.nodeClass, values)
    showFieldOutfit(nodeId, manager.nodeClass, values)

    local ok = callNodeHook(manager.nodeClass, 'OnEditorSelected', context, nodeId, values)

    return ok ~= false
end

local function redrawMarkers(nodeId, values)
    local entry = activeVisualizations[nodeId]
    if not entry or not markerSets[nodeId] then
        return
    end

    local markers = {}

    if pcall(collectNodeMarkers, entry.nodeType, values, markers) then
        markerSets[nodeId] = markers
    end
end

function Preview.FindFieldObject(model, coords)
    local hash = (type(model) == 'string' and joaat(model) or model) & 0xFFFFFFFF
    local point = vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)

    for _, entry in pairs(activeVisualizations) do
        for _, object in ipairs(entry.objects) do
            if GetEntityModel(object) & 0xFFFFFFFF == hash and #(GetEntityCoords(object) - point) < 0.05 then
                return object
            end
        end
    end

    return nil
end

function Preview.GetPointEntity(nodeId, path, coords)
    local entry = activeVisualizations[nodeId]
    local manager = entry and getManager(entry.nodeType)
    local step = #path == 1 and path[1]

    if not manager or not step then
        return nil
    end

    local nodeClass = manager.nodeClass

    for _, field in ipairs(nodeClass.GetEditorFields()) do
        if field.name == step.field and field.previewModel then
            return Preview.FindFieldObject(Preview.GetFieldModel(nodeId, field), coords)
        end
    end

    if rawtype(nodeClass.GetEditorFieldEntity) == 'function' then
        return nodeClass.GetEditorFieldEntity(nodeId, step.field)
    end

    return nil
end

function Preview.MoveVisualizationPoints(nodeId, paths, transform)
    local entry = activeVisualizations[nodeId]
    local manager = entry and getManager(entry.nodeType)
    if not manager then
        return
    end

    redrawMarkers(nodeId, Positions.MovePoints(manager.nodeClass, entry.values, transform, paths))
end