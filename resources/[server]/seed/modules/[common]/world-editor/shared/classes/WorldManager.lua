--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Init = m.Init

local WorldManager = Class.Define('WorldManager', { extends = EventBase, manual = true })

function WorldManager.New(name, nodeClass, options, moduleName)
    nodeClass.nodeType = name

    local self = WorldManager:Adopt(WorldManager.Super.New())
    self.name = name
    self.nodeClass = nodeClass
    self.nodes = {}
    self.dormant = {}
    self.serverOnly = options ~= nil and options.serverOnly == true
    self.moduleName = moduleName

    return self
end

function WorldManager:AddNode(node)
    if IS_SERVER then
        m.WorldRoot:IndexNode(node.id, self)
    end

    if node.dormant then
        self.dormant[node.id] = node

        if node.isMaster then
            m.WorldRoot.folderTree:AddNode(node)
        end

        return
    end

    self.nodes[node.id] = node

    if IS_SERVER and node.isMaster then
        m.WorldRoot.folderTree:AddNode(node)
        Init.Invalidate(self.name)
    end

    self:emit('created', node)
end

function WorldManager:RemoveNode(id)
    if IS_SERVER then
        m.WorldRoot:UnindexNode(id, self)
    end

    local dormant = self.dormant[id]
    if dormant then
        self.dormant[id] = nil

        if dormant.isMaster then
            m.WorldRoot.folderTree:RemoveNode(dormant)
        end

        return
    end

    local node = self.nodes[id]
    if node then
        self.nodes[id] = nil

        if IS_SERVER and node.isMaster then
            m.WorldRoot.folderTree:RemoveNode(node)
            Init.Invalidate(self.name)
        end

        node:Destroy()
        self:emit('destroyed', node)
    end
end

function WorldManager:ClearNodes()
    for id in pairs(self.nodes) do
        self:RemoveNode(id)
    end
end

function WorldManager:GetNode(id)
    return self.nodes[id]
end

function WorldManager:FindNode(id)
    return self.nodes[id] or self.dormant[id]
end

function WorldManager:GetDormantNodes()
    return self.dormant
end

function WorldManager:IsExist(id)
    return self.nodes[id] ~= nil
end

function WorldManager:GetAllNodes()
    return self.nodes
end

m.WorldManager = WorldManager