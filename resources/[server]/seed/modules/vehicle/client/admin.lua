--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local CFG = m:CFG()

local adminMod = Modules.Get('admin')

local eco = Modules.Get('economy')

local currentVehicle = nil

local vehiclesListDirty = false

local searchedModels = {}

adminMod:OnStarted(function()
    local vehiclesMenu = SEED.Classes.xMenu('admin_vehicles_management', i18n("vehicle_admin_management"), i18n("available_categories"))

    m.adminVehiclesMenu = vehiclesMenu

    local searchMenu = SEED.Classes.xMenu('admin_vehicles_search', i18n("vehicle_admin_search"), i18n("available_vehicles"))

    local function addSearchInput(menu)
        local searchInput = menu:AddInput(i18n("search_for_a_vehicle"), nil, i18n("model")):SetMaxLength(40):SetMinLength(1)
        searchInput:SetIcon('search')

        searchInput:on('inputChange', function(value)
            searchInput:SetValue(nil)

            local search = value:lower()
            local allVehicles = m.GetAllVehicles(vehiclesListDirty)
            local matches = {}

            vehiclesListDirty = false

            for i = 1, #allVehicles do
                local model = allVehicles[i].model
                local name = SEED.GetDisplayNameFromVehicleModel(model, true) or i18nU("unknown")

                if name:lower():find(search, 1, true) or model:lower():find(search, 1, true) then
                    matches[model] = true
                end
            end

            if not next(matches) then
                GAME.Notification(i18n("vehicle_admin_search_none"))
                return
            end

            searchedModels = matches
            searchMenu.label = i18n("vehicle_admin_search_label", value)

            local fromMenu = menu == searchMenu and vehiclesMenu or menu

            fromMenu:SwitchTo(searchMenu)
        end)
    end

    addSearchInput(vehiclesMenu)

    local pickCategoryMenu = SEED.Classes.xMenu('admin_vehicles_pick_category', i18n("vehicle_admin_pick_category"), i18n("available_categories"))

    pickCategoryMenu:on('close', function()
        currentVehicle = nil
    end)

    local categories = {
        { id = nil, label = i18nU("none_f") }
    }

    for id, category in pairs(m.VehicleCategories) do
        categories[#categories + 1] = { id = id, label = category.label }
    end

    table.sort(categories, function(a, b)
        return a.label < b.label
    end)

    local function setupVehiclesList(categoryMenu, isListed)
        categoryMenu:on('close', function(triggeredByPlayer, _)
            if not triggeredByPlayer then
                return
            end

            adminMod.DisablePreview()
        end)

        categoryMenu:on('beforeOpening', function()
            categoryMenu:Reset()
            addSearchInput(categoryMenu)

            local allVehicles = m.GetAllVehicles(vehiclesListDirty)
            vehiclesListDirty = false

            local categoryVehicles = {}

            for j = 1, #allVehicles do
                local vehicle = allVehicles[j]
                if not isListed(vehicle) then
                    goto continue
                end

                vehicle.name = SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or i18nU("unknown")
                categoryVehicles[#categoryVehicles + 1] = vehicle
                ::continue::
            end

            table.sort(categoryVehicles, function(a, b)
                return a.name < b.name
            end)

            for j = 1, #categoryVehicles do
                local vehicle = categoryVehicles[j]

                local localizedPrice <const> = eco.SLA(vehicle.price, eco.AT.MIXED, 'cash', true)
                local vehicleBtn <const> = categoryMenu:AddList(('%s (%s)'):format(vehicle.name, localizedPrice), { i18n("edit_price"), i18n("vehicle_admin_edit_category") }):SetIcon('car')

                local vehicleCategoryCfg = vehicle.category and m.VehicleCategories[vehicle.category] or nil
                local categoryLabel = vehicleCategoryCfg and vehicleCategoryCfg.label or i18nU("none_f")

                vehicleBtn:SetDescription(i18n("vehicle_admin_description", vehicle.model, categoryLabel, m.GetVehicleModelMaxParcels(vehicle.model)))

                local actionIndex = 1

                vehicleBtn:on('hovered', function()
                    adminMod.SetPreviewEntity(rageE.EntityType.Vehicle, ujoaat(vehicle.model))
                end)

                vehicleBtn:on('listChange', function(listIndex)
                    actionIndex = listIndex
                end)

                vehicleBtn:on('buttonPress', function()
                    if actionIndex == 1 then
                        local inputBox = SEED.Classes.InputBox(i18n("vehicle_admin_factory_price"), { type = 'number' })

                        inputBox:on('confirmed', function(result)
                            inputBox:Close()

                            if result <= 0 then return end

                            local unscaledPrice <const> = eco.USA(result, eco.AT.MIXED)

                            m:EmitServerCb('admin:editVehiclePrice', function(errorCode)
                                if errorCode then
                                    GAME.Notification(i18n(m.Errors[errorCode]))
                                    return
                                end

                                vehicle.price = unscaledPrice
                                vehicleBtn:SetText(('%s (%s)'):format(vehicle.name, SEED.LocalizeCurrency(result, 'cash', true)))
                                GAME.Notification(i18n("vehicle_admin_price_edited"))
                            end, vehicle.model, unscaledPrice)
                        end)
                    elseif actionIndex == 2 then
                        currentVehicle = vehicle
                        categoryMenu:SwitchTo(pickCategoryMenu)
                    end
                end)
            end

            categoryMenu:Refresh()
        end)
    end

    for i = 1, #categories do
        local category = categories[i]

        local categoryMenu = SEED.Classes.xMenu('admin_vehicles_management_' .. (category.id or 'none'), category.label, i18n("available_vehicles"))
        vehiclesMenu:AddSubmenu(categoryMenu):SetIcon('folder')

        pickCategoryMenu:AddButton(category.label):SetIcon('folder'):on('buttonPress', function()
            m:EmitServerCb('admin:editVehicleCategory', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.Errors[errorCode]))
                    return
                end

                vehiclesListDirty = true
                pickCategoryMenu:Show(false)
            end, currentVehicle.model, category.id)
        end)

        setupVehiclesList(categoryMenu, function(vehicle)
            return vehicle.category == category.id
        end)
    end

    setupVehiclesList(searchMenu, function(vehicle)
        return searchedModels[vehicle.model]
    end)

    adminMod.adminServerManagementMenu:AddButton(i18n("vehicle_admin_management")):SetRightText('➤'):SetIcon('car'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_vehicles') then
            GAME.Notification(i18n("no_permission"))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(vehiclesMenu)
    end)
end)
