--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

local PublicPrisonIntake = m.PublicPrisonIntake

function PublicPrisonIntake.New(baseNode, route, lockerStop, guideModel, guideCoords, guideRoute)
    local self = PublicPrisonIntake:Adopt(baseNode)
    self.route = route
    self.lockerStop = lockerStop
    self.guideModel = guideModel
    self.guideCoords = guideCoords
    self.guideRoute = guideRoute

    return self
end

local function toVector4(coords)
    return vector4(coords.x, coords.y, coords.z, coords.w or 0.0)
end

local function toPath(steps)
    local path = {}

    for i = 1, #steps do
        path[i] = vector3(steps[i].x, steps[i].y, steps[i].z)
    end

    return path
end

function PublicPrisonIntake.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicPrisonIntake.New(baseNode, toPath(clData.route), clData.lockerStop, clData.guideModel, toVector4(clData.guideCoords), toPath(clData.guideRoute))
end
