--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER_ID("hurricane") then
    return
end

local m = iAm("diving-gta5")
local CFG = m:CFG()

local treasuresByItem = {}

function m.PlayDivingAnim(ped, animDict, animName, duration, flags)
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(ped, animDict, animName, 1.0, 0.3, duration, flags, 0.0, false, false, false)
    freeAnimDict()
end

local function indexSettings()
    table.wipe(treasuresByItem)

    for key, treasure in pairs(CFG.Items or {}) do
        local itemName = type(treasure) == 'table' and (treasure.item or (type(key) == 'string' and key))

        if itemName then
            treasuresByItem[itemName] = treasure
            treasure.buttonLabel = treasure.buttonLabel or ('Vendre : %s'):format(treasure.label or itemName)
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetTreasure(itemName)
    return treasuresByItem[itemName]
end

function m.HasRewardInInventory(inventory)
    local invItems = inventory.items

    for i = 1, #invItems do
        if treasuresByItem[invItems[i].name] then
            return true
        end
    end   

    return false
end