--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('security')

local clothesShops = Modules.Get('clothes-shops-gta5')

s:Def('OpenCloakroomMenu', m.MakeJobWardrobeCloakroomMenu(clothesShops.ShopBrands.POLICE))

local target = Modules.Get('target')
local inventory = Modules.Get('inventory')

local playerTarget = nil

s:on('activatedJob', function()
    if playerTarget then
        return
    end

    playerTarget = target.Player({ distance = 2.5 })

    local menu = playerTarget:AddOption(i18nU('interact_menu_security'), 'users')

    menu:ShowWhen(function()
        return CPlayer().OnFoot
    end)

    local search = menu:AddOption(i18nU('search_player'), 'search')
    search:on('select', function(ctx)
        local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
        local targetPlayerServerId = GetPlayerServerId(targetPlayer)
        if not Player(targetPlayerServerId).state.hasHandsUp then
            GAME.Notification(i18n('target_needs_hands_up'))
            return
        end

        inventory.SearchCharacterInventory(targetPlayerServerId, inventory.SEARCHING_PLAYER_AS.CIVILIAN_SECURITY)
    end)
end)

s:on('deactivatedJob', function()
    if s:IsActive() or not playerTarget then
        return
    end

    playerTarget:Destroy()
    playerTarget = nil
end)

local items = Modules.Get('items')

local function openJobActionsMenu(job, menu)
    local jobActionsMenu <const> = menu or SEED.Classes.xMenu("job_security_actions", i18nU('actions_menu'), i18n('available_actions'))
    local callCenterMenu <const> = SEED.Classes.xMenu('job_security_actions_callcenter', i18nU('call_center'), i18n('actions'))

    jobActionsMenu:AddSubmenu(callCenterMenu):SetIcon('phone-call')

    local callCenterButtons = {}

    local function addCallCenterButton(labelKey, sendAlert)
        local button = callCenterMenu:AddButton(i18nU(labelKey)):SetIcon("radio")
        button:on('buttonPress', function()
            if items.IsPlayerCuffed() then
                GAME.Notification(i18n('police_action_while_cuffed'))
                return
            end

            if not CPlayer.GetCharacterInventory():HasItem('radio') then
                GAME.Notification(i18n('call_center_radio_required'))
                return
            end

            sendAlert()
            m.StartRadioAlertAnim()
        end)

        callCenterButtons[#callCenterButtons + 1] = button
    end

    addCallCenterButton('request_grouping', function()
        m:EmitServer('security:groupingAlert', job.id)
    end)

    addCallCenterButton('request_reinforcement_low', function()
        m:EmitServer('security:reinforcementAlert', job.id, 1)
    end)

    addCallCenterButton('request_reinforcement_medium', function()
        m:EmitServer('security:reinforcementAlert', job.id, 2)
    end)

    addCallCenterButton('request_reinforcement_high', function()
        m:EmitServer('security:reinforcementAlert', job.id, 3)
    end)

    callCenterMenu:on('beforeOpening', function()
        local isCuffed = items.IsPlayerCuffed()

        for i = 1, #callCenterButtons do
            callCenterButtons[i]:SetLocked(isCuffed)
        end
    end)

    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', openJobActionsMenu)
