--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local vehicleMod = Modules.Get('vehicle')

m.inventories = { }
m.currentInventoryData = nil

m.modifiedPersonalInventoryId = nil

m.isOpenable = true

m.ready = false

m.uiVisible = false

function m.RunInventoryItemAction(inventory, invItem, itemUid, actionId)
    if invItem.actions then
        for i = 1, #invItem.actions do
            local actionCl = invItem.actions[i]
            if actionCl.id == actionId and actionCl.client and actionCl.fn then
                actionCl.fn(inventory, invItem)
                return
            end
        end
    end

    local item = SEED.GetItem(invItem.name)
    local action = item and item.GetAction and item:GetAction(actionId)

    if action and action.client and action.fn then
        IO.Debug(('item action %s/%s runs on the client'):format(tostring(invItem.name), tostring(actionId)))
        item:RunAction(actionId, inventory, invItem)
        return
    end

    IO.Debug(('item action %s/%s sent to the server (item %s, action %s, client %s)'):format(
        tostring(invItem.name), tostring(actionId), tostring(item ~= nil), tostring(action ~= nil), tostring(action and action.client)))

    m:EmitServer('item:action', actionId, itemUid, inventory.identifier)
end

SEED.On('playerDied', function()
    if not m.IsUiVisible() then
        return
    end

    m.CloseInventory()
end)

ui:On('ready', function()
    local function openWithTarget(target)
        m.ToggleInventoryUi(true, {
            target = target or m.GetNearbyTargetData(),
            hooks = target and target.hooks or {
                ['closed'] = function()
                    m:Emit('closedPersonalInventory')
                end
            }
        })
    end

    local function openPersonalInventory(forceRefresh)
        if not forceRefresh and m.IsUiVisible() or m.currentInventoryData ~= nil then
            return
        end

        if vehicleMod then
            local vehicle = CPlayer().Vehicle
            if vehicleMod.OpenVehicleInventory('glovebox', vehicle, openWithTarget) then
                return
            end
        end

        openWithTarget()
    end

    if IS_GTA5 and not MATCH_PROJECT('squidgame') then
        GAME.RegisterControl('open_inventory', i18n('inventory_control_open'), 'I'):on('pressed', function()
            openPersonalInventory()
        end)

        GAME.RegisterPadShortcut('y', i18n('inventory_control_open'), function()
            openPersonalInventory()
        end, function()
            return m.isOpenable and GAME.CanUseAddonControl('open_inventory')
        end)
    elseif IS_RDR3 then
        m:Thread(function()
            while true do
                DisableControlAction(0, `INPUT_OPEN_WHEEL_MENU`, false)
                DisableControlAction(0, `INPUT_TOGGLE_HOLSTER`, false)

                if IsControlJustReleased(0, `INPUT_CREATOR_MENU_TOGGLE`) then
                    openPersonalInventory()
                end

                Wait(0)
            end
        end)
    end

    local function openInventory(data, itemsParsingCb)
        local inventoryData = { personal = nil, target = nil, extras = data.extras, hooks = data.hooks or {} }

        if data.personal then
            inventoryData.personal = data.personal

            local inventory = m.GetInventory(data.personal.id)

            if inventory then
                inventoryData.personal.items = inventory.items
                inventoryData.personal.maxWeight = inventory.maxWeight
                inventoryData.personal.slots = inventory.slots
                inventoryData.personal.illegalSlots = inventory.illegalSlots
            else
                if not inventoryData.personal.items then
                    inventoryData.personal.items = {}
                end

                if not inventoryData.personal.maxWeight then
                    inventoryData.personal.maxWeight = 0.0
                end
            end
        end

        if data.target then
            inventoryData.target = data.target

            local inventory = m.GetInventory(data.target.id)

            if inventory then
                inventoryData.target.items = inventory.items
                inventoryData.target.maxWeight = inventory.maxWeight
                inventoryData.target.illegalSlots = inventory.illegalSlots
                inventoryData.target.slots = inventory.slots

                if itemsParsingCb then
                    inventoryData.target.items = itemsParsingCb(inventoryData.target.items)
                end
            else
                if not inventoryData.target.items then
                    inventoryData.target.items = {}
                end

                if not inventoryData.target.maxWeight then
                    inventoryData.target.maxWeight = 0.0
                end
            end

            if not data.personal and not data.noNearby and data.target.id ~= 'proximity' and not CPlayer().InVehicle then
                inventoryData.nearby = m.GetNearbyTargetData()
            end
        else
            inventoryData.target = m.GetNearbyTargetData()
        end

        m.ToggleInventoryUi(true, inventoryData)
    end

    m:OnNet('open', openInventory)

    m.OpenInventory = openInventory
    m.OpenPersonalInventory = openPersonalInventory

    if IS_GTA5 then
        SEED.On('playerEnteredVehicle', function(vehicle)
            if not m.IsUiVisible() or m.currentInventoryData?.target?.id ~= 'proximity' then
                return
            end

            if vehicleMod then
                vehicleMod.OpenVehicleInventory('glovebox', vehicle, openWithTarget)
            end
        end)

        SEED.On('playerExitedVehicle', function()
            if not m.IsUiVisible() or m.currentInventoryData?.target?.containerType ~= 'glovebox' then
                return
            end

            m.CallHook('closed')
            openWithTarget()
        end)
    end

    exports('inventory_CloseInventory', m.CloseInventory)
end)

m:On('lootPickedUp', function()
    local dict <const> = 'random@domestic'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, 'pickup_low', 8.0, -8.0, -1, 48)
    freeAnimDict()
end)

local function startGiveItemAnim()
    local dict <const> = 'mp_common'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(CPlayer().Ped, dict, 'givetake1_a', 8.0, -8.0, -1, 48)
    freeAnimDict()
end

m:On('giveItemTriggered', function()
    startGiveItemAnim()
end)

m:OnNet('receivedItem', function(amount, itemLabel)
    GAME.Notification(i18n('inventory_received', amount, itemLabel))
    startGiveItemAnim()
end)

m:OnStart(function()
    local readying = false

    local function makeReady()
        if readying or m.ready then
            return
        end

        readying = true

        while not ui.IsReady() or not ui.vueUi do
            Wait(0)
        end

        ui.vueUi:on('message', function(data, cb)
            local action = data?.action
            if not action then
                return
            end

            local prefixLen = string.len('inventory_')
            if action:sub(1, prefixLen) ~= 'inventory_' then
                return
            end

            action = string.sub(action, prefixLen + 1)

            if not m.UiReceivers[action] then
                cb('ok')
                return
            end

            m.UiReceivers[action](data, cb)
        end)

        m.ready = true
        m:Emit('ready')
    end

    SEED.On('playerSpawned', function(spawn, firstSpawn)
        makeReady()
    end)

    CreateThread(function()
        while not CPlayer.GetCharacterInventoryId() do
            Wait(500)
        end

        local deadline = GetGameTimer() + 20000

        while not m.ready and GetGameTimer() < deadline do
            Wait(500)
        end

        if not m.ready then
            IO.Warn('[inventory] no spawn event after the character was loaded, the inventory UI is started anyway')
            makeReady()
        end
    end)
end)
