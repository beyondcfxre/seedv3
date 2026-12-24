--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local paymentGateway = Modules.Get('payment-gateway-gta5')

local eco = Modules.Get('economy')

local buyMenu = nil

local currentNpc = nil

local function buySeed(paymentMethod, npc, sellerNodeId, itemName, quantity)
    m:TriggerServerCallback("buyDrugSeed", function(err)
        if err then
            npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")

            local errorMessage = m.GetErrorMessage(err)
            if errorMessage then
                GAME.Notification(errorMessage)
            end

            return
        end

        GAME.Notification(i18n("purchase_g_complete"))
        SEED.PlayUiSound("purchase")
        npc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
    end, paymentMethod, sellerNodeId, itemName, quantity)
end

function m.OpenSellerBuyMenu(sellerNodeId, npc)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    npc:SetFocused(true)
    currentNpc = npc

    buyMenu:Reset()

    for _, seedPlantCfg in ipairs(m.GetSeedPlantsList()) do
        if seedPlantCfg.isUnique or m.IsSynthesisSeed(seedPlantCfg.name) then
            goto continue
        end

        local seedPlantPrice = eco.SA(seedPlantCfg.price, eco.AT.LIFE_COSTS)
        local priceStr = SEED.LocalizeCurrency(seedPlantPrice, 'cash', true)
        local buyPlantSeedsBtn = buyMenu:AddNumeralList(seedPlantCfg.label, 1, 100, i18n("drugs_choose_quantity", priceStr)):SetIcon("sprout")

        buyPlantSeedsBtn:on("buttonPress", function()
            local quantity = buyPlantSeedsBtn:GetListIndex()

            paymentGateway.OpenPaymentMenu(seedPlantPrice * quantity, false, buyMenu, function(paymentMethod)
                if not paymentMethod then
                    return
                end

                buySeed(paymentMethod, npc, sellerNodeId, seedPlantCfg.name, quantity)
            end, true, true, true)
        end)

        :: continue ::
    end

    buyMenu:Show(true)
end

local function unfocusCurrentNpc()
    if not currentNpc then
        return
    end

    currentNpc:SetFocused(false)
    currentNpc = nil
end

m:OnStart(function()
    buyMenu = SEED.Classes.xMenu("seed_buy_menu", i18n("drugs_seed_shop"), i18n("drugs_seed_list"), true)

    buyMenu:on("close", function()
        unfocusCurrentNpc()
    end)
end)
