--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local fishItemsNames = {}

local function indexSettings()
    table.wipe(fishItemsNames)

    for _, itemName in ipairs(m.GetFishItemNames()) do
        fishItemsNames[itemName] = true
    end
end

m:On('settingsInit', indexSettings)

m:On('settingsChanged', function(changed)
    indexSettings()

    if worldEditorMod.HasSettingChanged(changed, 'Blip') then
        worldEditorMod.RebuildNodes('fishing-resellers')
    end
end)

local menu = nil

m.currentNpc = nil

function m.OpenResellerMenu(resellerNodeId, npc)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return false
    end

    if not m.HasFish(fishItemsNames) then
        npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
        GAME.Notification("Vous n'avez aucun poisson à vendre !")
        return false
    end

    menu:Reset()

    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory.items

    local fishByRarity = {}

    for i = 1, #invItems do
        local invItem <const> = invItems[i]
        local fishCfg <const> = m.GetFish(invItem.name)

        if not fishCfg then
            goto continue
        end

        local rarityName <const> = m.GetFishRarity(invItem.name)

        if not fishByRarity[rarityName] then
            fishByRarity[rarityName] = {}
        end

        local entries <const> = fishByRarity[rarityName]
        entries[#entries + 1] = { invItem = invItem, fishCfg = fishCfg }

        ::continue::
    end

    local sortedRarityNames <const> = m.GetSortedRarityNames()

    for i = #sortedRarityNames, 1, -1 do
        local rarityName <const> = sortedRarityNames[i]
        local entries <const> = fishByRarity[rarityName]

        if not entries then
            goto continue
        end

        table.sort(entries, function(a, b)
            return a.fishCfg.name < b.fishCfg.name
        end)

        local rarityCfg <const> = m.GetRarity(rarityName) or {}

        menu:AddSeparator(rarityCfg.label)

        for j = 1, #entries do
            local invItem <const> = entries[j].invItem
            local fishCfg <const> = entries[j].fishCfg

            local fishPrice <const> = eco.SA(fishCfg.price, eco.AT.LEGAL_EARNINGS)

            local sellBtn <const> = menu:AddButton(
                ("%s (x%s)"):format(fishCfg.buttonLabel, invItem.amount),
                ("%s · %s l'unité"):format(rarityCfg.label, SEED.LocalizeCurrency(fishPrice, "cash", true))
            ):SetIcon("fish")

            sellBtn:SetRightText(SEED.LocalizeCurrency(fishPrice * invItem.amount, "cash", true))

            sellBtn:on("buttonPress", function()
                m:EmitServerCb("sellFish", function(err)
                    if err then
                        GAME.Notification(type(err) == 'string' and err or "Une erreur est survenue.")
                        return
                    end

                    menu:Show(false)

                    local priceSold = fishPrice * invItem.amount
                    GAME.Notification(("Vous avez vendu ~y~x%s %s ~s~pour ~g~%s"):format(invItem.amount, fishCfg.name, SEED.LocalizeCurrency(priceSold, "cash", true)))
                end, resellerNodeId, invItem.name, invItem.amount)
            end)
        end

        ::continue::
    end

    menu:Show(true)
    return true
end

m:OnStart(function()
    menu = SEED.Classes.xMenu('fish_reseller', 'Vos poissons', 'Vendez vos poissons', true, true)

    menu:on("open", function()
        if m.currentNpc then
            m.currentNpc:SetFocused(true)
        end
    end)

    menu:on("close", function(_, goingToMenu)
        if goingToMenu then return end
        if m.currentNpc then
            m.currentNpc:SetFocused(false)
            m.currentNpc:PlaySpeech("SHOP_GOODBYE", "SPEECH_PARAMS_FORCE")
        end
        m.currentNpc = nil
    end)
end)