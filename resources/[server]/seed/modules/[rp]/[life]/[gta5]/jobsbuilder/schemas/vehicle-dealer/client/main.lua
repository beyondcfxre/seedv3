--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('vehicle-dealer')
local CFG = s:Get('cfg')

local targetSelection = Modules.Get('target-selection')
local vehicleMod = Modules.Get('vehicle')
local eco = Modules.Get('economy')
local entityStreamer = Modules.Get('entity-streamer')
local target = Modules.Get('target')

local dealerMenu = nil
local vehiclesMenu = nil
local publicCatalogMenu = nil
local confirmPurchaseMenu = nil
local askForSaleMenu = nil

local lastJob = nil
local previewVehicles = {}
local currentPreviewVehicle = nil
local publicCatalogsZones = {}
local cachedPreviewColors = {}

local FIX_TARGET_LABEL <const> = i18n('vehicle_dealer_fix_vehicle')
local UNFIX_TARGET_LABEL <const> = i18n('vehicle_dealer_unfix_vehicle')

local COLORS_LABELS <const> = { i18n('vehicle_dealer_black_metal'), i18n('vehicle_dealer_gray_metal'), i18n('vehicle_dealer_white_metal') }
local COLORS_PER_INDEXES = { 0, 4, 111 }

local function setCatalogControls(locked)
    SetPlayerControl(CPlayer().ID, not locked, (1 << 8) + (1 << 9))
end

local function isCatalogMenu(menu)
    return menu ~= nil and (menu == publicCatalogMenu or menu == vehiclesMenu or menu == confirmPurchaseMenu)
end

local function releaseCatalogControls(nextMenu)
    if isCatalogMenu(nextMenu) then
        return
    end

    setCatalogControls(false)
end

local function openConfirmPurchaseMenu(cb, displayName, price)
    confirmPurchaseMenu:Reset()

    confirmPurchaseMenu:AddButton(i18n('confirm'), i18n('confirm_vehicle_purchase', displayName, SEED.LocalizeCurrency(price, 'cash', true))):SetIcon('check'):on("buttonPress", function()
        cb()
        confirmPurchaseMenu:Show(false)
    end)

    confirmPurchaseMenu:AddButton(i18n('cancel'), i18n('cancel_the_order')):SetIcon('x'):on("buttonPress", function()
        confirmPurchaseMenu:Show(false)
    end)

    vehiclesMenu:SwitchTo(confirmPurchaseMenu)
end

local function deletePreviewVehicles()
    for i = 1, #previewVehicles do
        GAME.DeleteEntity(previewVehicles[i])
    end

    table.wipe(previewVehicles)
end

local function setupVehicleScaleform(vehicle, vehicleModelHash)
    local scaleformHandle = RequestScaleformMovie('mp_car_stats_01')

    while not HasScaleformMovieLoaded(scaleformHandle) do
        Wait(100)
    end

    BeginScaleformMovieMethod(scaleformHandle, 'SET_VEHICLE_INFOR_AND_STATS')
    ScaleformMovieMethodAddParamPlayerNameString(i18n('showcase_vehicle'))

    local vehName = SEED.GetDisplayNameFromVehicleModel(vehicleModelHash, true) or i18nU('unknown')
    local vehMake = SEED.GetMakeNameFromVehicleModel(vehicleModelHash, true, true)

    local fullName = nil

    if vehMake and vehMake ~= 'NULL' then
        fullName = ('%s (%s)'):format(vehName, vehMake)
    else
        fullName = vehName
    end

    ScaleformMovieMethodAddParamPlayerNameString(fullName)

    ScaleformMovieMethodAddParamPlayerNameString(SEED.GetVehicleModelBrandTextureDict(vehicleModelHash))
    ScaleformMovieMethodAddParamPlayerNameString(SEED.GetVehicleModelBrandTextureName(vehicleModelHash))

    ScaleformMovieMethodAddParamPlayerNameString(i18nU('speed'))
    ScaleformMovieMethodAddParamPlayerNameString(i18nU('acceleration'))
    ScaleformMovieMethodAddParamPlayerNameString(i18nU('braking'))
    ScaleformMovieMethodAddParamPlayerNameString(i18nU('traction'))

    local stats = vehicleMod.GetVehicleStats(vehicle)
    ScaleformMovieMethodAddParamInt(stats and math.floor(stats.topSpeed) or 0)
    ScaleformMovieMethodAddParamInt(stats and math.floor(stats.acceleration) or 0)
    ScaleformMovieMethodAddParamInt(stats and math.floor(stats.braking) or 0)
    ScaleformMovieMethodAddParamInt(stats and math.floor(stats.traction) or 0)

    EndScaleformMovieMethod()

    return scaleformHandle
end

local function handleVehicle(vehicle, vehicleModelHash)
    m:Thread(function()
        local scaleformHandle = setupVehicleScaleform(vehicle, vehicleModelHash)

        local _, maximum = GetModelDimensions(vehicleModelHash)

        while currentPreviewVehicle == vehicle do
            Wait(0)

            local heading = GetEntityHeading(vehicle)

            if IsDisabledControlPressed(0, 205) then
                SetEntityHeading(vehicle, heading - 1.0)
            elseif IsDisabledControlPressed(0, 206) then
                SetEntityHeading(vehicle, heading + 1.0)
            end

            local coords = GetEntityCoords(vehicle)
            local worldFrontTopRightCoords = GetOffsetFromEntityInWorldCoords(vehicle, maximum.x, maximum.y, maximum.z)
            coords = vec3(coords.x, coords.y, worldFrontTopRightCoords.z + 1.8)

            local camCoords = GetFinalRenderedCamCoord()
            local scaleformRot = vec3(0.0, 0.0, 180.0 - GetHeadingFromVector_2d(camCoords.x - coords.x, camCoords.y - coords.y))

            DrawScaleformMovie_3dSolid(scaleformHandle, coords.x, coords.y, coords.z, scaleformRot.x, scaleformRot.y, scaleformRot.z, 1.0, 1.0, 1.0, 5.6, 3.36, 0.7, rageE.EulerRotOrder.XYZ)
        end
    end)
end

local PreviewVehiclesIID = IID.NewFactory()
local currentPreviewId = nil

local function previewVehicle(vehicleModelHash, vehiclePreview, btn)
    local previewId = PreviewVehiclesIID:NextId()
    currentPreviewId = previewId

    GAME.RequestModel(vehicleModelHash)

    if previewId ~= currentPreviewId then
        return
    end

    local vehicle = GAME.SpawnVehicle(vehicleModelHash, vehiclePreview.xyz, vehiclePreview.w)

    FreezeEntityPosition(vehicle, true)
    SetEntityCollision(vehicle, false, false)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleUndriveable(vehicle, true)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetEntityInvincible(vehicle, true)

    if btn then
        local vehicleHaveTrunk = vehicleMod.DoesVehicleHaveTrunk(vehicle)
        if vehicleHaveTrunk then
            local maxWeight = vehicleMod.GetVehicleMaxWeight(vehicleModelHash, GetVehicleClassFromName(vehicleModelHash))
            btn:SetDescription(i18n('vehicle_max_weight', maxWeight))
        else
            btn:SetDescription(i18n('vehicle_max_weight_none'))
        end
    end

    deletePreviewVehicles()

    previewVehicles[#previewVehicles + 1] = vehicle
    currentPreviewVehicle = vehicle

    handleVehicle(vehicle, vehicleModelHash)
end

local function hasClearVehicleExit(vehicleExits)
    for i = 1, #vehicleExits do
        if GAME.IsSpawnPointClear(vehicleExits[i].xyz, 5.0) then
            return true
        end
    end

    return false
end

local function getVehiclePreviewCoords(societyId)
    local targetSocietyId = societyId or (lastJob and lastJob.id)
    if not targetSocietyId then
        return nil
    end

    local node = s:GetWorldNodeFromSocietyId(targetSocietyId)
    return node and node:GetVehiclePreview()
end

local function loadVehiclesMenu(categoryName, societyId, public, orderIndex)
    local vehicles = {}

    vehiclesMenu:Reset()

    local vehicleOrderBtn = vehiclesMenu:AddList(i18nU('order'), { i18nU('alphabetical'), i18nU('price') }, i18n('set_vehicle_order'), orderIndex):SetIcon('arrow-up-down')

    vehicleOrderBtn:on("listChange", function(listIndex)
        loadVehiclesMenu(categoryName, societyId, public, listIndex)
    end)

    local salePercentage = nil
    if public then
        local p = promise.new()

        m:EmitServerCb('vehicle-dealer:getSocietySalePercentage', function(_salePercentage)
            p:resolve(_salePercentage)
        end, societyId)

        salePercentage = Citizen.Await(p)
    end

    local allVehicles = vehicleMod.GetAllVehicles()

    if orderIndex == 1 then
        table.sort(allVehicles, function(a, b)
            local displayNameA = SEED.GetDisplayNameFromVehicleModel(GetHashKey(a.model), true) or i18nU('unknown')
            local displayNameB = SEED.GetDisplayNameFromVehicleModel(GetHashKey(b.model), true) or i18nU('unknown')
            return displayNameA < displayNameB
        end)
    else
        table.sort(allVehicles, function(a, b)
            return a.price < b.price
        end)
    end

    for i = 1, #allVehicles do
        local vehicle = allVehicles[i]

        if vehicle.category ~= categoryName then
            goto skip
        end

        local vehModelHash = GetHashKey(vehicle.model)
        local displayName = SEED.GetDisplayNameFromVehicleModel(vehModelHash, true) or i18nU('unknown')

        local vehicleMonetaryValue = eco.SA(vehicle.price, eco.AT.MIXED)
        local price = not public and vehicleMonetaryValue or math.ceil((vehicleMonetaryValue + ((vehicleMonetaryValue * salePercentage) / 100)))

        local btn = vehiclesMenu:AddList(('%s (%s)'):format(displayName, SEED.LocalizeCurrency(price, 'cash', true)), COLORS_LABELS, nil):SetIcon('car')

        btn:on('hovered', function()
            local color = cachedPreviewColors[vehicle.model] or 0
            previewVehicle(vehModelHash, getVehiclePreviewCoords(public and societyId or nil), btn)
            SetVehicleColours(currentPreviewVehicle, color, color)
            SetVehicleExtraColours(currentPreviewVehicle, color, color)
        end)

        btn:on('listChange', function(listIndex)
            local color = COLORS_PER_INDEXES[listIndex]
            SetVehicleColours(currentPreviewVehicle, color, color)
            SetVehicleExtraColours(currentPreviewVehicle, color, color)
            cachedPreviewColors[vehicle.model] = color
        end)

        if not public then
            btn:on('buttonPress', function()
                openConfirmPurchaseMenu(function()
                    m:EmitServer('vehicle-dealer:buyVehicle', vehicle.model, lastJob.id)
                end, displayName, price)
            end)
        end

        vehicles[#vehicles + 1] = vehicle.model
        :: skip ::
    end

    vehiclesMenu:Refresh()

    return vehicles
end

function s.OpenDealerMenu(job)
    lastJob = job
    dealerMenu:Show(true)
end

m:OnNet('vehicle-dealer:updateSocietySalePercentage', function(societyId, salePercentage)
    local GM_DATA = CPlayer.Get('GM')
    local societies = GM_DATA.character.societies

    for i = 1, #societies do
        local society = societies[i]

        if society.id == societyId then
            society.extra.salePercentage = salePercentage
        end
    end
end)

m:OnNet('vehicle-dealer:askForSale', function(vehicleModel, price, societyName)
    local saleDescription = ''

    if societyName then
        saleDescription = i18n('confirm_vehicle_purchase_society', societyName, SEED.GetDisplayNameFromVehicleModel(GetHashKey(vehicleModel), true) or i18nU('unknown'), SEED.LocalizeCurrency(price, 'cash', true))
    else
        saleDescription = i18n('confirm_vehicle_purchase', SEED.GetDisplayNameFromVehicleModel(GetHashKey(vehicleModel), true) or i18nU('unknown'), SEED.LocalizeCurrency(price, 'cash', true))
    end

    askForSaleMenu:Reset()

    askForSaleMenu:AddButton(i18n('confirm')):SetIcon('check'):on('buttonPress', function()
        m:EmitServer('vehicle-dealer:acceptSale')
        askForSaleMenu:Show(false, true)
    end):SetDescription(saleDescription)

    askForSaleMenu:AddButton(i18n('cancel')):SetIcon('x'):on('buttonPress', function()
        m:EmitServer('vehicle-dealer:denySale')
        askForSaleMenu:Show(false, true)
    end)

    askForSaleMenu:on('close', function(triggeredByPlayer)
        if not triggeredByPlayer then
            return
        end

        m:EmitServer('vehicle-dealer:denySale')
    end)

    askForSaleMenu:Refresh()
    askForSaleMenu:Show(true, true)
end)

local function loadCatalogMenu(menu, societyId, public)
    menu:Reset()

    m:EmitServerCb('vehicle-dealer:getAvailableCategories', function(categories)
        local parsedCategories = Utils.Table.MakeSet(categories or {})

        for categoryName, data in pairs(vehicleMod.VehicleCategories) do
            if not parsedCategories[categoryName] then
                goto skip
            end

            menu:AddButton(data.label):SetIcon('folder'):on('buttonPress', function()
                local vehicles = loadVehiclesMenu(categoryName, societyId, public, 1)
                if #vehicles == 0 then
                    GAME.Notification(i18n('no_vehicle_from_this_cat'))
                    return
                end

                menu:SwitchTo(vehiclesMenu)

                previewVehicle(GetHashKey(vehicles[1]), getVehiclePreviewCoords(public and societyId or nil))
                SetVehicleColours(currentPreviewVehicle, 0, 0)
                SetVehicleExtraColours(currentPreviewVehicle, 0, 0)
            end)

            :: skip ::
        end

        menu:Refresh()
    end, societyId)
end

function s.OpenPublicCatalog(societyId)
    loadCatalogMenu(publicCatalogMenu, societyId, true)
    publicCatalogMenu:Show(true)
end

local fixedVehicles = {}

local function syncFixedVehicles(value)
    value = value or {}

    for id, streamable in pairs(fixedVehicles) do
        if not value[id] then
            streamable:Delete()
            fixedVehicles[id] = nil
        end
    end

    for id, fixed in pairs(value) do
        if not fixedVehicles[id] then
            local streamable = entityStreamer.StreamableEntity(rageE.EntityType.Vehicle, fixed.model, vec4(fixed.coords, fixed.heading), { id = id, societyId = fixed.societyId })

            streamable:on('streamedIn', function(vehicle)
                GAME.SetEntityProperties(vehicle, fixed.props)
                SetVehicleOnGroundProperly(vehicle)
                FreezeEntityPosition(vehicle, true)
                SetEntityInvincible(vehicle, true)
                SetVehicleDoorsLocked(vehicle, 10)
            end)

            fixedVehicles[id] = streamable
        end
    end
end

AddStateBagChangeHandler('FixedVehicles', 'global', function(bagName, key, value)
    syncFixedVehicles(value)
end)

function s.CanManageSociety(societyId)
    for job in pairs(s:GetJobsActive()) do
        if job.id == societyId then
            return m.HasPermission(job, E.SGPermissions.MANAGE_VEHICLES)
        end
    end

    return false
end

local function getFixedVehicle(entity)
    for _, streamable in pairs(fixedVehicles) do
        if streamable:GetHandle() == entity then
            return streamable
        end
    end

    return nil
end

local vehicleTarget = target.Vehicle({ distance = 2.5 })

vehicleTarget:AddOption(FIX_TARGET_LABEL, 'pin')
    :ShowWhen(function(ctx)
        return NetworkGetEntityIsNetworked(ctx.entity) and s.CanManageSociety(Entity(ctx.entity).state.societyId)
    end)
    :on('select', function(ctx)
        m:EmitServer('vehicle-dealer:fixVehicle', NetworkGetNetworkIdFromEntity(ctx.entity))
    end)

vehicleTarget:AddOption(UNFIX_TARGET_LABEL, 'lock-open')
    :ShowWhen(function(ctx)
        local fixed = getFixedVehicle(ctx.entity)
        return fixed ~= nil and s.CanManageSociety(fixed:GetExtra('societyId'))
    end)
    :on('select', function(ctx)
        local fixed = getFixedVehicle(ctx.entity)
        if fixed then
            m:EmitServer('vehicle-dealer:unfixVehicle', fixed:GetExtra('id'))
        end
    end)

local function exitCatalog()
    currentPreviewId = nil
    deletePreviewVehicles()

    DisplayRadar(true)
    currentPreviewVehicle = nil
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    syncFixedVehicles(GlobalState.FixedVehicles)
end)

local function getVehicleByModel(vehicleModel)
    local vehicles = vehicleMod.GetAllVehicles()

    for i = 1, #vehicles do
        local vehicleData = vehicles[i]

        if vehicleData.model == vehicleModel then
            return vehicleData
        end
    end

    return nil
end

m:OnStart(function()
    dealerMenu = SEED.Classes.xMenu('dealer_menu', i18n('veh_dealer'), i18n('categories_list'), true, true)

    local salePercentageInput = dealerMenu:AddInput(i18n('set_sale_percentage'), nil, i18n('sale_percentage_input')):SetIcon('percent'):SetMaxLength(3)
    salePercentageInput:on('inputChange', function(value)
        local percentage = tonumber(value)

        if not percentage or percentage < 0 then
            salePercentageInput:SetValue(tostring(lastJob.extra.salePercentage or 0))
            return
        end

        if not math.tointeger(percentage) then
            GAME.Notification(i18n('input_integer'))
            salePercentageInput:SetValue(tostring(lastJob.extra.salePercentage or 0))
            return
        end

        m:EmitServer('vehicle-dealer:setSalePercentage', lastJob.id, percentage)
    end)

    dealerMenu:on('open', function()
        local description = i18n('sale_percentage_desc', lastJob.extra.salePercentage or 0)
        salePercentageInput:SetDescription(description)
        salePercentageInput:SetValue(tostring(lastJob.extra.salePercentage or 0))
        salePercentageInput:SetLocked(not m.HasPermission(lastJob, E.SGPG.VEHICLE_DEALER.SET_SALE_PERCENTAGE, 'VEHICLE_DEALER'))
    end)

    askForSaleMenu = SEED.Classes.xMenu('ask_for_sale_menu', i18n('confirm_sale'), i18n('actions_list'), true, true)

    local catalogMenu = SEED.Classes.xMenu('dealer_catalog_menu', i18n('private_catalog'), i18n('categories_list'), true, true)
    dealerMenu:AddSubmenu(catalogMenu):SetIcon('book-open')

    vehiclesMenu = SEED.Classes.xMenu('dealer_vehicles_menu', i18nU('vehicles'), i18n('vehicle_list'), true, false)

    vehiclesMenu:on('open', function()
        setCatalogControls(true)
    end)

    vehiclesMenu:on('close', function(_, nextMenu)
        table.wipe(cachedPreviewColors)
        exitCatalog()
        releaseCatalogControls(nextMenu)
    end)

    catalogMenu:on('open', function()
        loadCatalogMenu(catalogMenu, lastJob.id)
    end)

    confirmPurchaseMenu = SEED.Classes.xMenu('dealer_confirm_purchase_menu', i18n('confirm_the_order'), i18n('categories_list'), true, false)

    confirmPurchaseMenu:on('open', function()
        setCatalogControls(true)
    end)

    confirmPurchaseMenu:on('close', function(_, nextMenu)
        releaseCatalogControls(nextMenu)
    end)

    publicCatalogMenu = SEED.Classes.xMenu('catalog_menu', i18nU('catalog'), i18n('categories_list'), true, false)

    publicCatalogMenu:on('open', function()
        setCatalogControls(true)
    end)

    publicCatalogMenu:on('close', function(_, nextMenu)
        releaseCatalogControls(nextMenu)
    end)

    local stockMenu = SEED.Classes.xMenu('dealer_stock_menu', i18n('vehicles_stock'), i18n('available_vehicles_list'), true, true)
    dealerMenu:AddSubmenu(stockMenu):SetIcon('warehouse')

    local stockActionsMenu = SEED.Classes.xMenu('dealer_stock_actions_menu', i18n('stock_vehicle'), i18n('available_actions'), true, true)
    local currentStockVehModel
    local saleMenu = SEED.Classes.xMenu('dealer_sale_menu', i18nU('sell'), i18n('available_actions'), true, true)
    stockActionsMenu:AddSubmenu(saleMenu):SetIcon('hand-coins')

    local editPriceInput = saleMenu:AddInput(i18n('set_sale_price'), nil, i18nU('sale_price'), i18n('set_sale_price_desc')):SetIcon('tag')
    local customPrice = nil

    editPriceInput:on('inputChange', function(value)
        local price = tonumber(value)

        if not price or price < 0 then
            editPriceInput:SetValue(customPrice and tostring(customPrice) or nil)
            return
        end

        customPrice = price
    end)

    local selectedVehicleColorBtn = saleMenu:AddList(i18nU('vehicle_color'), COLORS_LABELS):SetIcon('palette')

    local societiesLabel = { i18nU('none_f') }
    local societiesId = { }

    local selectedSocietyBtn = nil

    local selectedPlayerServerId = nil
    local selectedClientBtn = saleMenu:AddButton(i18nU('selected_client')):SetIcon('user')
    selectedClientBtn:on('buttonPress', function()
        saleMenu:Show(false, true)

        selectedSocietyBtn:SetListIndex(1)
        table.wipe(societiesLabel)
        societiesLabel[1] = i18nU('none_f')
        table.wipe(societiesId)

        targetSelection.StartSelection(DEV, true, function(selectedPlayer, playerServerId)
            m:TriggerServerCallback('vehicle-dealer:getPlayerNameAndSocieties', function(fullname, jobs)
                selectedPlayerServerId = playerServerId
                selectedClientBtn:SetRightText(fullname)

                for i = 1, #jobs do
                    local job = jobs[i]

                    societiesLabel[i + 1] = job.name
                    societiesId[i] = job.id
                end

                saleMenu:Show(true, true)
            end, playerServerId)
        end, function() saleMenu:Show(true, true) end, i18n('select_veh_sale_target'))
    end)

    selectedSocietyBtn = saleMenu:AddList(i18nU('sell_to_society'), societiesLabel, i18n('choose_society')):SetIcon('building-2')

    saleMenu:SetActionButton({ label = i18n('confirm_sale') }):on('buttonPress', function()
        local price = customPrice

        local dealerNode = s:GetWorldNodeFromSocietyId(lastJob.id)
        if not dealerNode or not hasClearVehicleExit(dealerNode:GetVehicleExits()) then
            GAME.Notification(i18n('no_free_out_spot'))
            return
        end

        if not selectedPlayerServerId then
            GAME.Notification(i18n('select_veh_sale_target'))
            return
        end

        local selectedSocietyBtnIndex = selectedSocietyBtn:GetListIndex()
        local selectedSocietyId = selectedSocietyBtnIndex ~= 1 and societiesId[selectedSocietyBtnIndex - 1] or nil

        local vehicleColor = COLORS_PER_INDEXES[selectedVehicleColorBtn:GetListIndex()]

        saleMenu:Show(false, true)
        m:EmitServer('vehicle-dealer:sellVehicle', lastJob.id, currentStockVehModel, selectedPlayerServerId, selectedSocietyId, price, vehicleColor)

        customPrice = nil

        selectedVehicleColorBtn:SetListIndex(1)

        selectedClientBtn:SetRightText(nil)
        selectedPlayerServerId = nil

        selectedSocietyBtn:SetListIndex(1)
        table.wipe(societiesLabel)
        societiesLabel[1] = i18nU('none_f')
        table.wipe(societiesId)
    end)

    saleMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer then
            return
        end

        customPrice = nil

        selectedVehicleColorBtn:SetListIndex(1)

        selectedClientBtn:SetRightText(nil)
        selectedPlayerServerId = nil

        selectedSocietyBtn:SetListIndex(1)
        table.wipe(societiesLabel)
        societiesLabel[1] = i18nU('none_f')
        table.wipe(societiesId)
    end)

    saleMenu:on('beforeOpening', function()
        if not currentStockVehModel then
            return
        end

        local vehicleData = getVehicleByModel(currentStockVehModel)
        if not vehicleData then
            return
        end

        local vehicleMonetaryValue = eco.SA(vehicleData.price, eco.AT.MIXED)
        local salePercentage = lastJob.extra.salePercentage or 0
        local price = math.ceil(vehicleMonetaryValue + ((vehicleMonetaryValue * salePercentage) / 100))
        editPriceInput:SetValue(tostring(price))
    end)

    stockMenu:on('open', function()
        stockMenu:Reset()

        m:EmitServerCb('vehicle-dealer:getVehicleStock', function(vehicles)
            for i = 1, #vehicles do
                local vehicle = vehicles[i]
                local btn = stockMenu:AddButton(SEED.GetDisplayNameFromVehicleModel(GetHashKey(vehicle.model), true) or i18nU('unknown')):SetIcon('car')
                btn:SetRightText(('(%d)'):format(vehicle.amount))

                btn:on('buttonPress', function()
                    currentStockVehModel = vehicle.model
                    stockMenu:SwitchTo(stockActionsMenu)
                end)
            end

            stockMenu:Refresh()
        end, lastJob.id)
    end)
end)
