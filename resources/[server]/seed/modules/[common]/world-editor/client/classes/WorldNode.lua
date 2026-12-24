--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldNode = m.WorldNode

function WorldNode.New(id)
    local self = WorldNode:Adopt(WorldNode.Super.New())
    self.id = id
    return self
end

function WorldNode.GetEditorProperties()
    return {}
end

function WorldNode.FromClientData(data)
    return WorldNode.New(data.nodeId)
end