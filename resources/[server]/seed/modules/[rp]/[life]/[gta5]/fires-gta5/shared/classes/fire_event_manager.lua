--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local FireEventManager = {}

local __instance = {
    __index = FireEventManager,
    __type = 'FireEventManager'
}

function FireEventManager.New(type, public)
    local self = setmetatable(EventBase(), __instance)
    self.type = type
    self.public = public
    return self
end

if IS_SERVER then
    function FireEventManager:Create(id, coords, durability, extra)
        local fireEvent = m.FireEvent(id, coords, self, durability, extra)
        return fireEvent
    end
end

setmetatable(FireEventManager, {
    __index = EventBase,
    __call = function(self, ...)
        return FireEventManager.New(...)
    end
})

m.FireEventManager = FireEventManager