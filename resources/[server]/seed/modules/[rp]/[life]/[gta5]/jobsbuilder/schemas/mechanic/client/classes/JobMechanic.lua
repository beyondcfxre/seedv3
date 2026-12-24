--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')

local JobMechanic = m.JobMechanic

function JobMechanic.New(jobNode, customMenus, customMenuRadius)
    local self = JobMechanic:Adopt(jobNode)
    self.customMenus = customMenus
    self.customMenuRadius = customMenuRadius or JobMechanic.DEFAULT_CUSTOM_MENU_RADIUS
    self.customMenuZones = {}

    self:Spawn()

    return self
end

function JobMechanic.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)

    local customMenus = {}
    for i = 1, #(memberData.customMenus or {}) do
        local coords = memberData.customMenus[i]
        if coords then
            customMenus[i] = vector3(coords.x, coords.y, coords.z)
        end
    end

    return JobMechanic.New(jobNode, customMenus, memberData.customMenuRadius)
end

local ui = Modules.Get('ui')

function JobMechanic:Spawn()
    for i = 1, #(self.customMenus or {}) do
        local coords = self.customMenus[i]
        if coords then
            local zone = m.CreateBuilderZone(coords, { zoneScale = self.customMenuRadius })

            zone:ShowWhen(function()
                return CPlayer().InVehicle and not s.IsCustomizing()
            end)

            local hints <const> = ui.Hints.New():Set({ { i18n('customize_veh'), 'context_secondary' } })

            zone:on('entered', function()
                hints:Show()
            end)

            zone:on('exited', function()
                hints:Hide()
            end)

            zone:once('destroy', function()
                hints:Destroy()
            end)

            zone:OnControl('context_secondary', 'released', function()
                s.OpenCustomizationZone({ id = self.societyId }, zone)
            end)

            self.customMenuZones[#self.customMenuZones + 1] = zone
        end
    end
end

function JobMechanic:Destroy()
    JobMechanic.Super.Destroy(self)

    for i = 1, #self.customMenuZones do
        self.customMenuZones[i]:Destroy()
    end

    self.customMenuZones = {}
end

m.JobMechanic = JobMechanic
