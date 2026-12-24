--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("hunting-gta5")

local inventory = Modules.Get('inventory')

local eco = Modules.Get('economy')

local menu = nil

m.currentNpc = nil

function m.OpenResellerMenu(resellerNodeId, npc)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return false
    end

    local personalInventory = CPlayer.GetCharacterInventory()

    if not m.HasMeatInInventory(personalInventory) then
        npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
        GAME.Notification("Vous n'avez aucun animal mort à vendre !")
        return false
    end

    menu:Reset()

    local invItems = personalInventory.items

    for i = 1, #invItems do
        local invItem <const> = invItems[i]
        local itemCfg <const> = m.GetAnimal(invItem.name)

        if not itemCfg then
            goto continue
        end

        local itemPrice = eco.SA(itemCfg.price, eco.AT.LEGAL_EARNINGS)

        local sellBtn <const> = menu:AddButton(("%s (x%s)"):format(itemCfg.name, invItem.amount)):SetIcon("hand-coins")
        sellBtn:SetRightText(SEED.LocalizeCurrency(itemPrice, "cash", true))

        sellBtn:on("buttonPress", function()
            m:TriggerServerCallback("sellMeat", function(err)
                if err then
                    GAME.Notification(type(err) == 'string' and err or "Une erreur est survenue.")
                    return
                end

                menu:Show(false)

                local priceSold = itemPrice * invItem.amount
                GAME.Notification(("Vous avez vendu ~y~x%s %s ~s~pour ~g~%s"):format(invItem.amount, itemCfg.name, SEED.LocalizeCurrency(priceSold, "cash", true)))
            end, resellerNodeId, invItem.name, invItem.amount)
        end)

        :: continue ::
    end

    menu:Show(true)
    return true
end

m:OnStart(function()
    menu = SEED.Classes.xMenu('meat_reseller', 'Vos abats', 'Vendez vos abats', true, true)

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