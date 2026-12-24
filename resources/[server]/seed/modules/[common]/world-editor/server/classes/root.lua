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

local FolderTree = {}
FolderTree.__index = FolderTree

function FolderTree.new()
    return setmetatable({ nodes = {} }, FolderTree)
end

function FolderTree:AddNode(node)
    self.nodes[node.id] = node
end

function FolderTree:RemoveNode(node)
    self.nodes[node.id] = nil
end

function FolderTree:GetNode(id)
    return self.nodes[id]
end

function FolderTree:GetNodes()
    return self.nodes
end

local WorldRoot = {
    nodeManagers = {},
    index = {},
    folderTree = FolderTree.new(),
}

function WorldRoot:IndexNode(id, manager)
    self.index[id] = manager
end

function WorldRoot:UnindexNode(id, manager)
    if self.index[id] == manager then
        self.index[id] = nil
    end
end

function WorldRoot:GetNodeManager(id)
    return self.index[id]
end

function WorldRoot:GetNode(id)
    local manager = self.index[id]

    if not manager then
        return nil
    end

    return manager:FindNode(id)
end

function WorldRoot:GetManagers()
    return self.nodeManagers
end

m.WorldRoot = WorldRoot
m.FolderTree = FolderTree
