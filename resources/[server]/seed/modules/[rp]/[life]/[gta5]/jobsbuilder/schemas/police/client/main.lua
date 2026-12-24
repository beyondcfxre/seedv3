--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')
local CFG = s:Get('cfg')

local target = Modules.Get("target")

local worldEditorMod = Modules.Get('world-editor')

local inventory = Modules.Get('inventory')

local peds = Modules.Get('peds')

local sitprops = Modules.Get('sitprops')

local warden = Modules.Get("warden")

local items = Modules.Get('items')

local emotesMod = Modules.Get('emotes-gta5')

local clothesShops = Modules.Get('clothes-shops-gta5')

local pauseMenu = Modules.Get('pausemenu')

local audio = Modules.Get("audio")

local ui = Modules.Get('ui')

local RADIO_ALERT_URL <const> = "https://cdn.slanting.io/global/unityrp/sounds/police-radio/%s.mp3"

s:Def('OpenCloakroomMenu', m.MakeJobWardrobeCloakroomMenu(clothesShops.ShopBrands.POLICE))

local braceletsMenu = nil

local confirmWeaponLicenseMenu = nil

local modifyWeaponLicenseMenu = nil

local trackedObjectTarget, trackedPoliceObjectTarget = nil, nil

local function isRealPolice(job)
    local jobNode = s:GetWorldNodeFromSocietyId(job.id)
    return jobNode ~= nil and jobNode.realPolice == true
end

local fineCategories = {
    { labelKey = 'ticket', id = 0 },
    { labelKey = 'minor_offense', id = 1 },
    { labelKey = 'major_offense', id = 2 },
    { labelKey = 'crime', id = 3 },
    { labelKey = 'federal_crime', id = 4 }
}

local alertsMenu = nil

local function OpenFineMenu(targetPlayer)
    m.PickJob(function(job)
        if not job then
            return
        end

        if not isRealPolice(job) then
            GAME.Notification(i18nU('not_police'))
            return
        end

        m.OpenFineEditor(targetPlayer, job)
    end, s)
end

local function lookupVehicle(job, plate)
    if not plate or Utils.String.Trim(plate) == "" or #plate > 8 then
        GAME.Notification(i18nU('search_database_error_invalid'))
        return
    end

    m:TriggerServerCallback('police:getVehicleInfos', function(data)
        if data.err then
            GAME.Notification(i18nU("search_database_error_not_found"))
            return
        end

        local found <const> = i18nU('search_database_found', data.fullName)
        GAME.Notification(data.isStolen and (found .. '\n~r~' .. i18n('police_vehicle_reported_stolen')) or found)
    end, job.id, plate)
end

local function OpenUnpaidBillsMenu(targetPlayer)
    m.PickJob(function(job)
        if not isRealPolice(job) then
            GAME.Notification(i18nU('not_police'))
            return
        end

        local billsMenu = SEED.Classes.xMenu('job_police_unpaid_bills', i18nU('unpaid_bills'), i18n('unpaid_fines_list'))

        local targetPlayerServerId = GetPlayerServerId(targetPlayer)
        if targetPlayerServerId <= 0 then
            return
        end

        m:TriggerServerCallback("police:getTargetBills", function(bills)
            if not bills then
                goto skip
            end

            for i = 1, #bills do
                local bill = bills[i]
                billsMenu:AddButton(("%s : %s"):format(bill.societyName or i18nU("unknown"), bill.invoiceNumber or i18nU("unknown"))):SetIcon("receipt")
                    :SetRightText(SEED.LocalizeCurrency(bill.amount or 0, "cash", true))
            end

            :: skip ::
            billsMenu:Show(true)
        end, job.id, targetPlayerServerId)
    end, s)
end

local function OpenVehicleInfosMenu(jobId, vehiclePlate)
    m:TriggerServerCallback('police:getVehicleInfos', function(data)
        if data.err then
            GAME.Notification(('%s: %s'):format(i18nU('owner'), i18nU('unknown')))
            return
        end

        local vehicleInfosMenu = SEED.Classes.xMenu('job_police_vehicle_infos', i18nU('vehicle_info'), i18n('vehicle_infos'))

        vehicleInfosMenu:AddButton(i18nU('plate', vehiclePlate)):SetIcon('rectangle-horizontal')
        vehicleInfosMenu:AddButton(data.fullName and ('%s: %s'):format(i18nU('owner'), data.fullName)):SetIcon('user')

        if data.isStolen then
            vehicleInfosMenu:AddButton('~r~' .. i18n('police_vehicle_reported_stolen')):SetIcon('triangle-alert')
        end

        vehicleInfosMenu:Show(true)
    end, jobId, vehiclePlate)
end

function m.OpenConfirmWeaponLicense(jobId, targetServerId)
    confirmWeaponLicenseMenu:Reset()

    confirmWeaponLicenseMenu:AddButton(i18n('confirm')):SetIcon("check"):on("buttonPress", function()
        m:TriggerServerCallback('giveWeaponLicense', function(err)
            if err then
                local errorLabel = s.Errors[err]

                if errorLabel then
                    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
                end

                return
            end

            GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU('player_give_weapon_license'), 'CHAR_CALL911', 1)
        end, jobId, targetServerId)

        confirmWeaponLicenseMenu:Show(false)
    end)

    confirmWeaponLicenseMenu:AddButton(i18n('cancel')):SetIcon("x"):on("buttonPress", function()
        confirmWeaponLicenseMenu:Show(false)
    end)

    confirmWeaponLicenseMenu:Show(true, true)
end

function m.OpenModifyWeaponLicense(jobId, targetServerId, firstName, lastName)
    modifyWeaponLicenseMenu:Reset()

    local firstNameInput = modifyWeaponLicenseMenu:AddInput(i18n("firstname"), firstName, i18n("character_firstname_input")):SetIcon("user"):SetMaxLength(20):SetMinLength(1)
    firstNameInput:on("inputChange", function(value)
        firstName = value
    end)

    local lastNameInput = modifyWeaponLicenseMenu:AddInput(i18n("lastname"), lastName, i18n("character_lastname_input")):SetIcon("user"):SetMaxLength(20):SetMinLength(1)
    lastNameInput:on("inputChange", function(value)
        lastName = value
    end)

    modifyWeaponLicenseMenu:SetActionButton({ label = i18n('confirm') }):on("buttonPress", function()
        m:TriggerServerCallback('modifyWeaponLicense', function(err)
            if err then
                local errorLabel = s.Errors[err]

                if errorLabel then
                    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
                end

                return
            end

            GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU('player_modify_weapon_license'), 'CHAR_CALL911', 1)
        end, jobId, targetServerId, firstName, lastName)

        modifyWeaponLicenseMenu:Show(false)
    end)

    modifyWeaponLicenseMenu:Show(true, true)
end

local function spawnObject(job, spawnableObjectIdx)
    if items.IsPlayerCuffed() then
        GAME.Notification(i18n('police_action_while_cuffed'))
        return
    end

    local PlayerPed = CPlayer().Ped
    m:EmitServer('police:spawnObject', job.id, spawnableObjectIdx, CPlayer().Coords + (GetEntityForwardVector(PlayerPed) * 2.0), CPlayer().Heading)
end

local function putInVehicle(job, targetPlayerServerId, vehicle, seatIndex)
    if not IsVehicleSeatFree(vehicle, seatIndex) then
        seatIndex = peds.GetClosestFreeVehicleSeat(vehicle, CPlayer().Coords)
    end

    if not seatIndex then
        GAME.Notification(i18n('police_vehicle_no_free_seat'))
        return
    end

    local p = promise.new()
    m:TriggerServerCallback("police:putInVehicle", function(err)
        p:resolve(err)
    end, job.id, targetPlayerServerId, NetworkGetNetworkIdFromEntity(vehicle), seatIndex)
    local err = Citizen.Await(p)

    if err then
        local errorLabel = s.Errors[err]

        if errorLabel then
            GAME.Notification(i18nU(errorLabel))
        end

        return
    end

    peds.AttachInfos.isHolder = false
end

local function dragSomeone(targetPlayerServerId, job)
    peds.Escort(targetPlayerServerId, function(serverId, isEscorting)
        local p = promise.new()

        m:EmitServerCb('police:drag', function(err)
            p:resolve(err)
        end, job.id, serverId, isEscorting)

        return Citizen.Await(p)
    end, function(serverId, vehicle, seatIndex)
        putInVehicle(job, serverId, vehicle, seatIndex)
    end)
end

local function escortSomeone(targetServerId)
    m.PickJob(function(job)
        if not job then
            return
        end

        dragSomeone(targetServerId, job)
    end, s)
end

local function attachSomeone(object, hitCoords)
    m.PickJob(function(job)
        if not job then
            return
        end

        sitprops.AttachEscorted(object, hitCoords, function(targetServerId, prop, seat)
            local p = promise.new()

            m:EmitServerCb('police:attachToProp', function(err)
                p:resolve(err)
            end, job.id, targetServerId, prop, seat)

            return Citizen.Await(p)
        end)
    end, s)
end

local function detachSomeone(targetServerId)
    m.PickJob(function(job)
        if not job then
            return
        end

        sitprops.DetachEscorted(targetServerId, function(serverId)
            local p = promise.new()

            m:EmitServerCb('police:detachFromProp', function(err)
                p:resolve(err)
            end, job.id, serverId)

            return Citizen.Await(p)
        end)
    end, s)
end

local function takeOutVehicle(occupantServerIds)
    m.PickJob(function(job)
        if not job then
            return
        end

        local p = promise.new()
        m:TriggerServerCallback("police:takeOutVehicle", function(err)
            p:resolve(err)
        end, job.id, occupantServerIds)
        local err = Citizen.Await(p)

        if err then
            local errorLabel = s.Errors[err]

            if errorLabel then
                GAME.Notification(i18nU(errorLabel))
            end

            return
        end
    end, s)
end

local function getRealPoliceJob()
    for job in pairs(s:GetJobsActive()) do
        if isRealPolice(job) then
            return job
        end
    end

    return nil
end

local function forceOutVehicle(vehicle)
    local job = getRealPoliceJob()

    if not job then
        GAME.Notification(i18nU('not_police'))
        return
    end

    peds.ForceOutOfVehicle(vehicle, function(targetServerId, vehicleNetId, seatIndex, sceneId)
        local p = promise.new()
        local locked = nil

        m:EmitServerCb("police:forceOutVehicle", function(err, isLocked)
            locked = isLocked
            p:resolve(err)
        end, job.id, targetServerId, vehicleNetId, seatIndex, sceneId)

        local err = Citizen.Await(p)

        return err, locked
    end)
end

local braceletsEnabled = false
local toggleBraceletsLastTime = GetGameTimer()

local function loadBracelets(job)
    braceletsMenu:Reset()

    local braceletsCheckboxBtn = braceletsMenu:AddCheckbox(i18n('bracelets_check'), braceletsEnabled):SetIcon('radar')
    braceletsCheckboxBtn:on("checkboxChange", function(checked)
        if toggleBraceletsLastTime > GetGameTimer() then
            braceletsCheckboxBtn:SetChecked(not checked)
            return
        end

        braceletsEnabled = checked

        if braceletsEnabled then
            s.GetBracelets(job)
        else
            s.StopBracelets(job)
            toggleBraceletsLastTime = GetGameTimer() + 5000
        end

        loadBracelets(job)
    end)

    if braceletsEnabled then
        for i = 1, #s.braceletsList do
            local bracelet = s.braceletsList[i]
            braceletsMenu:AddButton(bracelet.name):SetIcon("map-pin")
                         :on('buttonPress', function()
                braceletsMenu:Show(false, true)
                s.HighlightBracelet(bracelet)
            end)
        end
    end

    braceletsMenu:Refresh()
end

function m.StartRadioAlertAnim()
    local dict <const> = 'random@arrests'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local playerPed = CPlayer().Ped

    TaskPlayAnim(playerPed, dict, 'generic_radio_chatter', 15.0, -8.0, -1, 48)
    freeAnimDict()

    Wait(500)
    StopAnimTask(playerPed, dict, 'generic_radio_chatter', 5.0)
end

local function initAlertMenu(job)
    alertsMenu:Reset()

    local title, firstText, secondText, photo = nil, nil, nil, nil

    local titleInput = alertsMenu:AddInput(i18nU('title'), nil, i18nU('layouts.words.text')):SetIcon('heading'):SetMaxLength(CFG.EmergencyAlertTitleMaxChars or 50):SetMinLength(1)
    titleInput:on('inputChange', function(value)
        title = value
    end)

    local firstTextInput = alertsMenu:AddInput(i18nU('first_text'), nil, i18nU('layouts.words.text')):SetIcon('file-text'):SetMaxLength(CFG.EmergencyAlertTextMaxChars or 50):SetMinLength(1)
    firstTextInput:on('inputChange', function(value)
        firstText = value
    end)

    local secondTextInput = alertsMenu:AddInput(i18nU('second_text'), nil, i18nU('layouts.words.text')):SetIcon('file-text'):SetMaxLength(CFG.EmergencyAlertTextMaxChars or 50):SetMinLength(1)
    secondTextInput:on('inputChange', function(value)
        secondText = value
    end)

    local photoInput = alertsMenu:AddInput(i18n('image'), nil, 'https://i.ibb.co/gPknNXJ/exemple.png', i18n('img_link')):SetIcon('image')
    photoInput:on('inputChange', function(value)
        photo = value ~= '' and value or nil
    end)

    alertsMenu:SetActionButton({ label = i18nU('send') }):on('buttonPress', function()
        if not title or not firstText or not secondText then
            GAME.Notification(i18n('not_valid_all_fields'))
            return
        end

        m:TriggerServerCallback('police:trySendMaximalAlert', function(errorCode, remainingSecs)
            if errorCode == 0x14 then
                GAME.Notification(i18n('police_alert_cooldown', math.ceil((remainingSecs or 0) / 60)))
                return
            end

            if errorCode then
                local errorLabel = s.Errors[errorCode]

                if errorLabel then
                    GAME.Notification(i18nU(errorLabel))
                end

                return
            end
        end, job.id, title, firstText, secondText, photo)
    end)

    alertsMenu:Refresh()
end

local RADIO_VOLUME_SETTING <const> = "police.radioVolume"

local function getNotificationSettingId(notificationId)
    return ("police.notifications.%d"):format(notificationId)
end

function s.IsNotificationDeactivated(notificationId)
    return pauseMenu.GetSetting(getNotificationSettingId(notificationId)) == false
end

m:OnStart(function()
    for _, notificationId in pairs(s.NotificationsTypes) do
        pauseMenu.RegisterSetting(getNotificationSettingId(notificationId), true)
    end

    pauseMenu.RegisterSetting(RADIO_VOLUME_SETTING, 10)
end)

local function OpenJobActionsMenu(job, menu)
    local attachInfos = peds.AttachInfos
    local jobActionsMenu <const> = menu or SEED.Classes.xMenu("job_police_actions", i18nU('actions_menu'), i18n('available_actions'))

    if isRealPolice(job) then
        local lookupVehicleInput = jobActionsMenu:AddInput(i18n('search_database_title'), nil, i18nU('layouts.words.plate')):SetIcon('search')
        lookupVehicleInput:on('inputChange', function(value)
            lookupVehicleInput:SetValue(nil)
            lookupVehicle(job, value)
        end)

        if CFG.BallisticEnabled then
            jobActionsMenu:AddButton(i18n('police_wanted_weapons')):SetIcon('database'):on('buttonPress', function()
                s.OpenWeaponWarrantsMenu(jobActionsMenu)
            end)
        end

        if not alertsMenu then
            alertsMenu = SEED.Classes.xMenu('job_police_actions_alert', i18nU('send_alert'), i18nU('send_alert'))
        end

        local maximalAlertButton = jobActionsMenu:AddButton(i18nU('send_alert')):SetIcon('megaphone')
        maximalAlertButton:SetRightText("➤"):on('buttonPress', function()
            if not m.HasPermission(job, E.SGPG.POLICE.SEND_ALERT, 'POLICE') then
                GAME.Notification(i18nU('no_access_functionality'))
                return
            end

            jobActionsMenu:SwitchTo(alertsMenu)
        end)

        alertsMenu:on('beforeOpening', function()
            initAlertMenu(job)
        end)
    end

    local function loadCallCenterMenu()
        local callCenterMenu = SEED.Classes.xMenu('job_police_actions_callcenter', i18nU('call_center'), i18n('actions'))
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
            m:EmitServer('police:groupingAlert', job.id)
        end)

        addCallCenterButton('request_reinforcement_low', function()
            m:EmitServer('police:reinforcementAlert', job.id, 1)
        end)

        addCallCenterButton('request_reinforcement_medium', function()
            m:EmitServer('police:reinforcementAlert', job.id, 2)
        end)

        addCallCenterButton('request_reinforcement_high', function()
            m:EmitServer('police:reinforcementAlert', job.id, 3)
        end)

        callCenterMenu:on('beforeOpening', function()
            local isCuffed = items.IsPlayerCuffed()

            for i = 1, #callCenterButtons do
                callCenterButtons[i]:SetLocked(isCuffed)
            end
        end)
    end

    local function loadObjectsMenu()
        local objectsMenu = SEED.Classes.xMenu('job_police_actions_objects', i18nU('objects'), i18n('actions'))
        jobActionsMenu:AddSubmenu(objectsMenu):SetIcon('traffic-cone')

        local objectButtons = {}

        for i = 1, #(CFG.SpawnableObjects or {}) do
            local spawnableObject = CFG.SpawnableObjects[i]

            if (not spawnableObject.realPolice or isRealPolice(job)) and spawnableObject.fromMenu then
                local button = objectsMenu:AddButton(i18nU(spawnableObject.labelKey)):SetIcon("traffic-cone")
                button:on('buttonPress', function()
                    spawnObject(job, i)
                end)

                objectButtons[#objectButtons + 1] = button
            end
        end

        local policeTape = Modules.Get('police-tape-gta5')

        if policeTape then
            local button = objectsMenu:AddButton(i18nU('police_tape')):SetIcon('traffic-cone')
            button:on('buttonPress', function()
                objectsMenu:Show(false, true)
                policeTape.RequestPlacing()
            end)

            objectButtons[#objectButtons + 1] = button
        end

        objectsMenu:on('beforeOpening', function()
            local isCuffed = items.IsPlayerCuffed()

            for i = 1, #objectButtons do
                objectButtons[i]:SetLocked(isCuffed)
            end
        end)
    end

    local function loadBraceletsMenu()
        if not braceletsMenu then
            braceletsMenu = SEED.Classes.xMenu('job_police_actions_bracelets', i18nU('bracelets'), i18n('bracelets_list'))
        end

        jobActionsMenu:AddSubmenu(braceletsMenu):SetIcon('map-pin')
        braceletsMenu:on('beforeOpening', function()
            loadBracelets(job)
        end)
    end

    local function loadWardenButton()
        jobActionsMenu:AddButton(i18nU('warden')):SetIcon('shield'):on('buttonPress', function()
            warden.OpenWarden()
            jobActionsMenu:Show(false)
        end)
    end

    local function initMenus()
        loadCallCenterMenu()
        loadObjectsMenu()

        if isRealPolice(job) then
            loadBraceletsMenu()
            loadWardenButton()
        end
    end

    initMenus()
    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', OpenJobActionsMenu)

m:Thread(function()
    local playerTarget, vehicleTarget, propTarget = nil, nil, nil

    local function addPlayerActions(menu)
        local fine = menu:AddOption(i18nU('send_fine'), 'banknote')
        fine:on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            OpenFineMenu(targetPlayer)
        end)

        local unpaidFines = menu:AddOption(i18nU('unpaid_fines'), 'banknote')
        unpaidFines:on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            OpenUnpaidBillsMenu(targetPlayer)
        end)

        local detachFromProp = menu:AddOption(i18n('sitprops_detach_person'), 'unlink')
        detachFromProp:ShowWhen(function(ctx)
            return sitprops.IsPedAttached(ctx.entity)
        end)
        detachFromProp:on('select', function(ctx)
            detachSomeone(GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity)))
        end)

        local bracelet = menu:AddOption(i18nU('attach_or_detach_bracelet'), 'siren')
        bracelet:ShowWhen(function()
            local jobs = CPlayer.GetCharacterSocieties()
            if not jobs then
                return false
            end

            for i = 1, #jobs do
                local job = jobs[i]
                if s:IsJobActive(job) and (m.HasPermission(job, E.SGPermissionsGroups.POLICE.PLACE_BRACELET, 'POLICE') or m.HasPermission(job, E.SGPermissionsGroups.POLICE.REMOVE_BRACELET, 'POLICE')) then
                    return true
                end
            end

            return false
        end)
        bracelet:on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

            m.PickJob(function(job)
                if not job then
                    return
                end

                if not isRealPolice(job) then
                    GAME.Notification(i18nU('not_police'))
                    return
                end

                if not m.HasPermission(job, E.SGPermissionsGroups.POLICE.PLACE_BRACELET, 'POLICE') and not m.HasPermission(job, E.SGPermissionsGroups.POLICE.REMOVE_BRACELET, 'POLICE') then
                    GAME.Notification(i18nU('not_enough_perms'))
                    return
                end

                s.ToggleBracelet(targetPlayer, job)
            end, s)
        end)

        local removeDriverLicense = menu:AddOption(i18nU('remove_driver_license'), 'contact')
        removeDriverLicense:on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

            m.PickJob(function(job)
                if not job then
                    return
                end

                if not isRealPolice(job) then
                    GAME.Notification(i18nU('not_police'))
                    return
                end

                local targetPlayerServerId = GetPlayerServerId(targetPlayer)

                m:TriggerServerCallback("police:removeLicense", function(err)
                    if err then
                        local errorLabel = s.Errors[err]

                        if errorLabel then
                            GAME.Notification(i18nU(errorLabel))
                        end

                        return
                    end

                    GAME.Notification(i18n('license_removed'))
                end, job.id, targetPlayerServerId, 1)
            end, s)
        end)

        local removeWeaponLicense = menu:AddOption(i18nU('remove_weapon_license'), 'contact')
        removeWeaponLicense:on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

            m.PickJob(function(job)
                if not job then
                    return
                end

                if not isRealPolice(job) then
                    GAME.Notification(i18nU('not_police'))
                    return
                end

                local targetPlayerServerId = GetPlayerServerId(targetPlayer)

                m:TriggerServerCallback("police:removeLicense", function(err)
                    if err then
                        local errorLabel = s.Errors[err]

                        if errorLabel then
                            GAME.Notification(i18nU(errorLabel))
                        end

                        return
                    end

                    GAME.Notification(i18n('license_removed'))
                end, job.id, targetPlayerServerId, 2)
            end, s)
        end)

        if CFG.BallisticEnabled then
            local powderTest = menu:AddOption(i18n("powder_test"), 'crosshair')
            powderTest:on('select', function(ctx)
                m:TriggerServerCallback('usePowderTest', function(errCode, result)
                    if errCode then
                        GAME.Notification(i18n(s.Errors[errCode]))
                        return
                    end

                    SEED.Classes.ProgressBar(i18n('powder_test'), CFG.PowderPlayerAnalyzeDuration):on('done', function()
                        GAME.Notification(i18n(result and 'police_powder_test_positive' or 'police_powder_test_negative'))
                    end)
                end, GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity)))
            end)
        end

        if not CHECK_SERVER(eServerType.HURRICANE) then
            local searchPlayer = menu:AddOption(i18nU('search_player'), 'search')
            searchPlayer:on('select', function(ctx)
                local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
                local targetPlayerServerId = GetPlayerServerId(targetPlayer)
                if not Player(targetPlayerServerId).state.hasHandsUp and not items.IsPedCuffed(ctx.entity) then
                    GAME.Notification(i18n('target_needs_hands_up'))
                    return
                end

                inventory.SearchCharacterInventory(targetPlayerServerId, inventory.SEARCHING_PLAYER_AS.POLICE)
            end)
        end
    end

    local function addVehicleActions(menu)
        local outTheVehicle = menu:AddOption(i18nU('out_the_vehicle'), 'search')
        outTheVehicle:on('select', function(ctx)
            local occupantServerIds = peds.GetVehiclePlayerOccupants(ctx.entity, GetEntityCoords(CPlayer().Ped))
            if #occupantServerIds == 0 then
                GAME.Notification(i18n('police_no_player_in_vehicle'))
                return
            end

            takeOutVehicle(occupantServerIds)
        end)

        local forceOutOfVehicle = menu:AddOption(i18nU('police_force_out_vehicle'), 'log-out')
        forceOutOfVehicle:on('select', function(ctx)
            forceOutVehicle(ctx.entity)
        end)

        local vehicleInformation = menu:AddOption(i18nU('vehicle_information'), 'search')
        vehicleInformation:on('select', function(ctx)
            local vehicleEntity = ctx.entity

            m.PickJob(function(job)
                if not job then
                    return
                end

                if not isRealPolice(job) then
                    GAME.Notification(i18nU('not_police'))
                    return
                end

                local plate = GetVehicleNumberPlateText(vehicleEntity)

                local ped = CPlayer().Ped
                local emote = emotesMod.GetEmote('tablet')
                emotesMod.PlayEmote(ped, emote, 'tablet')

                local progressBar = SEED.Classes.ProgressBar(i18n('police_looking_up_vehicle'), CFG.VehicleInfoTabletDuration, { cancelable = true })
                local p = promise.new()
                local resolved = false

                local function resolve(completed)
                    if resolved then
                        return
                    end

                    resolved = true
                    p:resolve(completed)
                end

                progressBar:on('done', function()
                    resolve(true)
                end)

                progressBar:on('cancel', function()
                    emotesMod.CancelEmote()
                    resolve(false)
                end)

                m:Thread(function()
                    while not resolved do
                        if not IsEntityPlayingAnim(ped, emote[1], emote[2], 3) then
                            progressBar:Cancel()
                            resolve(false)
                            return
                        end

                        Wait(0)
                    end
                end)

                local completed = Citizen.Await(p)
                if not completed then
                    return
                end

                emotesMod.CancelEmote()
                OpenVehicleInfosMenu(job.id, plate)
            end, s)
        end)
    end

    while true do
        Wait(1000)

        if s:IsActive() then
            if not playerTarget then
                playerTarget = target.Player({ distance = 2.5 })

                local playerMenu = playerTarget:AddOption(i18nU('interact_menu_police'), 'users')

                playerMenu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                addPlayerActions(playerMenu)

                vehicleTarget = target.Vehicle({ distance = 2.5 })

                local vehicleMenu = vehicleTarget:AddOption(i18nU('interact_menu_police'), 'users')

                vehicleMenu:ShowWhen(function(ctx)
                    return CPlayer().OnFoot and NetworkGetEntityIsNetworked(ctx.entity)
                end)

                addVehicleActions(vehicleMenu)

                propTarget = target.Model(sitprops.GetAttachableModels(), { distance = 2.0 })

                propTarget:AddOption(i18n('sitprops_attach_person'), 'link')
                :ShowWhen(function()
                    return sitprops.CanAttachPerson()
                end)
                :on('select', function(ctx)
                    attachSomeone(ctx.entity, ctx.coords)
                end)

                peds.AddEscorter(escortSomeone)
            end
        else
            if playerTarget then
                playerTarget:Destroy()
                vehicleTarget:Destroy()
                propTarget:Destroy()
                playerTarget, vehicleTarget, propTarget = nil, nil, nil

                peds.RemoveEscorter(escortSomeone)
            end
        end
    end
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    if not CPlayer().IsDriver then
        return
    end

    local model = GetEntityModel(vehicle)
    local isCar = IsThisModelACar(model) or IsThisModelABike(model) or IsThisModelAQuadbike(model)

    if not isCar then
        return
    end

    local inCar = true

    local function onPlayerExitedVehicle()
        inCar = false
        SEED.RemoveListener('playerExitedVehicle', onPlayerExitedVehicle)
    end

    SEED.On('playerExitedVehicle', onPlayerExitedVehicle)

    while inCar do
        local plyCoords = CPlayer().Coords
        local object = GetClosestObjectOfType(plyCoords.x, plyCoords.y, plyCoords.z, 2.0, `p_ld_stinger_s`, false, false, false)

        if object > 0 then
            for i = 0, 7 do
                if not IsVehicleTyreBurst(vehicle, i, true) then
                    SetVehicleTyreBurst(vehicle, i, true, 1000)
                end
            end
        end

        Wait(100)
    end
end)

local function deleteTrackedEntity(entity)

    local player = CPlayer()
    TaskStartScenarioInPlace(player.Ped, 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', 0, true)
    Wait(2500)
    ClearPedTasks(player.Ped)

    m:EmitServer('police:deleteObject', NetworkGetNetworkIdFromEntity(entity))
end


local function trackObjects(models, canDelete)
    if #models == 0 then
        return nil
    end

    local objectsTarget = target.Model(models, { distance = 2.0 })

    local delete = objectsTarget:AddOption(i18nU('delete'), 'trash-2')

    delete:on('select', function(ctx)
        deleteTrackedEntity(ctx.entity)
    end)

    delete:ShowWhen(canDelete)

    return objectsTarget
end

local function refreshSpawnableObjectsTargets()
    if trackedObjectTarget then
        trackedObjectTarget:Destroy()
    end

    if trackedPoliceObjectTarget then
        trackedPoliceObjectTarget:Destroy()
    end

    local trackedObjectModels, trackedPoliceObjectModels = {}, {}

    for _, spawnableObject in ipairs(CFG.SpawnableObjects or {}) do
        if spawnableObject.everyoneCanDelete then
            trackedObjectModels[#trackedObjectModels + 1] = spawnableObject.model
        else
            trackedPoliceObjectModels[#trackedPoliceObjectModels + 1] = spawnableObject.model
        end
    end

    trackedObjectTarget = trackObjects(trackedObjectModels, function()
        return not CPlayer().InVehicle
    end)

    trackedPoliceObjectTarget = trackObjects(trackedPoliceObjectModels, function()
        return s:IsActive() and not CPlayer().InVehicle
    end)
end

m:OnStart(refreshSpawnableObjectsTargets)

s:on('settingsInit', refreshSpawnableObjectsTargets)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'SpawnableObjects') then
        refreshSpawnableObjectsTargets()
    end
end)

m:OnNet('police:placeHarrow', function(idItem)
    local GM_DATA = CPlayer.Get('GM')
    local societies = GM_DATA.character.societies

    local foundSociety = nil
    for i = 1, #societies do
        local charSociety = societies[i]

        if string.find(charSociety.type, 'job') then
            foundSociety = charSociety
            break
        end
    end

    if not foundSociety then
        GAME.Notification(i18nU('not_police'))
        return
    end

    spawnObject(foundSociety,idItem)
    local player = CPlayer()
    TaskStartScenarioInPlace(player.Ped, 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', 0, true)
    Wait(2500)
    ClearPedTasks(player.Ped)
end)

function s.PlayRadioAlert(name)
    local volume <const> = pauseMenu.GetSetting(RADIO_VOLUME_SETTING) / 10

    audio.PlaySound(nil, RADIO_ALERT_URL:format(name), E.SoundTypes.EFFECT, nil, { volume = 0.8 * volume })
end

local alertInfos = {
    [1] = { name = ("~g~%s"):format(i18nU('light_alert')), colour = 5, sound = "reinforcement-low" },
    [2] = { name = ("~o~%s"):format(i18nU('normal_alert')), colour = 17, sound = "reinforcement-medium" },
    [3] = { name = ("~r~%s"):format(i18nU('urgent_alert')), colour = 1, sound = "reinforcement-high" }
}

m:OnNet('police:reinforcementAlertPlayers', function(alertType, targetCoords, targetName, targetJobName)
    local alertInfo = alertInfos[alertType]
    local msg = i18n("reinforcement_alert", targetName, targetJobName, alertInfo.name)
    GAME.ChoiceNotification(
        i18n('reinforcement_request'),
        "~b~" .. i18n('call_center'),
        msg,
        'CHAR_CALL911',
        nil,
        function()
            SetNewWaypoint(targetCoords.x, targetCoords.y)
        end
    )
    s.PlayRadioAlert(alertInfo.sound)

    local blip <const> = GAME.RegisterBlip(targetCoords)
        :SetSprite(161)
        :SetColour(alertInfo.colour or 0)
        :SetName(i18n('reinforcement_request'))
        :SetScale(2.0)
        :Pulse()
        :Init()

    SetTimeout(60 * 1000, function()
        blip:Destroy()
    end)
end)

m:OnNet('police:receiveMaximalAlert', function(title, firstText, secondText, logoUrl, alertType, photo, duration)
    ui.vueUi:SendMessage({
        action = 'emergencyAlert_show',
        type = alertType,
        title = title,
        firstText = firstText,
        secondText = secondText,
        image = logoUrl,
        photo = photo,
        duration = duration or CFG.EmergencyAlertDuration
    })
end)

m:OnNet('police:groupingAlertPlayers', function(targetName, targetJobName)
    local msg = i18n('grouping_alert', targetName, targetJobName)
    GAME.AdvancedNotification(i18n('request_grouping'), "~b~" .. i18n('call_center'), msg, 'CHAR_CALL911', 7)
    s.PlayRadioAlert("grouping")
end)

m:OnStart(function()
    braceletsMenu = SEED.Classes.xMenu('job_police_actions_bracelets', i18nU('bracelets'), i18n('bracelets_list'))
    confirmWeaponLicenseMenu = SEED.Classes.xMenu('job_confirm_weapon_license_menu', i18nU("confirm_ppa_menu"), i18nU("confirm_ppa_menu_title"), true, false)
    modifyWeaponLicenseMenu = SEED.Classes.xMenu('job_modify_weapon_license_menu', i18nU("modify_ppa_menu"), i18nU("modify_ppa_menu_title"), true, false)
end)
