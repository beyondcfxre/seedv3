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

local Registry = m.Nodes.Registry or {}
m.Nodes.Registry = Registry

function Registry.Add(nodeType, values, folderId, actor)
    if not m.Store.ready then
        return nil
    end

    actor = actor or nil
    local fakeActor = actor

    if not fakeActor then
        local record, err = m.NodesApi.Create(nodeType, values, folderId or 'root', {
            GetAccountId = function() return 'console' end,
            GetSource = function() return 0 end,
            source = 0,
            GetFullName = function() return 'Console' end,
            GetName = function() return 'Console' end,
            HasPermission = function() return true end,
            IsOwner = function() return true end,
        })

        if record then
            m.Sync.Nodes({ record }, nil, nil)
        end

        return record
    end

    local record = m.NodesApi.Create(nodeType, values, folderId or 'root', actor)

    if record then
        m.Timeline.Add(actor, 'node.create', { kind = 'node', id = record.id, label = record.label })
        m.Sync.Nodes({ record }, nil, actor)
    end

    return record
end

function Registry.Remove(nodeId, actor)
    return m.NodesApi.Delete(nodeId, actor or {
        GetAccountId = function() return 'console' end,
        source = 0,
        GetFullName = function() return 'Console' end,
        GetName = function() return 'Console' end,
        HasPermission = function() return true end,
        IsOwner = function() return true end,
    })
end
