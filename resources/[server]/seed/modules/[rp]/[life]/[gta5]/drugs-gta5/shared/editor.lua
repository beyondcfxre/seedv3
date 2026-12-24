--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local cokeLabSpotsByInterior = {}
local methLabSpotsByInterior = {}
local methIngredientsCapacity = {}
local methPerfectIngredientsIntervals = {}

worldEditorMod.BindSettingsItems('drugs-gta5', function()
    local items = {}

    for key, seedPlantCfg in pairs(CFG.SeedPlants or {}) do
        if type(seedPlantCfg) ~= 'table' then
            goto continue
        end

        seedPlantCfg.name = seedPlantCfg.name or key

        local isSynthesisSeed = m.IsSynthesisSeed(seedPlantCfg.name)

        items[seedPlantCfg.name] = {
            label = seedPlantCfg.label,
            icon = seedPlantCfg.icon,
            weight = seedPlantCfg.weight,
            description = seedPlantCfg.description,
            isUnique = not isSynthesisSeed and seedPlantCfg.isUnique or false,
            stackBy = isSynthesisSeed and m.SEED_TIER_STACK_FIELD or nil,
            category = 'drug'
        }

        ::continue::
    end

    for furnitureName, furnitureCfg in pairs(CFG.Furnitures or {}) do
        items[furnitureName] = {
            label = furnitureCfg.label,
            icon = furnitureCfg.icon,
            weight = 0.1,
            description = furnitureCfg.description,
            isUnique = furnitureCfg.isUnique,
            category = 'drug'
        }
    end

    for itemName, itemCfg in pairs(CFG.Items or {}) do
        items[itemName] = {
            label = itemCfg.label,
            icon = itemCfg.icon,
            weight = itemCfg.weight,
            description = itemCfg.description,
            isUnique = itemCfg.isUnique,
            category = 'drug'
        }
    end

    for _, drug in ipairs(CFG.Drugs or {}) do
        items[drug.item] = {
            label = drug.label,
            icon = drug.icon,
            weight = drug.weight,
            description = drug.description,
            isUnique = drug.isUnique,
            category = 'drug',
            objectModel = `xm3_prop_xm3_bag_coke_01a`
        }
    end

    for _, additionalItem in ipairs(CFG.AdditionalItems or {}) do
        items[additionalItem.name] = {
            label = additionalItem.label,
            icon = additionalItem.icon,
            weight = additionalItem.weight,
            description = additionalItem.description,
            isUnique = additionalItem.isUnique,
            category = 'drug'
        }
    end

    return items
end)

local function indexSettings()
    table.wipe(cokeLabSpotsByInterior)
    table.wipe(methLabSpotsByInterior)
    table.wipe(methIngredientsCapacity)
    table.wipe(methPerfectIngredientsIntervals)

    for key, lab in pairs(CFG.CokeLabSpots or {}) do
        if type(lab) == 'table' then
            if lab.interiorId ~= nil then
                cokeLabSpotsByInterior[lab.interiorId] = lab.spots
            else
                cokeLabSpotsByInterior[key] = lab
            end
        end
    end

    for key, lab in pairs(CFG.MethLabSpots or {}) do
        if type(lab) == 'table' then
            methLabSpotsByInterior[lab.interiorId or key] = lab
        end
    end

    for key, entry in pairs(CFG.MethIngredientsCapacity or {}) do
        if type(entry) == 'table' then
            if entry.ingredient ~= nil then
                methIngredientsCapacity[entry.ingredient] = entry.capacity
            end
        elseif tonumber(entry) then
            methIngredientsCapacity[key] = tonumber(entry)
        end
    end

    if IS_SERVER then
        for key, entry in pairs(CFG.MethPerfectIngredientsQuantitiesIntervals or {}) do
            if type(entry) == 'table' then
                methPerfectIngredientsIntervals[entry.ingredient or key] = entry
            end
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'CokeLabSpots', 'MethLabSpots', 'MethIngredientsCapacity', 'MethPerfectIngredientsQuantitiesIntervals') then
        return
    end

    indexSettings()
end)

function m.GetCokeLabSpots(interiorId)
    return cokeLabSpotsByInterior[interiorId]
end

function m.GetMethLabSpots(interiorId)
    return methLabSpotsByInterior[interiorId]
end

function m.GetMethIngredientCapacity(ingredientId)
    return methIngredientsCapacity[ingredientId] or 0
end

if IS_SERVER then
    function m.GetMethPerfectIngredientInterval(ingredientId)
        return methPerfectIngredientsIntervals[ingredientId]
    end
end