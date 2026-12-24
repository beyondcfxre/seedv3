--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')
local CFG = m:CFG()

m.TokenName = nil

for i = 1, #CFG.FarmBoostPotionItems do
    local farmBoostCfg = CFG.FarmBoostPotionItems[i]

    local farmBoostItem = SEED.RegisterItem(farmBoostCfg.name, farmBoostCfg.label, {
        category = 'consumable',
        weight = farmBoostCfg.weight,
        icon = farmBoostCfg.icon,
        description = farmBoostCfg.description,
        isUnique = true,
        canRemove = false
    })

    if IS_SERVER then
        farmBoostItem:Action('use', 'Utiliser', nil, function(player, invItem)
            if m.UseFarmBoostPotion(player, farmBoostCfg.effectDuration) then
                invItem:Remove(1)

                local durationInHours = farmBoostCfg.effectDuration / 60 / 60
                player:RPC('Notification', { 'shop_farm_boost_activated', args = { farmBoostCfg.label, durationInHours } })
                return
            end

            player:RPC('Notification', { 'shop_farm_boost_already_active' })
        end)
    end
end

local skinChangePotionItem = SEED.RegisterItem(CFG.SkinChangePotionItem.name, CFG.SkinChangePotionItem.label, {
    category = 'consumable',
    weight = CFG.SkinChangePotionItem.weight,
    icon = CFG.SkinChangePotionItem.icon,
    description = CFG.SkinChangePotionItem.description,
    isUnique = true,
    canRemove = false
})

local nameChangePotionItem = SEED.RegisterItem(CFG.NameChangePotionItem.name, CFG.NameChangePotionItem.label, {
    category = 'consumable',
    weight = CFG.NameChangePotionItem.weight,
    icon = CFG.NameChangePotionItem.icon,
    description = CFG.NameChangePotionItem.description,
    isUnique = true,
    canRemove = false
})

if IS_SERVER then
    skinChangePotionItem:Action('use', 'Utiliser', nil, function(player, invItem)
        m.UseSkinChangePotion(player, invItem)
    end)

    nameChangePotionItem:Action('use', 'Utiliser', nil, function(player, invItem)
        m.UseNameChangePotion(player, invItem)
    end)
end

if MATCH_PROJECT('rp:life') then
    for i = 1, #CFG.FishingBoostPotionItems do
        local fishingBoostCfg = CFG.FishingBoostPotionItems[i]

        local fishingBoostItem = SEED.RegisterItem(fishingBoostCfg.name, fishingBoostCfg.label, {
            category = 'consumable',
            weight = fishingBoostCfg.weight,
            icon = fishingBoostCfg.icon,
            description = fishingBoostCfg.description,
            isUnique = false,
            canRemove = false
        })

        if IS_SERVER then
            fishingBoostItem:Action('use', 'Utiliser', nil, function(player, invItem)
                local boostType = m.BOOST_TYPE[fishingBoostCfg.boost]

                if not boostType then
                    IO.Warn(('[shop] unknown boost type "%s" for item "%s"'):format(tostring(fishingBoostCfg.boost), fishingBoostCfg.name))
                    return
                end

                m.UseBoost(boostType, player, fishingBoostCfg.effectDuration)
                invItem:Remove(1)
            end)
        end
    end
end

if MATCH_PROJECT('rp:ninja') then
    for i = 1, #CFG.XPBottle do
        local xpBottleCfg = CFG.XPBottle[i]

        local xpBottleItem = SEED.RegisterItem(xpBottleCfg.name, xpBottleCfg.label, {
            category = 'consumable',
            weight = xpBottleCfg.weight,
            icon = xpBottleCfg.icon,
            isUnique = false,
            canRemove = false
        })

        if IS_SERVER then
            xpBottleItem:Action('use', 'Utiliser', nil, function(player, invItem)
                m.UseBoost(m.BOOST_TYPE.XP, player, xpBottleCfg.effectDuration)
                invItem:Remove(1)
            end)
        end
    end

    for i = 1, #CFG.XPJutsuBottle do
        local xpJutsuBottleCfg = CFG.XPJutsuBottle[i]

        local xpJutsuBottleItem = SEED.RegisterItem(xpJutsuBottleCfg.name, xpJutsuBottleCfg.label, {
            category = 'consumable',
            weight = xpJutsuBottleCfg.weight,
            icon = xpJutsuBottleCfg.icon,
            isUnique = false,
            canRemove = false
        })

        if IS_SERVER then
            xpJutsuBottleItem:Action('use', 'Utiliser', nil, function(player, invItem)
                m.UseBoost(m.BOOST_TYPE.JUTSU_XP, player, xpJutsuBottleCfg.effectDuration)
                invItem:Remove(1)
            end)
        end
    end
end
