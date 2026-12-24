--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local AttachPoint = m.AttachPoint
local Editor = m.Editor
local Markers = m.Markers
local Placement = m.Placement
local Positions = m.Positions
local PropPlacer = m.PropPlacer

local ui = Modules.Get('ui')

local COORD_SCALE <const> = 10
local ENTRY_STRIDE <const> = 6
local RESEND_STEP <const> = 25.0
local CAMERA_EPSILON <const> = 0.001

local markers = {}

local stream = {
    active = false,
    radius = 0.0,
    pinnedId = nil,
    dirty = false,
    center = nil,
    sent = nil,
}

local labelSources = {}

local camera = {
    sent = false,
    coords = vec3(0.0, 0.0, 0.0),
    rotation = vec3(0.0, 0.0, 0.0),
    fov = 0.0,
    aspect = 0.0,
}

local function labelSource(nodeType)
    local source = labelSources[nodeType]

    if source == nil then
        local manager = m.nodeManagers[nodeType]
        local props = manager and manager.nodeClass.GetEditorProperties() or {}

        source = props.markerLabel and { field = props.markerLabel, fallback = props.label or nodeType } or false
        labelSources[nodeType] = source
    end

    return source
end

local function resolveLabel(nodeId, nodeType, label)
    local source = labelSource(nodeType)
    if not source then
        return label
    end

    local data = m.GetNodeData(nodeId)
    local value = data and data[source.field]

    if value == nil or value == '' then
        return source.fallback
    end

    return tostring(value)
end

local function pushMarkers()
    if not stream.active then
        return
    end

    local center = m.EditorFreeCam:GetCoords()
    local reset = stream.sent == nil

    if not reset and not stream.dirty and #(center - stream.center) < RESEND_STEP then
        return
    end

    local previous = stream.sent or {}
    local inRange, upserts, removed = {}, {}, {}
    local radiusSq = stream.radius * stream.radius

    for id, marker in pairs(markers) do
        local dx, dy, dz = marker.x - center.x, marker.y - center.y, marker.z - center.z

        if id == stream.pinnedId or dx * dx + dy * dy + dz * dz <= radiusSq then
            inRange[id] = marker

            if previous[id] ~= marker then
                upserts[#upserts + 1] = marker
            end
        end
    end

    for id in pairs(previous) do
        if not inRange[id] then
            removed[#removed + 1] = id
        end
    end

    stream.sent = inRange
    stream.center = center
    stream.dirty = false

    if reset or #upserts > 0 or #removed > 0 then
        ui.vueUi:SendMessage({ action = 'worldEditor_markers', reset = reset, upserts = upserts, removed = removed })
    end
end

local function markDirty()
    stream.dirty = true
    pushMarkers()
end

local function decodeMarkers(groups)
    for nodeType, entries in pairs(rawtype(groups) == 'table' and groups or {}) do
        for i = 1, #entries - ENTRY_STRIDE + 1, ENTRY_STRIDE do
            markers[entries[i]] = {
                id = entries[i],
                nodeType = nodeType,
                label = resolveLabel(entries[i], nodeType, entries[i + 1]),
                x = entries[i + 2] / COORD_SCALE,
                y = entries[i + 3] / COORD_SCALE,
                z = entries[i + 4] / COORD_SCALE,
                disabled = entries[i + 5] == 1,
            }
        end
    end
end

function Markers.Set(groups)
    markers = {}
    decodeMarkers(groups)
    markDirty()
end

function Markers.ApplyStudioFeed(feed)
    if feed.markers or feed.removed then
        for _, id in ipairs(feed.removed or {}) do
            markers[id] = nil
        end

        decodeMarkers(feed.markers)
        markDirty()
    end

    Editor.PushStudioChanges(feed)
end

m:OnNet('studioSync', Markers.ApplyStudioFeed)

function Markers.ResolvePosition(nodeType, fields)
    local manager = m.nodeManagers[nodeType]
    local coords = manager and rawtype(fields) == 'table' and Positions.ResolveNode(manager.nodeClass, fields)

    return coords and { x = coords.x, y = coords.y, z = coords.z } or false
end

function Markers.ResolveTilt(nodeType, fields)
    local manager = m.nodeManagers[nodeType]
    local pitch, roll = Positions.ResolveTilt(manager and manager.nodeClass, fields)

    return pitch and { pitch = pitch, roll = roll } or nil
end

function Markers.ResolveScale(nodeType, fields)
    local manager = m.nodeManagers[nodeType]
    return Positions.ResolveScale(manager and manager.nodeClass, fields)
end

function Markers.ResolveMoveTargets(nodes)
    local targets = {}

    for _, entry in ipairs(nodes) do
        local marker = rawtype(entry) == 'table' and markers[entry.id]
        local nodeType = marker and marker.nodeType or (rawtype(entry) == 'table' and entry.nodeType)
        local anchor = nodeType and rawtype(entry.fields) == 'table' and Markers.ResolvePosition(nodeType, entry.fields) or marker

        if anchor then
            targets[#targets + 1] = {
                id = entry.id,
                nodeType = nodeType,
                label = marker and marker.label or entry.label or entry.id,
                masterId = entry.masterId or entry.id,
                path = entry.path,
                anchor = { x = anchor.x, y = anchor.y, z = anchor.z },
                tilt = nodeType and Markers.ResolveTilt(nodeType, entry.fields) or nil,
                scale = nodeType and Markers.ResolveScale(nodeType, entry.fields) or nil,
            }
        end
    end

    return targets
end

function Markers.RefreshLabel(nodeId)
    local marker = markers[nodeId]
    if not marker then
        return
    end

    local label = resolveLabel(nodeId, marker.nodeType, marker.label)
    if label == marker.label then
        return
    end

    markers[nodeId] = { id = marker.id, nodeType = marker.nodeType, label = label, x = marker.x, y = marker.y, z = marker.z, disabled = marker.disabled }
    stream.dirty = true
end

function Markers.SetActive(active, farDistance)
    stream.active = active
    stream.radius = (tonumber(farDistance) or 0.0) + RESEND_STEP
    stream.pinnedId = nil
    stream.sent = nil
    camera.sent = false

    pushMarkers()
end

function Markers.SetPinned(id)
    if stream.pinnedId == id then
        return
    end

    stream.pinnedId = id
    markDirty()
end

function Markers.PushCamera()
    local needCamera = stream.active
        or Placement.IsMoveSessionActive()
        or AttachPoint.IsActive()
        or PropPlacer.IsModeActive()

    if not needCamera then
        return
    end

    local freeCam = m.EditorFreeCam
    local coords = freeCam:GetCoords()
    local rotation = freeCam:GetRotation()
    local fov = freeCam:GetFov()
    local aspect = GetAspectRatio(false)

    local moved = not camera.sent
        or #(coords - camera.coords) > CAMERA_EPSILON
        or #(rotation - camera.rotation) > CAMERA_EPSILON
        or math.abs(fov - camera.fov) > CAMERA_EPSILON
        or math.abs(aspect - camera.aspect) > CAMERA_EPSILON

    if not moved then
        if stream.active and stream.dirty then
            pushMarkers()
        end

        return
    end

    camera.sent = true
    camera.coords = coords
    camera.rotation = rotation
    camera.fov = fov
    camera.aspect = aspect

    ui.vueUi:SendMessage({
        action = 'worldEditor_markersCamera',
        camera = { x = coords.x, y = coords.y, z = coords.z, pitch = rotation.x, roll = rotation.y, yaw = rotation.z, fov = fov, aspect = aspect },
    })

    if stream.active then
        pushMarkers()
    end
end