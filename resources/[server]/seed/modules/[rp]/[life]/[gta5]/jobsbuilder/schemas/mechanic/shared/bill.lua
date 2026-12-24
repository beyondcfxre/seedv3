--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')

s.BillPages = {
    "layouts.words.paint",
    "layouts.words.performance",
    "mechanics.categories.wheels_and_tires",
    "layouts.words.bodywork",
    "mechanics.categories.lights",
    "mechanics.categories.extra_upgrades",
}

local BILL_PAGE_BY_OP <const> = {
    paint = "layouts.words.paint",
    customColor = "layouts.words.paint",
    setDefaultWheels = "mechanics.categories.wheels_and_tires",
    wheels = "mechanics.categories.wheels_and_tires",
    tyreSmokeColor = "mechanics.categories.wheels_and_tires",
    removeXenon = "mechanics.categories.lights",
    xenonColor = "mechanics.categories.lights",
    removeNeons = "mechanics.categories.lights",
    neonColor = "mechanics.categories.lights",
    windowTint = "mechanics.categories.extra_upgrades",
    removePlate = "mechanics.categories.extra_upgrades",
    plateIndex = "mechanics.categories.extra_upgrades",
    plate = "mechanics.categories.extra_upgrades",
    removeLivery = "mechanics.categories.extra_upgrades",
    modLivery = "mechanics.categories.extra_upgrades",
    buyBiometricLock = "mechanics.categories.extra_upgrades",
    updateExtra = "mechanics.categories.extra_upgrades",
    installAntiLockpick = "mechanics.categories.extra_upgrades",
}

local PERFORMANCE_MODS <const> = { [11] = true, [12] = true, [13] = true, [15] = true, [16] = true, [18] = true }
local HORN_MOD <const> = 14

function s.GetBillPage(item)
    if item.op ~= "mod" then
        return BILL_PAGE_BY_OP[item.op]
    end

    if item.name == HORN_MOD then
        return "mechanics.categories.extra_upgrades"
    end

    return PERFORMANCE_MODS[item.name] and "layouts.words.performance" or "layouts.words.bodywork"
end
