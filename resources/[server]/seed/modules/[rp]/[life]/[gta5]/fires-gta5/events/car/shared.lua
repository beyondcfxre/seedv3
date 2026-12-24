--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local CarFireEventManager = {}

local __instance = {
    __index = CarFireEventManager,
    __type = 'CarFireEventManager'
}

function CarFireEventManager.New()
    local self = setmetatable(m.FireEventManager.New(m.FireEventType.CAR, true), __instance)
    return self
end

setmetatable(CarFireEventManager, { __index = m.FireEventManager })
m.SetFireEventManager(m.FireEventType.CAR, CarFireEventManager.New())
