--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local SCHEMA_NAME <const> = "realestate"

local m = iAm("jobsbuilder")
local s = m.Schema(SCHEMA_NAME)

local properties = Modules.Get("properties-gta5")
local targetSelection = Modules.Get('target-selection')
local eco = Modules.Get('economy')
local worldEditorMod = Modules.Get('world-editor')
local pauseMenu = Modules.Get("pausemenu")
local phone = Modules.Get('phone-gta5')

local PERM_GROUP_ID <const> = 'REALESTATE'
local PERMS <const> = E.SGPermissionsGroups.REALESTATE

local GARAGE_KEYS <const> = {
    shared = {
        builderMenuId = "job_realestate_shared_garage",
        addMenuId = "job_realestate_add_shared_garage",
        menu = 'shared_garage',
        desc = 'shared_garage_desc',
        add = 'add_shared_garage',
        move = 'move_shared_garage',
        moveDesc = 'move_shared_garage_desc',
        interiorSection = 'shared_garage_interior_section'
    },
    linked = {
        builderMenuId = "job_realestate_linked_garage",
        addMenuId = "job_realestate_add_linked_garage",
        menu = 'linked_garage',
        desc = 'linked_garage_desc',
        add = 'add_linked_garage',
        move = 'move_linked_garage',
        moveDesc = 'move_linked_garage_desc',
        interiorSection = 'linked_garage_interior_section'
    }
}

local propertyBuilder = {}

local previewCam = nil
local isPreviewFocused = false

local societyPropertiesCache = {}
local currentJob = nil
local lastPreviewInterior = nil
local lastActionProperty = nil

local oldProperty = nil

local isInteriorPreviewAllowed = false

local function hasAgencyPermission(permission)
    return m.HasPermission(currentJob, permission, PERM_GROUP_ID)
end

local function destroyPreviewCam()
    if not isPreviewFocused then
        return
    end

    isPreviewFocused = false

    SetPlayerControl(CPlayer().ID, true, 1 << 9)
    DisplayRadar(true)

    if previewCam and DoesCamExist(previewCam) then
        RenderScriptCams(false, false, 0)
        GAME.DestroyCam(previewCam)
    end
    previewCam = nil

    NewLoadSceneStop()
    ClearFocus()
    Wait(0)
end

local function invalidateInterior()
    if not isInteriorPreviewAllowed then
        return
    end

    m:EmitServer('closeInteriorPreview')
    isInteriorPreviewAllowed = false
end

local function tryInteriorPreview()
    if isInteriorPreviewAllowed ~= false then
        return
    end

    isInteriorPreviewAllowed = nil
    m:TriggerServerCallback("tryInteriorPreview", function(allowed)
        isInteriorPreviewAllowed = allowed
    end)
end

local function createPreviewCam(interior, shouldAbort)
    local previewCfg = interior.extra?.preview
    if not previewCfg then
        GAME.Notification(i18n('cannot_preview_interior'))
        return
    end

    if lastPreviewInterior then
        properties.UnloadPropertyInterior(lastPreviewInterior)
        lastPreviewInterior = nil
    end

    tryInteriorPreview()
    while isInteriorPreviewAllowed == nil do
        Wait(0)
    end

    if not isInteriorPreviewAllowed then
        GAME.Notification(i18n('cannot_preview_interior'))
        return
    end

    lastPreviewInterior = interior
    isPreviewFocused = true

    DisplayRadar(false)

    local previewCoords = previewCfg.coords

    NewLoadSceneStop()

    properties.LoadPropertyInterior(interior)

    local sceneFlags = rageE.NewLoadScene.REQUIRE_COLLISION | rageE.NewLoadScene.INTERIOR_AND_EXTERIOR
    if not NewLoadSceneStart(previewCoords.x, previewCoords.y, previewCoords.z, 0.0, 0.0, 0.0, 50.0, sceneFlags) then
        return
    end

    SetFocusPosAndVel(previewCoords.x, previewCoords.y, previewCoords.z, 0.0, 0.0, 0.0)
    SetPlayerControl(CPlayer().ID, false, 1 << 9)

    local interiorId = GetInteriorAtCoords(previewCoords.x, previewCoords.y, previewCoords.z)
    if interiorId ~= 0 then
        RefreshInterior(interiorId)
    end

    local started = GetGameTimer()
    while not IsNewLoadSceneLoaded() and (GetGameTimer() - started) < 5000 do
        if shouldAbort and shouldAbort() then
            return
        end

        Wait(0)
    end

    interiorId = GetInteriorAtCoords(previewCoords.x, previewCoords.y, previewCoords.z)
    while interiorId ~= 0 and not IsInteriorReady(interiorId) and (GetGameTimer() - started) < 5000 do
        if shouldAbort and shouldAbort() then
            return
        end

        Wait(0)
    end

    if lastPreviewInterior ~= interior then
        return
    end

    NewLoadSceneStop()

    if previewCam and DoesCamExist(previewCam) then
        GAME.DestroyCam(previewCam)
    end

    previewCam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(previewCam, previewCoords.x, previewCoords.y, previewCoords.z)
    if previewCfg.rot then
        local previewRot = previewCfg.rot
        SetCamRot(previewCam, previewRot.x, previewRot.y, previewRot.z, rageE.EulerRotOrder.YXZ)
    else
        SetCamRot(previewCam, 0.0, 0.0, previewCoords.w, rageE.EulerRotOrder.YXZ)
    end
    SetCamFov(previewCam, 80.0)
    RenderScriptCams(true, false, 0)
end

local function getInteriorCapacities(interiorCfg)
    local capacities = {}

    local stashWeight = interiorCfg.extra?.stashCapacity or properties:CFG().PropertyDefaultStashMaxWeight
    if stashWeight and interiorCfg.zones?[properties.PropertyZone.STASH] then
        capacities[#capacities + 1] = i18n('interior_capacity_stash', math.floor(stashWeight + 0.5))
    end

    if (interiorCfg.maxPlants or 0) > 0 then
        capacities[#capacities + 1] = i18n('interior_capacity_plants', math.floor(interiorCfg.maxPlants))
    end

    local maxVehicles = interiorCfg.extra?.maxVehicles
    if (maxVehicles or 0) > 0 then
        capacities[#capacities + 1] = i18n('interior_capacity_vehicles', math.floor(maxVehicles))
    end

    return #capacities > 0 and table.concat(capacities, '\n') or nil
end

local function createPropertyInteriorSelector(propertyType, builder, garageSectionKey)
    local interiorSelectorMenu <const> = SEED.Classes.xMenu("job_realestate_builder_interior", i18n('set_property_interior'), i18n('available_interiors'))
    interiorSelectorMenu:SetSearchable(true, i18n('realestate_search_interior'))

    if garageSectionKey then
        interiorSelectorMenu:AddSeparator(i18n(garageSectionKey))
    end

    local isFirstInteriorBtnDefined = false
    local isMenuOpen, isPreviewing, pendingPreview = false, false, nil

    local function clearPreview()
        destroyPreviewCam()

        if lastPreviewInterior then
            properties.UnloadPropertyInterior(lastPreviewInterior)
            lastPreviewInterior = nil
        end
    end

    local function queueInteriorPreview(interiorCfg)
        pendingPreview = interiorCfg

        if isPreviewing then
            return
        end

        isPreviewing = true

        m:Thread(function()
            while pendingPreview and isMenuOpen do
                local interior

                repeat
                    interior = pendingPreview
                    Wait(150)
                until interior == pendingPreview

                pendingPreview = nil

                if isMenuOpen then
                    GAME.LoadingPrompt(i18n('loading'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)

                    if not IsScreenFadedOut() then
                        DoScreenFadeOut(200)
                        Wait(200)
                    end

                    createPreviewCam(interior, function()
                        return pendingPreview ~= nil or not isMenuOpen
                    end)

                    GAME.LoadingPromptHide()
                end
            end

            isPreviewing = false

            if not isMenuOpen then
                clearPreview()
            end

            DoScreenFadeIn(100)
        end)
    end

    tryInteriorPreview()

    local interiorsManager = worldEditorMod.GetNodeManager('property-interiors')
    for _, interiorCfg in pairs(interiorsManager and interiorsManager:GetAllNodes() or {}) do
        if not Utils.Table.Has(interiorCfg.eligibleTypes, propertyType) then
            goto continue
        end

        local interiorBtn = interiorSelectorMenu:AddButton(interiorCfg.label, getInteriorCapacities(interiorCfg)):SetIcon("door-open")

        interiorBtn:SetRightText(eco.SLA(interiorCfg.price, eco.AT.MIXED, "cash", true))
        interiorBtn:on("buttonPress", function()
            builder.interiorId = interiorCfg.interiorId
            GAME.Notification(i18n('interior_set'))
        end)

        interiorBtn:on("hovered", function()
            queueInteriorPreview(interiorCfg)
        end)

        if not isFirstInteriorBtnDefined then
            isFirstInteriorBtnDefined = true
            interiorSelectorMenu:on("open", function()
                isMenuOpen = true
                FreezeEntityPosition(CPlayer().Ped, true)
                queueInteriorPreview(interiorCfg)
            end)
        end

        :: continue ::
    end

    interiorSelectorMenu:on("close", function()
        isMenuOpen = false
        interiorSelectorMenu:SetIndex(1)
        clearPreview()

        FreezeEntityPosition(CPlayer().Ped, false)
    end)

    return interiorSelectorMenu
end

local function createApartmentLinkingMenu()
    local apartmentLinkingMenu = SEED.Classes.xMenu("job_realestate_apartment_linking_menu", i18n('set_apartment_building'), i18n('buildings_list'))
    apartmentLinkingMenu:SetSearchable(true, i18n('search_property'))

    apartmentLinkingMenu:on('open', function()
        apartmentLinkingMenu:Reset()

        for i = 1, #societyPropertiesCache do
            local property = societyPropertiesCache[i]

            if property.type == properties.PropertyType.BUILDING and property.ownerId == currentJob.id then
                apartmentLinkingMenu:AddButton(property.extra.rpId or i):SetIcon('link'):on('buttonPress', function()
                    propertyBuilder.parentId = property.id
                    GAME.Notification(i18n('building_set'))
                end)
            end
        end

        apartmentLinkingMenu:Refresh()
    end)

    return apartmentLinkingMenu
end

local function setupGeneralPropertyParameters(propertyType, menu, builder, garageSectionKey)
    if Utils.Table.Has({
            properties.PropertyType.HOUSE,
            properties.PropertyType.FACILITY,
            properties.PropertyType.BUILDING,
            properties.PropertyType.GARAGE,
            properties.PropertyType.LAB
        }, propertyType) then
        menu:AddButton(i18n('set_property_pos'), i18n('property_pos_desc')):SetIcon('map-pin'):on("buttonPress", function()
            local player = CPlayer()
            local coords = player.Coords - vec3(0.0, 0.0, 1.0)
            builder.position = vec4(coords.x, coords.y, coords.z, player.Heading)
            GAME.Notification(i18n('position_set'))
        end)
    end

    if propertyType == properties.PropertyType.GARAGE then
        menu:AddButton(i18n('set_garage_out_coords'), i18n('garage_out_coords_desc')):SetIcon('car'):on("buttonPress", function()
            local player = CPlayer()
            local coords = player.Coords - vec3(0.0, 0.0, 1.0)
            builder.vehicleOutCoords = vec4(coords.x, coords.y, coords.z, player.Heading)
            GAME.Notification(i18n('position_set'))
        end)
    end

    if Utils.Table.Has({
            properties.PropertyType.HOUSE,
            properties.PropertyType.FACILITY,
            properties.PropertyType.APARTMENT,
            properties.PropertyType.GARAGE,
            properties.PropertyType.LAB
        }, propertyType) then
        menu:AddSubmenu(createPropertyInteriorSelector(propertyType, builder, garageSectionKey)):SetIcon('sofa')
    end
end

local function getGarageKeys(hostType)
    return hostType == properties.PropertyType.BUILDING and GARAGE_KEYS.shared or GARAGE_KEYS.linked
end

local function createGarageBuilderMenu(hostType, garageBuilder)
    local keys <const> = getGarageKeys(hostType)
    local garageMenu = SEED.Classes.xMenu(keys.builderMenuId, i18n(keys.menu), i18n(keys.desc))

    setupGeneralPropertyParameters(properties.PropertyType.GARAGE, garageMenu, garageBuilder, keys.interiorSection)

    return garageMenu
end

local function createAddGarageMenu(host)
    local keys <const> = getGarageKeys(host.type)
    local garageBuilder = {}
    local garageMenu = SEED.Classes.xMenu(keys.addMenuId, i18n(keys.add), i18n(keys.desc))

    setupGeneralPropertyParameters(properties.PropertyType.GARAGE, garageMenu, garageBuilder, keys.interiorSection)

    local confirmButton <const> = garageMenu:AddButton(i18n('add_shared_garage_confirm'), i18n(keys.desc)):SetIcon('check')

    garageMenu:on('beforeOpening', function()
        confirmButton:SetRightText(garageBuilder.interiorId and SEED.LocalizeCurrency(m.GetGaragePrice(garageBuilder.interiorId), 'cash', true) or '')
    end)

    confirmButton:on('buttonPress', function()
        if not garageBuilder.position or not garageBuilder.interiorId then
            GAME.Notification(i18n('shared_garage_incomplete'))
            return
        end

        m:EmitServer('realestate:addGarage', currentJob.id, host.id, garageBuilder)
        garageMenu:Show(false, true)
    end)

    return garageMenu
end

local function addGarageEntries(menu, host)
    local keys <const> = getGarageKeys(host.type)

    if host.extra.sharedGarageId or host.extra.garageId then
        menu:AddButton(i18n(keys.move), i18n(keys.moveDesc)):SetIcon('map-pin'):on('buttonPress', function()
            local player = CPlayer()
            local coords = player.Coords - vec3(0.0, 0.0, 1.0)

            m:EmitServer('realestate:moveGarage', currentJob.id, host.id, vec4(coords.x, coords.y, coords.z, player.Heading))
        end)

        return
    end

    menu:AddSubmenu(createAddGarageMenu(host)):SetIcon('car')
end

local function createPropertyTypeBuilder(propertyTypeLabel)
    local typeBuilderMenu = SEED.Classes.xMenu("job_realestate_actions_create", propertyTypeLabel, i18nU('customization'))
    local payMenu = SEED.Classes.xMenu("job_realestate_pay_creation", i18nU('payment'), i18n('property_payment'))

    setupGeneralPropertyParameters(propertyBuilder.type, typeBuilderMenu, propertyBuilder)

    if propertyBuilder.type == properties.PropertyType.APARTMENT then
        typeBuilderMenu:AddSubmenu(createApartmentLinkingMenu()):SetIcon('building'):SetDescription(i18n('apartment_linking_desc'))
    end

    if propertyBuilder.type == properties.PropertyType.BUILDING then
        local capacityInput = typeBuilderMenu:AddInput(i18n('building_capacity'), propertyBuilder.capacity and tostring(propertyBuilder.capacity) or nil, nil, i18n('building_capacity_desc')):SetIcon('users')
        capacityInput:on('inputChange', function(value)
            local capacity = tonumber(value)

            if not capacity or capacity < 0 or capacity > 9999 or capacity % 1 ~= 0 then
                capacityInput:SetValue(propertyBuilder.capacity and tostring(propertyBuilder.capacity) or nil)
                return
            end

            propertyBuilder.capacity = capacity
            GAME.Notification(i18n('building_capacity_set', capacity))
        end)
    end

    if properties.CanHaveGarage(propertyBuilder.type) then
        propertyBuilder.garage = {}
        typeBuilderMenu:AddSubmenu(createGarageBuilderMenu(propertyBuilder.type, propertyBuilder.garage)):SetIcon('car'):SetDescription(i18n(getGarageKeys(propertyBuilder.type).desc))
    else
        propertyBuilder.garage = nil
    end

    typeBuilderMenu:AddButton(i18n('start_construction'), i18n('build_property_desc')):SetIcon('hammer'):SetRightText("🔧"):on("buttonPress", function()
        payMenu:Reset()

        local payBtn = payMenu:AddButton(i18n('validate_property_building')):SetIcon('check')
        local price = m.GetPriceFromPropertyBuilder(propertyBuilder)
        payBtn:SetRightText(SEED.LocalizeCurrency(price, 'cash', true))

        payBtn:on('buttonPress', function()
            local garage = propertyBuilder.garage
            if garage and next(garage) ~= nil and (not garage.position or not garage.interiorId) then
                GAME.Notification(i18n('shared_garage_incomplete'))
                return
            end

            if propertyBuilder.type ~= properties.PropertyType.APARTMENT then
                if not propertyBuilder.position then
                    GAME.Notification(i18n('no_property_pos_set'))
                    return
                end
            else
                for i = 1, #societyPropertiesCache do
                    local property = societyPropertiesCache[i]

                    if property.id == propertyBuilder.parentId then
                        propertyBuilder.position = property.extra.coords
                        break
                    end
                end

                if not propertyBuilder.position then
                    GAME.Notification(i18n('apartment_building_not_found'))
                    return
                end
            end

            local streetHash = GAME.GetStreetNameAtCoord(propertyBuilder.position.xyz)
            local streetName = GAME.GetStreetNameFromHashKey(streetHash)

            if streetName == '' then
                GAME.Notification(i18n("realestate_cannot_create_here"))
                return
            end

            propertyBuilder.streetPrefix = streetName

            m:TriggerServerCallback("realestate:createProperty", function(errorLocale)
                if errorLocale then
                    GAME.Notification(i18n(errorLocale))
                    return
                end

                invalidateInterior()

                payMenu:Show(false, true)
                GAME.Notification(i18n('property_building_paid', SEED.LocalizeCurrency(price, 'cash', true)))
                PlaySoundFrontend(-1, "Apt_Style_Purchase", "DLC_APT_Apartment_SoundSet")
                table.wipe(propertyBuilder)
            end, propertyBuilder)
        end)

        typeBuilderMenu:SwitchTo(payMenu)
    end)

    return typeBuilderMenu
end

local function createPropertyBuilderMenu()
    local builderMenu <const> = SEED.Classes.xMenu("job_realestate_actions_create", i18n('property_builder'), i18n('set_property_type'))
    local propertiesTypes = {}

    builderMenu:on('close', function(triggeredByPlayer)
        if triggeredByPlayer then
            invalidateInterior()
        end
    end)

    for _, typeId in pairs(properties.PropertyType) do
        if typeId == properties.PropertyType.LAB and not CPlayer.HasPermission('manage_laboratories') then
            goto continue
        end

        propertiesTypes[#propertiesTypes + 1] = {
            typeId = typeId,
            label = properties.PropertyTypeLabels[typeId]
        }

        :: continue ::
    end

    table.sort(propertiesTypes, function(a, b)
        return a.label < b.label
    end)

    for i = 1, #propertiesTypes do
        local propertyType = propertiesTypes[i]

        builderMenu:AddButton(propertyType.label):SetIcon("house"):on("buttonPress", function()
            propertyBuilder.type = propertyType.typeId
            builderMenu:SwitchTo(createPropertyTypeBuilder(propertyType.label))
        end)

        :: skip ::
    end

    return builderMenu
end

local function findCachedGarage(garageId)
    for i = 1, #societyPropertiesCache do
        if societyPropertiesCache[i].id == garageId then
            return societyPropertiesCache[i]
        end
    end

    return nil
end

local function addHolderSheetRental(menu, property, startDate)
    menu:AddSeparator(i18n('holder_sheet_section_rental'))

    if startDate then
        menu:AddButton(i18n('holder_sheet_rental_start')):SetIcon('calendar-check'):SetRightText(startDate)
    end

    local endDescription = nil
    if not property.expired then
        endDescription = i18n('holder_sheet_days_left', math.max(0, property.expirationDaysRemaining or 0))
    end

    menu:AddButton(i18n('holder_sheet_rental_end'), endDescription):SetIcon('calendar-clock'):SetRightText(property.readableExpirationDate)

    local rentPerDay = SEED.LocalizeCurrency(m.GetPropertyRentalPricePerDays(property), 'cash', true)
    menu:AddButton(i18n('holder_sheet_rent')):SetIcon('wallet'):SetRightText(i18n('holder_sheet_rent_value', rentPerDay))

    local payments = i18n('holder_sheet_payments_ok')
    if property.expired then
        payments = i18n('holder_sheet_payments_late', math.max(1, math.abs(property.expirationDaysRemaining or 0)))
    end

    menu:AddButton(i18n('holder_sheet_payments')):SetIcon(property.expired and 'triangle-alert' or 'badge-check'):SetRightText(payments)
end

local function addHolderSheetPhone(menu, number)
    if not number or not phone then
        menu:AddButton(i18n('phone')):SetIcon('phone'):SetRightText(i18n('holder_sheet_phone_unknown'))
        return
    end

    menu:AddButton(i18n('phone'), i18n('holder_sheet_phone_call')):SetIcon('phone'):SetRightText(phone.FormatNumber(number)):on('buttonPress', function()
        if not phone.CreateCall({ number = number }) then
            GAME.Notification(i18n('holder_sheet_phone_missing'))
            return
        end

        menu:Show(false, true)
    end)
end

local function fillHolderSheetMenu(menu, property, holderName, isSociety, sheet)
    menu:Reset()

    if not holderName then
        menu:AddButton(i18n('property_not_holded')):SetIcon('user-x')
        menu:Refresh()
        return
    end

    local isRental = property.readableExpirationDate ~= nil

    local holderLabel = 'holder_sheet_owner'
    if isSociety then
        holderLabel = 'holder_sheet_society'
    elseif isRental then
        holderLabel = 'holder_sheet_tenant'
    end

    menu:AddSeparator(i18n('holder_sheet_section_holder'))
    menu:AddButton(i18n(holderLabel)):SetIcon(isSociety and 'building-2' or 'user'):SetRightText(holderName)

    if not sheet then
        menu:AddButton(i18n('holder_sheet_restricted')):SetIcon('lock')
        menu:Refresh()
        return
    end

    if not isSociety then
        addHolderSheetPhone(menu, sheet.phone)
    end

    if isRental then
        addHolderSheetRental(menu, property, sheet.startDate)
    end

    local interiorCfg = properties.GetInteriorCfg(property.extra.interiorId)
    if interiorCfg then
        menu:AddSeparator(i18n('holder_sheet_section_property'))
        menu:AddButton(i18n('holder_sheet_interior')):SetIcon('house'):SetRightText(interiorCfg.label)
    end

    local garageCfg = properties.GetInteriorCfg(property.extra.garageInteriorId)
    if garageCfg then
        menu:AddButton(i18n('garage')):SetIcon('car'):SetRightText(garageCfg.label)
    end

    menu:Refresh()
end

local function createHolderSheetMenu(property)
    local menu = SEED.Classes.xMenu("job_realestate_holder_sheet", i18n('holder_sheet'), i18n('holder_sheet_desc'))
    local requestId = 0

    menu:on('open', function()
        requestId = requestId + 1
        local openedRequestId = requestId

        menu:Reset()
        menu:AddButton(i18n('loading')):SetIcon('loader')
        menu:Refresh()

        m:EmitServerCb('realestate:getPropertyHolder', function(holderName, isSociety, sheet)
            if openedRequestId ~= requestId then
                return
            end

            fillHolderSheetMenu(menu, property, holderName, isSociety, sheet)
        end, currentJob.id, property.id)
    end)

    return menu
end

local function isDemolitionBlocked(property)
    local propertyType = properties.PropertyType

    if property.type == propertyType.APARTMENT then
        return property.hasHolder
    end

    if property.type == propertyType.BUILDING then
        for i = 1, #societyPropertiesCache do
            local apartment = societyPropertiesCache[i]

            if apartment.extra.parentId == property.id and apartment.hasHolder then
                return true
            end
        end
    end

    return false
end

local function getRentalDueDateDescription(property)
    if not property.readableExpirationDate then
        return nil
    end

    return i18n('property_rental_next_due_date', property.readableExpirationDate)
end

local function getHolderDescription(property)
    if not property.holderName then
        return nil
    end

    local holderLabel = property.readableExpirationDate and 'holder_sheet_tenant' or 'holder_sheet_owner'
    return ('%s : %s'):format(i18n(holderLabel), property.holderName)
end

local createJobPropertyActionMenu = nil
local listApartmentInBuilding = nil
local propertyActionMenu = nil
local propertyActionAssignMenu = nil
local propertyCreateProofOfSaleMenu = nil

local function refreshPropertyActionMenu()
    propertyActionMenu:Reset()

    local lastPropType = lastActionProperty.type
    local ePropType = properties.PropertyType

    if lastPropType == ePropType.BUILDING then
        goto skip
    end

    if hasAgencyPermission(PERMS.SELL_PROPERTY) then
        propertyActionMenu:AddSubmenu(propertyCreateProofOfSaleMenu()):SetIcon('file-text')
    end

    if hasAgencyPermission(PERMS.SELL_PROPERTY) and not lastActionProperty.hasHolder then
        propertyActionMenu:AddButton(i18nU('assign')):SetIcon('user-plus'):on('buttonPress', function()
            propertyActionMenu:Show(false, true)

            targetSelection.StartSelection(DEV, false, function(selectedPlayer, selectedPlayerServerId)
                m:TriggerServerCallback('realestate:getPlayerNameAndSocieties', function(fullName, jobs)
                    propertyActionAssignMenu:Reset()

                    propertyActionAssignMenu:AddButton(i18nU('selected_client')):SetIcon('user'):SetRightText(fullName)

                    local societiesLabel = { i18nU('none_f') }
                    local societiesId = {}

                    for i = 1, #jobs do
                        local job = jobs[i]

                        societiesLabel[i + 1] = job.name
                        societiesId[i] = job.id
                    end

                    local selectedSocietyBtn = propertyActionAssignMenu:AddList(i18nU('sell_to_society'), societiesLabel, i18n('choose_society')):SetIcon('building-2')

                    propertyActionAssignMenu:SetActionButton({ label = i18n('confirm_sale') }):on('buttonPress', function()
                        local selectedSocietyBtnIndex = selectedSocietyBtn:GetListIndex()
                        local selectedSocietyId = selectedSocietyBtnIndex ~= 1 and societiesId[selectedSocietyBtnIndex - 1] or nil

                        propertyActionAssignMenu:Show(false, true)
                        m:EmitServer('realestate:assignProperty', currentJob.id, lastActionProperty.id, selectedPlayerServerId, selectedSocietyId)
                        propertyActionMenu:Show(true)
                    end)

                    propertyActionAssignMenu:Show(true)
                end, selectedPlayerServerId)
            end, function()
                propertyActionMenu:Show(true)
            end, i18n('select_player_to_assign_property'))
        end)
    end

    if hasAgencyPermission(PERMS.MANAGE_RENTAL) then
        if not lastActionProperty.readableExpirationDate then
            local pricePerDay = m.GetPropertyRentalPricePerDays(lastActionProperty)
            propertyActionMenu:AddButton(i18n('set_property_as_rental'), i18n('set_property_as_rental_desc', SEED.LocalizeCurrency(pricePerDay, 'cash', true))):SetIcon('key'):on('buttonPress', function()
                m:EmitServer('realestate:setAsRentalProperty', currentJob.id, lastActionProperty.id)
            end)
        else
            propertyActionMenu:AddButton(i18n('add_property_rental_days'), i18n('property_rental_next_due_date', lastActionProperty.readableExpirationDate)):SetIcon('calendar-plus'):on('buttonPress', function()
                local inputBox = SEED.Classes.InputBox(('%s :'):format(i18n('days_count')), { type = 'number', minCharacters = 1, maxCharacters = 3 })

                inputBox:on('confirmed', function(result)
                    local propertiesCfg = properties:CFG()

                    if not result or result < propertiesCfg.RentalMinDays then
                        GAME.Notification(i18n('rental_cannot_add_less_than_days', propertiesCfg.RentalMinDays))
                        return
                    end

                    local maxDays = propertiesCfg.RentalMaxDays - lastActionProperty.expirationDaysRemaining
                    if result > maxDays then
                        GAME.Notification(i18n('rental_cannot_add_more_than_days', maxDays))
                        return
                    end

                    m:EmitServer('realestate:addDaysPropertyRental', currentJob.id, lastActionProperty.id, result)
                    inputBox:Close()
                end)
            end)

            propertyActionMenu:AddButton(i18n('stop_property_rental'), i18n('property_rental_next_due_date', lastActionProperty.readableExpirationDate)):SetIcon('calendar-x'):on('buttonPress', function()
                m:EmitServer('realestate:stopPropertyRental', currentJob.id, lastActionProperty.id)
            end)
        end
    end

    if lastActionProperty.hasHolder then
        propertyActionMenu:AddSubmenu(createHolderSheetMenu(lastActionProperty)):SetIcon('book-user')

        if hasAgencyPermission(PERMS.KICK_HOLDER) then
            propertyActionMenu:AddButton(i18n('fire_holder')):SetIcon('user-x'):on('buttonPress', function()
                m:EmitServer('realestate:fireHolder', currentJob.id, lastActionProperty.id)
            end)
        end
    end

    :: skip ::

    if lastPropType == ePropType.BUILDING then
        propertyActionMenu:AddSubmenu(listApartmentInBuilding()):SetIcon('building-2')

        if hasAgencyPermission(PERMS.BUILD_PROPERTY) then
            local currentCapacity = lastActionProperty.extra.capacity and tostring(lastActionProperty.extra.capacity) or nil
            local capacityInput = propertyActionMenu:AddInput(i18n('building_capacity'), currentCapacity, nil, i18n('building_capacity_desc')):SetIcon('users')

            capacityInput:on('inputChange', function(value)
                local capacity = tonumber(value)

                if not capacity or capacity < 0 or capacity > 9999 or capacity % 1 ~= 0 then
                    capacityInput:SetValue(currentCapacity)
                    return
                end

                m:EmitServer('realestate:setBuildingCapacity', currentJob.id, lastActionProperty.id, math.floor(capacity))
            end)

            addGarageEntries(propertyActionMenu, lastActionProperty)
        end
    end

    if lastPropType == ePropType.APARTMENT and hasAgencyPermission(PERMS.BUILD_PROPERTY) then
        local apartmentNumber = m.GetApartmentNumber(lastActionProperty)
        local currentNumber = apartmentNumber and tostring(apartmentNumber) or nil
        local numberInput = propertyActionMenu:AddInput(i18n('apartment_number'), currentNumber, nil, i18n('apartment_number_desc')):SetIcon('hash')

        numberInput:on('inputChange', function(value)
            local number = tonumber(value)

            if not number or number < 1 or number > 9999 or number % 1 ~= 0 then
                numberInput:SetValue(currentNumber)
                return
            end

            local requestedNumber = math.floor(number)

            m:EmitServerCb('realestate:setApartmentNumber', function(accepted)
                if not accepted then
                    numberInput:SetValue(currentNumber)
                    return
                end

                currentNumber = tostring(requestedNumber)
            end, currentJob.id, lastActionProperty.id, requestedNumber)
        end)
    end

    if properties.CanHaveLinkedGarage(lastPropType) and hasAgencyPermission(PERMS.BUILD_PROPERTY) then
        addGarageEntries(propertyActionMenu, lastActionProperty)
    end

    propertyActionMenu:AddButton(i18n('gps_waypoint')):SetIcon('navigation'):on('buttonPress', function()
        local waypointCoords = lastActionProperty.extra.coords
        SetNewWaypoint(waypointCoords.x, waypointCoords.y)
        GAME.Notification(i18n('property_gps_waypoint_set'))
    end)

    if CPlayer.HasPermission('manage_properties') then
        local function moveStaffProperty(propertyId, successMessage)
            local inputBox = SEED.Classes.InputBox(i18n('staff_move_confirm'), { type = 'text', minCharacters = 1, maxCharacters = 16 })

            inputBox:on('confirmed', function(result)
                inputBox:Close()
                if not result or result:lower() ~= 'deplacer' then
                    GAME.Notification(i18n('staff_move_cancelled'))
                    return
                end

                local player = CPlayer()
                local coords = player.Coords - vec3(0.0, 0.0, 1.0)
                local newPos = vec4(coords.x, coords.y, coords.z, player.Heading)

                local streetHash = GAME.GetStreetNameAtCoord(newPos.xyz)
                local streetName = GAME.GetStreetNameFromHashKey(streetHash)
                if streetName == '' then
                    GAME.Notification(i18n('generic_error'))
                    return
                end

                m:EmitServerCb('realestate:staffMoveProperty', function(moveErrorCode)
                    if moveErrorCode then
                        GAME.Notification(i18n('generic_error'))
                        return
                    end

                    GAME.Notification(i18n(successMessage))
                end, propertyId, newPos, streetName)
            end)
        end

        if lastActionProperty.type ~= properties.PropertyType.APARTMENT then
            propertyActionMenu:AddButton(i18n('staff_move_property'), i18n('staff_move_property_desc')):SetIcon('move'):on('buttonPress', function()
                moveStaffProperty(lastActionProperty.id, 'property_moved')
            end)
        end

        local attachedGarage = findCachedGarage(lastActionProperty.extra.garageId or lastActionProperty.extra.sharedGarageId)
        if attachedGarage then
            propertyActionMenu:AddButton(i18n('staff_move_linked_garage'), i18n('staff_move_linked_garage_desc')):SetIcon('move'):SetRightText(attachedGarage.extra.rpId):on('buttonPress', function()
                moveStaffProperty(attachedGarage.id, 'garage_moved')
            end)
        end
    end

    if lastActionProperty.state == properties.PropertyState.UNDER_CONSTRUCTION then
    elseif not hasAgencyPermission(PERMS.DESTROY_PROPERTY) then
    elseif lastActionProperty.state ~= properties.PropertyState.BEING_DESTROYED then
        if not isDemolitionBlocked(lastActionProperty) then
            propertyActionMenu:AddButton(i18n('order_demolition')):SetIcon('trash-2'):on('buttonPress', function()
                m:EmitServer('realestate:deleteProperty', currentJob.id, lastActionProperty.id)
            end)
        end
    else
        propertyActionMenu:AddButton(i18n('cancel_demolition')):SetIcon('rotate-ccw'):on('buttonPress', function()
            m:EmitServer('realestate:restoreProperty', currentJob.id, lastActionProperty.id)
        end)
    end

    propertyActionMenu:Refresh()
end

createJobPropertyActionMenu = function()
    propertyActionMenu = SEED.Classes.xMenu("job_realestate_property_action", i18nU('property'), i18n('available_actions'))
    propertyActionAssignMenu = SEED.Classes.xMenu("job_realestate_property_action_assign", i18nU('property'), i18n('available_actions'))

    propertyActionMenu:on('open', function()
        refreshPropertyActionMenu()
    end)

    return propertyActionMenu
end

propertyCreateProofOfSaleMenu = function()
    local createProofOfSaleMenu = SEED.Classes.xMenu("job_realestate_create_proof_of_sale", i18n('create_proof_of_sale'), i18n('buyer_infos'))

    local buyerFirstName = nil
    local buyerLastName = nil

    local firstNameInput = createProofOfSaleMenu:AddInput(i18nU('firstname')):SetIcon('user'):SetMaxLength(32):SetMinLength(1)
    firstNameInput:on('inputChange', function(value)
        buyerFirstName = value
    end)

    local lastNameInput = createProofOfSaleMenu:AddInput(i18nU('lastname')):SetIcon('user'):SetMaxLength(32):SetMinLength(1)
    lastNameInput:on('inputChange', function(value)
        buyerLastName = value
    end)

    createProofOfSaleMenu:SetActionButton({ label = i18n('create_doc') }):on("buttonPress", function()
        if not buyerFirstName or not buyerLastName then
            return
        end

        m:EmitServer('realestate:createDocumentProperty', currentJob.id, lastActionProperty.id, buyerFirstName, buyerLastName)
        createProofOfSaleMenu:SwitchTo(propertyActionMenu)
    end)

    return createProofOfSaleMenu
end

listApartmentInBuilding = function()
    local apartmentListMenu = SEED.Classes.xMenu("job_realestate_apartment_list", i18n('apartments_list'), i18nU('apartments'))
    apartmentListMenu:SetSearchable(true, i18n('search_property'))
    local tempProperty = lastActionProperty

    apartmentListMenu:on("open", function()
        if oldProperty then
            lastActionProperty = tempProperty
            oldProperty = nil
        end
        apartmentListMenu:Reset()
        for i = 1, #societyPropertiesCache do
            local property = societyPropertiesCache[i]
            if property.extra.parentId ~= lastActionProperty.id then
                goto continue
            end

            local apartmentDescription = getHolderDescription(property)
            local dueDateDescription = getRentalDueDateDescription(property)
            if apartmentDescription and dueDateDescription then
                apartmentDescription = ('%s\n%s'):format(apartmentDescription, dueDateDescription)
            end

            local apartmentBtn = apartmentListMenu:AddButton(property.extra.rpId or tostring(i), apartmentDescription or dueDateDescription):SetIcon('building')

            if not property.hasHolder then
                apartmentBtn:SetRightText(i18nU('vacant'))
            end

            apartmentBtn:on('buttonPress', function()
                lastActionProperty = property
                apartmentListMenu:SwitchTo(createJobPropertyActionMenu())
                oldProperty = tempProperty
            end)

            :: continue ::
        end
        apartmentListMenu:Refresh()
    end)

    return apartmentListMenu
end

local agencyFilters = nil

local function isMapProperty(property)
    return property.type ~= properties.PropertyType.APARTMENT and property.ownerId == currentJob.id and not property.extra?.canBeAttacked
end

local function isAttachedGarage(property)
    return property.extra?.buildingId ~= nil or property.extra?.hostId ~= nil
end

local function isAgencyProperty(property)
    return isMapProperty(property) and not isAttachedGarage(property)
end

local function getPropertyMapStatus(property)
    if not property.hasHolder then
        return "vacant"
    end

    if not property.readableExpirationDate then
        return "owned"
    end

    return property.expired and "late" or "rented"
end

local function getPropertyMapActions(property)
    local actions = {}
    local extendDays = nil

    local isRental = property.readableExpirationDate ~= nil

    if property.type ~= properties.PropertyType.BUILDING then
        if hasAgencyPermission(PERMS.MANAGE_RENTAL) then
            if not isRental then
                actions[#actions + 1] = "rent"
            else
                local propertiesCfg = properties:CFG()
                local maxDays = propertiesCfg.RentalMaxDays - property.expirationDaysRemaining

                if maxDays >= propertiesCfg.RentalMinDays then
                    actions[#actions + 1] = "extend"
                    extendDays = { min = propertiesCfg.RentalMinDays, max = maxDays }
                end

                actions[#actions + 1] = "stopRent"
            end
        end

        if property.hasHolder and hasAgencyPermission(PERMS.KICK_HOLDER) then
            actions[#actions + 1] = "evict"
        end
    end

    local state = property.state
    local ePropState = properties.PropertyState

    if state ~= ePropState.UNDER_CONSTRUCTION and hasAgencyPermission(PERMS.DESTROY_PROPERTY) then
        if state == ePropState.BEING_DESTROYED then
            actions[#actions + 1] = "restore"
        elseif not isDemolitionBlocked(property) then
            actions[#actions + 1] = "demolish"
        end
    end

    return actions, extendDays
end

local function findCachedProperty(propertyId)
    for i = 1, #societyPropertiesCache do
        local property = societyPropertiesCache[i]

        if property.id == propertyId then
            return property
        end
    end
end

local function getMapProperty(property)
    local coords = property.extra.coords
    local attachedGarage = isAttachedGarage(property)
    local hostId = property.extra.hostId
    local source = hostId and findCachedProperty(hostId) or property
    local isRental = source.readableExpirationDate ~= nil
    local interiorCfg = properties.GetInteriorCfg(property.extra.interiorId)
    local actions = {}
    local extendDays = nil
    local linkedGarage = nil

    if not attachedGarage then
        actions, extendDays = getPropertyMapActions(property)
        linkedGarage = property.extra.garageId ~= nil or property.extra.sharedGarageId ~= nil
    end

    return {
        id = property.id,
        x = coords.x,
        y = coords.y,
        z = coords.z,
        name = property.extra.rpId or tostring(property.id),
        typeLabel = properties.PropertyTypeLabels[property.type],
        sprite = properties.PropertyTypeBlips[property.type],
        status = getPropertyMapStatus(source),
        address = GAME.GetStreetLabelAtCoord(coords),
        dueDate = source.readableExpirationDate,
        daysLeft = isRental and source.expirationDaysRemaining or nil,
        maxDays = isRental and properties:CFG().RentalMaxDays or nil,
        interior = interiorCfg and interiorCfg.label or nil,
        value = not attachedGarage and SEED.LocalizeCurrency(m.GetPropertyPrice(property), "cash", true) or nil,
        rentPerDay = not attachedGarage and SEED.LocalizeCurrency(m.GetPropertyRentalPricePerDays(property), "cash", true) or nil,
        linkedGarage = linkedGarage,
        demolition = source.state == properties.PropertyState.BEING_DESTROYED,
        building = source.state == properties.PropertyState.UNDER_CONSTRUCTION,
        actions = actions,
        extendDays = extendDays
    }
end

local PROPERTIES_MAP_MODE <const> = "properties"

local PROPERTY_ACTION_EVENTS <const> = {
    rent = "realestate:setAsRentalProperty",
    extend = "realestate:addDaysPropertyRental",
    stopRent = "realestate:stopPropertyRental",
    evict = "realestate:fireHolder",
    demolish = "realestate:deleteProperty",
    restore = "realestate:restoreProperty"
}

local function openJobActionsMenu(job, menu)
    propertyBuilder = {
        societyId = job.id
    }

    currentJob = job

    local jobActionsMenu = menu or SEED.Classes.xMenu("job_realestate_actions", i18n('layouts.words.real_estate_agency'), i18n('available_actions'))

    local allPropertiesMenu = SEED.Classes.xMenu("job_realestate_properties", i18n('properties_list'), i18nU('properties'))
    propertyActionMenu = createJobPropertyActionMenu()
    local index = 1

    agencyFilters = agencyFilters or properties.CreatePropertyFilters(true, properties.PropertyType.APARTMENT, i18n('search_property_holder'))

    local function refreshAllPropertiesMenu(keepIndex)
        allPropertiesMenu:Reset(keepIndex)

        agencyFilters:AddItems(allPropertiesMenu, function()
            index = 1
            refreshAllPropertiesMenu(true)
        end)

        allPropertiesMenu:AddSeparator()

        local filteredProperties = agencyFilters:Apply(societyPropertiesCache, isAgencyProperty)
        local filteredPropertiesLen = #filteredProperties
        local nbPageTotal = math.ceil(filteredPropertiesLen / 50)

        local slidePagination = allPropertiesMenu:AddNumeralList(i18nU('page'), 1, nbPageTotal == 0 and 1 or nbPageTotal, "", index):SetIcon('book-open')
        slidePagination:on('listChange', function(newIndex, text)
            index = newIndex
            refreshAllPropertiesMenu(true)
            allPropertiesMenu:Refresh()
        end)

        allPropertiesMenu:AddSeparator()

        for i = ((index - 1) * 50 + 1), index * 50 do
            local property = filteredProperties[i]
            if not property then
                goto continue
            end

            local propertyTypeLabel = properties.PropertyTypeLabels[property.type]
            local propertyTypeLabelFirstChar = propertyTypeLabel:sub(1, 1):upper()
            local propertyBtnLabel = ('[%s] %s'):format(propertyTypeLabelFirstChar, property.extra.rpId or tostring(i))

            local propertyBtnDescription = ('Type : %s'):format(propertyTypeLabel)
            local holderDescription = getHolderDescription(property)
            if holderDescription then
                propertyBtnDescription = ('%s\n%s'):format(propertyBtnDescription, holderDescription)
            end

            if property.readableExpirationDate then
                propertyBtnDescription = ('%s\n%s'):format(propertyBtnDescription, i18n('property_rental_next_due_date', property.readableExpirationDate))
            end

            local propertyBtn = allPropertiesMenu:AddButton(propertyBtnLabel, propertyBtnDescription):SetIcon('house')

            if property.type == properties.PropertyType.BUILDING then
                local apartmentCount, vacantCount = 0, 0

                for j = 1, #societyPropertiesCache do
                    local apartment = societyPropertiesCache[j]

                    if apartment.extra.parentId == property.id then
                        apartmentCount += 1

                        if not apartment.hasHolder then
                            vacantCount += 1
                        end
                    end
                end

                propertyBtn:SetRightText(i18n('realestate_building_vacant', vacantCount, apartmentCount))
            else
                propertyBtn:SetRightText(agencyFilters:GetRightText(property))
            end

            propertyBtn:on('buttonPress', function()
                lastActionProperty = property
                allPropertiesMenu:SwitchTo(propertyActionMenu)
            end)

            :: continue ::
        end

        allPropertiesMenu:Refresh()
    end

    allPropertiesMenu:on('open', refreshAllPropertiesMenu)

    if hasAgencyPermission(PERMS.BUILD_PROPERTY) then
        jobActionsMenu:AddSubmenu(createPropertyBuilderMenu()):SetIcon('house-plus')
    end

    jobActionsMenu:AddButton(i18n('see_agency_properties')):SetIcon('list'):SetRightText('➤'):on('buttonPress', function()
        jobActionsMenu:SwitchTo(allPropertiesMenu)
    end)

    jobActionsMenu:AddButton(i18n("properties_map"), i18n("properties_map_desc")):SetIcon("map"):on("buttonPress", function()
        local mapProperties = {}

        for i = 1, #societyPropertiesCache do
            local property = societyPropertiesCache[i]

            if isMapProperty(property) and property.extra.coords then
                mapProperties[#mapProperties + 1] = getMapProperty(property)
            end
        end

        local function onRequest(action, data, reply)
            local propertyId = data.id
            local property = type(propertyId) == "string" and findCachedProperty(propertyId)

            if not property or not isMapProperty(property) then
                reply({})
                return
            end

            if action == "details" then
                if not property.hasHolder then
                    reply({})
                    return
                end

                m:EmitServerCb("realestate:getPropertyHolder", function(holder, isSociety)
                    reply({ holder = holder, holderSociety = isSociety })
                end, currentJob.id, propertyId)

                return
            end

            reply({})

            local event <const> = PROPERTY_ACTION_EVENTS[action]

            if not event or isAttachedGarage(property) then
                return
            end

            if action ~= "extend" then
                m:EmitServer(event, currentJob.id, propertyId)

                return
            end

            local _, extendDays = getPropertyMapActions(property)
            local days = tonumber(data.days)

            if extendDays and days and days >= extendDays.min and days <= extendDays.max then
                m:EmitServer(event, currentJob.id, propertyId, math.floor(days))
            end
        end

        jobActionsMenu:Show(false, true)

        pauseMenu.OpenMapMode(PROPERTIES_MAP_MODE, { properties = mapProperties }, {
            onClose = function()
                jobActionsMenu:Show(true)
            end,
            onRequest = onRequest
        })
    end)

    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def("OpenJobActionsMenu", openJobActionsMenu)

m:OnNet('realestate:refreshPropertiesCache', function(_propertiesCache)
    societyPropertiesCache = _propertiesCache
end)

local function sendMapProperty(property)
    if currentJob and isMapProperty(property) and property.extra.coords then
        pauseMenu.SendMapMode(PROPERTIES_MAP_MODE, "update", {
            property = getMapProperty(property)
        })
    end
end

local function storeCachedProperty(property)
    for i = 1, #societyPropertiesCache do
        if societyPropertiesCache[i].id == property.id then
            societyPropertiesCache[i] = property

            if lastActionProperty and lastActionProperty.id == property.id then
                lastActionProperty = property
                refreshPropertyActionMenu()
            end

            return
        end
    end

    societyPropertiesCache[#societyPropertiesCache + 1] = property
end

m:OnNet('realestate:cacheProperty', function(property)
    storeCachedProperty(property)
    sendMapProperty(property)

    local linkedGarage = property.extra.garageId and findCachedProperty(property.extra.garageId)
    if linkedGarage then
        sendMapProperty(linkedGarage)
    end
end)

m:OnNet('realestate:uncacheProperty', function(propertyId)
    pauseMenu.SendMapMode(PROPERTIES_MAP_MODE, "remove", {
        id = propertyId
    })

    for i = 1, #societyPropertiesCache do
        if societyPropertiesCache[i].id == propertyId then
            table.remove(societyPropertiesCache, i)
            break
        end
    end
end)

m.CreatePropertyInteriorPreviewCam = createPreviewCam

function m.DestroyPropertyInteriorPreviewCam()
    destroyPreviewCam()

    if lastPreviewInterior then
        properties.UnloadPropertyInterior(lastPreviewInterior)
        lastPreviewInterior = nil
    end

    invalidateInterior()
end

m.GetCurrentJobId = function() return currentJob and currentJob.id or nil end
