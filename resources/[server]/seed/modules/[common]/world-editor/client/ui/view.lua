--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Camera = m.Camera
local Editor = m.Editor
local Errors = m.Errors
local Markers = m.Markers
local Positions = m.Positions
local UiReceivers = Editor.UiReceivers

local LIBRARY_PREFS_KVP <const> = 'world_editor_library_prefs'
local LIBRARY_PREFS_MAX_BYTES <const> = 64 * 1024

UiReceivers['worldEditor_hideUI'] = Editor.WithoutPermission(function(_, cb)
    Editor.Close()
    cb({ success = true })
end)

UiReceivers['worldEditor_startFly'] = Editor.WithoutPermission(function(_, cb)
    Camera.RequestFly()
    cb({ success = true })
end)

UiReceivers['worldEditor_dolly'] = Editor.WithoutPermission(function(data, cb)
    Camera.Dolly(tonumber(data.notches))
    cb({ success = true })
end)

UiReceivers['worldEditor_teleport'] = Editor.WithoutPermission(function(data, cb)
    local coords = data.coords
    if not coords then
        cb({ success = false })
        return
    end

    if data.exit then
        Camera.SetReturnPoint(coords, data.heading)
        Editor.Close()
        cb({ success = true })
        return
    end

    m.EditorFreeCam:SetCoords(vec3(coords.x, coords.y, coords.z))
    cb({ success = true })
end)

UiReceivers['worldEditor_focusNode'] = function(data, cb)
    local coords, heading

    if rawtype(data.position) == 'table' then
        coords, heading = data.position, data.position.w
    elseif rawtype(data.fields) == 'table' then
        local manager = m.nodeManagers[data.nodeType]
        coords, heading = Positions.ResolveNode(manager and manager.nodeClass, data.fields)
    end

    if not coords then
        GAME.Notification(Errors.Text(m.MANAGE_ERRORS.NODE_HAS_NO_POSITION))
        cb({ success = false })
        return
    end

    Camera.MoveTo(coords, heading)
    cb({ success = true })
end

UiReceivers['worldEditor_setCategory'] = function(data, cb)
    Editor.RunCategoryAction(data.category)
    cb({ success = true })
end

UiReceivers['worldEditor_setMarkersActive'] = function(data, cb)
    Markers.SetActive(Editor.IsOpen() and data.active == true, data.farDistance)
    cb({ success = true })
end

UiReceivers['worldEditor_setPinnedMarker'] = function(data, cb)
    Markers.SetPinned(rawtype(data.id) == 'string' and data.id or nil)
    cb({ success = true })
end

UiReceivers['worldEditor_getLibraryPrefs'] = Editor.WithoutPermission(function(_, cb)
    local ok, prefs = pcall(json.decode, GetResourceKvpString(LIBRARY_PREFS_KVP) or '')

    cb({ prefs = ok and rawtype(prefs) == 'table' and prefs or false })
end)

UiReceivers['worldEditor_setLibraryPrefs'] = Editor.WithoutPermission(function(data, cb)
    local ok, encoded = pcall(json.encode, data.prefs)

    if not ok or rawtype(data.prefs) ~= 'table' or #encoded > LIBRARY_PREFS_MAX_BYTES then
        cb({ success = false })
        return
    end

    SetResourceKvp(LIBRARY_PREFS_KVP, encoded)
    cb({ success = true })
end)