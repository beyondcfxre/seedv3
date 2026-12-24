--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local CFG <const> = m:CFG()

local networkMenu = nil

local function GetStringInput(label, minCharacters, maxCharacters)
    local inputBox = SEED.Classes.InputBox(label, {
        minCharacters = minCharacters,
        maxCharacters = maxCharacters
    })

    local p = promise.new()
    inputBox:on("confirmed", function(result)
        inputBox:Close()
        p:resolve(result)
    end)

    inputBox:on("cancelled", function()
        p:resolve(nil)
    end)

    return Citizen.Await(p)
end

local currentNetwork = nil

local function generateNetworkMenu()
    networkMenu:on("beforeOpening", function()
        if not currentNetwork then
            networkMenu:Show(false, false)
            GAME.Notification(i18n("drugs_selling_admin_no_network_selected"))
            return
        end

        networkMenu:Reset(true)

        local maxLevel = #CFG.networkLevels
        local networkLevelInput = networkMenu:AddInput(i18n("drugs_selling_admin_network_level"), tostring(currentNetwork.level), i18n("drugs_selling_admin_network_level_range", maxLevel)):SetIcon("signal")
        networkLevelInput:on("inputChange", function(value)
            local level = tonumber(value)
            if not level or level < 1 or level > maxLevel then
                GAME.Notification(i18n("drugs_selling_admin_level_range_error", maxLevel))
                networkLevelInput:SetValue(tostring(currentNetwork.level))
                return
            end

            m:EmitServerCb("updatePlayerNetwork", function(success)
                if not success then
                    GAME.Notification(i18n("drugs_selling_admin_level_update_error"))
                    networkLevelInput:SetValue(tostring(currentNetwork.level))
                    return
                end

                currentNetwork.level = level
                networkLevelInput:SetValue(tostring(currentNetwork.level))
                GAME.Notification(i18n("drugs_selling_admin_level_updated"))
            end, currentNetwork.playerServerId, level, currentNetwork.xp)
        end)

        local networkXpInput = networkMenu:AddInput(i18n("drugs_selling_admin_xp"), tostring(currentNetwork.xp), i18n("drugs_selling_admin_xp_range", CFG.networkLevels[currentNetwork.level])):SetIcon("star")
        networkXpInput:on("inputChange", function(value)
            local maxXp = CFG.networkLevels[currentNetwork.level]
            local xp = tonumber(value)
            if not xp or xp < 0 or xp > maxXp then
                GAME.Notification(i18n("drugs_selling_admin_xp_range_error", maxXp))
                networkXpInput:SetValue(tostring(currentNetwork.xp))
                return
            end

            m:EmitServerCb("updatePlayerNetwork", function(success)
                if not success then
                    GAME.Notification(i18n("drugs_selling_admin_xp_update_error"))
                    networkXpInput:SetValue(tostring(currentNetwork.xp))
                    return
                end

                currentNetwork.xp = xp
                networkXpInput:SetValue(tostring(currentNetwork.xp))
                GAME.Notification(i18n("drugs_selling_admin_xp_updated"))
            end, currentNetwork.playerServerId, currentNetwork.level, xp)
        end)
    end)
end

m:OnStart(function()
    networkMenu = SEED.Classes.xMenu("drugselling_network", i18n("drug_network"), i18n("drug_network"))
    generateNetworkMenu()
end)

function m.OpenPlayerDrugNetworkMenu(playerServerId, menu)
    m:EmitServerCb("getPlayerDrugNetwork", function(network)
        if network then
            currentNetwork = network
            menu:SwitchTo(networkMenu)
        else
            GAME.Notification(i18n("drugs_selling_admin_player_no_network"))
            currentNetwork = nil
        end
    end, playerServerId)
end

m:OnNet("printClientSide", function(messages)
    for i = 1, #messages do
        print(messages[i])
    end
end)
