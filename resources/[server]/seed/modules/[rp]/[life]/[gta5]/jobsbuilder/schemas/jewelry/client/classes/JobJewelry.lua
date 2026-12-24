--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('jewelry')

local clothesShopsMod = Modules.Get('clothes-shops-gta5')

local JobJewelry = m.JobJewelry

function JobJewelry.New(jobNode, clothesShop)
    local self = JobJewelry:Adopt(jobNode)
    self.clothesShop = clothesShop

    if clothesShop then
        local jobNodeRef = self

        function clothesShop:CanInteract()
            local society = jobNodeRef:GetSociety()
            return society ~= nil and society.type == 'job' and s:IsJobActive(society) or false
        end
    end

    return self
end

function JobJewelry.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local clothesShop = clData.clothesShop and clothesShopsMod.PublicClothesShop.FromClientData(clData.clothesShop) or nil

    return JobJewelry.New(jobNode, clothesShop)
end

m.JobJewelry = JobJewelry