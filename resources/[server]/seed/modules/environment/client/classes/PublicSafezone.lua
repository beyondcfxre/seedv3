--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local PublicSafezone = m.PublicSafezone

function PublicSafezone.New(baseNode, coords, range, active)
    local self = PublicSafezone:Adopt(baseNode)
    self.coords = coords
    self.range = range
    self.active = active
    return self
end

function PublicSafezone.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return PublicSafezone.New(baseNode, coords, clData.range, clData.active)
end

m.PublicSafezone = PublicSafezone