--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local drugsMod = Modules.Get('drugs-gta5')

local HOTBAR_DELAY_MS = 500
local hotbarLastKeyPress = 0

m.hotbarKeysInfos = {
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } },
    { itemUid = nil, htmlInfo = { icon = nil, label = nil } }
}

function m.GetHotbarUIMessage()
    local hotbar = {}

    for keyIdx = 1, #m.hotbarKeysInfos do
        local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]

        if hotbarKeyInfos and hotbarKeyInfos.itemUid then
            hotbar[tostring(keyIdx)] = {
                label = hotbarKeyInfos.htmlInfo.label,
                icon = hotbarKeyInfos.htmlInfo.icon
            }
        end
    end

    return hotbar
end

local function hotbarKeyPressed(keyIdx)
    if not m.isOpenable or hotbarLastKeyPress + HOTBAR_DELAY_MS > GetGameTimer() then
        return
    end

    local inventory = CPlayer.GetCharacterInventory()
    if inventory and inventory.slots then
        local slotInvItem = inventory:GetItemAtSlot(keyIdx)
        if not slotInvItem or slotInvItem.amount == 0 then
            return
        end

        hotbarLastKeyPress = GetGameTimer()
        m.RunInventoryItemAction(inventory, slotInvItem, slotInvItem:GetUID(), 'use')
        return
    end

    local hotbarKeyInfos = m.hotbarKeysInfos[keyIdx]
    if not hotbarKeyInfos or not hotbarKeyInfos.itemUid then
        return
    end

    local name, uniqueId = m.UnpackItemUid(hotbarKeyInfos.itemUid)
    local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
    if invItemIdx == -1 or invItem.amount == 0 then
        return
    end

    hotbarLastKeyPress = GetGameTimer()
    m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, hotbarKeyInfos.itemUid, 'use')
end

if IS_GTA5 then
    local hotbarInputs = {
        { idx = 1, name = 'hotbar_1', label = i18n('inventory_hotbar_slot', 1), mapper = 'KEYBOARD', key = '1' },
        { idx = 2, name = 'hotbar_2', label = i18n('inventory_hotbar_slot', 2), mapper = 'KEYBOARD', key = '2' },
        { idx = 3, name = 'hotbar_3', label = i18n('inventory_hotbar_slot', 3), mapper = 'KEYBOARD', key = '3' },
        { idx = 4, name = 'hotbar_4', label = i18n('inventory_hotbar_slot', 4), mapper = 'KEYBOARD', key = '4' },
        { idx = 5, name = 'hotbar_5', label = i18n('inventory_hotbar_slot', 5), mapper = 'KEYBOARD', key = '5' }
    }

    for i = 1, #hotbarInputs do
        local hotbarInput = hotbarInputs[i]
        local inKey = ('+%s'):format(hotbarInput.name)
        local outKey = ('-%s'):format(hotbarInput.name)

        GAME.RegisterControl(hotbarInput.name, hotbarInput.label, { hotbarInput.mapper, hotbarInput.key }):on('pressed', function()
            if SEED.IsAnyFrameFocused() then return end
            if CPlayer().Dead then return end
            hotbarKeyPressed(hotbarInput.idx)
        end)

        TriggerEvent('chat:removeSuggestion', ('/%s'):format(inKey))
        TriggerEvent('chat:removeSuggestion', ('/%s'):format(outKey))
    end

    m:Thread(function()
        while true do
            DisableControlAction(0, 37 , false)
            DisableControlAction(0, 99 , false)
            DisableControlAction(0, 100 , false)

            for controlIdx = 157, 165 do
                DisableControlAction(0, controlIdx , false)
            end

            Wait(0)
        end
    end)
elseif IS_RDR3 then
    local hotbarInputs = {
        { idx = 1, name = 'hotbar_1', label = i18n('inventory_hotbar_slot', 1), control = `INPUT_SELECT_QUICKSELECT_SIDEARMS_LEFT` },
        { idx = 2, name = 'hotbar_2', label = i18n('inventory_hotbar_slot', 2), control = `INPUT_SELECT_QUICKSELECT_DUALWIELD` },
        { idx = 3, name = 'hotbar_3', label = i18n('inventory_hotbar_slot', 3), control = `INPUT_SELECT_QUICKSELECT_SIDEARMS_RIGHT` },
        { idx = 4, name = 'hotbar_4', label = i18n('inventory_hotbar_slot', 4), control = `INPUT_SELECT_QUICKSELECT_UNARMED` },
        { idx = 5, name = 'hotbar_5', label = i18n('inventory_hotbar_slot', 5), control = `INPUT_SELECT_QUICKSELECT_MELEE_NO_UNARMED` }
    }

    m:Thread(function()
        while true do
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SIDEARMS_LEFT`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_DUALWIELD`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SIDEARMS_RIGHT`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_UNARMED`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_MELEE_NO_UNARMED`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_SECONDARY_LONGARM`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_THROWN`, false)
            DisableControlAction(0, `INPUT_SELECT_QUICKSELECT_PRIMARY_LONGARM`, false)

            for i = 1, #hotbarInputs do
                local hotbarInput = hotbarInputs[i]

                if IsDisabledControlJustPressed(0, hotbarInput.control) and not SEED.IsAnyFrameFocused() then
                    hotbarKeyPressed(hotbarInput.idx)
                end
            end

            Wait(0)
        end
    end)
end

if IS_GTA5 and not MATCH_PROJECT('squidgame') then
    local ui = Modules.Get('ui')

    local weapons = Modules.Get('weapons')

    local lastWheelSector = nil
    local lastWheelItem = nil
    local wheelOpenedAt = nil
    local WHEEL_SECTORS <const> = { 'weapons', 'care', 'consumables', 'tools', 'drugs', 'clothes', 'documents', 'misc' }
    local WHEEL_SECTOR_OF <const> = {
        weapon = 'weapons',
        weapon_component = 'weapons',
        medic = 'care',
        health = 'care',
        food = 'consumables',
        drug = 'drugs',
        clothes = 'clothes',
        tool = 'tools',
        device = 'tools',
        work = 'tools',
        documents = 'documents'
    }
    local WHEEL_STACKED_GROUPS <const> = {
        group_thrown = true,
        group_fireextinguisher = true,
        group_petrolcan = true
    }

    local function getCarriedItems()
        local body = CPlayer.GetCharacterInventory()
        local invItems = body and body:GetItems() or {}
        local carried = {}

        for i = 1, #invItems do
            carried[i] = { inventory = invItems[i].parent, invItem = invItems[i] }
        end

        return carried
    end

    local function hasAction(invItem, actionId)
        local actions = invItem.actions
        if not actions then
            return false
        end

        for i = 1, #actions do
            if actions[i].id == actionId then
                return true
            end
        end

        return false
    end

    local function isWeapon(invItem)
        return weapons.GetWeapon(invItem.name) ~= nil
    end

    local function isStackedWeapon(invItem)
        local weapon = weapons.GetWeapon(invItem.name)
        return weapon ~= nil and WHEEL_STACKED_GROUPS[weapon.group] == true
    end

    local function isHeldWeapon(invItem)
        local activeWeapon = weapons.activeWeapon
        return activeWeapon ~= nil and activeWeapon.name == invItem.name and activeWeapon.uid == invItem.uniqueId
    end

    local function getWheelItemId(invItem)
        if isStackedWeapon(invItem) then
            return ('stack:%s'):format(invItem.name)
        end

        return invItem:GetUID()
    end

    local function getStatusTypes(statuses)
        if type(statuses[1]) == 'string' then
            return { [statuses[1]] = true }
        end

        local types = {}
        for i = 1, #statuses do
            types[statuses[i][1]] = true
        end

        return types
    end

    local function getConsumableSector(itemName)
        local statusesMod = Modules.Get('statuses-gta5')
        local consumable = statusesMod and statusesMod.GetConsumable(itemName)
        if not consumable or not consumable.statuses then
            return 'misc'
        end

        local types = getStatusTypes(consumable.statuses)
        if types.life or types.health then
            return 'care'
        end

        if types.alcohol or types.hunger or types.thirst then
            return 'consumables'
        end

        return 'misc'
    end

    local function isDeclaredDrug(itemName)
        return drugsMod ~= nil and drugsMod.GetDrugByItem(itemName) ~= nil
    end

    local function getWheelSector(invItem)
        if isWeapon(invItem) then
            return 'weapons'
        end

        if isDeclaredDrug(invItem.name) then
            return 'drugs'
        end

        if invItem.category == 'consumable' then
            return getConsumableSector(invItem.name)
        end

        if invItem.category == 'keys' or invItem.category == 'weapon_clip' then
            return nil
        end

        return WHEEL_SECTOR_OF[invItem.category] or 'misc'
    end

    local function getWheelActionId(invItem, sectorId)
        if sectorId == 'drugs' and hasAction(invItem, 'hold') then
            return 'hold'
        end

        if isWeapon(invItem) or hasAction(invItem, 'use') then
            return 'use'
        end

        return nil
    end

    local function addPicture(option, invItem)
        local icon = invItem.icon
        if not icon or icon == 'none' then
            local item = SEED.GetItem(invItem.name)

            icon = item and item.icon
        end

        option.itemIcon = icon or 'none'
        option.itemCategory = invItem.category

        local extra = invItem.extra

        if extra then
            local iconExtra = { url = extra.url, photo = extra.photo, logoUrl = extra.logoUrl, h = extra.h, fh = extra.fh }

            if next(iconExtra) then
                option.itemExtra = iconExtra
            end
        end

        return option
    end

    local function buildWheelItem(invItem, sectorId)
        local item = addPicture({
            id = getWheelItemId(invItem),
            label = invItem.label,
            amount = invItem.amount > 1 and invItem.amount or nil
        }, invItem)

        local weapon = weapons.GetWeapon(invItem.name)
        local isHeld = weapon ~= nil and isHeldWeapon(invItem)
        local isWorn = sectorId == 'clothes' and invItem.extra ~= nil and invItem.extra.e == true

        item.droppable = invItem.canRemove and true or nil

        if weapon then
            item.active = isHeld or nil
        end

        if sectorId == 'clothes' then
            item.active = isWorn or nil
        end

        return item
    end

    local function compareWheelItems(a, b)
        local labelA = a.label:lower()
        local labelB = b.label:lower()

        if labelA ~= labelB then
            return labelA < labelB
        end

        if a.id ~= b.id then
            return a.id < b.id
        end

        return (a.amount or 1) > (b.amount or 1)
    end

    local function buildWheelItems()
        local carried = getCarriedItems()
        local itemsBySector = {}
        local stacks = {}

        for i = 1, #carried do
            local invItem = carried[i].invItem
            local sectorId = getWheelSector(invItem)
            local actionId = sectorId and getWheelActionId(invItem, sectorId)
            local isUsable = actionId ~= nil

            if sectorId and (isUsable or sectorId == 'care') then
                local items = itemsBySector[sectorId]
                local item = buildWheelItem(invItem, sectorId)

                if not items then
                    items = {}
                    itemsBySector[sectorId] = items
                end

                if not isUsable then
                    item.disabled = true
                    item.reason = i18n('inventory_wheel_on_patient')
                end

                local stack = stacks[item.id]
                if stack then
                    stack.amount = (stack.amount or 1) + invItem.amount
                    stack.active = stack.active or item.active
                    stack.dropOne = true
                else
                    stacks[item.id] = item
                    items[#items + 1] = item
                end
            end
        end

        for _, items in pairs(itemsBySector) do
            table.sort(items, compareWheelItems)
        end

        return itemsBySector
    end

    local function buildWheelOptions()
        local itemsBySector = buildWheelItems()
        local options = {}

        for i = 1, #WHEEL_SECTORS do
            local sectorId = WHEEL_SECTORS[i]
            local items = itemsBySector[sectorId]

            if items and #items > 0 then
                options[#options + 1] = {
                    id = sectorId,
                    label = i18n('inventory_wheel_cat_' .. sectorId),
                    arc = true,
                    options = items
                }
            end
        end

        return options
    end

    local function readWheelSector(options)
        for i = 1, #options do
            if options[i].id == lastWheelSector then
                return i - 1
            end
        end

        return 0
    end

    local function readWheelItem(option)
        if not option or not lastWheelItem then
            return nil
        end

        for i = 1, #option.options do
            if option.options[i].id == lastWheelItem then
                return i - 1
            end
        end

        return nil
    end

    local function findCarriedItem(itemId, preferHeld)
        local carried = getCarriedItems()
        local found = nil
        local foundPreferred = false

        for i = 1, #carried do
            local invItem = carried[i].invItem

            if getWheelItemId(invItem) == itemId then
                local preferred = isHeldWeapon(invItem) == preferHeld

                if not found or (preferred and not foundPreferred) then
                    found = carried[i]
                    foundPreferred = preferred
                end
            end
        end

        return found
    end

    local function useCarriedItem(itemId)
        if CPlayer().Dead or not m.isOpenable then
            return
        end

        local found = findCarriedItem(itemId, true)

        if not found then
            return
        end

        local invItem = found.invItem
        local sectorId = getWheelSector(invItem)
        local actionId = sectorId and getWheelActionId(invItem, sectorId)

        if actionId then
            m.RunInventoryItemAction(found.inventory, invItem, invItem:GetUID(), actionId)
        end
    end

    local function giveCarriedItem(itemId, _, amount)
        if CPlayer().Dead or not m.isOpenable then
            return
        end

        local found = findCarriedItem(itemId, false)

        if not found then
            return
        end

        local invItem = found.invItem

        if not invItem.canRemove then
            GAME.Notification(i18nU('not_droppable', invItem.label))
            return
        end

        local owned = invItem.amount
        local count = math.min(math.floor(tonumber(amount) or owned), owned)

        if count < 1 then
            GAME.Notification(i18n('layouts.words.invalid_amount'))
            return
        end

        local started, reason = m.StartHandling({
            itemUid = invItem:GetUID(),
            amount = count,
            inventoryId = found.inventory.identifier,
            invItem = invItem
        })

        if not started then
            GAME.Notification(reason)
        end
    end

    local wheelOptions = {}

    local function openWheel()
        if ui.IsRadialOpen() then
            if wheelOpenedAt then
                ui.CloseRadial()
            end

            return
        end

        if CPlayer().Dead or not m.isOpenable or m.IsUiVisible() or SEED.IsAnyFrameFocused() then
            return
        end

        wheelOptions = buildWheelOptions()

        if #wheelOptions == 0 then
            if m.OpenPersonalInventory then
                m.OpenPersonalInventory()
            end

            return
        end

        local emotes <const> = Modules.Get('emotes-gta5')
        local sector = readWheelSector(wheelOptions)
        local function saveSector(closedSector)
            local option = type(closedSector) == 'number' and wheelOptions[closedSector + 1] or nil

            if option then
                lastWheelSector = option.id
            end
        end

        local isOpen = ui.OpenRadial(wheelOptions, function(itemId, pickedSector)
            wheelOpenedAt = nil
            saveSector(pickedSector)
            lastWheelItem = itemId
            useCarriedItem(itemId)
        end, {
            keys = false,
            cursor = true,
            sprint = true,
            drive = true,
            sector = sector,
            item = readWheelItem(wheelOptions[sector + 1]),
            keepAddonControl = 'quick_wheel',
            onDrop = function(itemId, closedSector, amount)
                wheelOpenedAt = nil
                saveSector(closedSector)
                giveCarriedItem(itemId, closedSector, amount)
            end,
            onClosed = function(closedSector)
                wheelOpenedAt = nil
                saveSector(closedSector)
            end,
            action = emotes and i18n('emotes') or nil,
            onAction = emotes and function(closedSector)
                wheelOpenedAt = nil
                saveSector(closedSector)
                emotes.OpenMenu()
            end or nil
        })

        wheelOpenedAt = isOpen and GetGameTimer() or nil
    end

    local function releaseWheel()
        if not wheelOpenedAt then
            return
        end

        wheelOpenedAt = nil
        ui.ReleaseRadial()
    end

    local function refreshWheel()
        if not wheelOpenedAt or not ui.IsRadialOpen() then
            return
        end

        wheelOptions = buildWheelOptions()

        ui.UpdateRadial(wheelOptions)
    end

    SEED.On('cinventory:init', function(inventory)
        if inventory.identifier ~= CPlayer.GetCharacterInventoryId() then
            return
        end

        inventory:on('itemAdded', refreshWheel)
        inventory:on('itemRemoved', refreshWheel)
        inventory:on('item:amountUpdated', refreshWheel)
        inventory:on('item:renamed', refreshWheel)
        inventory:on('item:extraUpdated', refreshWheel)
        inventory:on('cleared', refreshWheel)
    end)

    GAME.RegisterControl('quick_wheel', i18n('inventory_control_wheel'), 'TAB', { pad = 'L1_INDEX' }):on('pressed', openWheel):on('released', releaseWheel)
end
