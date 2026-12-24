--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local ERRORS <const> = {
    [0x1] = i18nU('generic_error'),
    [0x2] = i18nU('jammer_needs_wall'),
    [0x3] = i18nU('jammer_too_far'),
    [0x4] = i18nU('jammer_gone'),
    [0x5] = i18nU('jammer_destroy_cancelled'),
}

function m.GetErrorMessage(errorCode)
    return ERRORS[errorCode] or ERRORS[0x1]
end

local adminMod = Modules.Get('admin')
local statuses = Modules.Get('statuses-gta5')
local inventoryMod = Modules.Get('inventory')

local ITEM_CREATION_ALLOWED_CATEGORIES <const> = {
    ['documents'] = true,
    ['consumable'] = true,
    ["tool"] = true,
    ['other'] = true
}

local WEAPONS_MANAGED_CATEGORY <const> = 'weapon'

local DEFAULT_WEAPON_REPAIR <const> = 25

local function isWeaponRepairPreset(preset)
    return m.ItemPresets.WEAPON_REPAIR ~= nil and preset == m.ItemPresets.WEAPON_REPAIR
end

local ItemMenuMode <const> = {
    CREATE = 1,
    EDIT = 2
}

local categoriesNames = {}
local categoriesIds = {}

local itemSearch = nil

local currentItem = nil

local currentCategoryItems = {}

local _itemCategoriesList = {}

local function createInputField(menu, label, description, placeholder, inputType, cb, value)
    local input = menu:AddInput(label, value, placeholder, description):SetIcon(inputType == 'number' and 'hash' or 'type')

    input:on('inputChange', function(result)
        if inputType == 'number' then
            local number = tonumber(result)

            if not number then
                input:SetValue(value)
                return
            end

            result = number
        end

        cb(input, result)
    end)

    return input
end

local function getSortedEnum(enum)
    local sortedEnum = {}

    for k, v in pairs(enum) do
        sortedEnum[#sortedEnum + 1] = { k, v }
    end

    table.sort(sortedEnum, function(a, b)
        return a[2] < b[2]
    end)

    return sortedEnum
end

local function getObjectModelLabel(item)
    if item.objectModelKey then
        return item.objectModelKey
    end

    if item.objectModel then
        return i18n("custom")
    end

    local model = inventoryMod.GetItemObjectModel(item.name or '')
    if not model then
        return i18n("items_admin_model_default")
    end

    if inventoryMod.ITEM_PROPS and inventoryMod.ITEM_PROPS[item.name] then
        return item.name
    end

    return adminMod.GetObjectNameFromHash(model) or i18n("items_admin_model_builtin")
end

local function toPlainVector(vector)
    return { x = vector.x, y = vector.y, z = vector.z }
end

local function getPresetAnimAsCustom(preset, item)
    local animFn = statuses.ConsumablesAnimsPresets[preset] or statuses.ConsumablesAnimsPresets[statuses.ConsumablesAnimPresets.EAT]
    local anim = animFn(statuses.GetConsumableObjectModel(item.name or '', item.objectModel))
    local prop = anim.prop

    return {
        dict = anim.dict,
        name = anim.name,
        flag = anim.flag,
        minDuration = anim.minDuration,
        prop = {
            model = prop.model,
            offset = toPlainVector(prop.options.offset),
            rotation = toPlainVector(prop.options.rotation),
            boneTag = prop.options.boneTag
        }
    }
end

local function getDefaultItem()
    return {
        isUnique = false,
        canRemove = true,
        isIllegal = false,
        weight = 0,
        category = categoriesIds[1],
        preset = m.ItemPresets.NONE,
        isCustomItem = true
    }
end

local function getItemCategory(item)
    local categoryId = GlobalCFG.ItemsCategoriesNames[item.category] and item.category or 'other'
    local categoryName = i18n(GlobalCFG.ItemsCategoriesNames[categoryId])

    for i = 1, #_itemCategoriesList, 1 do
        if _itemCategoriesList[i].name == categoryName then
            return categoryName
        end
    end

    return i18n(GlobalCFG.ItemsCategoriesNames['other'])
end

local function addItemToCategory(item)
    local categoryName = getItemCategory(item)
    if not categoryName then
        return false
    end

    for i = 1, #_itemCategoriesList, 1 do
        local itemCategoriesList = _itemCategoriesList[i]
        if itemCategoriesList.name == categoryName then
            itemCategoriesList.items[#itemCategoriesList.items + 1] = item
            table.sort(itemCategoriesList.items, function(a, b)
                return a.label < b.label
            end)

            return true
        end
    end

    return false
end

local function removeItemFromCategory(item)
    for i = 1, #_itemCategoriesList, 1 do
        local itemCategoriesList = _itemCategoriesList[i]
        for j = #itemCategoriesList.items, 1, -1 do
            if itemCategoriesList.items[j].name == item.name then
                table.remove(itemCategoriesList.items, j)
                return true
            end
        end
    end

    return false
end

local serverItems = nil
local canRefreshItems = true

m:OnNet('admin:sendItems', function(items)
    serverItems = items
end)

m:OnNet('admin:invalidateItemsCache', function()
    serverItems = nil
    canRefreshItems = true
end)

function m.GetServerItems()
    if not serverItems then
        if canRefreshItems then
            canRefreshItems = false
            m:EmitServer('admin:getItems')

            GAME.Notification(i18n("items_admin_loading"))
        end

        while not serverItems do
            Wait(100)
        end
        return serverItems
    end

    return serverItems
end

local function loadItemCategories()
    local srvItems = m.GetServerItems()
    local _itemsByCategories = {}
    local itemCategoriesList = {}

    local function ensureItemCategory(categoryId)
        local items = _itemsByCategories[categoryId]
        if not items then
            items = {}
            _itemsByCategories[categoryId] = items
        end

        return items
    end

    for i = 1, #srvItems do
        local item = srvItems[i]

        if item.category ~= WEAPONS_MANAGED_CATEGORY then
            local categoryId = GlobalCFG.ItemsCategoriesNames[item.category] and item.category or 'other'
            local items = ensureItemCategory(categoryId)
            items[#items + 1] = item
        end
    end

    for categoryId, items in pairs(_itemsByCategories) do
        if #items <= 2 then
            _itemsByCategories[categoryId] = nil

            local otherItems = ensureItemCategory('other')

            for i = 1, #items do
                otherItems[#otherItems + 1] = items[i]
            end
        end
    end

    for categoryId, items in pairs(_itemsByCategories) do
        local categoryName = GlobalCFG.ItemsCategoriesNames[categoryId]
        itemCategoriesList[#itemCategoriesList + 1] = { name = i18n(categoryName), items = items }

        table.sort(items, function(a, b)
            return (a.label or a.name or '') < (b.label or b.name or '')
        end)
    end

    table.sort(itemCategoriesList, function(a, b)
        return a.name < b.name
    end)

    _itemCategoriesList = itemCategoriesList
end

function m.GetItemCategoriesList()
    if #_itemCategoriesList == 0 then
        loadItemCategories()
    end

    return _itemCategoriesList
end

local function loadMainMenu(menu, itemCreationMenu, categoryItemsMenu)
    menu:Reset()

    local addItemBtn = menu:AddButton(i18n("items_admin_create_item")):SetRightText('➤'):SetIcon('plus')
    addItemBtn:on('buttonPress', function()
        currentItem = getDefaultItem()
        menu:SwitchTo(itemCreationMenu)
    end)

    local searchInput = menu:AddInput(i18n("search"), nil, i18n("item_name")):SetIcon('search'):SetMinLength(1)
    searchInput:on('inputChange', function(value)
        searchInput:SetValue(nil)

        itemSearch = value:lower()
        menu:SwitchTo(categoryItemsMenu)
    end)

    local itemCategoriesList = m.GetItemCategoriesList()
    for i = 1, #itemCategoriesList do
        local category = itemCategoriesList[i]

        menu:AddButton(category.name):SetRightText('➤'):SetIcon('folder'):on('buttonPress', function()
            itemSearch = nil
            currentCategoryItems = category.items
            menu:SwitchTo(categoryItemsMenu)
        end)
    end

    menu:Refresh()
end

local function loadItemsMenu(menu, itemEditionMenu)
    menu:Reset()

    if itemSearch then
        local searchButton = menu:AddButton(i18n("cancel_the_search")):SetIcon('x')
        searchButton:on('buttonPress', function()
            itemSearch = nil
            menu:Show(false)
        end)

        local itemCategoriesList = m.GetItemCategoriesList()
        currentCategoryItems = {}

        for i = 1, #itemCategoriesList do
            local category = itemCategoriesList[i]
            local items = category.items

            for j = 1, #items do
                local item = items[j]

                if string.find(item.label:lower(), itemSearch, 1, true) or string.find(item.name:lower(), itemSearch, 1, true) then
                    currentCategoryItems[#currentCategoryItems + 1] = item
                end
            end
        end
    end

    for _, _item in pairs(currentCategoryItems) do
        local btn = menu:AddButton(_item.label, i18n("items_admin_item_button_desc", _item.name))
        btn:SetIcon('square-pen')
        btn:on('buttonPress', function()
            currentItem = _item
            menu:SwitchTo(itemEditionMenu)
        end)
    end

    menu:Refresh()
end

local function loadItemMenu(menu, mode)
    local categoryListIndex = 1

    local sortedPresetsEnum = getSortedEnum(m.ItemPresets)
    local presetsLabels = {}

    for i = 1, #sortedPresetsEnum do
        presetsLabels[i] = m.ItemPresetsLabels[sortedPresetsEnum[i][2]]
    end

    local sortedAnimsEnum = getSortedEnum(statuses.ConsumablesAnimPresets)
    local animsPresetsIds, animsPresetsLabels = {}, {}

    for i = 1, #sortedAnimsEnum do
        animsPresetsIds[i] = sortedAnimsEnum[i][2]
        animsPresetsLabels[i] = statuses.ConsumablesAnimPresetsLabels[sortedAnimsEnum[i][2]]
    end

    local function refreshMenu(keepIndex)
        menu:Reset(keepIndex)

        if currentItem.isCustomItem then
            createInputField(menu, i18n("items_admin_custom_id"), i18n("items_admin_custom_id_desc"), i18n("items_admin_item_id"), 'text', function(input, result)
                if mode == ItemMenuMode.EDIT then
                    currentItem.originalName = currentItem.originalName or currentItem.name
                end

                currentItem.name = result
            end, currentItem.name)
        else
            menu:AddInput(i18n("items_admin_permanent_id"), currentItem.name, nil, i18n("items_admin_permanent_id_desc")):SetIcon('lock'):SetLocked(true)
        end

        createInputField(menu, i18n("items_admin_icon_id"), i18n("items_admin_icon_id_desc"), i18n("items_admin_icon_id"), 'text', function(input, result)
            currentItem.icon = result
        end, currentItem.icon)

        createInputField(menu, i18n("layouts.words.name"), i18n("items_admin_name_desc"), i18n("item_name"), 'text', function(input, result)
            currentItem.label = result
        end, currentItem.label)

        createInputField(menu, i18n("description"), i18n("items_admin_item_description"), i18n("items_admin_item_description"), "text", function(input, result)
            currentItem.description = result
        end, currentItem.description)

        createInputField(menu, i18n("weight"), i18n("items_admin_weight_desc"), i18n("items_admin_weight_placeholder"), 'number', function(input, result)
            if result <= 0 then
                GAME.Notification(i18n("items_admin_weight_positive"))
                input:SetValue(tostring(currentItem.weight or 0))
                return
            end

            currentItem.weight = result
        end, tostring(currentItem.weight or 0))

        menu:AddCheckbox(i18n("unique"), currentItem.isUnique, i18n("items_admin_unique_desc")):SetIcon('gem'):on('checkboxChange', function(checked)
            currentItem.isUnique = checked
        end)

        createInputField(menu, i18n("limit"), i18n("items_admin_limit_desc"), i18n("items_admin_item_limit"), 'number', function(input, result)
            if result < 0 then
                GAME.Notification(i18n("items_admin_limit_not_negative"))
                input:SetValue(tostring(currentItem.limit or 0))
                return
            end

            currentItem.limit = (result ~= 0) and result or nil
        end, tostring(currentItem.limit or 0))

        menu:AddButton(i18n("object_model")):SetIcon('box'):on('buttonPress', function()
            adminMod.OpenObjectPickerMenu(function(model, modelKey)
                currentItem.objectModel = model
                currentItem.objectModelKey = modelKey

                GAME.Notification(i18n("items_admin_model_selected"))
            end, menu)
        end):SetRightText(getObjectModelLabel(currentItem))

        if m.OpenHandPlacer then
            menu:AddButton(i18n("items_admin_hand_placement"), i18n("items_admin_hand_placement_desc"))
                :SetIcon('hand')
                :SetRightText(currentItem.handPlacement and i18n("items_admin_hand_placement_custom") or i18n("items_admin_hand_placement_default"))
                :on('buttonPress', function()
                    m.OpenHandPlacer(menu, currentItem, function(placement)
                        currentItem.handPlacement = placement
                    end)
                end)
        end

        if currentItem.preset == m.ItemPresets.NONE then
            local categoryId = GlobalCFG.ItemsCategoriesNames[currentItem.category] and currentItem.category or 'other'
            for i = 1, #categoriesNames, 1 do
                if categoriesIds[i] == categoryId then
                    categoryListIndex = i
                    break
                end
            end

            menu:AddList(i18n("category"), categoriesNames, nil, categoryListIndex):SetIcon('folder'):on('listChange', function(listIndex)
                categoryListIndex = listIndex
                currentItem.category = categoriesIds[categoryListIndex]
            end)
        end

        menu:AddCheckbox(i18n("droppable"), currentItem.canRemove, i18n("items_admin_removable_desc")):SetIcon('arrow-right-left'):on('checkboxChange', function(checked)
            currentItem.canRemove = checked
        end)

        menu:AddCheckbox(i18n("illegal"), currentItem.isIllegal, i18n("items_admin_illegal_desc")):SetIcon('ban'):on('checkboxChange', function(checked)
            currentItem.isIllegal = checked
        end)

        menu:AddList(i18n("preset"), presetsLabels, nil, currentItem.preset and (currentItem.preset + 1) or 1):SetIcon('sliders-horizontal'):on('listChange', function(listIndex)
            currentItem.preset = sortedPresetsEnum[listIndex][2]

            if currentItem.preset == m.ItemPresets.CONSUMABLE then
                currentItem.category = 'consumable'
                currentItem.statuses = {}

                for _, id in ipairs(statuses.GetConsumableStatusTypes()) do
                    currentItem.statuses[id] = 0
                end

                currentItem.healthCooldown = 0
                currentItem.consumableAnimPreset = animsPresetsIds[1]
                currentItem.consumableAnim = nil
            else
                currentItem.statuses = nil
                currentItem.healthCooldown = nil
                currentItem.consumableAnimPreset = nil
                currentItem.consumableAnim = nil
            end

            if isWeaponRepairPreset(currentItem.preset) then
                currentItem.category = 'tool'
                currentItem.weaponRepair = currentItem.weaponRepair or DEFAULT_WEAPON_REPAIR
            else
                currentItem.weaponRepair = nil
            end

            refreshMenu(true)
        end)

        if isWeaponRepairPreset(currentItem.preset) then
            createInputField(menu, i18n("items_admin_weapon_repair"), i18n("items_admin_weapon_repair_desc"), nil, 'number', function(input, result)
                if result < 1 or result > 100 then
                    GAME.Notification(i18n("items_admin_weapon_repair_invalid"))
                    input:SetValue(tostring(currentItem.weaponRepair or DEFAULT_WEAPON_REPAIR))
                    return
                end

                currentItem.weaponRepair = result
            end, tostring(currentItem.weaponRepair or DEFAULT_WEAPON_REPAIR)):SetIcon('wrench')
        end

        if currentItem.preset == m.ItemPresets.CONSUMABLE then
            currentItem.statuses = currentItem.statuses or {}

            for _, id in ipairs(statuses.GetConsumableStatusTypes()) do
                local isHealth <const> = id == statuses.HEALTH_STATUS
                local statusName <const> = i18nU(id)
                local gainDesc <const> = isHealth and i18n("items_admin_health_gain_desc") or i18n("items_admin_status_gain_desc", statusName)

                createInputField(menu, statusName, gainDesc, nil, 'number', function(input, result)
                    if result < 0 then
                        GAME.Notification(i18n("items_admin_percent_not_negative"))
                        input:SetValue(tostring(currentItem.statuses[id] or 0))
                        return
                    end

                    currentItem.statuses[id] = result
                    refreshMenu(true)
                end, tostring(currentItem.statuses[id] or 0)):SetIcon(isHealth and 'heart-pulse' or 'hash')
            end

            if (currentItem.statuses[statuses.HEALTH_STATUS] or 0) > 0 then
                createInputField(menu, i18n("items_admin_heal_cooldown"), i18n("items_admin_heal_cooldown_desc"), nil, 'number', function(input, result)
                    if result < 0 then
                        GAME.Notification(i18n("items_admin_heal_cooldown_not_negative"))
                        input:SetValue(tostring(currentItem.healthCooldown or 0))
                        return
                    end

                    currentItem.healthCooldown = result
                end, tostring(currentItem.healthCooldown or 0)):SetIcon('timer')
            end

            local customAnimIndex <const> = #animsPresetsIds + 1
            local animLabels <const> = { table.unpack(animsPresetsLabels) }
            animLabels[customAnimIndex] = i18n("items_admin_consumable_anim_custom")

            menu:AddList(i18n("items_admin_anim_preset"), animLabels, nil, currentItem.consumableAnim and customAnimIndex or ((currentItem.consumableAnimPreset or animsPresetsIds[1]) + 1)):SetIcon('person-standing'):on('listChange', function(listIndex)
                if listIndex == customAnimIndex then
                    currentItem.consumableAnim = currentItem.consumableAnim or getPresetAnimAsCustom(currentItem.consumableAnimPreset, currentItem)
                else
                    currentItem.consumableAnim = nil
                    currentItem.consumableAnimPreset = animsPresetsIds[listIndex]
                end

                refreshMenu(true)
            end)

            local anim = currentItem.consumableAnim

            if anim then
                createInputField(menu, i18n("items_admin_hand_anim_dict"), i18n("items_admin_consumable_anim_dict_desc"), nil, 'text', function(input, result)
                    if not DoesAnimDictExist(result) then
                        GAME.Notification(i18n("items_admin_hand_anim_invalid"))
                        input:SetValue(anim.dict)
                        return
                    end

                    anim.dict = result
                end, anim.dict):SetIcon('person-standing')

                createInputField(menu, i18n("items_admin_hand_anim_clip"), i18n("items_admin_consumable_anim_clip_desc"), nil, 'text', function(input, result)
                    anim.name = result
                end, anim.name):SetIcon('person-standing')

                createInputField(menu, i18n("items_admin_consumable_anim_flag"), i18n("items_admin_consumable_anim_flag_desc"), nil, 'number', function(input, result)
                    if result < 0 or result > 65535 or result % 1 ~= 0 then
                        GAME.Notification(i18n("items_admin_consumable_anim_invalid"))
                        input:SetValue(tostring(anim.flag))
                        return
                    end

                    anim.flag = result
                end, tostring(anim.flag)):SetIcon('flag')

                createInputField(menu, i18n("items_admin_consumable_anim_duration"), i18n("items_admin_consumable_anim_duration_desc"), nil, 'number', function(input, result)
                    if result < 500 or result > 120000 then
                        GAME.Notification(i18n("items_admin_consumable_anim_invalid"))
                        input:SetValue(tostring(anim.minDuration))
                        return
                    end

                    anim.minDuration = result
                end, tostring(anim.minDuration)):SetIcon('timer')

                menu:AddCheckbox(i18n("items_admin_consumable_prop"), anim.prop ~= nil, i18n("items_admin_consumable_prop_desc")):SetIcon('box'):on('checkboxChange', function(checked)
                    anim.prop = checked and getPresetAnimAsCustom(currentItem.consumableAnimPreset, currentItem).prop or nil
                    refreshMenu(true)
                end)

                local prop = anim.prop

                if prop and m.OpenHandPlacer then
                    menu:AddButton(i18n("items_admin_consumable_prop_place"), i18n("items_admin_consumable_prop_place_desc")):SetIcon('move-3d'):on('buttonPress', function()
                        m.OpenHandPlacer(menu, currentItem, function(placement)
                            prop.offset, prop.rotation, prop.boneTag = placement.offset, placement.rotation, placement.boneTag
                        end, {
                            model = currentItem.objectModel or inventoryMod.GetItemOwnObjectModel(currentItem.name or '') or prop.model,
                            start = {
                                offset = vec3(prop.offset.x, prop.offset.y, prop.offset.z),
                                rotation = vec3(prop.rotation.x, prop.rotation.y, prop.rotation.z),
                                boneTag = prop.boneTag
                            },
                            anim = { dict = anim.dict, clip = anim.name }
                        })
                    end)
                end
            end
        end

        if mode == ItemMenuMode.EDIT then
            menu:AddButton(i18n("save_changes")):SetIcon('save'):on('buttonPress', function()
                m:EmitServerCb('admin:editItem', function(errorCode)
                    if errorCode then
                        GAME.Notification(ERRORS[errorCode])
                        return
                    end

                    currentItem.originalName = nil
                    removeItemFromCategory(currentItem)
                    addItemToCategory(currentItem)

                    GAME.Notification(i18n("items_admin_item_updated"))
                    menu:Show(false)
                end, currentItem)
            end)

            if currentItem.isCustomItem then
                menu:AddButton(i18nU("delete"), i18n("items_admin_delete_desc"))
                    :SetIcon('triangle-alert')
                    :on('buttonPress', function()
                        local itemName = currentItem.originalName or currentItem.name
                        local inputBox = SEED.Classes.InputBox(i18n("items_admin_type_to_delete", itemName), { maxCharacters = #itemName })
                        inputBox:on('confirmed', function(result)
                            inputBox:Close()

                            if result ~= itemName then
                                GAME.Notification(i18n("items_admin_name_mismatch"))
                                return
                            end

                            m:EmitServerCb('admin:deleteAdditionalItem', function(errorCode)
                                if errorCode then
                                    GAME.Notification(ERRORS[errorCode])
                                    return
                                end

                                removeItemFromCategory(currentItem)
                                menu:Show(false)

                                GAME.Notification(i18n("items_admin_item_deleted"))
                            end, itemName)
                        end)
                    end)
            else
                menu:AddButton(i18n("items_admin_restore_default")):SetIcon('rotate-ccw'):on('buttonPress', function()
                    m:EmitServerCb('admin:deleteAdditionalItem', function(errorCode, originalItem)
                        if errorCode or not originalItem then
                            GAME.Notification(ERRORS[errorCode])
                            return
                        end

                        removeItemFromCategory(currentItem)

                        currentItem.preset = originalItem.preset
                        currentItem.label = originalItem.label
                        currentItem.description = originalItem.description
                        currentItem.icon = originalItem.icon
                        currentItem.weight = originalItem.weight
                        currentItem.isUnique = originalItem.isUnique
                        currentItem.category = originalItem.category
                        currentItem.limit = originalItem.limit
                        currentItem.canRemove = originalItem.canRemove
                        currentItem.isIllegal = originalItem.isIllegal
                        currentItem.objectModel = originalItem.objectModel
                        currentItem.objectModelKey = originalItem.objectModelKey
                        currentItem.handPlacement = originalItem.handPlacement
                        currentItem.consumableAnim = nil
                        currentItem.weaponRepair = nil

                        addItemToCategory(originalItem)
                        GAME.Notification(i18n("items_admin_item_reset"))
                        menu:Show(false)
                    end, currentItem.name)
                end)
            end
        elseif mode == ItemMenuMode.CREATE then
            menu:SetActionButton({ label = i18n("create"), icon = 'plus' }):on('buttonPress', function()
                if (not currentItem.name or currentItem.name == '') or (not currentItem.label or currentItem.label == '') then
                    GAME.Notification(i18n("items_admin_missing_infos"))
                    return
                end

                m:EmitServerCb('admin:createItem', function(errorCode)
                    if errorCode then
                        GAME.Notification(ERRORS[errorCode])
                        return
                    end

                    addItemToCategory(currentItem)
                    categoryListIndex = 1
                    menu:Show(false)

                    GAME.Notification(i18n("items_admin_item_created"))
                end, currentItem)
            end)
        end

        menu:Refresh()
    end

    refreshMenu(false)
end

adminMod:OnStarted(function()
    for id, name in pairs(GlobalCFG.ItemsCategoriesNames) do
        if not ITEM_CREATION_ALLOWED_CATEGORIES[id] then
            goto skip
        end

        categoriesIds[#categoriesIds + 1] = id
        categoriesNames[#categoriesNames + 1] = i18n(name)

        ::skip::
    end

    local createdItemsMenu = SEED.Classes.xMenu('admin_created_items_list', i18n("items_admin_management"), i18n("items_admin_created_categories"))
    local categoryItemsMenu = SEED.Classes.xMenu('admin_category_items_list', i18n("items"), i18n("items_admin_created_list"))
    local itemCreationMenu = SEED.Classes.xMenu('admin_items_creation', i18n("create"), i18n("available_options"))
    local itemEditionMenu = SEED.Classes.xMenu('admin_items_edition', i18n("items_admin_edit"), i18n("available_options"))

    itemCreationMenu:on('beforeOpening', function()
        if not currentItem then
            currentItem = getDefaultItem()
        end

        loadItemMenu(itemCreationMenu, ItemMenuMode.CREATE)
    end)

    itemEditionMenu:on('beforeOpening', function()
        if currentItem then
            loadItemMenu(itemEditionMenu, ItemMenuMode.EDIT)
        end
    end)

    categoryItemsMenu:on('beforeOpening', function()
        loadItemsMenu(categoryItemsMenu, itemEditionMenu)
    end)

    createdItemsMenu:on('beforeOpening', function()
        loadMainMenu(createdItemsMenu, itemCreationMenu, categoryItemsMenu)
    end)

    adminMod.adminServerManagementMenu:AddButton(i18n("items_admin_management")):SetRightText('➤'):SetIcon('pencil'):on('buttonPress', function()
        if not CPlayer.HasPermission('create_items') then
            GAME.Notification(i18n('not_enough_perms'))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(createdItemsMenu)
    end)
end)
