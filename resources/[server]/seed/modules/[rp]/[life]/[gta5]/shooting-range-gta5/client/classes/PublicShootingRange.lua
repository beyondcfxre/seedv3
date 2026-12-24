--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("shooting-range-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicShootingRange = m.PublicShootingRange

function PublicShootingRange.New(baseNode, center, promptOffset, lanes)
    local self = PublicShootingRange:Adopt(baseNode)
    self.center = center
    self.promptOffset = promptOffset or vector3(0.0, 0.0, 0.0)
    self.lanes = lanes

    for _, lane in ipairs(lanes) do
        local headingRad = math.rad(lane.targets[1].w)

        lane.right = vector3(math.cos(headingRad), math.sin(headingRad), 0.0)
        lane.forward = vector3(-math.sin(headingRad), math.cos(headingRad), 0.0)

        lane.halfWidth = m:CFG().StandHalfWidth

        for _, other in ipairs(lanes) do
            if other ~= lane then
                lane.halfWidth = math.min(lane.halfWidth, #(other.terminal.xy - lane.terminal.xy) / 2.0)
            end
        end
    end

    return self
end

function PublicShootingRange.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicShootingRange.New(baseNode, clData.center, clData.promptOffset, clData.lanes)
end

m.PublicShootingRange = PublicShootingRange
