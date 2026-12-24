--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CSkin = {}
local __instance = {
    __index = CSkin,
    __type = "CSkin"
}

CSkin.NewInstance = function()
    return setmetatable({}, __instance)
end

CSkin.New = SEED.UnsupportedHelper('CSkin.New',
    'platform driver missing — load client/drivers/<game>/classes/cskin.lua')

setmetatable(CSkin, {
    __call = function(_, ...)
        return CSkin.New(...)
    end
})

SEED.Classes.CSkin = CSkin
