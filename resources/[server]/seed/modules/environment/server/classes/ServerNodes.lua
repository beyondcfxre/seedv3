--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

local editorModule = Modules.Get('world-editor')

function m.GetNodeData(nodeType, id)
    if not editorModule then
        return nil
    end

    local manager = editorModule.GetNodeManager and editorModule.GetNodeManager(nodeType)
    local node = manager and manager.GetNode and manager:GetNode(id)

    if node then
        return node
    end

    if editorModule.GetNode then
        local ok, found = pcall(editorModule.GetNode, id)
        if ok then
            return found
        end
    end

    return nil
end

function m.IsWithin(coords, target, radius)
    return #(vector3(coords.x, coords.y, coords.z) - vector3(target.x, target.y, target.z)) <= radius
end
