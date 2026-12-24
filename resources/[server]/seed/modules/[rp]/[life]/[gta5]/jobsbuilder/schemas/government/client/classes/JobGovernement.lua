--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('government')

local JobGovernement = m.JobGovernement

function JobGovernement.New(jobNode, craftingPositions, territory)
    local self = JobGovernement:Adopt(jobNode)
    self.craftingPositions = craftingPositions
    self.territory = territory
    self.craftingZones = {}

    self:Spawn()

    return self
end

function JobGovernement:Spawn()
    for i = 1, #(self.craftingPositions or {}) do
        local coords = self.craftingPositions[i]
        if coords then
            local zone, prompt = m.CreateBuilderZone(coords, {
                helpPrompt = { textLabel = 'craft_doc' }
            })

            prompt:on('select', function()
                s.OpenCraftingTable({ id = self.societyId })
            end)

            self.craftingZones[#self.craftingZones + 1] = zone
        end
    end
end

function JobGovernement:Destroy()
    JobGovernement.Super.Destroy(self)

    for i = 1, #self.craftingZones do
        self.craftingZones[i]:Destroy()
    end

    self.craftingZones = {}
end

function JobGovernement.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)

    local craftingPositions = {}
    for i, coords in ipairs(memberData.craftingPositions or {}) do
        craftingPositions[i] = vector3(coords.x, coords.y, coords.z)
    end

    return JobGovernement.New(jobNode, craftingPositions, memberData.territory)
end

function JobGovernement:GetTerritory()
    return self.territory
end

m.JobGovernement = JobGovernement