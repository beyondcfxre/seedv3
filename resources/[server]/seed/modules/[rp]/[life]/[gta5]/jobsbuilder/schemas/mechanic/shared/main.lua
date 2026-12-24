--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')
local CFG = s:Get('cfg')

function s.GetFlatbedConfig(model)
    if not model then
        return nil
    end

    local wantedModel = ujoaat(model)

    for _, flatbed in ipairs(CFG.FlatbedModels or {}) do
        if ujoaat(flatbed.model) == wantedModel then
            return flatbed
        end
    end

    return nil
end

function s.GetFlatbedModels()
    local models = {}

    for _, flatbed in ipairs(CFG.FlatbedModels or {}) do
        models[#models + 1] = flatbed.model
    end

    return models
end

function s.GetVehicleModsNeedingExtra(vehicleModel)
    if not vehicleModel then
        return nil
    end

    local wantedModel = ujoaat(vehicleModel)
    local mods = nil

    for _, modCfg in ipairs(CFG.VehicleModNeedsExtra or {}) do
        if ujoaat(modCfg.vehicleModel) == wantedModel then
            mods = mods or {}
            mods[modCfg.modType] = modCfg
        end
    end

    return mods
end

function s.GetWheelType(wheelType)
    for _, wheel in ipairs(CFG.Wheels or {}) do
        if wheel.wheelType == wheelType then
            return wheel
        end
    end

    return nil
end

function s.GetExtraMod(modType)
    for _, extraMod in ipairs(CFG.ExtraMods or {}) do
        if extraMod.modType == modType then
            return extraMod
        end
    end

    return nil
end

function s.GetModPricePercentages(modType)
    for _, mod in ipairs(CFG.ModsPricePercentages or {}) do
        if mod.modType == modType then
            return mod.percentages
        end
    end

    return nil
end

local MAX_ANTI_LOCKPICK_LEVEL <const> = 3

function s.GetAntiLockpickUpgradeCount()
    return math.min(#(CFG.AntiLockpickUpgrades or {}), MAX_ANTI_LOCKPICK_LEVEL)
end

function s.GetAntiLockpickPrice(upgrade, vehicleValue)
    return upgrade.price + math.floor(((vehicleValue or 0) * (CFG.AntiLockpickPricePercentage or 0)) / 100)
end

function s.GetColorPrice(colorIndex)
    for _, color in ipairs(CFG.Colors or {}) do
        if color.index == colorIndex then
            return color.price
        end
    end

    return -1
end

function s.GetColorsByCategory()
    local categories, byCategory = {}, {}

    for _, color in ipairs(CFG.Colors or {}) do
        local category = byCategory[color.category]

        if not category then
            category = { category = color.category, colors = {} }
            byCategory[color.category] = category
            categories[#categories + 1] = category
        end

        category.colors[#category.colors + 1] = color
    end

    return categories
end