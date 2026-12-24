--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("crafting-gta5")

local items = iAm('items')

local itemCategoriesPickerMenu = nil
local itemPickerMenu = nil

local itemPickRequest = nil

local itemCategoriesList = {}
local activeCategory = 0

local function handleInputNumber(name, params)
    if not params then
        params = { minCharacters = 1, maxCharacters = 30 }
    end

    params.type = "number"

    local inputBox = SEED.Classes.InputBox(name, params)
    local p = promise.new()

    inputBox:on("confirmed", function(result)
        local normalizedResult = tonumber(result)
        if normalizedResult < 1 then
            GAME.Notification("~r~Quantitée invalide")
            return
        end

        inputBox:Close()
        p:resolve(normalizedResult)
    end)

    inputBox:on("cancelled", function()
        p:resolve(nil)
    end)

    return Citizen.Await(p)
end

local function renderItemButtons(menu, items, additionalMenuToClose)
    for i = 1, #items do
        local item = items[i]
        local itemBtn = menu:AddButton(item.label):SetIcon("package"):SetDescription(("ID: %s\nPoids: %.4fkg\nUnique: %s"):format(item.name, item.weight, item.isUnique and "Oui" or "Non"))
        itemBtn:on("buttonPress", function()
            if not itemPickRequest then
                return
            end

            local amount = 1
            if not item.isUnique and itemPickRequest.amountSelection then
                local _amount = handleInputNumber("Quantité", { minCharacters = 1, maxCharacters = 10, placeholder = "1" })
                if _amount == nil or not itemPickRequest then
                    return
                end

                amount = _amount
            end

            if itemPickRequest.p ~= nil then
                itemPickRequest.p:resolve({ item = item, amount = amount })
                itemPickRequest = nil

                menu:Show(false, false)

                if additionalMenuToClose then
                    additionalMenuToClose:Show(false, false)
                end

                return
            end

            if itemPickRequest.onPick ~= nil then
                itemPickRequest.onPick(item, amount)
            end
        end)
    end
end

local ATTACHMENT_CATEGORY <const> = "weapon_component"

local searchAttachments = false

local function loadItemPickerMenu(menu, items)
    menu:Reset()

    if items then
        local searchButton = menu:AddButton("Annuler la recherche")
        searchButton:on("buttonPress", function()
            loadItemPickerMenu(menu)
            menu:Refresh()
        end)

        menu:AddSeparator()
        renderItemButtons(menu, items)
    else
        local searchInput = menu:AddInput("Rechercher", nil, "Saisir le nom d'un item"):SetIcon("search"):SetMinLength(1)
        searchInput:on("inputChange", function(value)
            local searchedItems = {}
            local searchedItemsLen = 0
            local searchLowered = value:lower()

            for i = 1, #itemCategoriesList do
                local category = itemCategoriesList[i]
                local items = category.items

                for j = 1, #items do
                    local item = items[j]
                    local skipped = not searchAttachments and item.category == ATTACHMENT_CATEGORY

                    if not skipped and (string.find(item.label:lower(), searchLowered, 1, true) or string.find(item.name, searchLowered, 1, true)) then
                        searchedItemsLen = searchedItemsLen + 1
                        searchedItems[searchedItemsLen] = item
                    end
                end
            end

            loadItemPickerMenu(menu, searchedItems)
            menu:Refresh()
        end)

        menu:AddCheckbox("Chercher les attachments", searchAttachments, "Inclut les accessoires d'armes dans la recherche"):SetIcon("crosshair"):on("checkboxChange", function(checked)
            searchAttachments = checked
        end)

        menu:AddSeparator()

        for i = 1, #itemCategoriesList do
            local category = itemCategoriesList[i]
            itemPickerMenu:AddButton(category.name):SetIcon("folder"):SetRightText("➤"):on("buttonPress", function()
                activeCategory = i
                menu:SwitchTo(itemCategoriesPickerMenu)
            end)
        end
    end
end

function m.CreateItemPickerMenu()
    itemCategoriesPickerMenu = SEED.Classes.xMenu("crafting_item_categories_menu", "Séléction d'item", "Liste des items")
    itemCategoriesPickerMenu:on("beforeOpening", function()
        if activeCategory > 0 and activeCategory <= #itemCategoriesList then
            itemCategoriesPickerMenu:Reset()
            local items = itemCategoriesList[activeCategory].items
            renderItemButtons(itemCategoriesPickerMenu, items, itemPickerMenu)
        end
    end)

    itemCategoriesPickerMenu:on("close", function()
        activeCategory = 0
    end)

    itemPickerMenu = SEED.Classes.xMenu("crafting_item_picker_menu", "Sélection d'item", "Liste des catégories")
    itemPickerMenu:on("beforeOpening", function()
        if #itemCategoriesList == 0 then
            local p = promise.new()

            local _items = items.GetServerItems() or {}
            if #_items == 0 then
                GAME.Notification("~r~La liste des items n'est pas disponible")
            end

            local _itemsByCategories = {}
            local _itemCategoriesList = {}

            local function ensureItemCategory(categoryId)
                local items = _itemsByCategories[categoryId]
                if not items then
                    items = {}
                    _itemsByCategories[categoryId] = items
                end

                return items
            end

            for i = 1, #_items do
                local item = _items[i]
                local categoryId = GlobalCFG.ItemsCategoriesNames[item.category] and item.category or "other"
                local items = ensureItemCategory(categoryId)
                items[#items + 1] = item
            end

            for categoryId, items in pairs(_itemsByCategories) do
                if #items <= 2 then
                    _itemsByCategories[categoryId] = nil

                    local otherItems = ensureItemCategory("other")

                    for i = 1, #items do
                        otherItems[#otherItems + 1] = items[i]
                    end
                end
            end

            for categoryId, items in pairs(_itemsByCategories) do
                local categoryName = GlobalCFG.ItemsCategoriesNames[categoryId]
                _itemCategoriesList[#_itemCategoriesList + 1] = { name = i18n(categoryName), items = items }

                table.sort(items, function(a, b)
                    return a.label < b.label
                end)
            end

            table.sort(_itemCategoriesList, function(a, b)
                return a.name < b.name
            end)

            itemCategoriesList = _itemCategoriesList
            p:resolve()

            Citizen.Await(p)
        end
        loadItemPickerMenu(itemPickerMenu)
    end)
end

function m.PickItem(menu, request)
    local p = promise.new()
    itemPickRequest = {
        amountSelection = request.amountSelection,
        p = p
    }

    menu:SwitchTo(itemPickerMenu)
    return Citizen.Await(p)
end

function m.PickItems(menu, onPick, request)
    itemPickRequest = {
        amountSelection = request.amountSelection,
        onPick = onPick
    }

    menu:SwitchTo(itemPickerMenu)
end
