--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("player-parties")
local CFG = m:CFG()

function m.CreatePartyMenu(partyType, npc, customButtons, onPartyCreationRequested, onMenuClosed)
    customButtons = customButtons or {}
    local menu = SEED.Classes.xMenu(("party_%s"):format(partyType), partyType:upper(), i18n("parties_management"), true, false)

    local function analyzeMenuDistance()
        local playerPed = CPlayer().Ped
        local baseCoords = GetEntityCoords(playerPed)
        m:Thread(function()
            while menu:IsVisible() do
                local playerCoords = GetEntityCoords(playerPed)

                local distance = #(playerCoords - baseCoords)

                if distance > CFG.MaxDistanceMenu then
                    menu:Show(false)
                    return
                end

                Wait(1000)
            end
        end)
    end

    local function refreshMenu()
        local newMenu = m.CreatePartyMenu(partyType, npc, customButtons, onPartyCreationRequested, onMenuClosed)
        menu:SwitchTo(newMenu)
        newMenu.previousMenu = nil
    end

    local currentParty = m.GetCurrentParty()

    if not currentParty then
        menu:AddButton(i18n("parties_create")):SetIcon("plus"):on("buttonPress", function()
            onPartyCreationRequested(refreshMenu, menu)
        end)

        for _, item in pairs(customButtons) do
            local menuItem = menu[item.button](menu, table.unpack(item.args or { item.label }))

            if item.icon then
                menuItem:SetIcon(item.icon)
            end

            menuItem:on(item.cbName, function(...)
                item.cb(menu, npc, ...)
            end)
        end

        goto skip
    end

    if currentParty.type ~= partyType then
        IO.Debug("Party type mismatch")
        goto skip
    end

    if currentParty.playerHostServerId == CPlayer().ServerID then

        if currentParty.state == m.PlayerPartyState.WAITING then
            menu:AddButton(i18n("parties_invite_player")):SetIcon("user-plus"):on("buttonPress", function()
                menu:Show(false)
                m.InvitePlayerToParty(function()
                    menu:Show(true)
                end, function()
                    refreshMenu()
                end)
            end)

            menu:AddButton(i18n("parties_invite_around", CFG.InviteAroundRadius)):SetIcon("users"):on("buttonPress", function()
                m.InviteNearbyPlayers(refreshMenu)
            end)

            menu:AddButton(i18n("parties_start")):SetIcon("flag"):on("buttonPress", function()
                m.StartParty(function()
                    menu:Show(false)
                end)
            end)
        end

        menu:AddButton(i18n("parties_close")):SetIcon("circle-x"):on("buttonPress", function()
            m:TriggerServerCallback("endParty", function(errorCode)
                if errorCode then
                    return GAME.Notification(CFG.Errors[errorCode])
                end
                PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")
                refreshMenu()
            end)
        end)
    end
    menu:AddButton(i18n("parties_leave")):SetIcon("log-out"):on("buttonPress", function()
        m.LeaveParty()
        refreshMenu()
    end)

    menu:SetInfoPanel({
        title = i18n("parties_players_in_party"),
        description = Utils.Table.Length(currentParty.players) > 1 and i18n("parties_player_count_plural", Utils.Table.Length(currentParty.players)) or i18n("parties_player_count", Utils.Table.Length(currentParty.players))
    })

    :: skip ::

    menu:on("close", onMenuClosed)
    analyzeMenuDistance()
    
    return menu
end