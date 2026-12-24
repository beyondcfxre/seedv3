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

local ServerNode = {}

function ServerNode.FromRecord(record)
    local node = {
        id = record.id,
        nodeType = record.nodeType,
        folderId = record.folderId or 'root',
        label = record.label or record.id,
        nodeLabel = record.label or record.id,
        disabled = record.disabled == true,
        nodeDisabled = record.disabled == true,
        isMaster = false,
        dormant = false,
        version = record.version or 1,
        values = record.values or {},
        record = record,
    }

    function node:GetFieldValues()
        return self.values
    end

    function node:SetFieldValues(values)
        self.values = values or {}
    end

    function node:ToClientData()
        return m.Store.BuildClientData(self.record)
    end

    function node:Destroy()
        self:QueueRemoval()
    end

    function node:QueueRemoval()
        m.Store.QueueNodeRemoval(self.id)
    end

    return node
end

m.ServerNode = ServerNode
