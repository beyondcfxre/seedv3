--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('society')

local jobsbuilder = Modules.Get('jobsbuilder')

local illegalCore = Modules.Get("illegal-core-gta5")

local ui = Modules.Get('ui')

local phone = Modules.Get('phone-gta5')

local MEMBERS_REQUEST_TIMEOUT, BANK_ACCOUNT_BALANCE_TIMEOUT <const> = 5000, 10000
local lastMembersRequests, lastBankAccountBalanceRequests = {}, {}

local currentSociety = nil
local currentSocietyOptions = nil
local cachedMembers, cachedSocietiesBankAccountBalances = {}, {}

m.isManagementUiVisible = false

local function getCharacterSocieties()
    local character = CPlayer.Get('GM').character
    if not character then
        return nil
    end

    return character.societies
end

local function handleGenericError(err)
    if err then
        local errorMessage = m.Errors[err]

        if errorMessage then
            GAME.Notification(i18n(errorMessage))
        end

        return true
    end

    return false
end

local function getSocietyPlayerGrade(society)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, society.gradeId)
    if gradeIdx == -1 then
        return nil
    end

    return grade
end

local function getSocietyPlayerPermissions(society)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, society.gradeId)
    if gradeIdx == -1 then
        return false
    end

    return grade.permissions
end

function m.CreateSocietiesMenu()
    m.societiesMenu = SEED.Classes.xMenu('societies_menu', i18nU('societies'), i18n('society_menu_subtitle'))
end

function m.OpenSocietiesMenu()
    local societies = getCharacterSocieties()
    if #societies < 1 then
        GAME.Notification("~r~" .. i18n('society_none'))
        return
    end

    m.societiesMenu:Show(not m.societiesMenu:IsVisible())
end

local function getSocietyBalance(playerPerms)
    if (playerPerms & E.SGPermissions.MANAGE_TREASURY) == 0 then
        return 0
    end

    local currentTimer = GetGameTimer()
    local lastRequest = lastBankAccountBalanceRequests[currentSociety.id] or 0

    if lastRequest == 0 or (currentTimer - lastRequest) > BANK_ACCOUNT_BALANCE_TIMEOUT then
        lastBankAccountBalanceRequests[currentSociety.id] = currentTimer

        local p = promise.new()
        m:TriggerServerCallback('getSocietyBankAccountBalance', function(balance)
            if balance ~= -1 then
                cachedSocietiesBankAccountBalances[currentSociety.id] = balance
            end

            p:resolve()
        end, currentSociety.id)
        Citizen.Await(p)
    end

    return cachedSocietiesBankAccountBalances[currentSociety.id] or 0
end

local function getSocietyMembers(playerPerms)
    if (playerPerms & E.SGPermissions.MANAGE_MEMBERS) == 0 then
        return {}
    end

    local currentTimer = GetGameTimer()
    local lastRequest = lastMembersRequests[currentSociety.id] or 0

    if lastRequest == 0 or (currentTimer - lastRequest) > MEMBERS_REQUEST_TIMEOUT then
        lastMembersRequests[currentSociety.id] = currentTimer

        IO.Debug('Refresh members from server', currentSociety.id)
        local p = promise.new()
        m:TriggerServerCallback('getSocietyMembers', function(members)
            IO.Debug(json.encode(members, {indent=true}))
            cachedMembers[currentSociety.id] = members
            p:resolve()
        end, currentSociety.id)
        Citizen.Await(p)
    end

    return cachedMembers[currentSociety.id] or {}
end

local function getTurnoversDeclarations(playerPerms)
    if (playerPerms & E.SGPermissions.MANAGE_TREASURY) == 0 then
        return {}
    end

    local p = promise.new()
    jobsbuilder:TriggerServerCallback('getTurnoverDeclarations', function(declarations)
        p:resolve(declarations)
    end, currentSociety.id)

    local declarations = Citizen.Await(p)

    table.sort(declarations, function(a, b)
        return a.timestamp > b.timestamp
    end)

    return declarations
end

local function getSalesPeriods(playerPerms)
    if currentSociety.type ~= 'job' or not playerPerms or (playerPerms & E.SGPermissions.MANAGE_MEMBERS) == 0 then
        return nil
    end

    local p = promise.new()
    m:TriggerServerCallback('getSocietySalesPeriods', function(salesPeriods)
        p:resolve(salesPeriods)
    end, currentSociety.id)

    return Citizen.Await(p)
end

local function getSocietyGrades()
    local filteredGrades = {}

    for i = 1, #currentSociety.grades do
        local grade = currentSociety.grades[i]
        filteredGrades[i] = {
            id = grade.id,
            type = grade.type,
            label = grade.label,
            position = grade.position,
            salary = grade.salary,
            permissions = grade.permissions,
            permissionsGroups = grade.permissionsGroups,
            isDeletable = (grade.flags & E.SGFlags.DELETABLE) == E.SGFlags.DELETABLE,
            isMovable = (grade.flags & E.SGFlags.MOVABLE) == E.SGFlags.MOVABLE,
            serviceZoneDistance = grade.serviceZone and ((grade.serviceZone.distance ~= nil) and grade.serviceZone.distance or 0.0) or 0.0
        }
    end

    return filteredGrades
end

local function getGradePermissions(society)
    local permissions = {}
    local permissionsGroups = {}

    for permId, bits in pairs(E.SGPermissions) do
        if permId == 'ALL' or permId == 'DEFAULT' or permId == 'NONE' then
            goto skip
        end

        permissions[#permissions + 1] = { name = permId, label = SEED.LocalizeSocietyGradePermission(bits), bits = bits }
        :: skip ::
    end

    for i = 1, #society.permissionsGroups do
        local permissionsGroup = society.permissionsGroups[i]
        local groupPermissions = {}

        if (E.SGPermissionsGroups[permissionsGroup.id]) then
            for permId, bits in pairs(E.SGPermissionsGroups[permissionsGroup.id]) do
                groupPermissions[#groupPermissions + 1] = { name = permId, label = SEED.LocalizeSocietyGradePermission(bits, permissionsGroup.id), bits = bits }
            end
        end


        permissionsGroups[i] = { id = permissionsGroup.id, label = i18nU(permissionsGroup.label), permissions = groupPermissions }
    end

    return { permissions = permissions, permissionsGroups = permissionsGroups }
end

local function getPlayerBlackCash()
    local blackCashItem = CPlayer.GetCharacterInventory():GetItem("black_cash")
    return blackCashItem and blackCashItem.amount or 0
end

local function loadSocietyManagementUi()
    local playerPerms = getSocietyPlayerPermissions(currentSociety)

    local treasury = getSocietyBalance(playerPerms)
    local members = getSocietyMembers(playerPerms)
    local turnoversDeclarations = {}
    local salesPeriods = getSalesPeriods(playerPerms)
    local level, xp, xpMax, capacity, capacityMax, influence
    if currentSociety.type == 'crew' then
        level = currentSociety.level
        xp = currentSociety.xp
        xpMax = illegalCore.GetRequiredXp(currentSociety)
        capacity = #members
        capacityMax = currentSociety.capacity
        influence = illegalCore.GetOrganizationInfluence(currentSociety)
    else
        turnoversDeclarations = getTurnoversDeclarations(playerPerms)
    end

    local options = nil
    if currentSociety.type == 'job' then
        local jobNode = jobsbuilder and jobsbuilder.GetWorldJobBySocietyId(currentSociety.id)
        local canWash = jobNode and jobNode.canWash or false

        if currentSociety.schema then
            local managementMenuOptions = currentSociety.schema:Get('managementMenuOptions')

            if managementMenuOptions then
                options = table.clone(managementMenuOptions)

                if options.wash == nil then
                    options.wash = canWash
                end
            end
        end

        if options == nil then
            options = { wash = canWash }
        end
    else
        options = { wash = false }
    end

    if IS_PROJECT_ATTRIBUTE('wl') and options.wash then
        options.wash = false
    end

    local servicesTimes = m.GetLastMembersServicesTime(currentSociety.id)
    local grades = getSocietyGrades()

    local recruitments = m.GetLastRecruitments(currentSociety.id)

    local gradePermissions = getGradePermissions(currentSociety)
    local jobsCfg <const> = jobsbuilder and jobsbuilder:CFG()

    local data = {
        playerCharacterId = CPlayer.GetCharacterIdentifier(),
        playerGrade = getSocietyPlayerGrade(currentSociety),
        name = currentSociety.name,
        treasury = treasury,
        isEnterprise = currentSociety.type ~= "crew",
        hasEmployeePrefix = currentSociety.type == 'job' and currentSociety.extra.SchemaName == 'police',
        canOfferInterim = currentSociety.type == 'job' and jobsbuilder ~= nil and jobsbuilder.IsInterimSchema(currentSociety.extra and currentSociety.extra.SchemaName) or false,
        employees = members,
        servicesTimes = servicesTimes,
        turnoversDeclarations = turnoversDeclarations,
        salesPeriods = salesPeriods,
        grades = grades,
        gradePermissions = gradePermissions.permissions,
        defaultGradePermissions = E.SGPermissions.DEFAULT,
        gradePermissionsGroups = gradePermissions.permissionsGroups,
        defaultGradePermissionsGroups = {},
        isWashingEnabled = options.wash,
        isAnnouncementsEnabled = options.announcements == true,
        isVehicleSalesEnabled = options.vehicleSales == true,
        isOpened = currentSociety.isOpened == true,
        recruitments = recruitments,
        readRecruitmentIds = m.GetReadRecruitmentIds(),
        settings = currentSociety.settings,
        billPresetLimits = jobsCfg and { count = jobsCfg.MaxBillPresets, price = jobsCfg.MaxBillPresetPrice, labelLength = jobsCfg.MaxBillPresetLabelLength },
        dirtyMoney = getPlayerBlackCash(),
        level = level,
        xp = xp,
        xpMax = xpMax,
        capacity = capacity,
        capacityMax = capacityMax,
        influence = influence,
    }

    ui.vueUi:SendMessage({ action = "enterprise_setInterfaceData", data = data })
end

function m.IsManagementUiOpen()
    return currentSociety ~= nil
end

function m.CloseSocietyManagement()
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)
    m.HideManagementUi()

    currentSociety = nil
    currentSocietyOptions = nil

    m:Emit('societyManagementUiClosed')
end

local function showManagementFrame()
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "enterprise", data = { visible = true } })
    ui.vueUi:Focus(true, false)

    if m.isManagementUiVisible then
        return
    end

    m.isManagementUiVisible = true

    m:Thread(function()
        while m.isManagementUiVisible do
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)
end

function m.OpenSocietyManagementUi(society, parentMenu, options)
    currentSociety = society
    currentSocietyOptions = options or {}

    if parentMenu then
        parentMenu:Show(false)
    end

    loadSocietyManagementUi()

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)
    showManagementFrame()

    m:Emit('societyManagementUiOpened')
end

function m.Recruit()
    local closestPlayer, closestDistance = GAME.GetClosestPlayer()
    if closestDistance == -1 or closestDistance > 2.0 then
        GAME.Notification("~r~" .. i18nU('no_players_nearby'))
        return
    end

    local societyId = currentSociety.id
    m:TriggerServerCallback('tryToRecruitPlayer', function(success, localeKey)
        if localeKey then
            GAME.Notification((success and "" or "~r~") .. i18n(localeKey))
        end
    end, GetPlayerServerId(closestPlayer), societyId)
end

function m.OpenPhone(phoneNumber)
    if not phone then
        return
    end

    phone.ToggleOpen(true, false)
    phone.SetContactModal(phoneNumber)
end

function m.DeleteRecruitment(recruitmentId)
    local playerPerms = getSocietyPlayerPermissions(currentSociety)

    if (playerPerms & E.SGPermissions.MANAGE_MEMBERS) == 0 then
        GAME.Notification("~r~" .. i18n('society_missing_permission'))
        return
    end

    local societyId = currentSociety.id

    m:TriggerServerCallback('deleteRecruitment', function(err)
        if handleGenericError(err) then
            return
        end

        m.ForgetRecruitment(societyId, recruitmentId)
        ui.vueUi:SendMessage({ action = "enterprise_removeRecruitment", id = recruitmentId })

        GAME.Notification("~g~" .. i18n('society_recruitment_deleted'))
    end, societyId, recruitmentId)
end

function m.SaveSettings(newSettings)
    local playerPerms = getSocietyPlayerPermissions(currentSociety)

    if (playerPerms & (E.SGPermissions.MANAGE_MEMBERS | E.SGPermissions.MANAGE_BILL_PRESETS)) == 0 then
        GAME.Notification("~r~" .. i18n('society_settings_no_permission'))
        return
    end

    local societyId = currentSociety.id
    jobsbuilder:TriggerServerCallback('saveSettings', function(errMsg, data)
        if errMsg then
            if errMsg == 0x1 then
                local remainingTimeSecs = math.ceil(data / 1000)
                GAME.Notification(i18n('society_settings_wait', remainingTimeSecs))
            end

            if type(errMsg) == 'string' then
                GAME.Notification("~r~" .. errMsg)
            end

            return
        end

        GAME.Notification("~g~" .. i18n('society_settings_saved'))

        ui.vueUi:SendMessage({ action = "enterprise_setSettings", settings = newSettings })
    end, societyId, newSettings)
end

function m.WashMoney(amount)
    local playerPerms = getSocietyPlayerPermissions(currentSociety)

    if (playerPerms & E.SGPermissions.MANAGE_TREASURY) == 0 then
        GAME.Notification("~r~" .. i18n('cannot_manage_treasury'))
        return
    end

    local societyId = currentSociety.id
    jobsbuilder:TriggerServerCallback('washMoney', function(errMsg)
        if errMsg then
            if type(errMsg) == 'string' then
                GAME.Notification("~r~" .. errMsg)
            end

            return
        end

        local localizedTime = SEED.SecondsToLocalizedString(jobsbuilder:CFG().TimeToWashSeconds, 1, true)
        GAME.Notification(i18n('washing_pending', localizedTime))

        ui.vueUi:SendMessage({ action = "enterprise_setDirtyMoney", dirtyMoney = getPlayerBlackCash() })
    end, societyId, amount)
end

function m.DeclareTurnover(amount, note)
    local societyId = currentSociety.id

    jobsbuilder:TriggerServerCallback('declareTurnover', function(err, msg)
        if err then
            GAME.Notification("~r~" .. msg)
            return
        end

        GAME.Notification("~g~" .. msg)
    end, societyId, amount, note)
end

function m.OnTurnoverDeclared(societyId, declaration)
    if not currentSociety or currentSociety.id ~= societyId then
        return
    end

    local playerPerms = getSocietyPlayerPermissions(currentSociety)
    if not playerPerms or (playerPerms & E.SGPermissions.MANAGE_TREASURY) == 0 then
        return
    end

    ui.vueUi:SendMessage({
        action = "enterprise_addTurnoverDeclaration",
        declaration = {
            amount = declaration.amount,
            note = declaration.note,
            timestamp = declaration.timestamp,
        },
    })
end

function m.OnMemberInServiceUpdated(societyId, characterId, inService)
    if not currentSociety or currentSociety.id ~= societyId then
        return
    end

    ui.vueUi:SendMessage({ action = "enterprise_setEmployee", characterId = characterId, patch = { inService = inService } })
end

function m.OnSocietySettingsUpdated(societyId, settings)
    if not currentSociety or currentSociety.id ~= societyId then
        return
    end

    ui.vueUi:SendMessage({ action = "enterprise_setSettings", settings = settings })

    local playerPerms = getSocietyPlayerPermissions(currentSociety)
    if currentSociety.type == 'job' and playerPerms and (playerPerms & E.SGPermissions.MANAGE_MEMBERS) ~= 0 then
        m:TriggerServerCallback('getSocietySalesPeriods', function(salesPeriods)
            if currentSociety and currentSociety.id == societyId then
                ui.vueUi:SendMessage({ action = "enterprise_setSalesPeriods", salesPeriods = salesPeriods })
            end
        end, societyId)
    end
end

function m.OnMemberRemoved(societyId, characterId)
    local members = cachedMembers[societyId]
    if members then
        for i = 1, #members do
            if members[i].characterId == characterId then
                table.remove(members, i)
                break
            end
        end
    end

    if currentSociety and currentSociety.id == societyId then
        ui.vueUi:SendMessage({ action = "enterprise_removeEmployee", characterId = characterId })
    end
end

function m.OnServicesTimesUpdated(societyId)
    if not currentSociety or currentSociety.id ~= societyId then
        return
    end

    m.ClearMembersServicesTimeCache(societyId)

    m:Thread(function()
        ui.vueUi:SendMessage({ action = "enterprise_setServicesTimes", servicesTimes = m.GetLastMembersServicesTime(societyId) })
    end)
end

function m.OnSocietyRemoved(societyId)
    if not currentSociety or currentSociety.id ~= societyId then
        return
    end

    m.CloseSocietyManagement()
end

function m.FireMember(characterId)
    local societyId = currentSociety.id

    m:TriggerServerCallback('fireMember', function(err, msg)
        if handleGenericError(err) then
            return
        end

        m.OnMemberRemoved(societyId, characterId)

        if msg then
            GAME.Notification(i18n(msg))
        end
    end, societyId, characterId)
end

function m.ChangeMemberGrade(characterId, gradeId)
    local societyId = currentSociety.id

    m:TriggerServerCallback('changeMemberGrade', function(err, msg)
        if handleGenericError(err) then
            return
        end

        if msg then
            GAME.Notification(i18n(msg))
        end

        ui.vueUi:SendMessage({ action = "enterprise_setEmployee", characterId = characterId, patch = { gradeId = gradeId } })
    end, societyId, characterId, gradeId)
end

function m.GetAnnouncementsHistory(cb)
    if not currentSociety or currentSociety.type ~= 'job' then
        cb({})
        return
    end

    jobsbuilder:TriggerServerCallback('getAnnouncementsHistory', cb, currentSociety.id)
end

function m.GetOpeningHoursHistory(cb)
    if not currentSociety or currentSociety.type ~= 'job' then
        cb({})
        return
    end

    jobsbuilder:TriggerServerCallback('getOpeningHoursHistory', cb, currentSociety.id)
end

function m.GetVehicleSales(page, search, sortKey, sortDirection, cb)
    jobsbuilder:EmitServerCb("vehicle-dealer:getHistorySell", cb, currentSociety.id, page, search, sortKey, sortDirection)
end

function m.ToggleOpenSociety(cb)
    if not currentSociety or currentSociety.type ~= 'job' then
        cb(false)
        return
    end

    jobsbuilder:TriggerServerCallback('toggleOpenSociety', function(err, isOpened, data)
        currentSociety.isOpened = isOpened == true
        ui.vueUi:SendMessage({ action = 'enterprise_setOpenState', isOpened = currentSociety.isOpened })

        if err then
            if err == 0x1 then
                local remainingTimeSecs = math.ceil(data / 1000)
                GAME.Notification(i18n('wait_before_opening_society', remainingTimeSecs))
            end
        else
            GAME.Notification(i18n('society_is_now', isOpened and ('~g~' .. i18nU('layouts.words.open')) or ('~r~' .. i18nU('closed_f'))))
        end

        cb(currentSociety.isOpened)
    end, currentSociety.id)
end

function m.OnSocietyOpenStateUpdated(societyId, isOpened)
    if not currentSociety or currentSociety.id ~= societyId then return end

    currentSociety.isOpened = isOpened == true
    ui.vueUi:SendMessage({ action = 'enterprise_setOpenState', isOpened = currentSociety.isOpened })
end

function m.SetMemberPrefix(characterId, prefix)
    local societyId = currentSociety.id

    m:EmitServerCb('setMemberPrefix', function(err, savedPrefix)
        if handleGenericError(err) then
            return
        end

        local members = cachedMembers[societyId]
        if members then
            for i = 1, #members do
                if members[i].characterId == characterId then
                    members[i].prefix = savedPrefix
                    break
                end
            end
        end

        ui.vueUi:SendMessage({ action = 'enterprise_setEmployee', characterId = characterId, patch = { prefix = savedPrefix } })
    end, societyId, characterId, prefix)
end

local lastServiceZoneCoords = nil
function m.SetGradeServiceZoneCoords()
    lastServiceZoneCoords = Utils.Math.Round(CPlayer().Coords, 2)
    GAME.Notification("~g~" .. i18n('service_zone_coords_set', Utils.Math.CoordsToReadableString(lastServiceZoneCoords)))
end

function m.ClearGradeServiceZoneCoords()
    lastServiceZoneCoords = nil
end

function m.EditGrade(gradeId, label, salary, permissions, permissionsGroups, serviceZoneDistance)
    local societyId = currentSociety.id

    m:TriggerServerCallback('editGrade', function(err)
        if handleGenericError(err) then
            return
        end

        ui.vueUi:SendMessage({ action = "enterprise_setGrade", id = gradeId, patch = { label = label, salary = salary, permissions = permissions, permissionsGroups = permissionsGroups, serviceZoneDistance = serviceZoneDistance } })

        GAME.Notification("~g~" .. i18n('grade_successfully_edited'))
    end, societyId, gradeId, label, salary, permissions, permissionsGroups, { coords = lastServiceZoneCoords, distance = serviceZoneDistance })
end

function m.DeleteGrade(gradeId)
    local societyId = currentSociety.id

    m:TriggerServerCallback('deleteGrade', function(err)
        if handleGenericError(err) then
            return
        end

        ui.vueUi:SendMessage({ action = "enterprise_removeGrade", id = gradeId })

        GAME.Notification("~g~" .. i18n('grade_successfully_deleted'))
    end, societyId, gradeId)
end

function m.AddGrade(label, salary, permissions, permissionsGroups, serviceZoneDistance)
    local societyId = currentSociety.id

    m:TriggerServerCallback('addGrade', function(err)
        if handleGenericError(err) then
            return
        end

        GAME.Notification("~g~" .. i18n('grade_successfully_added'))
    end, societyId, {
        position = 1,
        label = label,
        salary = salary,
        permissions = permissions,
        permissionsGroups = permissionsGroups,
        flags = E.SGFlags.DEFAULT,
        serviceZone = lastServiceZoneCoords ~= nil and { coords = lastServiceZoneCoords, distance = serviceZoneDistance } or nil
    })
end

function m.UpdateGradePosition(gradeId, position)
    local societyId = currentSociety.id

    m:TriggerServerCallback('editGradePosition', function(err)
        if handleGenericError(err) then
            return
        end

        GAME.Notification("~g~" .. i18n('grade_position_successfully_edited'))
    end, societyId, gradeId, position)
end

function m.StartGradeServiceZonePreview(distance)
    m:Thread(function()
        if not lastServiceZoneCoords then
            GAME.Notification("~r~" .. i18n('no_service_zone_coords_set'))
            return
        end

        m.HideManagementUi()

        local CONTROL_FLAGS <const> = (1 << 8) + (1 << 9)
        SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)

        while true do
            Wait(0)

            GAME.HelpText(i18n('press_to_leave_preview'))

            if IsDisabledControlJustPressed(0, 194) then
                break
            end

            DrawSphere(lastServiceZoneCoords.x, lastServiceZoneCoords.y, lastServiceZoneCoords.z, distance + 0.0, 0, 0, 0, 0.4)
        end

        SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)
        showManagementFrame()
    end)
end

function m.StopService(characterId)
    m:TriggerServerCallback('stopPlayerService', function(err)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        GAME.Notification("~g~" .. i18n('service_stopped'))

        ui.vueUi:SendMessage({ action = "enterprise_setEmployee", characterId = characterId, patch = { inService = false } })
    end, currentSociety.id, characterId)
end

function m.DeleteService(serviceId)
    m:TriggerServerCallback('deleteServiceTime', function(err)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        m.ClearMembersServicesTimeCache(currentSociety.id)

        GAME.Notification("~g~" .. i18n('service_deleted'))

        ui.vueUi:SendMessage({ action = "enterprise_removeService", id = serviceId })
    end, currentSociety.id, serviceId)
end

function m.EditService(serviceId, startTime, endTime)
    local editServiceTime = {
        id = serviceId,
        startTime = startTime,
        endTime = endTime
    }

    m:TriggerServerCallback('editServiceTime', function(err)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        m.ClearMembersServicesTimeCache(currentSociety.id)

        ui.vueUi:SendMessage({ action = "enterprise_setService", id = serviceId, patch = { startTime = startTime, endTime = endTime } })

        GAME.Notification("~g~" .. i18n('service_edited'))
    end, currentSociety.id, editServiceTime)
end

function m.EditServices(services)
    if not services or #services == 0 then
        return
    end

    m:TriggerServerCallback('editServicesTimes', function(err)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        m.ClearMembersServicesTimeCache(currentSociety.id)

        ui.vueUi:SendMessage({ action = "enterprise_setServices", services = services })

        GAME.Notification("~g~" .. i18n('services_edited'))
    end, currentSociety.id, services)
end

function m.AddService(characterId, startTime, endTime)
    m:TriggerServerCallback('addServiceTime', function(err, serviceId)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        m.ClearMembersServicesTimeCache(currentSociety.id)

        ui.vueUi:SendMessage({
            action = "enterprise_addService",
            service = { id = serviceId, characterId = characterId, startTime = startTime, endTime = endTime }
        })

        GAME.Notification("~g~" .. i18n('service_added'))
    end, currentSociety.id, characterId, startTime, endTime)
end

function m.ResetServicesTimes()
    m:EmitServerCb('resetSocietyServicesTimes', function(err)
        if err then
            GAME.Notification("~r~" .. i18n('generic_error'))
            return
        end

        m.ClearMembersServicesTimeCache(currentSociety.id)

        GAME.Notification("~g~" .. i18n('services_times_reset'))

        ui.vueUi:SendMessage({ action = "enterprise_resetRanking" })
    end, currentSociety.id)
end

function m.RefreshSocietiesMenu()
    local societies = getCharacterSocieties()

    m.societiesMenu:Reset()

    for i = 1, #societies do
        local society = societies[i]

        m.societiesMenu:AddButton(society.name):SetIcon('building-2'):on('buttonPress', function()
            m.OpenSocietyManagementUi(society, m.societiesMenu)
        end)

        ::skip::
    end
end

function m.StartServiceZone()
    m:Thread(function()
        while true do
            Wait(250)

            local societies = getCharacterSocieties()

            if societies then
                for i = 1, #societies do
                    local society = societies[i]

                    if not society or not society.inService then
                        goto skip
                    end

                    local societyPlayerGrade = getSocietyPlayerGrade(society)
                    if not societyPlayerGrade then
                        goto skip
                    end

                    local serviceZone = societyPlayerGrade.serviceZone
                    if not serviceZone or serviceZone.distance <= 0 or #(CPlayer().Coords - serviceZone.coords) <= serviceZone.distance then
                        goto skip
                    end

                    society.inService = false

                    local playerCharacterId = CPlayer.GetCharacterIdentifier()

                    m:TriggerServerCallback('stopPlayerService', function(err)
                        if err then
                            GAME.Notification(type(err) == 'string' and err or i18n('generic_error'))
                            return
                        end

                        GAME.Notification(i18n('service_stopped_distance'))
                    end, society.id, playerCharacterId)

                    ::skip::
                end
            end
        end
    end)
end

function m.CacheSocietyMember(societyId, characterId, firstname, lastname, gradeId)
    local memberData = { characterId = characterId, fullName = firstname .. " " .. lastname, gradeId = gradeId, inService = false, prefix = '' }

    if currentSociety and currentSociety.id == societyId then
        if memberData.weeklySalesAmount == nil then
            memberData.weeklySalesAmount = 0
        end
        ui.vueUi:SendMessage({ action = "enterprise_addEmployee", employee = memberData })
    end

    local cachedSocietyMembers = cachedMembers[societyId]
    if cachedSocietyMembers then
        cachedMembers[societyId][#cachedSocietyMembers + 1] = memberData
    end
end

m.GetSocietyPlayerPermissions = getSocietyPlayerPermissions
m.GetSocietyGrades = getSocietyGrades

function m.OpenSocietyPickerMenu(multiple, chosenSocieties, restrictedType, fromMenu, onChosenSocieties, disablePlayerControls, skipParentOnClose, loadSocieties)
    local menu <const> = SEED.Classes.xMenu("society_picker", i18nU('societies'), multiple and i18n('choose_societies') or i18n('choose_society'), true, disablePlayerControls)
    menu:SetSearchable(true, i18n('search_a_society'))
    menu:AddButton(i18n('society_loading')):SetIcon('loader')

    local newChosenSocieties = {}

    local function onSocietiesLoaded(availabeSocieties)
        menu:Reset()

        if #availabeSocieties == 0 then
            menu:AddButton(i18n('no_society_found')):SetIcon('search-x')
            menu:Refresh()
            return
        end

        if restrictedType then
            table.sort(availabeSocieties, function(a, b)
                return a.name < b.name
            end)
        else
            table.sort(availabeSocieties, function(a, b)
                return a.type == b.type and a.name < b.name or a.type < b.type
            end)
        end

        if multiple then
            local chosenSocietiesById = {}

            if chosenSocieties then
                Utils.Table.ToSet(chosenSocieties, chosenSocietiesById)
            end

            menu:AddButton(i18n('confirm')):SetIcon('check'):on('buttonPress', function()
                menu:Show(false, skipParentOnClose)
            end)

            for i = 1, #availabeSocieties do
                local society = availabeSocieties[i]
                local _checked = not not chosenSocietiesById[society.id]

                if _checked then
                    newChosenSocieties[#newChosenSocieties + 1] = society.id
                end

                menu:AddCheckbox(restrictedType and society.name or ('%s: %s'):format(society.type, society.name), _checked):SetIcon('building-2'):on('checkboxChange', function(checked)
                    if checked then
                        newChosenSocieties[#newChosenSocieties + 1] = society.id
                    else
                        for j = 1, #newChosenSocieties do
                            if newChosenSocieties[j] == society.id then
                                table.remove(newChosenSocieties, j)
                                break
                            end
                        end
                    end
                end)
            end
        else
            for i = 1, #availabeSocieties do
                local society = availabeSocieties[i]

                menu:AddButton(restrictedType and society.name or ('%s: %s'):format(society.type, society.name)):SetIcon('building-2'):on('buttonPress', function()
                    newChosenSocieties[1] = society.id
                    menu:Show(false, skipParentOnClose)
                end)

                if society.id == chosenSocieties then
                    menu:SetIndex(i)
                end
            end
        end

        menu:Refresh()
    end

    if loadSocieties then
        loadSocieties(onSocietiesLoaded)
    else
        m:TriggerServerCallback('getPickableSocieties', onSocietiesLoaded, restrictedType)
    end

    menu:on("close", function(triggeredByPlayer, goingToMenu)
        onChosenSocieties(multiple and newChosenSocieties or newChosenSocieties[1], triggeredByPlayer)
    end)

    if fromMenu then
        fromMenu:SwitchTo(menu)
    else
        menu:Show(true)
    end
end
