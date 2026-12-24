--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local AttachPoint = m.AttachPoint
local Camera = m.Camera
local Editor = m.Editor
local Errors = m.Errors
local Markers = m.Markers
local Placement = m.Placement
local Positions = m.Positions
local UiReceivers = Editor.UiReceivers

local ui = Modules.Get('ui')

local SPAWNED_OBJECT_SEARCH_RADIUS <const> = 3.0
local SPAWNED_OBJECT_TOLERANCE <const> = 0.05

local function startMoveSession(pivot, heading, options)
    local ok, started = pcall(Placement.StartMoveSession, pivot, heading, options)
    if not ok then
        IO.Warn(('World editor: move session failed to start: %s'):format(started))
        Placement.StopMoveSession()
        return false
    end

    return started == true
end

local function findPreviewObject(model, coords)
    if rawtype(coords) ~= 'table' or not tonumber(coords.x) then
        return nil
    end

    return m.Preview.FindFieldObject(model, coords)
end

local function isPoint(value)
    return rawtype(value) == 'table' and type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number'
end

local function fieldPreviewModel(preview)
    local model = rawtype(preview) == 'table' and preview.model

    if type(model) ~= 'string' or model == '' then
        return nil
    end

    local hash = tonumber(model) or joaat(model)

    return IsModelInCdimage(hash) and hash or nil
end

local function findSpawnedObject(model, coords)
    if not isPoint(coords) then
        return nil
    end

    local object = GetClosestObjectOfType(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0, SPAWNED_OBJECT_SEARCH_RADIUS, model, false, false, false)
    if object == 0 then
        return nil
    end

    local position = GetEntityCoords(object)

    return #(position.xy - vector2(coords.x + 0.0, coords.y + 0.0)) < SPAWNED_OBJECT_TOLERANCE and object or nil
end

UiReceivers['worldEditor_startFieldMove'] = function(data, cb)
    if not Editor.IsOpen() then
        cb({ success = false })
        return
    end

    local manager = data.nodeType and m.nodeManagers[data.nodeType]
    local placementType, findEntity, previewModel, noOffset, rotation
    local listModel = fieldPreviewModel(data.preview)

    if listModel then
        previewModel = listModel
        noOffset = data.preview.noOffset == true
        rotation = isPoint(data.preview.rot) and data.preview.rot or nil
        findEntity = function(coords)
            return findSpawnedObject(listModel, coords)
        end
    else
        for _, field in ipairs(manager and manager.nodeClass.GetEditorFields() or {}) do
            if field.name == data.fieldKey and field.placement then
                placementType = field.placement.type
                findEntity = function(coords)
                    return Placement.FindFieldEntity(data.nodeId, data.nodeType, data.fieldKey, coords)
                end
                break
            end

            if field.name == data.fieldKey and field.previewModel then
                previewModel = m.Preview.GetFieldModel(data.nodeId, field)
                findEntity = function(coords)
                    return findPreviewObject(previewModel, coords)
                end
                break
            end
        end
    end

    local getFieldEntity = manager and manager.nodeClass.GetEditorFieldEntity

    if not findEntity and getFieldEntity and rawtype(getFieldEntity) == 'function' then
        findEntity = function()
            return getFieldEntity(data.nodeId, data.fieldKey)
        end
    end

    local coords = Placement.ResolveMoveCoords(data.currentCoords)
    local current = rawtype(data.currentCoords) == 'table' and data.currentCoords or {}
    local tilt = data.tilt == true and { pitch = current.pitch, roll = current.roll } or nil
    local scale = data.scalable == true and { x = tonumber(current.sx) or 1.0, y = tonumber(current.sy) or 1.0, z = tonumber(current.sz) or 1.0 } or nil
    local ok = startMoveSession(coords, coords.w, { findEntity = findEntity, placementType = placementType, model = previewModel, noOffset = noOffset, rotation = rotation, tilt = tilt, scale = scale })

    if ok and data.focus then
        Camera.FocusOn(coords)
    end

    cb({ success = ok, coords = ok and coords or nil })
end

UiReceivers['worldEditor_startNodesMove'] = function(data, cb)
    local pivot = data.pivot
    if not Editor.IsOpen() or not isPoint(pivot) then
        cb({ success = false })
        return
    end

    local anchors = Editor.RecordsOf(data.anchors)
    local whole = data.whole == true
    local tilt = rawtype(data.tilt) == 'table' and data.tilt or nil
    local scale = rawtype(data.scale) == 'table' and data.scale or nil

    cb({ success = startMoveSession(pivot, Placement.GetAnchorsHeading(anchors, whole), { anchors = anchors, whole = whole, tilt = tilt, scale = scale }) })
end

UiReceivers['worldEditor_gizmoDragStart'] = Editor.WithoutPermission(function(data, cb)
    if data.kind == 'move' then
        Placement.BeginGizmoDrag()
    elseif data.kind == 'attachPoint' then
        AttachPoint.BeginGizmoDrag()
    elseif data.kind == 'propPlacer' then
        m.PropPlacer.BeginGizmoDrag()
    end
    cb({ success = true })
end)

UiReceivers['worldEditor_gizmoTransform'] = Editor.WithoutPermission(function(data, cb)
    if data.kind == 'move' then
        Placement.ApplyGizmoTransform(data.pos, data.rot, data.scale)
    elseif data.kind == 'attachPoint' then
        AttachPoint.ApplyGizmoTransform(data.pos, data.rot)
    elseif data.kind == 'propPlacer' then
        m.PropPlacer.ApplyGizmoTransform(data.pos, data.rot)
    end
    cb({ success = true })
end)

UiReceivers['worldEditor_gizmoCommit'] = Editor.WithoutPermission(function(data, cb)
    if data.kind == 'move' then
        Placement.CommitGizmoDrag()
    elseif data.kind == 'attachPoint' then
        AttachPoint.CommitGizmoDrag()
    elseif data.kind == 'propPlacer' then
        m.PropPlacer.CommitGizmoDrag()
    end
    cb({ success = true })
end)

UiReceivers['worldEditor_gizmoResetScale'] = Editor.WithoutPermission(function(_, cb)
    Placement.ResetGizmoScale()
    cb({ success = true })
end)

UiReceivers['worldEditor_setMoveTool'] = Editor.WithoutPermission(function(data, cb)
    cb({ success = Placement.SetMoveTool(data.tool) })
end)

UiReceivers['worldEditor_dropOnGround'] = function(_, cb)
    cb({ success = Placement.DropOnGround() })
end

UiReceivers['worldEditor_bringToView'] = function(_, cb)
    cb({ success = Placement.BringToView() })
end

UiReceivers['worldEditor_setGizmoLocal'] = Editor.WithoutPermission(function(data, cb)
    Placement.SetGizmoLocal(data.active == true)
    cb({ success = true })
end)

UiReceivers['worldEditor_stopMoveSession'] = Editor.WithoutPermission(function(_, cb)
    Placement.StopMoveSession()
    cb({ success = true })
end)

UiReceivers['worldEditor_startPropSelection'] = function(_, cb)
    local started = Placement.StartEntitySelection('prop', function(result)
        cb(result)
    end)

    if not started then
        cb(nil)
    end
end

UiReceivers['worldEditor_armModelSelection'] = function(data, cb)
    local armed = Placement.ArmModelSelection(data.libraryType, function(result)
        ui.vueUi:SendMessage({
            action = 'worldEditor_modelSelected',
            libraryType = data.libraryType,
            model = result and result.model or nil,
        })
    end)

    cb({ success = armed })
end

UiReceivers['worldEditor_cancelEntitySelection'] = Editor.WithoutPermission(function(_, cb)
    Placement.CancelEntitySelection()
    cb({ success = true })
end)

UiReceivers['worldEditor_setNodePicking'] = function(data, cb)
    Placement.SetNodePicking(data.active == true)
    cb({ success = true })
end

UiReceivers['worldEditor_pickNodeAtCursor'] = function(_, cb)
    if Placement.IsMoveGizmoBusy() or AttachPoint.IsActive() then
        cb({ success = false })
        return
    end

    local picked, nodeId, path = Placement.PickNodeAtCursor()
    if picked then
        cb({ success = true, nodeId = nodeId, path = path })
        return
    end

    cb({ success = false })
end

UiReceivers['worldEditor_hoveredNode'] = function(_, cb)
    local nodeId, point, path = Placement.GetPickHover()
    if not nodeId or not point or Placement.IsMoveSessionActive() or AttachPoint.IsActive() then
        cb({ nodeId = false })
        return
    end

    cb({ nodeId = nodeId, path = path, point = { x = point.x, y = point.y, z = point.z } })
end

UiReceivers['worldEditor_moveGizmoBusy'] = function(_, cb)
    cb({ busy = Placement.IsMoveGizmoBusy() or AttachPoint.IsActive() })
end

UiReceivers['worldEditor_raycastRay'] = Editor.WithoutPermission(function(data, cb)
    local ray = rawtype(data.ray) == 'table' and data.ray
    if not ray or rawtype(ray.origin) ~= 'table' or rawtype(ray.direction) ~= 'table' then
        cb({ point = false })
        return
    end

    local point = Placement.RaycastAlongRay(ray)
    cb({ point = point and { x = point.x, y = point.y, z = point.z } or false })
end)

UiReceivers['worldEditor_groundAt'] = Editor.WithoutPermission(function(data, cb)
    local point = data.point
    if not isPoint(point) then
        cb({ ground = false })
        return
    end

    local ground = Placement.FindGroundBelow(vector3(point.x, point.y, point.z))
    cb({ ground = ground and { x = ground.x, y = ground.y, z = ground.z } or false })
end)

UiReceivers['worldEditor_transformTargets'] = Editor.ServerCbReceiver('getWorldEditorTransformTargets', {
    args = { 'items' },
    onError = Editor.UiError,
    onSuccess = function(_, result)
        return { result = result }
    end,
})

UiReceivers['worldEditor_resolveMoveTargets'] = Editor.WithoutPermission(function(data, cb)
    local targets = Markers.ResolveMoveTargets(Editor.RecordsOf(data.nodes))

    if data.limited and #targets > m.MAX_TRANSFORM_TARGETS then
        GAME.Notification(Errors.Text(m.MANAGE_ERRORS.TOO_MANY_TRANSFORM_TARGETS))
        targets = {}
    end

    cb({ targets = targets })
end)

UiReceivers['worldEditor_beginLiveMove'] = Editor.WithoutPermission(function(data, cb)
    Placement.BeginLiveMove(Editor.RecordsOf(data.nodes))
    cb({ success = true })
end)

UiReceivers['worldEditor_liveMove'] = Editor.WithoutPermission(function(data, cb)
    if isPoint(data.delta) then
        Placement.ApplyLiveMove(Positions.CreateTransform({ delta = data.delta }))
    end

    cb({ success = true })
end)

UiReceivers['worldEditor_endLiveMove'] = Editor.WithoutPermission(function(data, cb)
    Placement.EndLiveMove(data.restore == true)
    cb({ success = true })
end)

UiReceivers['worldEditor_transformNodes'] = function(data, cb)
    local changes = {}

    for id, entry in pairs(Editor.RecordsOf(data.nodes)) do
        local manager = rawtype(entry) == 'table' and m.nodeManagers[entry.nodeType]

        if manager and rawtype(entry.values) == 'table' then
            for nodeId, nodeChanges in pairs(Positions.Changes(manager.nodeClass, id, entry.values, entry.transform, entry.whole == true, entry.points)) do
                changes[nodeId] = Editor.ToUiValue(nodeChanges)
            end
        end
    end

    cb({ changes = changes })
end

local modelPointPreview = nil
local modelPointPreviewGeneration = 0

local function clearModelPointPreview()
    modelPointPreviewGeneration = modelPointPreviewGeneration + 1

    if not modelPointPreview then
        return
    end

    if DoesEntityExist(modelPointPreview.entity) then
        GAME.DeleteEntity(modelPointPreview.entity)
    end

    modelPointPreview = nil
end

local function modelPointHash(model)
    local number <const> = math.tointeger(tonumber(model))

    if number then
        return number > 0x7FFFFFFF and number - 0x100000000 or number
    end

    return type(model) == 'string' and GetHashKey(model) or nil
end

UiReceivers['worldEditor_startModelPoint'] = function(data, cb)
    local hash <const> = modelPointHash(data.model)

    if not hash or not IsModelInCdimage(hash) or IsModelAPed(hash) then
        cb({ success = false })
        return
    end

    clearModelPointPreview()

    local min <const> = GetModelDimensions(hash)
    local ground <const> = Placement.GetEditorSpawnCoords()
    local origin <const> = vector3(ground.x, ground.y, ground.z - min.z)
    local entity <const> = Placement.SpawnFieldModel(hash, origin, true)

    if not entity or not DoesEntityExist(entity) then
        cb({ success = false })
        return
    end

    SetEntityCoordsNoOffset(entity, origin.x, origin.y, origin.z, false, false, false)
    SetEntityRotation(entity, 0.0, 0.0, 0.0, rageE.EulerRotOrder.YXZ, false)
    SetEntityCollision(entity, false, false)
    SetEntityInvincible(entity, true)
    FreezeEntityPosition(entity, true)
    SetEntityAlpha(entity, 230, false)

    modelPointPreview = { token = data.token, entity = entity }

    local generation <const> = modelPointPreviewGeneration

    m:Thread(function()
        while modelPointPreviewGeneration == generation and Editor.IsOpen() do
            Wait(500)
        end

        if modelPointPreviewGeneration == generation then
            clearModelPointPreview()
        end
    end)

    cb({ success = true, origin = { x = origin.x, y = origin.y, z = origin.z } })
end

UiReceivers['worldEditor_stopModelPoint'] = Editor.WithoutPermission(function(data, cb)
    if modelPointPreview and modelPointPreview.token == data.token then
        clearModelPointPreview()
    end

    cb({ success = true })
end)
