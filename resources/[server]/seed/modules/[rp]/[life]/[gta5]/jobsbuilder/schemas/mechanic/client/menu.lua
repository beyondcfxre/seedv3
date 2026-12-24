--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')
local CFG = s:Get('cfg')

local eco = Modules.Get('economy')

local customizationMenu = nil
local bodyMenu = nil

local wheelsMenu = nil

local performanceMenu = nil

local othersMenu = nil

local currentVehicleProps = nil
local currentVehiclePrice = nil

local updatePropsHandlerFn = nil

local function getCurrentVehiclePricePercentage(percentage)
    if not currentVehiclePrice or not percentage then
        return 0
    end

    return math.floor((currentVehiclePrice * percentage) / 100)
end

local function localizePrice(price)
    if not currentVehiclePrice or not price then
        return 0
    end

    return eco.SLA(price, eco.AT.MIXED, 'cash', true)
end

function m.SetVehicleColor(vehicle, colorIndex, isPrimary)
    local primaryColor, secondaryColor = GetVehicleColours(vehicle)

    if isPrimary then
        ClearVehicleCustomPrimaryColour(vehicle)
        SetVehicleColours(vehicle, colorIndex, secondaryColor)
    else
        ClearVehicleCustomSecondaryColour(vehicle)
        SetVehicleColours(vehicle, primaryColor, colorIndex)
    end
end

function m.SetNeonsStatus(vehicle, status)
    for k = 0, 3 do
        SetVehicleNeonLightEnabled(vehicle, k, status)
    end
end

local function loadColorMenu(menu, hoverCb, selectCb, propName)
    local dataPerColorIndexes = {}

    local function refreshColors()
        for colorIndex, data in pairs(dataPerColorIndexes) do
            data.button:SetRightText((currentVehicleProps[propName] == colorIndex) and i18nU('installed_f') or localizePrice(data.price))
        end
    end

    for _, category in ipairs(s.GetColorsByCategory()) do
        local name = category.category
        local colors = category.colors
        local colorMenu = SEED.Classes.xMenu(('customization_color_%s_%s_menu'):format(propName, name), name, i18n('available_colors'), true, false)
        menu:AddSubmenu(colorMenu):SetIcon('palette')

        for i = 1, #colors do
            local color = colors[i]
            local colorBtn = colorMenu:AddButton(color.label):SetIcon('palette')

            dataPerColorIndexes[color.index] = { button = colorBtn, price = color.price }

            colorBtn:on('hovered', function()
                hoverCb(color.index)
            end)

            colorBtn:on('buttonPress', function()
                selectCb(color.index, refreshColors)
            end)
        end

        colorMenu:on('open', function()
            refreshColors()
            hoverCb(colors[1].index)
        end)
    end
end

local function loadBodyMenu()
    bodyMenu:Reset()

    local primaryColorMenu = SEED.Classes.xMenu('customization_body_primary_color_menu', i18n('primary_color'), i18n('available_categories'), true, false)
    bodyMenu:AddSubmenu(primaryColorMenu):SetIcon('paint-bucket')
    loadColorMenu(primaryColorMenu, function(colorIndex)
        m.SetVehicleColor(m.currentVehicle, colorIndex, true)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('color1', colorIndex, function()
            currentVehicleProps['color1'] = colorIndex
            currentVehicleProps['customColor1'] = nil
            refreshColors()
        end)
    end, 'color1')

    local secondaryColorMenu = SEED.Classes.xMenu('customization_body_secondary_color_menu', i18n('layouts.words.secondary_color'), i18n('available_categories'), true, false)
    bodyMenu:AddSubmenu(secondaryColorMenu):SetIcon('paint-bucket')
    loadColorMenu(secondaryColorMenu, function(colorIndex)
        m.SetVehicleColor(m.currentVehicle, colorIndex, false)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('color2', colorIndex, function()
            currentVehicleProps['color2'] = colorIndex
            currentVehicleProps['customColor2'] = nil
            refreshColors()
        end)
    end, 'color2')

    local primaryCustomBtn = bodyMenu:AddButton(i18n('custom_primary_color')):SetIcon('paintbrush')
    local lastPrimaryCustomColor
    primaryCustomBtn:SetRightText(localizePrice(CFG.BasicPrices['customColor1']))
    primaryCustomBtn:AddColorPicker()
    primaryCustomBtn:on('colorUpdated', function(color)
        SetVehicleCustomPrimaryColour(m.currentVehicle, color.r, color.g, color.b)
        lastPrimaryCustomColor = { color.r, color.g, color.b }
    end)

    primaryCustomBtn:on('buttonPress', function()
        if lastPrimaryCustomColor == nil then return end

        updatePropsHandlerFn('customColor1', lastPrimaryCustomColor, function()
            currentVehicleProps['color1'] = nil
            currentVehicleProps['customColor1'] = lastPrimaryCustomColor
        end)
    end)

    local secondaryCustomBtn = bodyMenu:AddButton(i18n('secondary_primary_color')):SetIcon('paintbrush')
    local lastSecondaryCustomColor
    secondaryCustomBtn:SetRightText(localizePrice(CFG.BasicPrices['customColor2']))
    secondaryCustomBtn:AddColorPicker()
    secondaryCustomBtn:on('colorUpdated', function(color)
        SetVehicleCustomSecondaryColour(m.currentVehicle, color.r, color.g, color.b)
        lastSecondaryCustomColor = { color.r, color.g, color.b }
    end)

    secondaryCustomBtn:on('buttonPress', function()
        if lastSecondaryCustomColor == nil then return end

        updatePropsHandlerFn('customColor2', lastSecondaryCustomColor, function()
            currentVehicleProps['color2'] = nil
            currentVehicleProps['customColor2'] = lastSecondaryCustomColor
        end)
    end)

    local pearlescentColorMenu = SEED.Classes.xMenu('customization_body_pearlescent_color_menu', i18n('pearlescent_color'), i18n('available_categories'), true, false)
    bodyMenu:AddSubmenu(pearlescentColorMenu):SetIcon('sparkles')
    loadColorMenu(pearlescentColorMenu, function(colorIndex)
        local pearlescentColor, wheelColor = GetVehicleExtraColours(m.currentVehicle)

        SetVehicleExtraColours(m.currentVehicle, colorIndex, wheelColor)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('pearlescentColor', colorIndex, function()
            currentVehicleProps['pearlescentColor'] = colorIndex
            refreshColors()
        end)
    end, 'pearlescentColor')
end

local function loadOthersMenu()
    othersMenu:Reset()

    local approveSpecificModChangeButton = nil

    local function respawnVehiclePrevisualize(modType, modIndex, modBtn)
        m:TriggerServerCallback("respawnVehiclePrevisualize", function(respawnSuccess, respawnedVehicleNetId)
            if respawnSuccess then
                local respawnedVehicleHandle = GAME.GetEntityFromNetworkId(respawnedVehicleNetId)
                m.currentVehicle = respawnedVehicleHandle

                SetPedIntoVehicle(CPlayer().Ped, m.currentVehicle, -1)
                FreezeEntityPosition(m.currentVehicle, true)
                SetVehicleLights(m.currentVehicle, 2)

                approveSpecificModChangeButton = modBtn
                modBtn:SetDescription(i18n("mechanic_press_enter_to_buy"))
            else
                GAME.Notification(i18n("mechanic_cannot_preview"))
            end
        end, Entity(m.currentVehicle).state.identifier, modType, modIndex)
    end

    local biometricLockStr = localizePrice(CFG.BiometricLockPrice)
    local biometricLockBtn = othersMenu:AddButton(i18n('biometric_lock', biometricLockStr), i18n('biometric_lock_desc')):SetIcon('fingerprint-pattern')
    if currentVehicleProps['biometricLock'] then biometricLockBtn:SetRightText(i18nU('installed_f')) end

    biometricLockBtn:on('buttonPress', function()
        updatePropsHandlerFn('biometricLock', true, function()
            currentVehicleProps['biometricLock'] = true
            biometricLockBtn:SetRightText(i18nU('installed_f'))
            GAME.Notification(i18n('paid_biometric_lock', biometricLockStr))
        end)
    end)

    if Entity(m.currentVehicle).state.identifier then
        local antiLockpickMenu = SEED.Classes.xMenu("customization_others_anti_lockpick_menu", i18n("anti_lockpicking"), i18n("available_options"), true, false)
        othersMenu:AddSubmenu(antiLockpickMenu):SetIcon('lock')

        local currentAntiLockpickLevel = Entity(m.currentVehicle).state.antiLockpickLevel or 0
        local antiLockpickButtons = {}

        local function refreshAntiLockpickButtons()
            for level, btn in pairs(antiLockpickButtons) do
                local upgrade = CFG.AntiLockpickUpgrades[level]
                btn:SetRightText(level == currentAntiLockpickLevel and i18nU("installed") or localizePrice(s.GetAntiLockpickPrice(upgrade, currentVehiclePrice)))
            end
        end

        for level = 1, s.GetAntiLockpickUpgradeCount() do
            local upgrade = CFG.AntiLockpickUpgrades[level]
            local btn = antiLockpickMenu:AddButton(upgrade.label):SetIcon('lock')
            antiLockpickButtons[level] = btn

            btn:SetRightText(level == currentAntiLockpickLevel and i18nU("installed") or localizePrice(s.GetAntiLockpickPrice(upgrade, currentVehiclePrice)))

            btn:on("buttonPress", function()
                if level == currentAntiLockpickLevel then
                    return
                end

                updatePropsHandlerFn("antiLockpick", level, function()
                    currentAntiLockpickLevel = level
                    refreshAntiLockpickButtons()
                    GAME.Notification(i18n("mechanic_upgrade_installed", upgrade.label))
                end)
            end)
        end
    end

    local plateMenu = SEED.Classes.xMenu('customization_others_plate_menu', i18nU('veh_plate'), i18n('available_options'), true, false)
    othersMenu:AddSubmenu(plateMenu):SetIcon('rectangle-horizontal')

    local lastPlateIndex = nil
    local plateStyleBtn = plateMenu:AddList(i18n('plate_style', localizePrice(CFG.BasicPrices['plateIndex'])), s.PlatesNames):SetIcon('rectangle-horizontal')
    plateStyleBtn:on('listChange', function(listIndex)
        local plateIndex = listIndex - 1
        SetVehicleNumberPlateTextIndex(m.currentVehicle, plateIndex)
        lastPlateIndex = plateIndex
    end)

    plateStyleBtn:on('buttonPress', function()
        if lastPlateIndex == nil then return end
        updatePropsHandlerFn('plateIndex', lastPlateIndex, function()
            currentVehicleProps['plateIndex'] = lastPlateIndex
        end)
    end)

    if CFG.EnableCustomPlateText then
        local editPlateInput = plateMenu:AddInput(i18n('edit_plate_text', localizePrice(CFG.BasicPrices['plate'])), currentVehicleProps['plate'], i18nU('text')):SetIcon('pencil'):SetMaxLength(8):SetMinLength(1)
        editPlateInput:on('inputChange', function(value)
            updatePropsHandlerFn('plate', value, function()
                SetVehicleNumberPlateText(m.currentVehicle, value)
                currentVehicleProps['plate'] = value
            end)
        end)
    end

    local lastTintIndex
    local windowTintMenu = SEED.Classes.xMenu('customization_others_window_tint_menu', i18n('windows_tint'), i18n('available_window_tints'), true, false)
    local dataPerWindowTints = {}
    othersMenu:AddSubmenu(windowTintMenu):SetIcon('sun-dim')

    local function refreshWindowTints()
        local windowTint = currentVehicleProps['windowTint'] or 0
        for tintIndex, data in pairs(dataPerWindowTints) do
            data.button:SetRightText((windowTint == tintIndex) and i18nU('installed_f') or localizePrice(data.price))
        end
    end

    windowTintMenu:on('open', function(itemIndex)
        refreshWindowTints()
        SetVehicleWindowTint(m.currentVehicle, itemIndex - 1)
    end)

    for i = 1, #CFG.WindowTints do
        local tint = CFG.WindowTints[i]
        local tintIndex = i - 1
        local tintBtn = windowTintMenu:AddButton(tint.label):SetIcon('sun')
        dataPerWindowTints[tintIndex] = { button = tintBtn, price = tint.price }

        tintBtn:on('hovered', function()
            lastTintIndex = tintIndex
            SetVehicleWindowTint(m.currentVehicle, lastTintIndex)
        end)

        tintBtn:on('buttonPress', function()
            if lastTintIndex == nil then return end
            updatePropsHandlerFn('windowTint', lastTintIndex, function()
                currentVehicleProps['windowTint'] = lastTintIndex
                refreshWindowTints()
            end)
        end)
    end

    local dashboardColorMenu = SEED.Classes.xMenu('customization_others_dashboard_color_menu', i18n('dashboard_color'), i18n('available_categories'), true, false)
    othersMenu:AddSubmenu(dashboardColorMenu):SetIcon('gauge')
    loadColorMenu(dashboardColorMenu, function(colorIndex)
        SetVehicleDashboardColor(m.currentVehicle, colorIndex)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('dashboardColor', colorIndex, function()
            currentVehicleProps['dashboardColor'] = colorIndex
            refreshColors()
        end)
    end, 'dashboardColor')

    local interiorColorMenu = SEED.Classes.xMenu('customization_others_interior_color_menu', i18n('interior_color'), i18n('available_categories'), true, false)
    othersMenu:AddSubmenu(interiorColorMenu):SetIcon('armchair')
    loadColorMenu(interiorColorMenu, function(colorIndex)
        SetVehicleInteriorColor(m.currentVehicle, colorIndex)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('interiorColor', colorIndex, function()
            currentVehicleProps['interiorColor'] = colorIndex
            refreshColors()
        end)
    end, 'interiorColor')

    local xenonColorMenu = SEED.Classes.xMenu('customization_others_xenon_color_menu', i18n('xenon_color'), i18n('available_colors'), true, false)
    othersMenu:AddSubmenu(xenonColorMenu):SetIcon('lightbulb')

    local dataPerXenonColors = {}
    local noXenonBtn = nil

    local function refreshXenonColors()
        local xenonOn = currentVehicleProps.mods and currentVehicleProps.mods['22']
        local xenonColor = currentVehicleProps['xenonColor'] or 0

        noXenonBtn:SetRightText(not xenonOn and i18nU('installed') or '')

        for xenonIndex, data in pairs(dataPerXenonColors) do
            data.button:SetRightText(xenonOn and xenonColor == xenonIndex and i18nU('installed_f') or localizePrice(data.price))
        end
    end

    noXenonBtn = xenonColorMenu:AddButton(i18nU('none')):SetIcon('x')
    noXenonBtn:on('hovered', function()
        ToggleVehicleMod(m.currentVehicle, 22, false)
    end)

    noXenonBtn:on('buttonPress', function()
        updatePropsHandlerFn('removeXenon', nil, function()
            if not currentVehicleProps.mods then
                currentVehicleProps.mods = {}
            end

            currentVehicleProps.mods['22'] = false
            currentVehicleProps['xenonColor'] = nil
            refreshXenonColors()
        end)
    end)

    local xenonColor = currentVehicleProps['xenonColor'] or 0
    for i = 1, #CFG.XenonColors do
        local color = CFG.XenonColors[i]
        local xenonIndex = i - 1
        local xenonColorBtn = xenonColorMenu:AddButton(color.label):SetIcon('lightbulb')
        xenonColorBtn:SetRightText(xenonColor == xenonIndex and i18nU('installed_f') or localizePrice(color.price))

        dataPerXenonColors[xenonIndex] = { button = xenonColorBtn, price = color.price }
        xenonColorBtn:on('hovered', function()
            ToggleVehicleMod(m.currentVehicle, 22, true)
            SetVehicleXenonLightsColor(m.currentVehicle, xenonIndex)
        end)

        xenonColorBtn:on('buttonPress', function()
            updatePropsHandlerFn('xenonColor', xenonIndex, function()
                if not currentVehicleProps.mods then
                    currentVehicleProps.mods = {}
                end

                if not currentVehicleProps.mods['22'] then
                    currentVehicleProps.mods['22'] = true
                end

                currentVehicleProps['xenonColor'] = xenonIndex
                refreshXenonColors()
            end)
        end)
    end

    refreshXenonColors()

    local liveryMenu = SEED.Classes.xMenu('customization_livery_menu', i18n('liveries'), i18n('available_liveries', localizePrice(CFG.BasicPrices['modLivery'])), true, false)
    othersMenu:AddSubmenu(liveryMenu):SetIcon('brush')

    local buttonsPerLiveriesIndexes = {}
    local function refreshLiveries()
        for liveryIndex, button in pairs(buttonsPerLiveriesIndexes) do
            local isLiveryInstalled = currentVehicleProps['modLivery'] and currentVehicleProps['modLivery'] == liveryIndex
            button:SetRightText(isLiveryInstalled and i18nU('installed') or '')
        end
    end

    local vehicleLiveries = GAME.GetVehicleLiveries(m.currentVehicle)

    local removeLiveryBtn = liveryMenu:AddButton(i18nU('none')):SetIcon('x')
    removeLiveryBtn:on('hovered', function()
        RemoveVehicleMod(m.currentVehicle, 48)
        SetVehicleLivery(m.currentVehicle, 0)
    end)

    removeLiveryBtn:on('buttonPress', function()
        updatePropsHandlerFn('removeLivery', nil, function()
            if currentVehicleProps.mods and currentVehicleProps.mods['48'] then
                currentVehicleProps.mods['48'] = nil
            end

            currentVehicleProps['modLivery'] = nil
            refreshLiveries()
        end)
    end)

    for _, livery in ipairs(vehicleLiveries) do
        local liveryIndex = livery.index
        local liveryLabel = livery.label or ('%s #%d'):format(i18nU('livery'), liveryIndex)
        local liveryBtn = liveryMenu:AddButton(liveryLabel):SetIcon('sticker')
        buttonsPerLiveriesIndexes[liveryIndex] = liveryBtn

        local isLiveryInstalled = currentVehicleProps['modLivery'] and currentVehicleProps['modLivery'] == liveryIndex
        if isLiveryInstalled then
            liveryBtn:SetRightText(i18nU('installed'))
        end

        liveryBtn:on('hovered', function()
            SetVehicleMod(m.currentVehicle, 48, liveryIndex)
            SetVehicleLivery(m.currentVehicle, liveryIndex)
        end)

        liveryBtn:on('buttonPress', function()
            updatePropsHandlerFn('modLivery', liveryIndex, function()
                if not currentVehicleProps.mods then
                    currentVehicleProps.mods = {}
                end

                currentVehicleProps.mods['48'] = liveryIndex
                currentVehicleProps['modLivery'] = liveryIndex
                refreshLiveries()
            end)
        end)
    end

    liveryMenu:on('open', function()
        RemoveVehicleMod(m.currentVehicle, 48)
        SetVehicleLivery(m.currentVehicle, 0)
    end)

    local neonsMenu = SEED.Classes.xMenu('customization_neons_menu', i18nU('neons'), i18n('neons_list'), true, false)
    othersMenu:AddSubmenu(neonsMenu):SetIcon('lamp')

    local buttonsPerNeonsIndexes = {}
    local noNeonBtn = nil

    local function refreshNeons()
        local vehNeonColor = currentVehicleProps.neonColor

        noNeonBtn:SetRightText(not vehNeonColor and i18nU('installed') or localizePrice(CFG.NeonsRemovalPrice))

        for neonIndex, button in pairs(buttonsPerNeonsIndexes) do
            local neon = CFG.Neons[neonIndex]
            local isNeonInstalled = vehNeonColor and (vehNeonColor[1] == neon.r and vehNeonColor[2] == neon.g and vehNeonColor[3] == neon.b)
            button:SetRightText(isNeonInstalled and i18nU('installed') or localizePrice(neon.price))
        end
    end

    neonsMenu:on('open', function()
        m.SetNeonsStatus(m.currentVehicle, false)
    end)

    noNeonBtn = neonsMenu:AddButton(i18nU('none')):SetIcon('x')
    noNeonBtn:on('buttonPress', function()
        updatePropsHandlerFn('removeNeons', nil, function()
            currentVehicleProps.neonEnabled = nil
            currentVehicleProps.neonColor = nil
            refreshNeons()
        end)
    end)

    for i = 1, #CFG.Neons do
        local neon = CFG.Neons[i]
        local neonBtn = neonsMenu:AddButton(neon.label):SetIcon('zap')
        buttonsPerNeonsIndexes[i] = neonBtn

        neonBtn:on('hovered', function()
            m.SetNeonsStatus(m.currentVehicle, true)
            SetVehicleNeonLightsColour(m.currentVehicle, neon.r, neon.g, neon.b)
        end)

        neonBtn:on('buttonPress', function()
            updatePropsHandlerFn('neonColor', i, function()
                if not currentVehicleProps.neonEnabled then
                    currentVehicleProps.neonEnabled = {}
                end

                for j = 0, 3 do
                    currentVehicleProps.neonEnabled[tostring(j)] = true
                end

                currentVehicleProps.neonColor = { neon.r, neon.g, neon.b }

                refreshNeons()
            end)
        end)
    end
    refreshNeons()

    local extrasMenu = SEED.Classes.xMenu('customization_others_extra_menu', i18nU('extras'), i18n('available_extras', localizePrice(CFG.ExtraPrice)), true, false)
    othersMenu:AddSubmenu(extrasMenu):SetIcon('puzzle')

    local EXTRA_ID_START, MAX_EXTRA_ID = 0, 12
    for id = EXTRA_ID_START, MAX_EXTRA_ID do
        if not DoesExtraExist(m.currentVehicle, id) then
            goto skip
        end

        local isExtraEnabled = currentVehicleProps.extras and currentVehicleProps.extras[tostring(id)]
        local extraList = extrasMenu:AddList(i18nU('extra') .. id, { i18nU('deactivated'), i18nU('activated') }, nil, isExtraEnabled and 2 or 1):SetIcon('puzzle')

        extraList:on('listChange', function(listIndex)
            local enable = listIndex == 2
            SetVehicleExtra(m.currentVehicle, id, not enable)

            updatePropsHandlerFn('extra', { id = id, enable = enable }, function()
                if not currentVehicleProps.extras then
                    currentVehicleProps.extras = {}
                end

                currentVehicleProps.extras[tostring(id)] = enable
            end)
        end)

        ::skip::
    end

    local currentVehicleModel = GetEntityModel(m.currentVehicle)
    local modTypeNeedsExtra = s.GetVehicleModsNeedingExtra(currentVehicleModel)

    local function adaptModIndexDescription(modTypeNeedsExtraCfg, modIndex, isModInstalled, button)
        if modTypeNeedsExtraCfg?.needRespawnToApply and modTypeNeedsExtraCfg?.onValue == modIndex then
            if isModInstalled then
                button:SetDescription("")
            else
                button:SetDescription(i18n("mechanic_press_enter_to_preview"))
            end
        end
    end
    for _, mod in ipairs(CFG.ExtraMods or {}) do
        local modType = mod.modType
        local modCount = GetNumVehicleMods(m.currentVehicle, modType)

        if modCount < 1 then
            goto skip
        end

        local extraModMenu = SEED.Classes.xMenu('customization_others_mod_menu_' .. modType, mod.label, mod.label, true, false)
        othersMenu:AddSubmenu(extraModMenu):SetIcon('wrench')

        local dataPerModsIndexes = {}
        local function refreshMods()
            for modIndex, data in pairs(dataPerModsIndexes) do
                local isModInstalled = currentVehicleProps.mods and currentVehicleProps.mods[tostring(modType)] == modIndex
                local modTypeNeedsExtraCfg = modTypeNeedsExtra and modTypeNeedsExtra[modType]

                data.button:SetRightText(isModInstalled and i18nU('installed') or localizePrice(getCurrentVehiclePricePercentage(data.pricePercentage)))
                adaptModIndexDescription(modTypeNeedsExtraCfg, modIndex, isModInstalled, data.button)
            end
        end

        for i = 1, modCount + 1 do
            local modIndex = i - 2
            local modLabel = nil

            if modType == 14 then
                modLabel = s.HornNames[modIndex + 1] or ('%s %d'):format(mod.label, i)
            else
                local modTextLabel = GetModTextLabel(m.currentVehicle, modType, modIndex)
                modLabel = modTextLabel and GetLabelText(modTextLabel) or ('%s %d'):format(mod.label, i)
            end

            local modBtn = extraModMenu:AddButton(modLabel):SetIcon('wrench')
            dataPerModsIndexes[modIndex] = { button = modBtn, pricePercentage = mod.pricePercentage }

            local isModInstalled = currentVehicleProps.mods and currentVehicleProps.mods[tostring(modType)] == modIndex
            local modTypeNeedsExtraCfg = modTypeNeedsExtra and modTypeNeedsExtra[modType]

            modBtn:SetRightText(isModInstalled and i18nU('installed') or localizePrice(getCurrentVehiclePricePercentage(mod.pricePercentage)))
            adaptModIndexDescription(modTypeNeedsExtraCfg, modIndex, isModInstalled, modBtn)

            modBtn:on('hovered', function()
                if approveSpecificModChangeButton then
                    if modTypeNeedsExtraCfg and modTypeNeedsExtraCfg?.onValue ~= modIndex then
                        approveSpecificModChangeButton:SetDescription(i18n("mechanic_press_enter_to_preview"))
                        approveSpecificModChangeButton = nil
                    end
                end

                SetVehicleMod(m.currentVehicle, modType, modIndex)
            end)

            modBtn:on('buttonPress', function()
                if modTypeNeedsExtraCfg and modTypeNeedsExtraCfg?.needRespawnToApply and modTypeNeedsExtraCfg.onValue == modIndex then
                    if not approveSpecificModChangeButton then
                        respawnVehiclePrevisualize(modType, modIndex, modBtn)
                        return
                    end
                end

                updatePropsHandlerFn(modType, modIndex, function()
                    if not currentVehicleProps.mods then
                        currentVehicleProps.mods = {}
                    end

                    currentVehicleProps.mods[tostring(modType)] = modIndex
                    refreshMods()
                end)
            end)
        end

        if mod.doorsToOpen then
            extraModMenu:on('open', function()
                for i = 1, #mod.doorsToOpen do
                    SetVehicleDoorOpen(m.currentVehicle, mod.doorsToOpen[i], false, false)
                end
            end)

            extraModMenu:on('close', function()
                for i = 1, #mod.doorsToOpen do
                    SetVehicleDoorShut(m.currentVehicle, mod.doorsToOpen[i], false)
                end
            end)
        end

        ::skip::
    end
end

local function loadWheelsMenu()
    wheelsMenu:Reset()

    local originalWheelsBtn = wheelsMenu:AddButton(i18n('original_wheels'), i18n('original_wheels_desc')):SetIcon('rotate-ccw')
    originalWheelsBtn:on('buttonPress', function()
        SetVehicleWheelType(m.currentVehicle, 0)
        RemoveVehicleMod(m.currentVehicle, 23)

        updatePropsHandlerFn('defaultWheels', nil, function()
            currentVehicleProps.wheels = 0

            if currentVehicleProps.mods then
                currentVehicleProps.mods['23'] = nil
            end

            GAME.Notification(i18n('reinstalled_original_wheels'))
            originalWheelsBtn:SetRightText(i18nU('installed_f_p'))
        end)
    end)

    if not currentVehicleProps.mods or currentVehicleProps.mods['23'] == nil then
        originalWheelsBtn:SetRightText(i18nU('installed_f_p'))
    end

    local wheelTypeMenu = SEED.Classes.xMenu('customization_wheels_type_menu', i18n('wheels_types'), i18n('available_categories'), true, false)
    wheelsMenu:AddSubmenu(wheelTypeMenu):SetIcon('circle-dot')

    local shownWheelType = GetVehicleWheelType(m.currentVehicle)
    local shownWheelIndex = GetVehicleMod(m.currentVehicle, 23)

    for _, wheelTypeData in ipairs(CFG.Wheels or {}) do
        local wheelType = wheelTypeData.wheelType

        SetVehicleWheelType(m.currentVehicle, wheelType)
        local wheelsCount = GetNumVehicleMods(m.currentVehicle, 23)
        if wheelsCount == 0 then
            goto nextWheelType
        end

        local wheelTypePrice = getCurrentVehiclePricePercentage(wheelTypeData.pricePercentage)
        local wheelTypePriceStr = localizePrice(wheelTypePrice)
        local typeMenu = SEED.Classes.xMenu(('customization_wheels_type_%d_menu'):format(wheelType), wheelTypeData.label, i18n('available_wheels', wheelTypePriceStr), true, false)
        wheelTypeMenu:AddSubmenu(typeMenu):SetIcon('circle-dot'):SetRightText(wheelTypePriceStr)

        local wheelsBtn = {}
        local function updateWheels()
            for wheelIndex, button in pairs(wheelsBtn) do
                local isWheelInstalled = currentVehicleProps['wheels'] == wheelType and (currentVehicleProps.mods['23'] and currentVehicleProps.mods['23'] == wheelIndex)
                button:SetRightText(isWheelInstalled and i18nU('installed_f_p') or '')
            end
        end

        local lastWheelIndex = 0
        for i = 1, wheelsCount do
            local wheelBtn = typeMenu:AddButton(('%s %i'):format(i18nU('wheel'), i)):SetIcon('circle-dot')
            local wheelIndex = i - 1
            wheelsBtn[wheelIndex] = wheelBtn

            wheelBtn:on('hovered', function()
                SetVehicleWheelType(m.currentVehicle, wheelType)
                SetVehicleMod(m.currentVehicle, 23, wheelIndex)
                lastWheelIndex = wheelIndex
            end)

            wheelBtn:on('buttonPress', function()
                updatePropsHandlerFn('wheels', { wheelType = wheelType, wheelIndex = lastWheelIndex }, function()
                    currentVehicleProps['wheels'] = wheelType

                    if not currentVehicleProps.mods then
                        currentVehicleProps.mods = {}
                    end
                    currentVehicleProps.mods['23'] = wheelIndex

                    originalWheelsBtn:SetRightText('')
                    updateWheels()
                end)
            end)
        end

        typeMenu:on('open', function()
            updateWheels()
            SetVehicleWheelType(m.currentVehicle, wheelType)
            SetVehicleMod(m.currentVehicle, 23, 0)
        end)

        ::nextWheelType::
    end

    SetVehicleWheelType(m.currentVehicle, shownWheelType)
    if shownWheelIndex == -1 then
        RemoveVehicleMod(m.currentVehicle, 23)
    else
        SetVehicleMod(m.currentVehicle, 23, shownWheelIndex)
    end

    local wheelColorMenu = SEED.Classes.xMenu('customization_wheels_color_menu', i18n('wheels_color'), i18n('available_categories'), true, false)
    wheelsMenu:AddSubmenu(wheelColorMenu):SetIcon('paint-bucket')
    loadColorMenu(wheelColorMenu, function(colorIndex)
        local pearlescentColor, wheelColor = GetVehicleExtraColours(m.currentVehicle)
        SetVehicleExtraColours(m.currentVehicle, pearlescentColor, colorIndex)
    end, function(colorIndex, refreshColors)
        updatePropsHandlerFn('wheelColor', colorIndex, function()
            currentVehicleProps['wheelColor'] = colorIndex
            refreshColors()
        end)
    end, 'wheelColor')

    local lastTyreSmokeColor = nil
    local tyreSmokeColorBtn = wheelsMenu:AddButton(i18n('tyre_smoke_color')):SetIcon('cloud')
    tyreSmokeColorBtn:AddColorPicker()
    tyreSmokeColorBtn:SetRightText(localizePrice(CFG.BasicPrices['tyreSmokeColor']))
    tyreSmokeColorBtn:on('colorUpdated', function(color)
        local VMT_TYRE_SMOKE <const> = 20
        ToggleVehicleMod(m.currentVehicle, VMT_TYRE_SMOKE, true)
        SetVehicleTyreSmokeColor(m.currentVehicle, color.r, color.g, color.b)
        lastTyreSmokeColor = { color.r, color.g, color.b }
    end)

    tyreSmokeColorBtn:on('buttonPress', function()
        if lastTyreSmokeColor == nil then return end
        updatePropsHandlerFn('tyreSmokeColor', lastTyreSmokeColor, function()
            if not currentVehicleProps.mods then
                currentVehicleProps.mods = {}
            end

            if not currentVehicleProps.mods['20'] then
                currentVehicleProps.mods['20'] = true
            end

            currentVehicleProps['tyreSmokeColor'] = lastTyreSmokeColor
        end)
    end)
end

local function isVehicleModelAHSWVehicle(vehModel)
    return ({
        `BRIOSO`,
        `SENTINEL`,
        `HAKUCHOU2`,
        `TURISMO2`,
        `DEVESTE`,
        `BANSHEE`,
        `ARBITERGT`,
        `ASTRON2`,
        `CYCLONE2`,
        `IGNUS2`,
        `S95`,
        `VIGERO2`,
        `FELTZER3`
    })[vehModel] ~= nil
end

local function isModInstalled(modType, modValue, defaultModValue)
    if not currentVehicleProps.mods then
        return false
    end

    local currentModValue = currentVehicleProps.mods[tostring(modType)]
    if currentModValue == nil then
        return defaultModValue == modValue
    end

    return currentModValue == modValue
end

local function makeModsButtonSetter(modType)
    local installedBtn = nil
    local installedModValue = nil

    local function setInstalledButton(btn, modValue)
        btn:removeListeners('buttonPress')

        installedBtn = btn
        installedModValue = modValue

        btn:SetRightText(i18nU('installed'))

        btn:on('buttonPress', function()
            GAME.Notification(i18n('mod_already_installed'))
        end)
    end

    local function setModButton(btn, modValue)
        btn:removeListeners('buttonPress')

        local modPriceIdx = nil

        if type(modValue) == 'boolean' then
            modPriceIdx = modValue and 2 or 1
        else
            modPriceIdx = modValue + 2
        end

        btn:SetRightText(localizePrice(getCurrentVehiclePricePercentage((s.GetModPricePercentages(modType) or {})[modPriceIdx])))

        btn:on('buttonPress', function()
            updatePropsHandlerFn(modType, modValue, function()
                if not currentVehicleProps.mods then
                    currentVehicleProps.mods = {}
                end

                currentVehicleProps.mods[tostring(modType)] = modValue
                GAME.SetEntityProperties(m.currentVehicle, { mods = { [tostring(modType)] = modValue } })

                if installedBtn then
                    setModButton(installedBtn, installedModValue)
                end

                setInstalledButton(btn, modValue)
            end)
        end)
    end

    return setInstalledButton, setModButton
end

local function addArmourMenu()
    local ARMOUR_MOD_TYPE <const> = 16
    local armourCount = GetNumVehicleMods(m.currentVehicle, ARMOUR_MOD_TYPE)

    local armourMenu = SEED.Classes.xMenu('customization_armour_menu', i18nU('armour'), i18n('available_options'), true, false)
    performanceMenu:AddSubmenu(armourMenu):SetIcon('shield')

    local setInstalledButton, setModButton = makeModsButtonSetter(ARMOUR_MOD_TYPE)

    for modIndex = -1, armourCount - 1 do
        local armourBtn = armourMenu:AddButton(SEED.GetLabelText('CMOD_ARM_' .. modIndex + 1, true)):SetIcon('shield')

        if not isModInstalled(ARMOUR_MOD_TYPE, modIndex, -1) then
            setModButton(armourBtn, modIndex)
        else
            setInstalledButton(armourBtn, modIndex)
        end
    end
end

local function addEngineMenu()
    local ENGINE_MOD_TYPE <const> = 11
    local engineCount = GetNumVehicleMods(m.currentVehicle, ENGINE_MOD_TYPE)

    local engineMenu = SEED.Classes.xMenu('customization_engine_menu', i18nU('engine'), i18n('available_options'), true, false)
    performanceMenu:AddSubmenu(engineMenu):SetIcon('cog')

    local setInstalledButton, setModButton = makeModsButtonSetter(ENGINE_MOD_TYPE)

    for modIndex = -1, engineCount - 1 do
        local label = modIndex == -1 and i18n('basic_engine') or SEED.GetLabelText('CMOD_ENG_' .. modIndex + 1, true)
        local engineBtn = engineMenu:AddButton(label):SetIcon('cog')

        if not isModInstalled(ENGINE_MOD_TYPE, modIndex, -1) then
            setModButton(engineBtn, modIndex)
        else
            setInstalledButton(engineBtn, modIndex)
        end
    end
end

local function addBrakesMenu()
    local BRAKE_MOD_TYPE <const> = 12
    local brakesCount = GetNumVehicleMods(m.currentVehicle, BRAKE_MOD_TYPE)

    local brakesMenu = SEED.Classes.xMenu('customization_brakes_menu', i18nU('brakes'), i18n('available_options'), true, false)
    performanceMenu:AddSubmenu(brakesMenu):SetIcon('disc')

    local setInstalledButton, setModButton = makeModsButtonSetter(BRAKE_MOD_TYPE)

    for modIndex = -1, brakesCount - 1 do
        local brakeBtn = brakesMenu:AddButton(SEED.GetLabelText('CMOD_BRA_' .. modIndex + 1, true)):SetIcon('disc')

        if not isModInstalled(BRAKE_MOD_TYPE, modIndex, -1) then
            setModButton(brakeBtn, modIndex)
        else
            setInstalledButton(brakeBtn, modIndex)
        end
    end
end

local function addTransmissionMenu()
    local TRANSMISSION_MOD_TYPE <const> = 13
    local transmissionCount = GetNumVehicleMods(m.currentVehicle, TRANSMISSION_MOD_TYPE)

    local transmissionMenu = SEED.Classes.xMenu('customization_transmission_menu', i18nU('transmission'), i18n('available_options'), true, false)
    performanceMenu:AddSubmenu(transmissionMenu):SetIcon('settings-2')

    local setInstalledButton, setModButton = makeModsButtonSetter(TRANSMISSION_MOD_TYPE)

    for modIndex = -1, transmissionCount - 1 do
        local transmissionBtn = transmissionMenu:AddButton(SEED.GetLabelText('CMOD_GBX_' .. modIndex + 1, true)):SetIcon('settings-2')

        if not isModInstalled(TRANSMISSION_MOD_TYPE, modIndex, -1) then
            setModButton(transmissionBtn, modIndex)
        else
            setInstalledButton(transmissionBtn, modIndex)
        end
    end
end

local function addSuspensionMenu()
    local SUSPENSION_MOD_TYPE <const> = 15
    local suspensionsCount = GetNumVehicleMods(m.currentVehicle, SUSPENSION_MOD_TYPE)

    if suspensionsCount > 0 then
        local suspensionMenu = SEED.Classes.xMenu('customization_suspension_menu', i18nU('suspensions'), i18n('available_options'), true, false)
        performanceMenu:AddSubmenu(suspensionMenu):SetIcon('arrow-down-up')

        suspensionMenu:on('open', function()
            SetVehicleMod(m.currentVehicle, SUSPENSION_MOD_TYPE, suspensionMenu.index - 2)
        end)

        local setInstalledButton, setModButton = makeModsButtonSetter(SUSPENSION_MOD_TYPE)

        for modIndex = -1, suspensionsCount - 1 do
            local suspensionBtn = suspensionMenu:AddButton(SEED.GetLabelText('CMOD_SUS_' .. modIndex + 1, true)):SetIcon('move-vertical')

            suspensionBtn:on('hovered', function()
                SetVehicleMod(m.currentVehicle, SUSPENSION_MOD_TYPE, modIndex)
            end)

            if not isModInstalled(SUSPENSION_MOD_TYPE, modIndex, -1) then
                setModButton(suspensionBtn, modIndex)
            else
                setInstalledButton(suspensionBtn, modIndex)
            end
        end
    end
end

local function addTurboMenu()
    local TURBO_MOD_TYPE <const> = 18

    local turboMenu = SEED.Classes.xMenu('customization_turbo_menu', i18nU('turbo'), i18n('available_options'), true, false)
    performanceMenu:AddSubmenu(turboMenu):SetIcon('wind')

    local setInstalledButton, setModButton = makeModsButtonSetter(TURBO_MOD_TYPE)

    local turboOffBtn = turboMenu:AddButton(SEED.GetLabelText('CMOD_TUR_' .. 0)):SetIcon('power-off')
    local turboOnBtn = turboMenu:AddButton(SEED.GetLabelText('CMOD_TUR_' .. 1)):SetIcon('wind')

    local isTurboOn = isModInstalled(TURBO_MOD_TYPE, true, false)
    if isTurboOn then
        setInstalledButton(turboOnBtn, true)
        setModButton(turboOffBtn, false)
    else
        setInstalledButton(turboOffBtn, false)
        setModButton(turboOnBtn, true)
    end
end

local function loadPerformanceMenu()
    performanceMenu:Reset()

    addArmourMenu()
    addEngineMenu()
    addBrakesMenu()
    addTransmissionMenu()
    addSuspensionMenu()
    addTurboMenu()
end

local function loadCustomizationMenu()
    customizationMenu:Reset()
    customizationMenu:AddSubmenu(bodyMenu):SetIcon('car')
    customizationMenu:AddSubmenu(performanceMenu):SetIcon('gauge')
    customizationMenu:AddSubmenu(wheelsMenu):SetIcon('circle-dot')
    customizationMenu:AddSubmenu(othersMenu):SetIcon('ellipsis'):SetDescription(i18n('others_desc'))
end

function m.OpenCustomization(vehicle, vehicleProps, vehicleMonetaryValue, updateProps)
    m.currentVehicle = vehicle
    currentVehicleProps = vehicleProps
    currentVehiclePrice = vehicleMonetaryValue
    updatePropsHandlerFn = updateProps

    loadCustomizationMenu()
    loadBodyMenu()
    loadWheelsMenu()
    loadPerformanceMenu()
    loadOthersMenu()

    return customizationMenu
end

m:OnStart(function()
    customizationMenu = SEED.Classes.xMenu('customization_menu', i18nU('customization'), i18n('available_options'), true, false)
    bodyMenu = SEED.Classes.xMenu('customization_body_menu', i18n('layouts.words.bodywork'), i18n('available_options'), true, false)
    performanceMenu = SEED.Classes.xMenu('customization_performance_menu', i18nU('performances'), i18n('available_options'), true, false)
    wheelsMenu = SEED.Classes.xMenu('customization_wheels_menu', i18nU('wheels'), i18n('available_options'), true, false)
    othersMenu = SEED.Classes.xMenu('customization_others_menu', i18n('others'), i18n('available_options'), true, false)
end)
