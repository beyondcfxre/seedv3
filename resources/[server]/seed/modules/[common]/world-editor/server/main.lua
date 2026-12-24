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

m:Description('World Editor is a system for managing seed modules')
m:Version('1.0.0')

function m.RegisterNodeType(nodeType, nodeClass, options)
    assert(type(nodeType) == 'string', 'RegisterNodeType expects a node type')
    assert(type(nodeClass) == 'table', 'RegisterNodeType expects a node class')

    if m.WorldRoot.nodeManagers[nodeType] then
        IO.Warn(('world-editor: node type %s is already registered'):format(nodeType))
        return m.WorldRoot.nodeManagers[nodeType]
    end

    local moduleName = nil

    if Modules.GetCallerModuleName then
        moduleName = Modules.GetCallerModuleName(2)
    end

    local manager = m.WorldManager.New(nodeType, nodeClass, options, moduleName)

    m.WorldRoot.nodeManagers[nodeType] = manager
    m.Init.Invalidate(nodeType)

    IO.Debug(('world-editor: node type %s registered (module %s)'):format(nodeType, tostring(moduleName)))

    return manager
end

function m.HasEditorAccess(player)
    if not player then
        return false
    end

    return player:IsOwner()
        or player:HasPermission('manage_world_editor')
        or player:HasPermission('world_editor')
end

function m.GetEditorPlayer(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.HasEditorAccess(player) then
        return nil
    end

    return player
end

local function ensureSession(playerId)
    local player = m.GetEditorPlayer(playerId)

    if not player then
        return false
    end

    m.Sessions.Open(player)
    return true
end

m.EnsureEditorSession = ensureSession

function m.AddNode(nodeType, values, actor)
    if not actor or not m.HasEditorAccess(actor) then
        return nil
    end

    local record = m.NodesApi.Create(nodeType, values, 'root', actor)

    if record then
        m.Sync.Nodes({ record }, nil, actor)
    end

    return record
end

function m.RemoveNode(nodeId, actor)
    if not actor or not m.HasEditorAccess(actor) then
        return false
    end

    return m.NodesApi.Delete(nodeId, actor)
end

function m.GetNodesOfType(nodeType)
    local out = {}

    for _, record in pairs(m.Store.nodes) do
        if record.nodeType == nodeType then
            out[#out + 1] = m.Store.BuildClientData(record)
        end
    end

    return out
end

function m.GetNode(nodeId)
    local record = m.Store.nodes[nodeId]

    return record and m.Store.BuildClientData(record) or nil
end

exports('hasEditorAccess', function(playerId)
    return m.HasEditorAccess(SEED.GetPlayer(playerId))
end)

exports('getNode', m.GetNode)
exports('getNodesOfType', m.GetNodesOfType)

CreateThread(function()
    Wait(250)

    m.Store.Load()

    for _, record in pairs(m.Store.nodes) do
        local manager = m.WorldRoot.nodeManagers[record.nodeType]

        if manager then
            manager:AddNode(m.ServerNode.FromRecord(record))
        else
            IO.Warn(('world-editor: node %s has unknown type %s'):format(record.id, tostring(record.nodeType)))
        end
    end

    m.Settings.ApplyStored()

    m.WorldRoot.ready = true

    IO.Info(('world-editor ready (%d node type(s), %d node(s))'):format(
        (function()
            local count = 0
            for _ in pairs(m.WorldRoot.nodeManagers) do count = count + 1 end
            return count
        end)(),
        (function()
            local count = 0
            for _ in pairs(m.Store.nodes) do count = count + 1 end
            return count
        end)()
    ))
end)

SEED.On('player:positionReady', function(player)
    m.Init.Send(player.source)
end)

SEED.On('player:accountLoaded', function(player)
    if m.HasEditorAccess(player) then
        m.Init.Send(player.source)
    end
end)
