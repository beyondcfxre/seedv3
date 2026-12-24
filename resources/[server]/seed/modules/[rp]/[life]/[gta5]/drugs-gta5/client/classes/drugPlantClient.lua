--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

local DrugPlantClient = {}
local __instance = {
    __index = DrugPlantClient,
    __type = "DrugPlantClient"
}

function DrugPlantClient.New(id, _type, entityId, model, coords, startTime, progress, lastWateredTime, illuminatedAmount)
    local self = setmetatable({}, __instance)

    self.id = id
    self.type = _type
    self.entityId = entityId
    self.model = model
    self.coords = coords
    self.startTime = startTime
    self.progress = progress
    self.lastWateredTime = lastWateredTime
    self.illuminatedAmount = illuminatedAmount

    self.progressPercentage = 0
    self.waterDecreaseProportion = nil
    self.waterDecreaseInBonus = 0
    self.lightDecreaseInBonus = 0

    return self
end

function DrugPlantClient:Tick(plantCfg, currentTime, bonus)
    local waterDecrease, lightDecrease = self:CalculateDecreases(plantCfg, currentTime)
    waterDecrease, lightDecrease = (waterDecrease / 2), (lightDecrease / 2)

    if waterDecrease > 0 and lightDecrease > 0 then
        self.progress += (m.CHECK_INTERVAL / 1000) * (waterDecrease + lightDecrease + (bonus / 100))
    end

    self:CalculateProgressPercentage(plantCfg)
end

function DrugPlantClient:CalculateDecreases(plantCfg, currentTime)
    local plantCaring = plantCfg.caring
    local waterCaring = plantCaring.water
    local lightCaring = plantCaring.light

    local elapsedTimeRatio = (currentTime - self.lastWateredTime) / waterCaring.duration
    self.waterDecreaseProportion = Utils.Math.LimitWithinRange(elapsedTimeRatio, 0, 1)

    local thirtyRatio = math.floor(self.waterDecreaseProportion * #waterCaring.decrease)
    local waterDecreaseRange = Utils.Math.LimitWithinRange(thirtyRatio, 1, #waterCaring.decrease)

    local waterDecrease = math.max(plantCaring.water.decrease[waterDecreaseRange], 0)
    self.waterDecreaseInBonus = ((waterDecrease - 1) / 2) * 100

    local lightDecrease = (self.illuminatedAmount > 0) and lightCaring.decrease[1] or lightCaring.decrease[2]
    self.lightDecreaseInBonus = ((lightDecrease - 1) / 2) * 100

    return waterDecrease, lightDecrease
end

function DrugPlantClient:CalculateProgressPercentage(plantCfg)
    self.progressPercentage = self.progress / plantCfg.duration
end

function DrugPlantClient:Destroy()
    self.prompt:Remove()
    GAME.DeleteEntity(self.entityId)
end

setmetatable(DrugPlantClient, {
    __call = function(self, ...)
        return DrugPlantClient.New(...)
    end
})

SEED.Classes.DrugPlantClient = DrugPlantClient 