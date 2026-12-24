--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local s = m.Schema('delivery')

local JobDelivery = m.JobDelivery

function JobDelivery.New(jobNode, buyZone)
    local self = JobDelivery:Adopt(jobNode)
    self.buyZone = buyZone

    self:Spawn()

    return self
end

function JobDelivery.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobDelivery.New(jobNode, memberData.buyZone)
end

function JobDelivery:SpawnBuyZone()
    local zone, prompt = m.CreateBuilderZone(self.buyZone, {
        helpPrompt = { textLabel = 'access_delivery_shop' }
    })
    self.buyZone = zone

    prompt:on('select', function()
        s.OpenBuyMenu(self)
    end)
end

function JobDelivery:Spawn()
    if self.buyZone then
        self:SpawnBuyZone()
    end
end

function JobDelivery:Destroy()
    JobDelivery.Super.Destroy(self)

    if self.buyZone then
        self.buyZone:Destroy()
        self.buyZone = nil
    end
end

m.JobDelivery = JobDelivery