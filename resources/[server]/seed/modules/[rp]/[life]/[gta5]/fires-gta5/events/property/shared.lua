--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local PropertyFireEventManager = {}

local __instance = {
    __index = PropertyFireEventManager,
    __type = 'PropertyFireEventManager'
}

function PropertyFireEventManager.New()
    local self = setmetatable(m.FireEventManager.New(m.FireEventType.PROPERTY, false), __instance)
    return self
end

setmetatable(PropertyFireEventManager, { __index = m.FireEventManager })
m.SetFireEventManager(m.FireEventType.PROPERTY, PropertyFireEventManager.New())