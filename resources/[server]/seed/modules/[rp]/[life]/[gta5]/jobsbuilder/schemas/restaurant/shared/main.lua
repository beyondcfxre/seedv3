--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')
local CFG = s:Get('cfg')

local worldEditorMod = Modules.Get('world-editor')

function s.IsMaterialTypeFood(materialType)
    return materialType == m.MaterialTypes.FILLED_CUP or
        materialType == m.MaterialTypes.COOKED_FRIES or
        materialType == m.MaterialTypes.BURGER
end

local function getJobsManager()
    return IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('restaurant') or worldEditorMod.GetNodeManager('restaurant')
end

function s.GetMapping(mappingId)
    if not mappingId then
        return nil
    end

    local manager = getJobsManager()
    return manager and manager:GetNode(mappingId) or nil
end

function s.GetSocietyMapping(societyId)
    if not societyId then
        return nil
    end

    return s:GetWorldNodeFromSocietyId(societyId)
end

function s.GetAllMappings()
    local manager = getJobsManager()
    return manager and manager:GetAllNodes() or {}
end

function s.GetDefaultItemPrice(itemName)
    for _, saleableItem in ipairs(CFG.SaleableItemsDefaultPrices or {}) do
        if saleableItem.item == itemName then
            return saleableItem.price
        end
    end

    return nil
end

function s.GetPreset(presetId)
    if not presetId then
        return nil
    end

    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('restaurant-presets') or worldEditorMod.GetNodeManager('restaurant-presets')
    return manager and manager:GetNode(presetId) or nil
end

m:OnStart(function()
    for i = 1, #s.RecipeItemsToRegister do
        local item = s.RecipeItemsToRegister[i]

        SEED.RegisterItem(item.name, item.label, {
            category = 'consumable',
            icon = item.icon,
            weight = item.weight or 0.05,
            description = item.description
        })
    end
end)