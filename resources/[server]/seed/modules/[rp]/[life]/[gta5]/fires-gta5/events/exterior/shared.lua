--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local ExteriorFireEventManager = {}

local __instance = {
    __index = ExteriorFireEventManager,
    __type = 'ExteriorFireEventManager'
}

function ExteriorFireEventManager.New()
    local self = setmetatable(m.FireEventManager.New(m.FireEventType.EXTERIOR, true), __instance)
    return self
end

setmetatable(ExteriorFireEventManager, { __index = m.FireEventManager })
m.SetFireEventManager(m.FireEventType.EXTERIOR, ExteriorFireEventManager.New())
