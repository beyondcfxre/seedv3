--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-core-gta5")

local Faction = {}

local __instance = {
    __index = Faction,
    __type = "Faction",
    __lt = function(a, b)
        return a.influence < b.influence
    end
}

function Faction.New(id, label, influence)
    local self = setmetatable(EventBase(), __instance)
    self.id = id
    self.label = label
    self.influence = influence
    return self
end

function Faction:GetId()
    return self.id
end

setmetatable(Faction, {
    __index = EventBase,
    __call = function(self, ...)
        return Faction.New(...)
    end
})

m.Faction = Faction