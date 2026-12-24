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

local miniped = Modules.Get('miniped')

local admin = Modules.Get('admin')

local ninjaCore = Modules.Get('ninja-core')

local items = Modules.Get('items')

local weapons = Modules.Get("weapons")

local pauseMenu = Modules.Get('pausemenu')

local ITEM_CHARGES = {
    weapon_petrolcan = { key = "litters", max = 20, label = i18n("fuel"), unit = "L" },
    vehicle_battery = { key = "kw", max = 20, label = i18n("charge"), unit = "kW" }
}

function m.CallHook(hookName, data, cb)
    if m.currentInventoryData and m.currentInventoryData.hooks and m.currentInventoryData.hooks[hookName] then
        m.currentInventoryData.hooks[hookName](data, cb)
    end
end

function m.GetExtraSection(inventoryId)
    local extras = m.currentInventoryData?.extras

    if not extras or inventoryId == nil then
        return nil
    end

    for i = 1, #extras do
        if tostring(extras[i].id) == tostring(inventoryId) then
            return extras[i]
        end
    end

    return nil
end

function m.IsEquippable(itemName)
    local equippable <const> = items.EQUIPPABLE

    return equippable ~= nil and equippable[itemName] == true
end

local function inSlotOrder(invItems)
    local ordered, firstSlot, arrival = {}, {}, {}

    for i = 1, #invItems do
        local invItem = invItems[i]
        local piles = invItem.piles

        ordered[i] = invItem
        firstSlot[invItem] = piles and piles[1] and piles[1].slot or math.huge
        arrival[invItem] = i
    end

    table.sort(ordered, function(a, b)
        if firstSlot[a] ~= firstSlot[b] then
            return firstSlot[a] < firstSlot[b]
        end

        return arrival[a] < arrival[b]
    end)

    return ordered
end

function m.InvItemToUiItem(invItem)
    local uiInvItemActions = {}

    if invItem.actions then
        for i = 1, #invItem.actions do
            local action = invItem.actions[i]
            uiInvItemActions[i] = {
                id = action.id,
                name = action.name,
                priority = action.priority,
                icon = action.icon,
                needInput = action.needInput
            }
        end
    end

    local uiInvItem = {
        id = invItem.id,
        name = invItem.name,
        category = invItem.category,
        isIllegal = invItem.isIllegal == true,
        equippable = m.IsEquippable(invItem.name) or nil,
        label = invItem.label,
        icon = invItem.icon,
        description = invItem.description,
        actions = uiInvItemActions,
        amount = invItem.amount,
        piles = invItem.piles,
        canRemove = invItem.canRemove,
        weight = invItem.weight,
        uniqueId = invItem.uniqueId,
        stackKey = invItem.stackKey,
        extra = invItem.extra,
        cannotPickAmount = invItem.cannotPickAmount,
        metaUi = invItem.metaUi,
        charge = ITEM_CHARGES[invItem.name],
        weaponRepair = invItem.weaponRepair
    }

    if invItem.category == 'weapon' then
        local weapon = weapons.GetWeapon(invItem.name)

        if weapon and weapon.parameters.durability then
            uiInvItem.maxDurability = weapon.parameters.durability
        end
    elseif invItem.extra?.ph then
        uiInvItem.maxDurability = 1
    end

    if invItem.inventory then
        uiInvItem.container = invItem.container
        uiInvItem.inventory = {
            id = invItem.inventory.identifier,
            maxWeight = m.UiMaxWeight(invItem.inventory.maxWeight),
            slots = invItem.inventory.slots,
            illegalSlots = invItem.inventory.illegalSlots or false,
            items = m.InvItemsToUiItems(inSlotOrder(invItem.inventory.items))
        }
    end

    if invItem.category == 'liquidity' then
        local currency = SEED.GetCurrency(invItem.name)

        if currency then
            uiInvItem.currencyLocaleDivisor = currency.localeDivisor
            uiInvItem.currencySymbol = currency.symbol
        end
    end

    return uiInvItem
end

function m.InvItemsToUiItems(invItems)
    local uiItems = {}

    for i = 1, #invItems do
        uiItems[i] = m.InvItemToUiItem(invItems[i])
    end

    return uiItems
end

function m.GetPedScreenX()
    local frameShare = math.min(1.0, (16 / 9) / GetAspectRatio(false))

    return 0.5 - 37.75 * 0.007 * frameShare
end

local pedScreenActive = false
local pedScreenMiniped = nil
local pedScreenHidden = false

local PED_SCREEN_FACTOR_KVP <const> = 'inventory:pedScreenFactor'
local pedScreenFactor = tonumber(GetResourceKvpString(PED_SCREEN_FACTOR_KVP)) or 1.0
local pedScreenBaseScale = nil

local function applyPedScreenScale()
    if not pedScreenActive then
        return
    end

    pedScreenBaseScale = pedScreenBaseScale or miniped.GetScale()
    miniped.SetScale(pedScreenBaseScale * pedScreenFactor)
end

local function restorePedScreenScale()
    if pedScreenBaseScale then
        miniped.SetScale(pedScreenBaseScale)
        pedScreenBaseScale = nil
    end
end

function m.SetPedScreenScale(factor)
    if not pedScreenActive then
        return
    end

    local clamped <const> = math.max(1.0, math.min(tonumber(factor) or 1.0, 1.5))

    if clamped ~= pedScreenFactor then
        SetResourceKvp(PED_SCREEN_FACTOR_KVP, tostring(clamped))
    end

    pedScreenFactor = clamped
    applyPedScreenScale()
end

local deletePedScreen = nil
local createPedScreen = nil

local function getBackgroundBlur()
    local blur <const> = CFG.BackgroundBlur

    return blur.Enabled and { focusEnd = blur.FocusEnd, blurFull = blur.BlurFull } or nil
end

if IS_GTA5 then
    deletePedScreen = function()
        if not pedScreenActive then
            return
        end

        restorePedScreenScale()

        pedScreenActive = false
        pedScreenHidden = false

        if pedScreenMiniped then
            GAME.DeleteEntity(pedScreenMiniped)
            pedScreenMiniped = nil
        end
    end

    createPedScreen = function()
        if admin and admin.noclipActive then
            return
        end

        if pedScreenActive then
            return
        end

        pedScreenActive = true

        local xOffset = 0.0
        if MATCH_PROJECT('rp:ninja') then
            xOffset = (ninjaCore and ninjaCore.IsCombatModeActive() and -0.82) or -0.57
        end

        local zOffset = 0.03

        pedScreenMiniped = miniped.Create(zOffset, xOffset, not MATCH_PROJECT('rp:ninja') and m.GetPedScreenX() or nil, getBackgroundBlur())

        applyPedScreenScale()

        if pedScreenHidden then
            SetEntityVisible(pedScreenMiniped, false, false)
        end
    end

    function m.RefreshPedScreen()
        if not pedScreenActive then
            return
        end

        miniped.Refresh(pedScreenMiniped)
    end

    function m.PreviewPedScreen(apply)
        if not pedScreenActive or not pedScreenMiniped then
            return
        end

        miniped.Refresh(pedScreenMiniped)
        apply(pedScreenMiniped)
    end

    function m.ClearPedScreenPreview()
        m.RefreshPedScreen()
    end

    m:OnStop(function()
        SetHidofOverride(false, false, 0.0, 0.0, 10000.0, 10000.0)
    end)
end

function m.SetPedScreenVisible(visible)
    pedScreenHidden = not visible

    if pedScreenMiniped and DoesEntityExist(pedScreenMiniped) then
        SetEntityVisible(pedScreenMiniped, visible, false)
    end
end

local hiddenHudComponents = nil

local function isKeptHudComponent(id)
    local components <const> = ui.HudComponent

    return id == components.NOTIFICATIONS or id == components.ITEM_FEED or id == components.HELP_CONTROLS
end

local function hideHud()
    if hiddenHudComponents then
        return
    end

    hiddenHudComponents = {}

    for _, id in pairs(ui.HudComponent) do
        if not isKeptHudComponent(id) and ui.IsHudComponentVisible(id) then
            hiddenHudComponents[#hiddenHudComponents + 1] = id
            ui.ChangeHudComponentVisibility(id, false)
        end
    end
end

local function restoreHud()
    local hidden = hiddenHudComponents
    hiddenHudComponents = nil

    for i = 1, #(hidden or {}) do
        ui.ChangeHudComponentVisibility(hidden[i], true)
    end
end

m.SURPLUS_TIP_KVP = "inventory_surplus_tip"

local SURPLUS_PILL_SETTING <const> = "inventory.surplusPill"

m:OnStart(function()
    pauseMenu.RegisterSetting(SURPLUS_PILL_SETTING, true)
end)

function m.GetExtrasUi(extras)
    if not extras or #extras == 0 then
        return false
    end

    local list = {}

    for i = 1, #extras do
        local extra = extras[i]
        local inventory = m.GetInventory(extra.id)

        list[i] = {
            id = extra.id,
            name = extra.name,
            maxWeight = m.UiMaxWeight(inventory and inventory.maxWeight or extra.maxWeight or 0.0),
            slots = inventory and inventory.slots or extra.slots,
            illegalSlots = inventory and inventory.illegalSlots or false,
            items = m.InvItemsToUiItems(inventory and inventory.items or extra.items or {}),
            accepts = extra.accepts,
            burns = extra.burns
        }
    end

    return list
end

function m.ToggleInventoryUi(visible, inventoryData)
    if visible then
        if not m.IsUiVisible() and IsPauseMenuActive() then
            return
        end

        if CPlayer().Dead or not m.isOpenable then
            return
        end

        if inventoryData then
            m.currentInventoryData = inventoryData

            local infos = { target = nil }

            local personalInventory = inventoryData.personal

            if personalInventory then
                m.modifiedPersonalInventoryId = personalInventory.id

                infos.personal = {
                    id = personalInventory.id,
                    name = personalInventory.name,
                    slots = personalInventory.slots,
                    illegalSlots = personalInventory.illegalSlots or false,
                    maxWeight = personalInventory.maxWeight + 0.0,
                    overloadMaxWeight = m.GetOverloadMaxWeight(personalInventory.id, personalInventory.maxWeight) + 0.0,
                    items = m.InvItemsToUiItems(personalInventory.items)
                }
            end

            local targetInventory = inventoryData.target
            local groundDrop, groundPickup = m.GetGroundTransferRules()

            infos.target = {
                id = targetInventory.id,
                name = targetInventory.name,
                maxWeight = m.UiMaxWeight(targetInventory.maxWeight),
                slots = targetInventory.slots,
                illegalSlots = targetInventory.illegalSlots or false,
                items = m.InvItemsToUiItems(targetInventory.items),
                groundDrop = groundDrop,
                groundPickup = groundPickup
            }

            local nearby = inventoryData.nearby

            infos.nearby = nearby and {
                id = nearby.id,
                name = nearby.name,
                maxWeight = nearby.maxWeight + 0.0,
                slots = nearby.slots,
                illegalSlots = false,
                items = m.InvItemsToUiItems(nearby.items)
            } or false

            infos.extras = m.GetExtrasUi(inventoryData.extras)

            infos.surplusTip = GetResourceKvpInt(m.SURPLUS_TIP_KVP) ~= 1
            infos.surplusPill = pauseMenu.GetSetting(SURPLUS_PILL_SETTING) ~= false

            m.SendInfos(infos)
        end

        if not m.IsUiVisible() then
            m.uiVisible = true
            hideHud()
            DisplayRadar(false)
            ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "inventory", data = { visible = true } })

            items.RefreshClothesPadlocks()

            if createPedScreen then
                createPedScreen()
            end

            m:ThreadNow(function()
                while m.IsUiVisible() do
                    m:Emit('disabledControlsTick')

                    DisableAllControlActions(0)
                    DisableAllControlActions(1)
                    DisableAllControlActions(2)
                    GAME.DisableAllAddonControlActions()
                    EnableControlAction(0, IS_RDR3 and `INPUT_PUSH_TO_TALK` or 249, true)

                    Wait(0)
                end
            end)

            ui.vueUi:Focus(true, true, 'inventory')
        end
    else
        if not m.IsUiVisible() then
            return
        end

        ui.vueUi:Unfocus('inventory')

        if deletePedScreen then
            deletePedScreen()
        end

        m.uiVisible = false
        restoreHud()
        DisplayRadar(true)
        ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "inventory", data = { visible = false } })

        if m.modifiedPersonalInventoryId then
            m.modifiedPersonalInventoryId = nil

            local GM_DATA = CPlayer.Get("GM")
            local character = GM_DATA.character

            local inventory = CPlayer.GetCharacterInventory()

            m.SendInfos({
                personal = {
                    id = inventory.identifier,
                    name = ('%s %s'):format(character.firstname or 'Jhon', character.lastname or 'Doe'),
                    maxWeight = inventory.maxWeight + 0.0,
                    overloadMaxWeight = m.GetOverloadMaxWeight(inventory.identifier, inventory.maxWeight) + 0.0,
                    slots = inventory.slots,
                    illegalSlots = inventory.illegalSlots or false,
                    items = m.InvItemsToUiItems(m.SortPersonalItems(inventory.items)),
                    ninja = ninjaCore and ninjaCore.GetInventoryNinjaInfos() or nil
                }
            })
        end

        for _, extra in ipairs(m.currentInventoryData?.extras or {}) do
            if extra.hooks?.closed then
                extra.hooks.closed()
            end
        end

        m.CallHook('closed')
        m.currentInventoryData = nil
    end
end

function m.CloseInventory(inventoryId)
    if inventoryId then
        local openedTargetInventoryId = m.currentInventoryData and m.currentInventoryData.target and m.currentInventoryData.target.id
        if not openedTargetInventoryId or tostring(openedTargetInventoryId) ~= tostring(inventoryId) then
            return
        end
    end

    m.ToggleInventoryUi(false)
end

function m.UiMaxWeight(maxWeight)
    return maxWeight == math.huge and -1.0 or maxWeight + 0.0
end

function m.SendUiMessage(action, data)
    data = data or {}
    data.action = ("inventory_%s"):format(action)
    ui.SendHud(data)
end

function m.SendInfos(infos)
    infos.action = "setInfos"
    ui.SendHud(infos)
end

function m.ShowProgressBar(duration, label, label2, drain, cancelable)
    m.SendUiMessage('showProgressBar', {
        duration = duration,
        label = label,
        label2 = label2,
        drain = drain == true,
        cancelable = cancelable == true,
    })
end

function m.HideProgressBar()
    m.SendUiMessage('hideProgressBar')
end

function m.SetWantedItems(names)
    m.SendUiMessage('setWantedItems', { names = names })
end

function m.SetInventoryOpenable(openable)
    m.isOpenable = openable

    if not openable then
        m.CloseInventory()
    end
end

function m.GetInventory(inventoryId)
    return m.inventories[inventoryId]
end

local WINDOW_BONES <const> = {
    [-1] = "window_lf",
    [0] = "window_rf",
    [1] = "window_lr",
    [2] = "window_rr"
}

function m.GetVehicleWindowOffset(ped, vehicle)
    for seat, bone in pairs(WINDOW_BONES) do
        if GetPedInVehicleSeat(vehicle, seat) == ped then
            local doorIdx = seat + 1

            if GetEntityBoneIndexByName(vehicle, bone) == -1 or not GetIsDoorValid(vehicle, doorIdx) then
                return
            end

            local head = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
            local headLocal = GetOffsetFromEntityGivenWorldCoords(vehicle, head.x, head.y, head.z)
            local entry = GetEntryPositionOfDoor(vehicle, doorIdx)
            local toDoor = GetOffsetFromEntityGivenWorldCoords(vehicle, entry.x, entry.y, entry.z) - headLocal

            if math.abs(toDoor.x) < math.abs(toDoor.y) then
                return
            end

            local _, maxDim = GetModelDimensions(GetEntityModel(vehicle))

            return vec2((maxDim.x + CFG.ThrowWindowMargin) * (seat % 2 ~= 0 and -1.0 or 1.0), headLocal.y), seat
        end
    end
end

function m.IsUiVisible()
    return m.uiVisible == true
end

function m.GetInventoryItem(name, uniqueId, inventory)
    inventory = inventory or CPlayer.GetCharacterInventory()
    local invItem, invItemIdx = inventory:GetItem(name, uniqueId)
    return invItemIdx, invItem
end

do
    local Player = SEED.Classes.CPlayer

    function Player.GetCharacterInventoryId()
        return Player.GM.character?.inventoryId
    end

    function Player.GetCharacterInventory()
        local charInventoryId = Player.GetCharacterInventoryId()
        if not charInventoryId then
            return nil
        end

        return m.inventories[charInventoryId]
    end
end
