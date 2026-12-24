--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('achievements-gta5')

local CFG = m:CFG()

local function checkInventory(player)
    for _, item in ipairs(player:GetInventoryItems() or {}) do
        local key = CFG.LegacyItems[item.name]

        if key then
            m.GrantLegacy(player, key)
        end
    end
end

m:On('loaded', function(player)
    checkInventory(player)
end)

SEED.On('player:itemAdded', function(player, record, name)
    local key = CFG.LegacyItems[name]

    if key and player and player.source then
        m.GrantLegacy(player, key)
    end
end)