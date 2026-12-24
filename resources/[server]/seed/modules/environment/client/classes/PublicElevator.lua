--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicElevator = m.PublicElevator

function PublicElevator.New(baseNode, name, floors)
    local self = PublicElevator:Adopt(baseNode)
    self.name = name
    self.floors = floors

    self:Spawn()

    return self
end

function PublicElevator:Spawn()
    self.zones = {}

    for i = 1, #self.floors do
        local floor = self.floors[i]

        local zone = target.Circle({ coords = floor.coords, radius = 1 }, {
            mode = 'prompt',
            promptOffset = vec3(0.0, 0.0, 0.0)
        })

        zone:AddOption(i18n("use_the_elevator")):on('select', function()
            m.OpenElevatorMenu(self.id, i, self.floors, self.name)
        end)

        zone:on('exited', function()
            m.CloseElevatorMenu()
        end)

        self.zones[#self.zones + 1] = zone
    end
end

function PublicElevator:Destroy()
    PublicElevator.Super.Destroy(self)

    if self.zones then
        for i = 1, #self.zones do
            self.zones[i]:Destroy()
        end
        self.zones = nil
    end
end

local function floorsFrom(data)
    local floors = {}
    for i = 1, #(data or {}) do
        local f = data[i]
        floors[i] = {
            label = f.label,
            coords = f.coords and vector3(f.coords.x, f.coords.y, f.coords.z) or nil,
        }
    end
    return floors
end

function PublicElevator.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicElevator.New(baseNode, clData.name, floorsFrom(clData.floors))
end

m.PublicElevator = PublicElevator