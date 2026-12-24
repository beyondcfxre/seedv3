--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

local CFG = s:Get('cfg')

local target = Modules.Get('target')

local ui = Modules.Get('ui')

local govTerritories = Modules.Get('gov-territories')

local warden = Modules.Get("warden")

local guardian = Modules.Get('guardian')

local stockMenu, ambulanceMenu = nil, nil
local showCalls = false
local territoryIdx = nil

function s.IsCallActivated()
    return showCalls
end

function s.GetSelectedTerritory()
    if not territoryIdx then
        territoryIdx = govTerritories.GetGovTerritoryFromCoords(CPlayer().Coords)
    end

    return territoryIdx
end

function s.IsCallInSelectedTerritory(call)
    local selectedTerritory = s.GetSelectedTerritory()

    return selectedTerritory == s.ALL_TERRITORIES or call.territory == selectedTerritory
end

local function OpenStockMenu(job, zone, zoneId)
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

    stockMenu:AddButton(i18n('open_stock_btn')):SetIcon('package-open')
             :on("buttonPress", function()
        stockMenu:Show(false)

        m.CallSchemaDefinition('OpenStockInventory', job, zone, zoneId, function()
            stockMenu:Show(true)
        end)
    end)

    for i = 1, #(CFG.RestockItems or {}) do
        local item = CFG.RestockItems[i]

        stockMenu:AddButton(item.label):SetIcon('package')
                 :on("buttonPress", function()
            m:TriggerServerCallback("ambulance:buyItem", function(err)
                if err then
                    local errorLabel = s.Errors[err]

                    if errorLabel then
                        GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
                    end

                    return
                end

                GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU('item_bought', 1, item.label), 'CHAR_CALL911', 1)
            end, job.id, i)
        end)
    end

    stockMenu:Show(not stockMenu:IsVisible(true), false)
end

s:Def('OpenStockMenu', OpenStockMenu)

local healTargetPlayer = m.MakeHealTargetPlayer(s, 'ambulance:heal')

local function reviveTargetPlayer(targetPlayer, jobId)
    if not IsPlayerDead(targetPlayer) then
        GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU('player_not_unconscious'), 'CHAR_CALL911', 1)
        return
    end

    local targetPlayerServerId = GetPlayerServerId(targetPlayer)
    local targetPed = GetPlayerPed(targetPlayer)
    local causeOfDeathHash = GetPedCauseOfDeath(targetPed)

    local freeCprDicts = s.Cpr.RequestDicts()
    local cprOrigin = s.Cpr.GetSceneOrigin(targetPed)

    local p = promise.new()
    m:TriggerServerCallback('ambulance:revivePlayer', function(err)
        p:resolve(err)
    end, jobId, targetPlayerServerId, cprOrigin)

    local err = Citizen.Await(p)
    if err then
        freeCprDicts()

        local errorLabel = s.Errors[err]
        if errorLabel then
            GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
        end

        return
    end

    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU('revive_inprogress'), 'CHAR_CALL911', 1)

    local playerPed = CPlayer().Ped

    m:Thread(function()
        s.Cpr.WalkToStart(playerPed, cprOrigin)

        local timeout = GetGameTimer() + 15000
        while not s.Cpr.IsPlayingIntro(GetPlayerPed(targetPlayer), "patient") and GetGameTimer() < timeout do
            Wait(0)
        end

        s.Cpr.Run({ rescuer = playerPed }, cprOrigin, 60000, function()
            ui.vueUi:SendMessage({ action = 'reviveGame_setInterfaceData', interfaceId = 'reviveGame', data = { visible = true } })
            ui.vueUi:Focus(true, true)

            m:Thread(function()
                while ui.vueUi.hasFocus do
                    DisableControlAction(0, 1, true)
                    DisableControlAction(0, 2, true)

                    Wait(0)
                end
            end)
        end, function()
            ui.vueUi:SendMessage({ action = 'reviveGame_setInterfaceData', interfaceId = 'reviveGame', data = { visible = false } })
            ui.vueUi:Unfocus()

            GAME.Notification(i18n('death_cause', guardian.TranslateDeathCause(causeOfDeathHash)))
        end)

        freeCprDicts()
        ClearPedTasksImmediately(playerPed)

        print(("Vous avez réanimé l'id %s"):format(targetPlayerServerId))

        if CFG.ReviveReward > 0 then
            GAME.Notification(i18nU('revive_complete_award', SEED.LocalizeCurrency(CFG.ReviveReward, 'cash', true)))
        else
            GAME.Notification(i18nU('revive_complete'))
        end
    end)
end

function s.OpenCallMenu(job, index, newTerritoryIdx)
    territoryIdx = newTerritoryIdx or s.GetSelectedTerritory()

    local callMenu = s.callMenu
    local calls = s.waitingCalls
    local callOptions = s.CALL_OPTIONS

    callMenu:Reset()
    callMenu:AddCheckbox(i18nU('show_calls'), showCalls):SetIcon('phone')
            :on("checkboxChange", function(checked)
        showCalls = checked
        s.OpenCallMenu(job)
    end)

    local playerCoords = CPlayer().Coords
    if not showCalls then
        goto skip
    end

    do
        local territoryBtn = callMenu:AddList(i18nU('territory'), s.TERRITORY_OPTIONS, i18nU('select_territory'), territoryIdx):SetIcon('map')

        territoryBtn:on("listChange", function(newIndex)
            s.OpenCallMenu(job, 2, newIndex)
        end)
    end

    for i = 1, #calls do
        local call = calls[i]
        if not s.IsCallInSelectedTerritory(call) then
            goto continue
        end

        local phoneNumber = call.phoneNumber
        local listIdx = 1
        local distance = (#(playerCoords - call.coords) / 1000) * 1.609344

        local btn = callMenu:AddList(i18nU('call_from', distance), callOptions, phoneNumber):SetIcon('phone-call')

        btn:on("listChange", function(newIndex)
            listIdx = newIndex
        end)

        btn:on("buttonPress", function()
            local eventName = s.INDEX_TO_EVENT[listIdx]
            if not eventName then
                return
            end

            m:EmitServer(eventName, job.id, phoneNumber)
        end)

        :: continue ::
    end

    :: skip ::
    if s.HasActiveRoute() then
        callMenu:AddButton(i18nU('cancel_call_route')):SetIcon('x')
                :on("buttonPress", function()
            s.CancelRoute()
            s.OpenCallMenu(job)
        end)
    end

    callMenu:Refresh()

    if index then
        callMenu:SetIndex(index)
    end
end


local function openJobActionsMenu(job, menu)
    s.lastJob = job

    menu = menu or ambulanceMenu

    menu:AddSubmenu(s.callMenu):SetIcon('phone-call')

    menu:AddButton(i18nU('warden')):SetIcon('shirt'):on('buttonPress', function()
        warden.OpenWarden()
        menu:Show(false)
    end)

    local policeTape = Modules.Get('police-tape-gta5')

    if policeTape then
        menu:AddButton(i18nU('police_tape')):SetIcon('traffic-cone'):on('buttonPress', function()
            menu:Show(false, true)
            policeTape.RequestPlacing()
        end)
    end

    if not menu then
        menu:Show(not menu:IsVisible(true), false)
    end
end

s:Def("OpenJobActionsMenu", openJobActionsMenu)

m:Thread(function()
    local playerTarget = nil

    while true do
        Wait(1000)

        if s:IsActive() then
            if not playerTarget then
                playerTarget = target.Player({ distance = 2.5 })

                local menu = playerTarget:AddOption(i18n('ambulance_interaction'), 'users')

                menu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                local reanimate = menu:AddOption(i18nU('citizen_menu_reanimate'), 'heart-pulse')

                reanimate:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

                    m.PickJob(function(job)
                        if not job then
                            return
                        end

                        if not CPlayer().OnFoot then
                            GAME.Notification(i18nU('needs_to_be_on_foot'))
                            return
                        end

                        reviveTargetPlayer(targetPlayer, job.id)
                    end, s)
                end)

                reanimate:ShowWhen(function(ctx)
                    return IsPlayerDead(NetworkGetPlayerIndexFromPed(ctx.entity))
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

                local weaponLicense = menu:AddOption(i18nU("citizen_menu_upsert_weapon_license"), 'crosshair')

                weaponLicense:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
                    local targetServerId = GetPlayerServerId(targetPlayer)
                    m.PickJob(function(job)
                        if not job then
                            return
                        end

                        if not CPlayer().OnFoot then
                            GAME.Notification(i18nU('needs_to_be_on_foot'))
                            return
                        end

                        m:EmitServerCb("weaponLicense:requestInformations", function(errorCode, exists, firstName, lastName)
                            if errorCode ~= nil then
                                GAME.Notification({ s.Errors[errorCode] })
                                return
                            end

                            if exists then
                                m.OpenModifyWeaponLicense(job.id, targetServerId, firstName, lastName)
                            else
                                m.OpenConfirmWeaponLicense(job.id, targetServerId)
                            end
                        end, targetServerId)
                    end, s)
                end)

                weaponLicense:ShowWhen(function(ctx)
                    if IsPlayerDead(NetworkGetPlayerIndexFromPed(ctx.entity)) then
                        return false
                    end

                    local jobs = CPlayer.GetCharacterSocieties()
                    for i = 1, #jobs do
                        local job = jobs[i]
                        if s:IsJobActive(job) and m.HasPermission(job, E.SGPermissionsGroups.AMBULANCE.ASSIGN_WEAPON_LICENSE, 'AMBULANCE') then
                            return true
                        end
                    end

                    return false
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

m:OnStart(function()
    local stockMenuName = i18nU("available_equipment")
    stockMenu = SEED.Classes.xMenu("job_stock", stockMenuName, stockMenuName)

    ambulanceMenu = SEED.Classes.xMenu('ambulance_menu', i18nU("layouts.words.ambulance"), i18nU("ems_menu_title"), true, false)
    s.callMenu = SEED.Classes.xMenu('ambulance_callcenter_menu', i18nU("callcenter_menu"), i18nU("callcenter_menu_title"), true, false)

    s.callMenu:on('beforeOpening', function()
        s.OpenCallMenu(s.lastJob)
    end)
end)
