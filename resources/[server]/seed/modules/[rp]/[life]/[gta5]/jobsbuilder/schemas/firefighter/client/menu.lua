--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('firefighter')

local CFG = s:Get('cfg')

local target = Modules.Get('target')

local warden = Modules.Get('warden')

local stockMenu = nil

local clothesShops = Modules.Get('clothes-shops-gta5')

s:Def('OpenCloakroomMenu', m.MakeJobWardrobeCloakroomMenu(clothesShops.ShopBrands.FIREFIGHTER))

local healTargetPlayer = m.MakeHealTargetPlayer(s, 'firefighter:heal')

local showCalls = false

function s.IsCallActivated()
    return showCalls
end

local restockLabels = nil

local function OpenStockMenu(job, zone, zoneId)
    if not restockLabels then
        m:EmitServerCb('firefighter:getRestockLabels', function(labels)
            restockLabels = labels

            OpenStockMenu(job, zone, zoneId)
        end)

        return
    end

    zone:PauseHelp()
    stockMenu:Reset()

    local function onExitedZone()
        stockMenu:Show(false)
        zone:ResumeHelp()
    end

    zone:once('exited', onExitedZone)

    stockMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer or goingToMenu then
            return
        end
        zone:ResumeHelp()
        zone:removeListener('exited', onExitedZone)
    end)

    stockMenu:AddButton(i18n('open_stock_btn')):SetIcon('package-open'):on('buttonPress', function()
        stockMenu:Show(false)

        m.CallSchemaDefinition('OpenStockInventory', job, zone, zoneId, function()
            stockMenu:Show(true)
        end)
    end)

    for i = 1, #restockLabels do
        local itemLabel = restockLabels[i]

        stockMenu:AddButton(itemLabel):SetIcon('package'):on('buttonPress', function()
            m:EmitServerCb('firefighter:buyItem', function(err)
                if err then
                    local errorLabel = s.Errors[err]

                    if errorLabel then
                        GAME.AdvancedNotification(i18nU('firefighter'), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
                    end

                    return
                end

                GAME.AdvancedNotification(i18nU('firefighter'), i18nU('message'), i18nU('item_bought', 1, itemLabel), 'CHAR_CALL911', 1)
            end, job.id, i)
        end)
    end

    stockMenu:Show(not stockMenu:IsVisible(true), false)
end

s:Def('OpenStockMenu', OpenStockMenu)

function s.OpenCallMenu(job)
    s.lastJob = job

    local callMenu = s.callMenu
    local calls = s.waitingCalls

    callMenu:Reset()
    callMenu:AddCheckbox(i18n('show_calls'), showCalls):SetIcon('eye')
            :on('checkboxChange', function(checked)
        showCalls = checked
        s.OpenCallMenu(job)
    end)

    if not showCalls then
        callMenu:Refresh()
        return
    end

    local playerCoords = CPlayer().Coords

    for i = 1, #calls do
        local call = calls[i]
        local distanceKm = (#(playerCoords - call.coords) / 1000) * 1.609344

        callMenu:AddButton(i18n('firefighter_fire_call', call.label, distanceKm)):SetIcon('flame'):on('buttonPress', function()
            s.SetFireRoute(call)
            callMenu:Show(false)
        end)
    end

    callMenu:Refresh()
end

local function openJobActionsMenu(job, menu)
    s.lastJob = job

    menu:AddSubmenu(s.callMenu):SetIcon('phone-call')
    menu:AddButton(i18nU('warden')):SetIcon('warehouse'):on('buttonPress', function()
        warden.OpenWarden()
        menu:Show(false)
    end)
end

s:Def('OpenJobActionsMenu', openJobActionsMenu)

m:OnStart(function()
    local stockMenuName = i18nU('available_equipment')
    stockMenu = SEED.Classes.xMenu('firefighter_job_stock', stockMenuName, stockMenuName)

    s.callMenu = SEED.Classes.xMenu('firefighter_callcenter_menu', i18nU('call_center'), i18n('firefighter_ongoing_calls'), true, false)

    s.callMenu:on('beforeOpening', function()
        s.OpenCallMenu(s.lastJob)
    end)
end)

m:Thread(function()
    local playerTarget = nil

    while true do
        Wait(1000)

        if s:IsActive() then
            if not playerTarget then
                playerTarget = target.Player({ distance = 2.5 })

                local menu = playerTarget:AddOption(i18n('firefighter_interaction'), 'users')

                menu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                local smallInjuries = menu:AddOption(i18nU('citizen_menu_small_injuries'), 'bandage')

                smallInjuries:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

                    m.PickJob(function(job)
                        if not job then
                            return
                        end

                        if not CPlayer().OnFoot then
                            GAME.Notification(i18nU('needs_to_be_on_foot'))
                            return
                        end

                        healTargetPlayer(targetPlayer, job.id, s.E.SERVICES.SMALL_HEAL)
                    end, s)
                end)

                smallInjuries:ShowWhen(function(ctx)
                    return not IsPlayerDead(NetworkGetPlayerIndexFromPed(ctx.entity))
                end)

                local bigInjuries = menu:AddOption(i18nU('citizen_menu_big_injuries'), 'briefcase-medical')

                bigInjuries:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

                    m.PickJob(function(job)
                        if not job then
                            return
                        end

                        if not CPlayer().OnFoot then
                            GAME.Notification(i18nU('needs_to_be_on_foot'))
                            return
                        end

                        healTargetPlayer(targetPlayer, job.id, s.E.SERVICES.BIG_HEAL)
                    end, s)
                end)

                bigInjuries:ShowWhen(function(ctx)
                    return not IsPlayerDead(NetworkGetPlayerIndexFromPed(ctx.entity))
                end)
            end
        else
            if playerTarget then
                playerTarget:Destroy()
                playerTarget = nil
            end
        end
    end
end)