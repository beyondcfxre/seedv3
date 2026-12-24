--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldBlipCategory = m.WorldBlipCategory

function WorldBlipCategory.New(baseNode, label, icon)
    local self = WorldBlipCategory:Adopt(baseNode)

    self.label = label
    self.icon = icon

    return self
end

function WorldBlipCategory.FromClientData(clData)
    local baseNode = m.WorldNode.FromClientData(clData)

    return WorldBlipCategory.New(baseNode, clData.label, clData.icon)
end
