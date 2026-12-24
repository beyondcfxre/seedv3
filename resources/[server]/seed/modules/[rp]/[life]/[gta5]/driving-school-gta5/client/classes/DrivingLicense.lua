--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')

local worldEditorMod = Modules.Get('world-editor')

local DrivingLicense = m.DrivingLicense

function DrivingLicense.New(baseNode, licenseType, label, price, vehicleModel, instructorModel, path)
    local self = DrivingLicense:Adopt(baseNode)
    self.licenseType = licenseType
    self.label = label
    self.price = price
    self.vehicleModel = vehicleModel
    self.instructorModel = instructorModel
    self.path = path or {}
    return self
end

function DrivingLicense.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    local path = {}
    for i = 1, #(clData.path or {}) do
        local point = clData.path[i]
        path[i] = {
            coords = vector3(point.coords.x, point.coords.y, point.coords.z),
            maxSpeed = point.maxSpeed,
        }
    end

    return DrivingLicense.New(
        baseNode,
        clData.licenseType,
        clData.label,
        clData.price,
        clData.vehicleModel,
        clData.instructorModel,
        path
    )
end
