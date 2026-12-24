--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldNode = Class.Define('WorldNode', {
    extends = EventBase,
    manual = true
})

function WorldNode.GetEditorFields()
    return {}
end

function WorldNode:Destroy()
    self:emit('destroying')

    if IS_SERVER then
        self:QueueRemoval()
    end
end

m.WorldNode = WorldNode
