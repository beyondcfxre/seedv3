--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")
local CFG = m:CFG()

local fishByItem = {}
local fishItemNames = {}
local rarityByName = {}
local zoneByName = {}

local sortedRarityNames = {}

local function indexSettings()
    table.wipe(fishByItem)
    table.wipe(fishItemNames)
    table.wipe(rarityByName)
    table.wipe(zoneByName)
    table.wipe(sortedRarityNames)

    for key, fishCfg in pairs(CFG.Fish or {}) do
        local itemName = fishCfg.item or (type(key) == 'string' and key)
        if itemName then
            fishByItem[itemName] = fishCfg
            fishItemNames[#fishItemNames + 1] = itemName
        end
    end

    table.sort(fishItemNames)

    for key, rarityCfg in pairs(CFG.Rarities or {}) do
        local rarityName = rarityCfg.key or (type(key) == 'string' and key)
        if rarityName then
            rarityByName[rarityName] = rarityCfg
            sortedRarityNames[#sortedRarityNames + 1] = rarityName
        end
    end

    table.sort(sortedRarityNames, function(a, b)
        return (rarityByName[a].order or 0) < (rarityByName[b].order or 0)
    end)

    for key, zoneCfg in pairs(CFG.Zones or {}) do
        local zoneName = zoneCfg.key or (type(key) == 'string' and key)
        if zoneName then
            zoneByName[zoneName] = zoneCfg
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)
indexSettings()

function m.GetFish(itemName)
    return fishByItem[itemName]
end

function m.GetFishItemNames()
    return fishItemNames
end

function m.GetRarity(rarityName)
    return rarityByName[rarityName]
end

function m.GetZone(zoneName)
    return zoneByName[zoneName]
end

function m.GetSortedRarityNames()
    return sortedRarityNames
end

function m.GetFishRarity(fishName)
    local fishCfg = fishByItem[fishName]
    local rarityName = fishCfg and fishCfg.rarity or CFG.DefaultRarity

    if not rarityByName[rarityName] then
        IO.Warn(("[fishing] unknown rarity '%s' for fish '%s', falling back to '%s'"):format(tostring(rarityName), tostring(fishName), CFG.DefaultRarity))
        rarityName = CFG.DefaultRarity
    end

    return rarityName, rarityByName[rarityName] or {}
end

function m.GetFishDifficulty(fishName)
    local _, rarityCfg = m.GetFishRarity(fishName)
    return rarityCfg.difficulty or CFG.DefaultDifficulty
end

function m.ScaleMinigameReel(difficulty)
    local reel = CFG.Minigame.reel
    local scaling = CFG.Minigame.difficultyScaling

    local scaled = {}
    for k, v in pairs(reel) do
        scaled[k] = v
    end

    for key, exponent in pairs(scaling) do
        local value = reel[key]
        if value == nil or exponent == 0 then
            goto continue
        end

        local factor = difficulty ^ exponent

        if type(value) == 'table' then
            scaled[key] = { min = value.min * factor, max = value.max * factor }
        else
            scaled[key] = value * factor
        end

        ::continue::
    end

    return scaled
end

function m.GetZonesAtCoords(coords)
    local zones = {}

    for zoneName, zoneCfg in pairs(zoneByName) do
        if #(coords.xy - zoneCfg.center.xy) <= zoneCfg.radius then
            zones[zoneName] = true
        end
    end

    return zones
end

function m.IsFishAvailableInZones(fishCfg, zones)
    if not fishCfg.zones or #fishCfg.zones == 0 then
        return true
    end

    for i = 1, #fishCfg.zones do
        if zones[fishCfg.zones[i]] then
            return true
        end
    end

    return false
end

function m.GetFishDropWeight(fishName, luckMultiplier)
    local fishCfg = fishByItem[fishName]
    if not fishCfg then
        return 0
    end

    local _, rarityCfg = m.GetFishRarity(fishName)
    local dropWeight = fishCfg.dropWeight or rarityCfg.dropWeight or 0

    if luckMultiplier and rarityCfg.luckBoosted then
        dropWeight = dropWeight * luckMultiplier
    end

    return dropWeight
end

local function buildFishPool(zones, luckMultiplier, ignoreZones)
    local candidates = {}
    local totalDropWeight = 0

    for fishName, fishCfg in pairs(fishByItem) do
        if ignoreZones or m.IsFishAvailableInZones(fishCfg, zones) then
            local dropWeight = m.GetFishDropWeight(fishName, luckMultiplier)

            if dropWeight > 0 then
                totalDropWeight = totalDropWeight + dropWeight
                candidates[#candidates + 1] = { name = fishName, dropWeight = dropWeight }
            end
        end
    end

    return candidates, totalDropWeight
end

function m.GetFishPool(zones, luckMultiplier)
    local candidates, totalDropWeight = buildFishPool(zones, luckMultiplier, false)
    if totalDropWeight > 0 then
        return candidates, totalDropWeight
    end

    return buildFishPool(zones, luckMultiplier, true)
end

function m.GetFishPoolAtCoords(coords, luckMultiplier)
    return m.GetFishPool(m.GetZonesAtCoords(coords), luckMultiplier)
end
