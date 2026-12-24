--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("prospecting-gta5")
local CFG = m:CFG()

local eco = Modules.Get('economy')

local menu = nil

m.currentNpc = nil

local function hasFindsToSell(inventory)
    local invItems <const> = inventory.items

    for i = 1, #invItems do
        if CFG.Items[invItems[i].name] then
            return true
        end
    end

    return false
end

function m.OpenDealerMenu(resellerNodeId, npc)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return false
    end

    local inventory <const> = CPlayer.GetCharacterInventory()

    if not hasFindsToSell(inventory) then
        npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
        GAME.Notification(i18nU('prospecting_sell_nothing'))
        return false
    end

    menu:Reset()

    local invItems <const> = inventory.items

    for i = 1, #invItems do
        local invItem <const> = invItems[i]
        local itemCfg <const> = CFG.Items[invItem.name]

        if not itemCfg then
            goto continue
        end

        do
            local label <const> = i18n(itemCfg.labelKey)
            local unitPrice <const> = eco.SA(itemCfg.price, eco.AT.LEGAL_EARNINGS)

            local sellBtn <const> = menu:AddButton(("%s (x%s)"):format(label, invItem.amount)):SetIcon("gem")
            sellBtn:SetRightText(SEED.LocalizeCurrency(unitPrice, "cash", true))

            sellBtn:on("buttonPress", function()
                m:EmitServerCb('sell', function(err)
                    if err then
                        GAME.Notification(i18nU(err))
                        return
                    end

                    menu:Show(false)

                    GAME.Notification(i18nU('prospecting_sold', SEED.LocalizeCurrency(unitPrice * invItem.amount, "cash")))
                end, resellerNodeId, invItem.name, invItem.amount)
            end)
        end

        ::continue::
    end

    menu:Show(true)
    return true
end

m:OnStart(function()
    menu = SEED.Classes.xMenu('prospecting_dealer', i18nU('prospecting_dealer_title'), i18nU('prospecting_dealer_subtitle'), true, true)

    menu:on("open", function()
        if m.currentNpc then
            m.currentNpc:SetFocused(true)
        end
    end)

    menu:on("close", function(_, goingToMenu)
        if goingToMenu then
            return
        end

        if m.currentNpc then
            m.currentNpc:SetFocused(false)
            m.currentNpc:PlaySpeech("SHOP_GOODBYE", "SPEECH_PARAMS_FORCE")
        end

        m.currentNpc = nil
    end)
end)
