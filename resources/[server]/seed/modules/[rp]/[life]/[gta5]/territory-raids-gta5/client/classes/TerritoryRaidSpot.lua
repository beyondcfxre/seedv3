--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("territory-raids-gta5")

local worldEditorMod = Modules.Get("world-editor")

local TerritoryRaidSpot = m.TerritoryRaidSpot

function TerritoryRaidSpot.New(baseNode, patternId, center)
    local self = TerritoryRaidSpot:Adopt(baseNode)

    self.patternId = patternId
    self.center = center

    return self
end

function TerritoryRaidSpot.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local center = vector3(clData.center.x, clData.center.y, clData.center.z)

    return TerritoryRaidSpot.New(baseNode, clData.patternId, center)
end

m.TerritoryRaidSpot = TerritoryRaidSpot
