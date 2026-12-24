--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local xMenuFrame = nil
local currentMenu = nil
local lastMenus = {}

local function doesCurrentItemContainAnyPanel(menu)
    local item = menu.items[menu.index]
    if item and (item.colorPanel or item.colorPicker or item.sliderPanel or item.gridPanel) then
        return true
    end

    return false
end

local function skipLeadingSeparators(menu)
    local items = menu.items

    while menu.index < #items and items[menu.index] and items[menu.index].type == 'separator' do
        menu.index += 1
    end
end

local ESCAPE_GRACE <const> = 150
local lastOpenAt = -ESCAPE_GRACE

local function startControlsTick(menu)
    CreateThread(function()
        while menu:IsVisible() do
            lastOpenAt = GetGameTimer()

            if IS_GTA5 and IsDisabledControlJustPressed(0, 200) then
                local pauseMenu <const> = Modules.Get('pausemenu')

                if pauseMenu then
                    pauseMenu.SwallowEscape()
                end
            end

            if not currentMenu.disablePlayerControls then
                if IS_RDR3 then
                    DisableControlAction(0, 0xFD0F0C2C, true)

                    DisableControlAction(0, 0xCC1075A7, true)
                else
                    if currentMenu.currentItemContainsPanel then
                        DisableControlAction(0, 1, true)
                        DisableControlAction(0, 2, true)
                    end

                    DisableControlAction(0, 24, true)
                    DisableControlAction(0, 106, true)
                    DisableControlAction(0, 257, true)
                    DisableControlAction(0, 140, true)
                    DisableControlAction(0, 141, true)
                    DisableControlAction(0, 142, true)
                    DisableControlAction(0, 263, true)
                    DisableControlAction(0, 264, true)
                    DisableControlAction(0, 25, true)

                    if currentMenu.currentItemContainsPanel then
                        GAME.DisableAllAddonControlActions(E.AddonControlGroups.DEFAULT)
                    end

                    SEED.EmitSync('xMenu:disabledControlsTick')
                end
            end

            if CPlayer().InVehicle then
                DisableControlAction(0, 81, true)
                DisableControlAction(0, 82, true)
            end

            Wait(0)
        end
    end)
end

local xMenu = { ready = false, cache = {} }
local __menuInstance = {
    __index = xMenu,
    __type = 'xMenu'
}

function xMenu.new(id, label, description, closable, disablePlayerControls, disableIndexFallback)
    local self = setmetatable(EventBase(), __menuInstance)

    if closable == nil then
        closable = true
    end

    if disablePlayerControls == nil then
        disablePlayerControls = false
    end

    if disableIndexFallback == nil then
        disableIndexFallback = false
    end

    self.id = id
    self.label = label
    self.description = description
    self.closable = closable
    self.disablePlayerControls = disablePlayerControls

    self.lastItemId = 0
    self.eventBuses = {}
    self.items = {}
    self.itemsById = {}
    self.index = 1
    self.minIndex = 1
    self.maxIndex = 10
    self.disableIndexFallback = disableIndexFallback
    self.controlsPaused = false
    self.currentItemContainsPanel = false

    xMenu.cache[id] = self

    return self
end

function xMenu.GetCurrentMenu()
    return currentMenu
end

function xMenu.OwnsEscape()
    return (GetGameTimer() - lastOpenAt) < ESCAPE_GRACE
end

function xMenu.IsAnyMenuOpened()
    return currentMenu ~= nil
end

function xMenu.HideCurrentMenu()
    if not currentMenu then
        return
    end

    currentMenu:Show(false, true)
end

local function sendItems(menu)
    menu.refreshPending = false
    xMenuFrame:SendMessage({ action = 'menu_setItems', items = menu.items })
end

local function refreshItemsInternal(menu)
    if menu.refreshPending then return end

    menu.refreshPending = true
    SetTimeout(0, function()
        if not menu.refreshPending then return end

        menu.refreshPending = false
        if currentMenu == menu then
            sendItems(menu)
        end
    end)
end

function xMenu:Refresh()
    if currentMenu ~= self then return end

    local previousIndex = self.index
    skipLeadingSeparators(self)

    sendItems(self)

    if self.index ~= previousIndex then
        xMenuFrame:SendMessage({ action = 'menu_setMenuIndex', id = self.id, index = self.index })
    end
end

local xMenuItem = {}
local __itemInstance = {
    __index = xMenuItem,
    __type = 'xMenuItem'
}

local function getMenuItemFromId(menuId, itemId)
    local menu = xMenu.cache[menuId]

    if not menu then
        return nil, nil
    end

    local menuItem = menu.itemsById[itemId]
    if not menuItem then
        return nil, nil
    end

    return menuItem, menu
end

function xMenuItem.new(type, id, menu)
    local self = setmetatable(EventBase(), __itemInstance)

    self.type = type
    self.id = id
    self.menu = menu

    return self
end

function xMenuItem:GetId()
    return self.id
end

local function setItemField(item, key, value, ignoreRefresh)
    if ignoreRefresh == nil then
        ignoreRefresh = false
    end

    local menuItem, parentMenu = getMenuItemFromId(item.menu, item.id)
    if not menuItem then
        return
    end

    menuItem[key] = value

    if parentMenu and parentMenu:IsVisible() and not ignoreRefresh then
        refreshItemsInternal(parentMenu)
    end
end

function xMenuItem:SetText(value)
    setItemField(self, 'label', value)
    return self
end

function xMenuItem:SetDescription(value)
    setItemField(self, 'unsafeDescription', nil, true)
    setItemField(self, 'description', value)
    return self
end

function xMenuItem:SetRightText(value)
    if self.type == 'checkbox' or self.type == 'list' then
        return self
    end

    setItemField(self, 'rightText', value)
    return self
end

function xMenuItem:SetChecked(value)
    if self.type ~= 'checkbox' then
        return self
    end

    setItemField(self, 'checked', value)
    return self
end

function xMenuItem:SetListIndex(value)
    if self.type ~= 'list' then
        return self
    end

    setItemField(self, 'listIndex', value)
    return self
end

function xMenuItem:SetListContent(value)
    if self.type ~= 'list' then
        return self
    end

    setItemField(self, 'content', value)
    return self
end

function xMenuItem:SetUnsafeDescription(value)
    setItemField(self, 'description', nil, true)
    setItemField(self, 'unsafeDescription', value)
    return self
end

function xMenuItem:SetLocked(value)
    setItemField(self, 'locked', value)
    return self
end

function xMenuItem:SetPinned(value)
    setItemField(self, 'pinned', value)
    return self
end

function xMenuItem:SetValue(value)
    if self.type ~= 'input' then
        return self
    end

    setItemField(self, 'value', value)
    return self
end

function xMenuItem:SetPlaceholder(value)
    if self.type ~= 'input' then
        return self
    end

    setItemField(self, 'placeholder', value)
    return self
end

function xMenuItem:SetMaxLength(value)
    if self.type ~= 'input' then
        return self
    end

    setItemField(self, 'maxLength', value)
    return self
end

function xMenuItem:SetMinLength(value)
    if self.type ~= 'input' then
        return self
    end

    setItemField(self, 'minLength', value)
    return self
end

function xMenuItem:SetIconColor(value)
    setItemField(self, 'iconColor', value)
    return self
end

function xMenuItem:SetIconFilled(value)
    setItemField(self, 'iconFilled', value)
    return self
end

function xMenuItem:SetInfoPanel(value)
    setItemField(self, 'infoPanel', value)
    return self
end

function xMenuItem:Remove()
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then return end

    for i = 1, #parentMenu.items do
        if parentMenu.items[i].id == self.id then
            table.remove(parentMenu.items, i)
            break
        end
    end

    parentMenu.itemsById[self.id] = nil
    parentMenu.eventBuses[self.id] = nil

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end
end

function xMenuItem:GetListIndex()
    if self.type ~= 'list' then
        return nil
    end

    local item, _ = getMenuItemFromId(self.menu, self.id)
    if not item then
        return nil
    end

    return item.listIndex
end

function xMenuItem:AddColorPanel(type, isAvailable)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    local colorIds = nil

    if isAvailable then
        colorIds = {}

        for colorId = 0, (type == 'makeup' and GetNumMakeupColors() or GetNumHairColors()) - 1 do
            if isAvailable(colorId) then
                colorIds[#colorIds + 1] = colorId
            end
        end
    end

    item.colorPanel = { type = type, index = 0, minIndex = 0, maxIndex = 7, colorIds = colorIds }

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:AddColorPicker()
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.colorPicker = true

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:AddSliderPanel(maxRange, value)
    if value == nil then
        value = 0
    end

    if type(maxRange) ~= 'number' or type(value) ~= 'number' or value < 0 then
        return self
    end

    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.sliderPanel = { maxRange = maxRange, value = value }

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:UpdateSliderPanelValue(value)
    if type(value) ~= 'number' or value < 0 then
        return self
    end

    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item or not item.sliderPanel then
        return self
    end

    item.sliderPanel.value = value

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:AddGridPanel(topText, bottomText, leftText, rightText)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.gridPanel = { type = 'default', xAxis = 0.5, yAxis = 0.5, topText = topText, bottomText = bottomText, leftText = leftText, rightText = rightText }

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:AddHorizontalGridPanel(leftText, rightText)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.gridPanel = { type = 'horizontal', xAxis = 0.5, leftText = leftText, rightText = rightText }

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:SetGridPanelAxis(x, y)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item or not item.gridPanel then
        return self
    end

    if x ~= nil and (x < 0.0 or x > 1.0) then
        return self
    end

    if y ~= nil and (y < 0.0 or y > 1.0) then
        return self
    end

    item.gridPanel.xAxis = x
    item.gridPanel.yAxis = y

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

function xMenuItem:SetIcon(icon)
    local item, parentMenu = getMenuItemFromId(self.menu, self.id)
    if not item then
        return self
    end

    item.icon = icon

    if parentMenu:IsVisible() then
        refreshItemsInternal(parentMenu)
    end

    return self
end

setmetatable(xMenuItem, {
    __index = EventBase,
    __call = function(self, ...)
        return xMenu.new(...)
    end
})

function xMenu:GetDisablePlayerControls()
    return self.disablePlayerControls
end

function xMenu:SetDisablePlayerControls(toggle)
    self.disablePlayerControls = toggle
end

function xMenu:SetMouseFocus(toggle)
    self.mouseFocus = toggle
end

function xMenu:SetBanner(url)
    self.banner = url
    return self
end

function xMenu:SetSearchable(toggle, placeholder)
    self.searchable = toggle
    self.searchPlaceholder = placeholder
    return self
end

function xMenu:SetInfoPanel(panel)
    self.infoPanel = panel
    return self
end

function xMenu:SetActionButton(options)
    self.actionButtons = nil
    self.actionBuses = nil

    if not options then
        if currentMenu == self then
            xMenuFrame:SendMessage({ action = 'menu_setActionButtons', id = self.id })
        end

        return nil
    end

    return self:AddActionButton(options)
end

function xMenu:AddActionButton(options)
    self.actionButtons = self.actionButtons or {}
    self.actionBuses = self.actionBuses or {}

    local id = options.id or ('action_button_%d'):format(#self.actionButtons + 1)

    self.actionButtons[#self.actionButtons + 1] = { id = id, label = options.label, description = options.description, icon = options.icon, key = options.key, holdMs = options.holdMs }
    self.actionBuses[id] = xMenuItem.new('action', id, self.id)

    if currentMenu == self then
        xMenuFrame:SendMessage({ action = 'menu_setActionButtons', id = self.id, actionButtons = self.actionButtons })
    end

    return self.actionBuses[id]
end

function xMenu:GetNextItemId()
    self.lastItemId += 1
    return 'item_' .. self.lastItemId
end

function xMenu:IsVisible(checkForSubmenus)
    if not currentMenu then
        return false
    end

    if checkForSubmenus then
        return (currentMenu.mainMenu and currentMenu.mainMenu.id == self.id) or currentMenu.id == self.id
    end

    return currentMenu.id == self.id
end

function xMenu:GetHoveredItem()
    if not self:IsVisible() then
        return nil
    end

    return self.items[self.index]
end

function xMenu:AddButton(label, description)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('button', id, self.id)

    self.items[#self.items + 1] = { type = 'button', id = id, label = label, description = description }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

function xMenu:AddList(label, content, description, index)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('list', id, self.id)

    self.items[#self.items + 1] = { type = 'list', id = id, label = label, description = description, content = content, listIndex = index or 1 }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

function xMenu:AddNumeralList(label, min, max, description, index)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('list', id, self.id)

    local content, contentLen = {}, 0

    for i = min, max do
        contentLen = contentLen + 1
        content[contentLen] = i
    end

    self.items[#self.items + 1] = { type = 'list', id = id, label = label, description = description, content = content, listIndex = index or 1 }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

function xMenu:AddCheckbox(label, checked, description)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('checkbox', id, self.id)

    self.items[#self.items + 1] = { type = 'checkbox', id = id, label = label, description = description, checked = checked }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

function xMenu:AddSeparator(label)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('separator', id, self.id)

    self.items[#self.items + 1] = { type = 'separator', id = id, label = label }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

function xMenu:AddInput(label, value, placeholder, description)
    local id = self:GetNextItemId()
    local itemInstance = xMenuItem.new('input', id, self.id)

    self.items[#self.items + 1] = { type = 'input', id = id, label = label, description = description, value = value, placeholder = placeholder }
    self.itemsById[id] = self.items[#self.items]
    self.eventBuses[id] = itemInstance

    return itemInstance
end

local function showMenuInternal(menu, skipParent, triggeredByPlayer, skipBeforeOpening)
    local isAnyMenuOpened = currentMenu ~= nil

    if skipParent == nil then
        skipParent = true
    end

    if isAnyMenuOpened then
        return false
    end

    local lastSubMenu = lastMenus[menu.id]
    if lastSubMenu and lastSubMenu.previousMenu and not skipParent then
        local fromMenu = lastSubMenu.previousMenu
        lastSubMenu.previousMenu = fromMenu
        lastSubMenu.mainMenu = fromMenu.mainMenu or fromMenu
        menu = lastSubMenu
    end

    if not skipBeforeOpening then
        local preventOpening = false

        menu:emitSync('beforeOpening', function()
            preventOpening = true
        end, triggeredByPlayer)

        if preventOpening then
            return false
        end
    end

    skipLeadingSeparators(menu)

    xMenuFrame:SendMessage({
        action = 'menu_createMenu',
        id = menu.id,
        label = menu.label,
        description = menu.description,
        closable = menu.closable,
        index = (menu.index - 1),
        minIndex = (menu.minIndex - 1),
        maxIndex = (menu.maxIndex - 1),
        disableIndexFallback = menu.disableIndexFallback,
        items = menu.items,
        controlsPaused = menu.controlsPaused,
        banner = menu.banner,
        searchable = menu.searchable,
        searchPlaceholder = menu.searchPlaceholder,
        actionButtons = menu.actionButtons,
        infoPanel = menu.infoPanel,
        mouseFocus = menu.mouseFocus
    })

    menu.currentItemContainsPanel = doesCurrentItemContainAnyPanel(menu)
    xMenuFrame:Focus(menu.currentItemContainsPanel or menu.mouseFocus, not menu.disablePlayerControls, 'menu')

    currentMenu = menu

    if menu.mainMenu then
        lastMenus[menu.mainMenu.id] = menu
    end

    menu:emit('open', menu.index)
    SEED.Emit('xMenu:menuOpened', menu.id)

    startControlsTick(menu)

    return true
end

local function hideMenuInternal(menu, skipParent, triggeredByPlayer, submenu, fromUiClosed)
    local isAnyMenuOpened = currentMenu ~= nil

    local function close()
        xMenuFrame:Unfocus('menu')
        xMenuFrame:SendMessage({ action = 'menu_menuClosed' })

        SEED.Emit('xMenu:menuClosed', menu.id)
    end

    if not isAnyMenuOpened then
        if fromUiClosed then
            close()
        end

        return false
    end

    local parentMenu = not skipParent and menu.previousMenu or nil
    local nextMenu = parentMenu or submenu

    if not parentMenu then
        close()
    end

    currentMenu = nil

    menu:emit('close', not not triggeredByPlayer, nextMenu)

    if menu.mainMenu then
        lastMenus[menu.mainMenu.id] = nil
    end

    if parentMenu then
        showMenuInternal(parentMenu, true, false, false)
        menu.previousMenu = nil
    end

    return true
end

local function switchToMenu(fromMenu, toMenu, triggeredByPlayer)
    local preventOpening = false

    toMenu:emitSync('beforeOpening', function()
        preventOpening = true
    end, false)

    if preventOpening then
        return false
    end

    hideMenuInternal(fromMenu, true, triggeredByPlayer, toMenu, false)

    toMenu.previousMenu = fromMenu
    toMenu.mainMenu = fromMenu.mainMenu or fromMenu
    showMenuInternal(toMenu, true, false, true)

    return true
end

function xMenu:Show(toggle, skipParent)
    if toggle then
        return showMenuInternal(self, skipParent, false, false)
    end

    return hideMenuInternal(self, skipParent, false, nil, false)
end

function xMenu:AddSubmenu(submenu)
    local button = self:AddButton(submenu.label)
    button:SetRightText('➤')

    button:on('buttonPress', function()
        switchToMenu(self, submenu, false)
    end)

    return button
end

function xMenu:Reset(keepIndex)
    self.items = {}
    self.itemsById = {}
    self.eventBuses = {}
    self.lastItemId = 0

    local isMenuVisible = self:IsVisible()
    if not keepIndex then
        self.index = 1
        self.minIndex = 1
        self.maxIndex = 10

        if isMenuVisible then
            xMenuFrame:SendMessage({ action = 'menu_resetMenuIndex', id = self.id })
        end
    end

    if isMenuVisible then
        refreshItemsInternal(self)
    end
end

function xMenu:SwitchTo(menu)
    return switchToMenu(self, menu, false)
end

function xMenu:SetIndex(index)
    local isIndexInvalid = index < 1 or index > #self.items
    if isIndexInvalid or self.index == index then
        return
    end

    self.index = index
    xMenuFrame:SendMessage({ action = 'menu_setMenuIndex', id = self.id, index = index })
end

function xMenu:PauseControls(paused)
    self.controlsPaused = paused
    xMenuFrame:SendMessage({ action = 'menu_setMenuControlsPaused', id = self.id, paused = paused })
end

setmetatable(xMenu, {
    __index = EventBase,
    __call = function(self, ...)
        return xMenu.new(...)
    end
})

SEED.Classes.xMenu = xMenu

local MENU_ACTION_PREFIX <const> = 'menu_'

CreateThread(function()
    local ui = nil

    repeat
        Wait(0)
        ui = Modules.Get('ui')
    until ui and ui.IsReady() and ui.vueUi

    local frame = ui.vueUi
    xMenuFrame = frame

    frame:on('message', function(data, cb)
        local action = data?.action
        if not action or action:sub(1, #MENU_ACTION_PREFIX) ~= MENU_ACTION_PREFIX then
            return
        end

        action = action:sub(#MENU_ACTION_PREFIX + 1)

        local menu = currentMenu

        if action == 'closed' then
            hideMenuInternal(menu, false, true, nil, true)
        else
            local item, _ = getMenuItemFromId(menu.id, data.id)
            local eventBus = menu.eventBuses[data.id]

            if not eventBus and menu.actionBuses then
                eventBus = menu.actionBuses[data.id]
            end

            if not eventBus then
                cb({})
                return
            end

            if action == 'buttonPressed' then
                menu:emit('buttonPress', data.id)
                eventBus:emit('buttonPress')
            elseif action == 'listChanged' then
                item.listIndex = data.listIndex
                menu:emit('listChange', data.id, data.listIndex, data.listText)
                eventBus:emit('listChange', data.listIndex, data.listText)
            elseif action == 'checkboxChanged' then
                item.checked = data.checked
                menu:emit('checkboxChange', data.id, data.checked)
                eventBus:emit('checkboxChange', data.checked)
            elseif action == 'inputChanged' then
                item.value = data.value
                menu:emit('inputChange', data.id, data.value)
                eventBus:emit('inputChange', data.value)
            elseif action == 'inputModal' then
                local inputBox = SEED.Classes.InputBox(item.label, {
                    text = item.value,
                    placeholder = item.placeholder,
                    minCharacters = item.minLength,
                    maxCharacters = item.maxLength
                })

                if inputBox then
                    inputBox:on('confirmed', function(value)
                        inputBox:Close()
                        setItemField(eventBus, 'value', value)
                        menu:emit('inputChange', data.id, value)
                        eventBus:emit('inputChange', value)
                    end)
                end
            elseif action == 'itemHovered' then
                menu.index = data.itemIndex
                menu.minIndex = data.minIndex
                menu.maxIndex = data.maxIndex
                menu.currentItemContainsPanel = doesCurrentItemContainAnyPanel(menu)

                xMenuFrame:Focus(menu.currentItemContainsPanel or menu.mouseFocus, not menu.disablePlayerControls, 'menu')

                menu:emit('hovered', data.id)
                eventBus:emit('hovered')
            elseif action == 'colorUpdated' then
                local colorIds <const> = item.colorPanel.colorIds
                local colorId <const> = colorIds and colorIds[data.index] or data.index - 1

                menu:emit('colorUpdated', data.id, colorId)
                eventBus:emit('colorUpdated', colorId)
            elseif action == 'rgbColorUpdated' then
                menu:emit('colorUpdated', data.id, data.color)
                eventBus:emit('colorUpdated', data.color)
            elseif action == 'sliderValueUpdated' then
                item.sliderPanel.value = data.value
                menu:emit('sliderUpdated', data.id, data.value)
                eventBus:emit('sliderUpdated', data.value)
            elseif action == 'gridUpdated' then
                local x, y = data.x + .0, data.y + .0

                if data.x ~= nil then item.gridPanel.xAxis = x end
                if data.y ~= nil then item.gridPanel.yAxis = y end

                menu:emit('gridUpdated', data.id, x, y)
                eventBus:emit('gridUpdated', x, y)
            end
        end

        cb({})
    end)
end)
