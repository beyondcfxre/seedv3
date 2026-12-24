--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

m.Errors = {}
m.Fields = {}
m.Nodes = {}
m.Positions = {}
m.Settings = {}
m.Tree = {}
m.Values = {}

if IS_SERVER then
    m.Ai = {}
    m.Events = {}
    m.Folders = {}
    m.History = {}
    m.Init = {}
    m.Store = {}
    m.Sync = {}
    m.Timeline = {}
    m.Transfer = {}
    m.Tx = {}
else
    m.AttachPoint = {}
    m.Camera = {}
    m.Editor = {}
    m.LibraryPreview = {}
    m.Markers = {}
    m.OutfitPreview = {}
    m.Placement = {}
    m.Preview = {}
    m.PropPlacer = {}

    local librariesLoaded = false
    local function loadLibraries()
        if librariesLoaded then
            return
        end

        librariesLoaded = true

        local fullPath = ('%s/shared/librairies.lua'):format(m:GetPath())
        local source = LoadResourceFile(CURRENT_RESOURCE, fullPath)
        if not source then
            IO.Warn(('world-editor: missing %s'):format(fullPath))
            return
        end

        local chunk, err = load(source, '@' .. fullPath, 't')
        if not chunk then
            IO.Warn(('world-editor: failed to compile %s: %s'):format(fullPath, err))
            return
        end

        chunk()
    end

    m.LIBRARIES = setmetatable({}, {
        __index = function(_, k)
            loadLibraries()
            return m.LIBRARIES ~= nil and rawget(m.LIBRARIES, k) or nil
        end
    })
end
