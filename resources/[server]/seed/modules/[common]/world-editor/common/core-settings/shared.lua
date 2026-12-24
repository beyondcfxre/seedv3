--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

m.CORE_SETTINGS_ID = 'core'

local settings = {}

m.RegisterSettingsTarget(m.CORE_SETTINGS_ID, 'world-editor', function()
    return settings
end)

local function buildDefaultCharacterItems()
    local items = {}

    for _, entry in ipairs(settings.DefaultCharacterItems or {}) do
        items[entry.item] = { amount = entry.amount }
    end

    return items
end

local function applyCoreSettings(settingsId)
    if settingsId ~= m.CORE_SETTINGS_ID then
        return
    end

    if settings.MaxWeight ~= nil then
        GlobalCFG.MaxWeight = settings.MaxWeight
    end

    if settings.OverloadLightWeight ~= nil then
        GlobalCFG.OverloadLightWeight = settings.OverloadLightWeight
    end

    if settings.OverloadHeavyWeight ~= nil then
        GlobalCFG.OverloadHeavyWeight = settings.OverloadHeavyWeight
    end

    if settings.MaxCashPaymentLimit ~= nil then
        GlobalCFG.MaxCashPaymentLimit = settings.MaxCashPaymentLimit
    end

    if settings.DefaultBlip ~= nil then
        GlobalCFG.DefaultBlip = settings.DefaultBlip
    end

    if not IS_SERVER then
        return
    end

    if settings.StatusesBoostDuration ~= nil then
        GlobalCFG.StatusesBoostDuration = settings.StatusesBoostDuration
    end

    if settings.StorageSlotsBonusPerRank ~= nil then
        GlobalCFG.StorageSlotsBonusPerRank = settings.StorageSlotsBonusPerRank
    end

    if settings.BodySlots ~= nil then
        GlobalCFG.BodySlots = settings.BodySlots
    end

    if settings.BodySlotsPerRank ~= nil then
        GlobalCFG.BodySlotsPerRank = settings.BodySlotsPerRank
    end

    if settings.OwnerTypeSlots ~= nil then
        GlobalCFG.OwnerTypeSlots = {}

        for _, entry in ipairs(settings.OwnerTypeSlots) do
            GlobalCFG.OwnerTypeSlots[entry.owner] = entry.slots
        end
    end

    if settings.BankStart ~= nil then
        GlobalCFG.BankStart = settings.BankStart
    end

    for _, entry in ipairs(settings.CurrenciesStart or {}) do
        local currency = GlobalCFG.Currencies[entry.currency]

        if currency then
            currency.start = entry.start
        end
    end

    if settings.DefaultCharacterItems ~= nil then
        GlobalCFG.DefaultCharacterItems = buildDefaultCharacterItems()
    end

    SEED.ApplyCurrenciesToDefaultCharacterItems()

    if SEED.ApplyInventorySlots then
        SEED.ApplyInventorySlots()
    end
end

m:On('settingsInit', applyCoreSettings)

m:On('settingsChanged', function(_, settingsId)
    applyCoreSettings(settingsId)
end)