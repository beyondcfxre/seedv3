--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local items = Modules.Get('items')

local diving = Modules.Get('diving-gta5')

local function wholeAmount(invItem, amount)
    if invItem.uniqueId then
        return 1
    end

    amount = tonumber(amount)

    return amount and math.tointeger(amount) or nil
end

local function getShownPersonalId()
    return m.modifiedPersonalInventoryId or CPlayer.GetCharacterInventoryId()
end

local function getSectionInventory(inventoryId)
    if inventoryId == 'proximity' then
        return nil
    end

    return m.GetInventory(inventoryId)
end

local function isPersonal(inventoryId)
    return inventoryId == getShownPersonalId()
end

local function getTransferableAmount(inventory, weight, amount)
    local freeWeight = m.GetOverloadMaxWeight(inventory.identifier, inventory.maxWeight) - inventory:GetWeight()

    if weight <= 0 or amount * weight <= freeWeight then
        return amount
    end

    return math.floor(freeWeight / weight)
end

local function playDropAnim()
    local player = CPlayer()

    if not player.OnFoot then
        return
    end

    local dict <const> = 'anim@heists@narcotics@trash'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(player.Ped, dict, 'throw_a', 8.0, -8.0, -1, 48)
    freeAnimDict()
end

function m.DropOwnItem(invItem, itemUid, amount, slot, inventoryId)
    amount = wholeAmount(invItem, amount)

    if not amount or amount < 1 then
        GAME.Notification(i18n('layouts.words.invalid_amount'))
        return
    end

    m.ExpectOwnChange(itemUid, -amount)

    local player = CPlayer()
    local windowOffset = player.Vehicle ~= 0 and m.GetVehicleWindowOffset(player.Ped, player.Vehicle) or nil

    m:EmitServer('dropItem', itemUid, amount, windowOffset, slot, inventoryId)

    playDropAnim()
end

local function rememberDropPosition(data, landingUid)
    if type(data.dropPosition) ~= 'table' or type(landingUid) ~= 'string' or m.modifiedPersonalInventoryId then
        return
    end

    local beforeItemUid = data.dropPosition.beforeItemUid
    m.SetPendingPersonalPlacement(landingUid, type(beforeItemUid) == 'string' and beforeItemUid or nil)
end

local function getPickup(pickupId)
    local ground = m.GetShownGround()
    local pickups = ground and ground.items or {}

    for i = 1, #pickups do
        local pickup = pickups[i]
        if pickup.metaUi?.pickupId == pickupId then
            local suffix <const> = pickup.uniqueId or pickup.stackKey

            return suffix and ('%s.%s'):format(pickup.name, suffix) or pickup.name, pickup.amount
        end
    end

    return nil
end

local function getPickupLandingUid(pickupId)
    return (getPickup(pickupId))
end

local function expectOwnPickup(pickupId)
    local uid, amount = getPickup(pickupId)

    if uid and amount then
        m.ExpectOwnChange(uid, amount)
    end
end

local function isCarriedSection(inventoryId)
    if m.modifiedPersonalInventoryId then
        return false
    end

    return inventoryId == CPlayer.GetCharacterInventoryId()
end

local function expectOwnTransfer(data, uid, amount)
    local fromCarried, toCarried = isCarriedSection(data.from), isCarriedSection(data.to)

    if fromCarried and not toCarried then
        m.ExpectOwnChange(uid, -amount)
    elseif toCarried and not fromCarried then
        m.ExpectOwnChange(uid, amount)
    end
end

local function getTransferAmount(data, name, uniqueId)
    if data.amount ~= nil then
        return data.amount
    end

    local inventory = getSectionInventory(data.from)

    if inventory and math.type(data.fromSlot) == 'integer' then
        local invItem, pile = inventory:GetItemAtSlot(data.fromSlot)

        if pile and invItem:GetUID() == data.itemUid then
            return pile.amount
        end
    end

    local invItem = inventory and inventory:GetItem(name, uniqueId)

    return invItem and invItem.amount or 1
end

local wearWhenArrived = {}
local WEAR_WHEN_ARRIVED_MS <const> = 5000

local function wearOwnItem(itemUid)
    local name, uniqueId = m.UnpackItemUid(itemUid)
    local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)

    if invItemIdx == -1 or invItem.amount == 0 then
        return false
    end

    if items and items.EQUIPPABLE[name] then
        items.SetEquipped(itemUid, true)
        return true
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('you_can_t_change_clothes_right_now'))
        return false
    end

    m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, itemUid, 'use')
    return true
end

local forwardWhenArrived = {}
local FORWARD_WHEN_ARRIVED_MS <const> = 5000

local function pilesBySlot(invItem)
    local bySlot = {}

    for _, pile in ipairs(invItem and invItem.piles or {}) do
        bySlot[pile.slot] = pile.amount
    end

    return bySlot
end

local function dropExpired(queue)
    local now = GetGameTimer()

    while queue[1] and queue[1].expiry < now do
        table.remove(queue, 1)
    end
end

local function forwardWhenItArrives(uid, amount, forward)
    local awaited = forwardWhenArrived[uid]

    if awaited then
        dropExpired(awaited.queue)
    end

    if not awaited or #awaited.queue == 0 then
        local name, uniqueId = m.UnpackItemUid(uid)
        local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)

        awaited = { before = pilesBySlot(invItemIdx ~= -1 and invItem or nil), queue = {} }
        forwardWhenArrived[uid] = awaited
    end

    local arrival = { amount = amount, expiry = GetGameTimer() + FORWARD_WHEN_ARRIVED_MS, forward = forward }
    awaited.queue[#awaited.queue + 1] = arrival

    return arrival
end

local function dropForward(uid, arrival)
    local awaited = forwardWhenArrived[uid]

    if not awaited then
        return
    end

    for i = #awaited.queue, 1, -1 do
        if awaited.queue[i] == arrival then
            table.remove(awaited.queue, i)
        end
    end

    if #awaited.queue == 0 then
        forwardWhenArrived[uid] = nil
    end
end

local function forwardArrived(inventory, invItem)
    local uid = invItem:GetUID()
    local awaited = forwardWhenArrived[uid]

    if not awaited or invItem.parent ~= inventory then
        return
    end

    local queue = awaited.queue
    dropExpired(queue)

    if #queue == 0 then
        forwardWhenArrived[uid] = nil
        return
    end

    local piles = pilesBySlot(invItem)
    local slot, grown = nil, 0

    for pileSlot, amount in pairs(piles) do
        local delta = amount - (awaited.before[pileSlot] or 0)

        if delta > grown then
            slot, grown = pileSlot, delta
        end
    end

    if not slot then
        return
    end

    local sends = {}

    while grown > 0 and queue[1] do
        local arrival = queue[1]
        local amount = math.min(grown, arrival.amount)

        arrival.amount = arrival.amount - amount
        grown = grown - amount
        piles[slot] = piles[slot] - amount
        sends[#sends + 1] = { forward = arrival.forward, amount = amount }

        if arrival.amount <= 0 then
            table.remove(queue, 1)
        end
    end

    awaited.before = piles

    if #queue == 0 then
        forwardWhenArrived[uid] = nil
    end

    for i = 1, #sends do
        sends[i].forward(slot, sends[i].amount)
    end
end

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemAdded', function(invItem)
        forwardArrived(inventory, invItem)
    end)

    inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
        if amount > oldAmount then
            forwardArrived(inventory, invItem)
        end
    end)

    inventory:on('itemAdded', function(invItem)
        local uid = invItem:GetUID()
        local expiry = wearWhenArrived[uid]

        if invItem.parent ~= inventory then
            return
        end

        local isAwaited <const> = expiry ~= nil and GetGameTimer() <= expiry

        wearWhenArrived[uid] = nil

        if isAwaited or invItem.name == 'bag' then
            wearOwnItem(uid)
        end
    end)
end)

local function giveOutOfContainer(data, name, uniqueId, cb)
    local from = m.GetInventory(data.fromInventoryId)
    local invItem = from and from:GetItem(name, uniqueId, false)

    if not invItem then
        cb('err')
        return
    end

    local fromSlot = math.type(data.fromSlot) == 'integer' and data.fromSlot or (invItem.piles and invItem.piles[1] and invItem.piles[1].slot)
    local amount = data.amount

    if math.type(amount) ~= 'integer' then
        amount = invItem.amount

        if fromSlot then
            local slotItem, pile = from:GetItemAtSlot(fromSlot)

            if pile and slotItem:GetUID() == data.itemUid then
                amount = pile.amount
            end
        end
    end

    if amount < 1 then
        cb('err')
        return
    end

    if data.to == 'proximity' then
        if not invItem.canRemove then
            GAME.Notification(i18nU('not_droppable', invItem.label))
            cb('err')
            return
        end

        m.DropOwnItem(invItem, data.itemUid, amount, fromSlot, from.identifier)
        cb('ok')
        return
    end

    local inventoryData = m.currentInventoryData

    if not inventoryData?.hooks?.addTargetItem then
        cb('err')
        return
    end

    m.ExpectOwnChange(data.itemUid, -amount)

    if inventoryData.reachesOwnContainers then
        m.CallHook('addTargetItem', {
            name = name, uniqueId = uniqueId, amount = amount, itemUid = data.itemUid, toSlot = data.toSlot, fromSlot = fromSlot,
            fromInventoryId = data.fromInventoryId
        }, function(err)
            cb(err and 'err' or 'ok')
        end)
        return
    end

    local toSlot = data.toSlot

    forwardWhenItArrives(data.itemUid, amount, function(slot, arrived)
        if m.currentInventoryData ~= inventoryData then
            return
        end

        m.CallHook('addTargetItem', { name = name, uniqueId = uniqueId, amount = arrived, itemUid = data.itemUid, toSlot = toSlot, fromSlot = slot }, function() end)
    end)

    m:EmitServer('moveItem', from.identifier, fromSlot, data.itemUid, CPlayer.GetCharacterInventoryId(), nil, amount)
    cb('ok')
end

local function transferTargetGround(data, name, uniqueId, cb)
    local inventoryData = m.currentInventoryData
    local target = inventoryData and inventoryData.target
    local toGround = data.to == 'proximity'
    local targetSide = toGround and data.from or data.to

    if not target or not inventoryData.nearby or m.modifiedPersonalInventoryId or tostring(target.id) ~= tostring(targetSide) then
        cb('err')
        return
    end

    local hookName = toGround and 'dropTargetItem' or 'pickupToTarget'

    if not inventoryData.hooks or not inventoryData.hooks[hookName] then
        cb('err')
        return
    end

    local hookData

    if toGround then
        hookData = {
            name = name,
            uniqueId = uniqueId,
            amount = getTransferAmount(data, name, uniqueId),
            itemUid = data.itemUid,
            fromSlot = math.type(data.fromSlot) == 'integer' and data.fromSlot or nil
        }
    else
        hookData = {
            lootId = tonumber(data.itemUid),
            toSlot = math.type(data.toSlot) == 'integer' and data.toSlot or nil
        }
    end

    m.CallHook(hookName, hookData, function(err)
        if err then
            cb('err')
            return
        end

        if toGround then
            playDropAnim()
        else
            m:Emit('lootPickedUp')
        end

        cb('ok')
    end)
end

local function transferWithExtra(data, name, uniqueId, fromExtra, toExtra, cb)
    local hookName = toExtra and 'addTargetItem' or 'removeTargetItem'
    local hook = ((toExtra or fromExtra).hooks or {})[hookName]

    if not hook or data.from == 'proximity' or data.to == 'proximity' or data.fromInventoryId or data.toInventoryId then
        cb('err')
        return
    end

    local amount = getTransferAmount(data, name, uniqueId)

    if not fromExtra then
        m.ExpectOwnChange(data.itemUid, -amount)
    elseif not toExtra then
        m.ExpectOwnChange(data.itemUid, amount)
    end

    hook({
        name = name,
        uniqueId = uniqueId,
        amount = amount,
        itemUid = data.itemUid,
        toSlot = data.toSlot,
        fromSlot = data.fromSlot,
        fromInventoryId = toExtra and fromExtra and fromExtra.id or nil
    }, function(err)
        cb(err and 'err' or 'ok')
    end)
end

m.UiReceivers = {
    ['hideUi'] = function(data, cb)
        m.ToggleInventoryUi(false)
        cb('ok')
    end,
    ['surplusTipSeen'] = function(data, cb)
        SetResourceKvpInt(m.SURPLUS_TIP_KVP, 1)

        cb('ok')
    end,
    ['setCharacterPreviewVisible'] = function(data, cb)
        m.SetPedScreenVisible(data.visible ~= false)
        cb('ok')
    end,
    ['uiScale'] = function(data, cb)
        m.SetPedScreenScale(data.scale)
        cb('ok')
    end,
    ['assignHotbarItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if isPersonal(data.from) then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('ok')
                return
            end

            local hotbarKeyInfos = m.hotbarKeysInfos[data.to]
            hotbarKeyInfos.itemUid = data.itemUid
            hotbarKeyInfos.htmlInfo.icon = invItem.icon
            hotbarKeyInfos.htmlInfo.label = invItem.label

            SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(data.to)), json.encode({ itemUid = data.itemUid, htmlInfoIcon = invItem.icon, htmlInfoLabel = invItem.label }))

            m.SendInfos({ hotbar = m.GetHotbarUIMessage() })
            cb('ok')
        else
            cb('ok')
        end
    end,
    ['cancelHotbarItem'] = function(data, cb)
        if isPersonal(data.from) then
            local hotbarKeyInfos = m.hotbarKeysInfos[data.to]
            if not hotbarKeyInfos or not hotbarKeyInfos.itemUid then
                cb('ok')
                return
            end

            hotbarKeyInfos.itemUid = nil
            hotbarKeyInfos.htmlInfo.icon = nil
            hotbarKeyInfos.htmlInfo.label = nil

            DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(('hotbar_key:%u'):format(data.to)))

            m.SendInfos({ hotbar = m.GetHotbarUIMessage() })
            cb('ok')
        else
            cb('ok')
        end
    end,
    ['moveSlot'] = function(data, cb)
        local inventory = getSectionInventory(data.section)

        if not inventory or not inventory.slots or math.type(data.from) ~= 'integer' or math.type(data.to) ~= 'integer' then
            cb('err')
            return
        end

        local invItem = inventory:GetItemAtSlot(data.from)
        if not invItem then
            cb('err')
            return
        end

        local amount = data.amount

        m:EmitServer('moveSlot', inventory.identifier, data.from, data.to, amount)
        cb('ok')
    end,
    ['armorPlateOn'] = function(data, cb)
        local kevlarName = m.UnpackItemUid(data.kevlarUid)

        if kevlarName ~= 'kevlar' or not isPersonal(data.plateSection) or not isPersonal(data.kevlarSection) then
            cb('err')
            return
        end

        items.UseArmorPlateOn(getSectionInventory(data.plateSection).identifier, data.kevlarUid)
        cb('ok')
    end,
    ['weaponRepairOn'] = function(data, cb)
        if type(data.kitUid) ~= 'string' or type(data.weaponUid) ~= 'string'
            or not isPersonal(data.kitSection) or not isPersonal(data.weaponSection) or not items.UseWeaponRepairOn then
            cb('err')
            return
        end

        items.UseWeaponRepairOn(getSectionInventory(data.kitSection).identifier, data.kitUid, data.weaponUid)
        cb('ok')
    end,
    ['gatherSlots'] = function(data, cb)
        local inventory = getSectionInventory(data.section)

        if not inventory or not inventory.slots or math.type(data.slot) ~= 'integer' then
            cb('err')
            return
        end

        m:EmitServer('gatherSlots', inventory.identifier, data.slot)
        cb('ok')
    end,
    ['sortSlots'] = function(data, cb)
        local inventory = getSectionInventory(data.section)

        if not inventory or not inventory.slots or (data.by ~= 'name' and data.by ~= 'weight') then
            cb('err')
            return
        end

        m:EmitServer('sortSlots', inventory.identifier, data.by, data.descending == true)
        cb('ok')
    end,
    ['reorderItem'] = function(data, cb)
        if data.from ~= CPlayer.GetCharacterInventoryId() then
            cb('err')
            return
        end

        m.ReorderPersonalItem(data.itemUid, data.beforeItemUid)
        cb('ok')
    end,
    ['transferItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)
        local fromExtra, toExtra = m.GetExtraSection(data.from), m.GetExtraSection(data.to)

        if fromExtra or toExtra then
            transferWithExtra(data, name, uniqueId, fromExtra, toExtra, cb)
            return
        end

        if data.toInventoryId or data.fromInventoryId then
            local amount = data.amount

            if data.from == 'proximity' then
                local pickupId = tonumber(data.itemUid)

                if not pickupId or not data.toInventoryId or data.fromInventoryId then
                    cb("err")
                    return
                end

                expectOwnPickup(pickupId)
                m:EmitServerCb('pickupLoot', function() end, pickupId, nil, data.toInventoryId)
                m:Emit('lootPickedUp')
                cb("ok")
                return
            end

            if data.fromInventoryId and not data.toInventoryId and isPersonal(data.from) and not isPersonal(data.to) then
                giveOutOfContainer(data, name, uniqueId, cb)
                return
            end

            expectOwnTransfer(data, data.itemUid, amount)
            rememberDropPosition(data, data.itemUid)

            if not isPersonal(data.from) then
                local inventoryData = m.currentInventoryData

                if not inventoryData?.hooks?.removeTargetItem then
                    cb("err")
                    return
                end

                local arrival = nil
                local toInventoryId = data.toInventoryId

                if toInventoryId and not inventoryData.reachesOwnContainers and math.type(amount) == 'integer' then
                    arrival = forwardWhenItArrives(data.itemUid, amount, function(slot, arrived)
                        m:EmitServer('moveItem', CPlayer.GetCharacterInventoryId(), slot, data.itemUid, toInventoryId, nil, arrived)
                    end)
                end

                m.CallHook("removeTargetItem", {
                    name = name,
                    uniqueId = uniqueId,
                    amount = amount,
                    itemUid = data.itemUid,
                    fromInventoryId = data.fromInventoryId,
                    toInventoryId = data.toInventoryId,
                    appendToLast = data.appendToLast == true,
                    fromSlot = data.fromSlot
                }, function(err)
                    if err and arrival then
                        dropForward(data.itemUid, arrival)
                    end

                    cb(err and "err" or "ok")
                end)

                return
            end

            local from = data.fromInventoryId and m.GetInventory(data.fromInventoryId) or getSectionInventory(data.from)
            local to = data.toInventoryId and m.GetInventory(data.toInventoryId) or getSectionInventory(data.to)
            local invItem = from and from:GetItem(name, uniqueId, false)

            if not invItem or not to then
                cb("err")
                return
            end

            local fromSlot = math.type(data.fromSlot) == "integer" and data.fromSlot or (invItem.piles and invItem.piles[1] and invItem.piles[1].slot)
            local toSlot = not data.toInventoryId and data.toSlot or nil

            m:EmitServer("moveItem", from.identifier, fromSlot, data.itemUid, to.identifier, toSlot, amount)
            cb("ok")
            return
        end

        if (data.from == 'proximity') ~= (data.to == 'proximity') then
            local other = data.from == 'proximity' and data.to or data.from

            if not isPersonal(other) then
                transferTargetGround(data, name, uniqueId, cb)
                return
            end
        end

        local amount = getTransferAmount(data, name, uniqueId)

        local isFromPersonal = isPersonal(data.from)

        local sourceInventory = getSectionInventory(data.from)
        local destinationInventory = getSectionInventory(data.to)

        if sourceInventory and destinationInventory then
            local _, sourceInvItem = m.GetInventoryItem(name, uniqueId, sourceInventory)

            if sourceInvItem then
                amount = getTransferableAmount(destinationInventory, sourceInvItem.weight, amount)

                if amount < 1 then
                    GAME.Notification(i18n('not_enough_space'))
                    cb('err')
                    return
                end
            end
        end

        if isFromPersonal then
            if data.from == CPlayer.GetCharacterInventoryId() then
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
                if invItemIdx == -1 or invItem.amount == 0 then
                    cb('err')
                    return
                end

                if data.to == 'proximity' then
                    if not invItem.canRemove then
                        GAME.Notification(i18nU('not_droppable', invItem.label))
                        cb('err')
                        return
                    end

                    m.DropOwnItem(invItem, data.itemUid, amount, data.fromSlot)
                    cb('ok')
                    return
                end
            end

            m.ExpectOwnChange(data.itemUid, -amount)
            m.CallHook('addTargetItem', { name = name, uniqueId = uniqueId, amount = amount, itemUid = data.itemUid, toSlot = data.toSlot, fromSlot = data.fromSlot }, function(err)
                if err then
                    cb('err')
                    return
                end

                cb('ok')
            end)
        elseif data.from == 'proximity' then
            if data.to ~= CPlayer.GetCharacterInventoryId() then
                cb('err')
                return
            end

            local pickupId = tonumber(data.itemUid)
            rememberDropPosition(data, getPickupLandingUid(pickupId))
            expectOwnPickup(pickupId)
            m:EmitServerCb('pickupLoot', function() end, pickupId, data.toSlot)
            m:Emit('lootPickedUp')
            cb('ok')
        else
            local inventory = m.GetInventory(m.currentInventoryData.target.id)
            if inventory then
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId, inventory)
                if invItemIdx == -1 or invItem.amount == 0 then
                    cb('err')
                    return
                end
            end

            rememberDropPosition(data, data.itemUid)
            m.ExpectOwnChange(data.itemUid, amount)
            m.CallHook('removeTargetItem', { name = name, uniqueId = uniqueId, amount = amount, itemUid = data.itemUid, appendToLast = data.appendToLast == true, toSlot = data.toSlot, fromSlot = data.fromSlot }, function(err)
                if err then
                    cb('err')
                    return
                end

                cb('ok')
            end)
        end
    end,
    ['mouseEnterClothItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if isPersonal(data.from) then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            IO.Debug('mouseEnterClothItem', json.encode(data))
            local item = SEED.GetItem(name)

            if item and item.previewIn then
                item.previewIn(invItem)
            end
        end

        cb('ok')
    end,
    ['mouseLeaveClothItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if isPersonal(data.from) then
            IO.Debug('mouseLeaveClothItem', json.encode(data))
            local item = SEED.GetItem(name)

            if item and item.previewOut then
                local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
                item.previewOut(invItemIdx ~= -1 and invItem or nil)
            end
        end

        cb('ok')
    end,
    ['clothWear'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if isPersonal(data.from) then
            local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
            if invItemIdx == -1 or invItem.amount == 0 then
                cb('err')
                return
            end

            if not isPersonal(data.to) then
                cb('err')
                return
            end

            cb(wearOwnItem(data.itemUid) and 'ok' or 'err')
        else
            if data.to ~= CPlayer.GetCharacterInventoryId() then
                cb('err')
                return
            end

            local landingUid = data.from == 'proximity' and getPickupLandingUid(tonumber(data.itemUid)) or data.itemUid

            if not landingUid then
                cb('err')
                return
            end

            wearWhenArrived[landingUid] = GetGameTimer() + WEAR_WHEN_ARRIVED_MS

            local landingName = (m.UnpackItemUid(landingUid))

            local wearOnArrival = items.EQUIPPABLE[landingName] or not CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges)

            if wearOnArrival then
                items:EmitServer('clothes:wearOnArrival', landingName)
            end

            m.UiReceivers['transferItem']({
                from = data.from,
                to = data.to,
                itemUid = data.itemUid,
                fromSlot = data.fromSlot,
                toSlot = nil,
                amount = nil,
            }, function(result)
                if result == 'err' then
                    wearWhenArrived[landingUid] = nil
                end

                cb(result)
            end)

            if wearOnArrival then
                items:EmitServer('clothes:wearOnArrival', nil)
            end
        end
    end,
    ['clothUnwear'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if not isPersonal(data.from) then
            cb('err')
            return
        end

        local invItemIdx, invItem = m.GetInventoryItem(name, uniqueId)
        if invItemIdx == -1 or invItem.amount == 0 then
            cb('err')
            return
        end

        if isPersonal(data.to) then
            local toSlot = math.type(data.toSlot) == 'integer' and data.toSlot or nil

            if items and items.EQUIPPABLE[name] then
                items.SetEquipped(data.itemUid, false, toSlot)
                cb('ok')
                return
            end

            if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
                GAME.Notification(i18n('you_can_t_change_clothes_right_now'))
                cb('err')
                return
            end

            if type(data.dropPosition) == 'table' and not m.modifiedPersonalInventoryId then
                local beforeItemUid = data.dropPosition.beforeItemUid
                m.ReorderPersonalItem(data.itemUid, type(beforeItemUid) == 'string' and beforeItemUid or nil)
            end

            if toSlot and items and items.SetUnwearSlot then
                items.SetUnwearSlot(name, invItem.uniqueId, toSlot)
            end

            m.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, data.itemUid, 'use')
            cb('ok')
        else
            cb('ok')
        end
    end,
    ['actionItem'] = function(data, cb)
        local name, uniqueId = m.UnpackItemUid(data.itemUid)

        if data.id == 'delete' and data.inventoryId == 'proximity' and m.currentInventoryData?.nearby then
            m:EmitServer('deleteLoot', tonumber(data.itemUid))
            cb('ok')
            return
        end

        local target = m.currentInventoryData and m.currentInventoryData.target

        if data.id == 'delete' and target and data.inventoryId == target.id then
            if target.id == 'proximity' then
                m:EmitServer('deleteLoot', tonumber(data.itemUid))
                cb('ok')
                return
            end

            local inventory = m.GetInventory(target.id)
            local targetItem = inventory and inventory:GetItem(name, uniqueId, false)
            local amount = targetItem and wholeAmount(targetItem, data.amount)

            if not inventory or not amount or amount < 1 then
                cb('err')
                return
            end

            m:EmitServer('deleteItem', data.itemUid, amount, data.slot, inventory.identifier)
            cb('ok')
            return
        end

        local actionInventory = getSectionInventory(data.inventoryId)
        local invItem = actionInventory and actionInventory:GetItem(name, uniqueId, false)
        if not invItem or invItem.amount == 0 then
            cb('err')
            return
        end

        if data.id == 'rename' then
            if not invItem.uniqueId then
                GAME.Notification(i18nU('cannot_rename_stackable', invItem.label))
                cb('err')
                return
            end

            local newLabel = Utils.String.Trim(type(data.label) == 'string' and data.label or '')
            if newLabel == '' or newLabel:len() > 30 or newLabel == invItem.label then
                cb('err')
                return
            end

            m:EmitServer('renameItem', data.itemUid, newLabel)
            cb('ok')
        elseif data.id == 'give' then
            if not invItem.canRemove then
                GAME.Notification(i18nU('not_droppable', invItem.label))
                cb('err')
                return
            end

            if m.StartHandling then
                local amount = wholeAmount(invItem, data.amount)

                if not amount or amount < 1 or amount > invItem.amount then
                    GAME.Notification(i18n('layouts.words.invalid_amount'))
                    cb('err')
                    return
                end

                local started, reason = m.StartHandling({ itemUid = data.itemUid, amount = amount, slot = data.slot, inventoryId = actionInventory.identifier, invItem = invItem })

                if not started then
                    GAME.Notification(reason)
                    cb('err')
                    return
                end

                m.ToggleInventoryUi(false)
                cb('ok')
                return
            end

            local closestPlayer, closestDistance = GAME.GetClosestPlayer()

            if closestDistance == -1 or closestDistance > 3 then
                GAME.Notification(i18nU('no_players_nearby'))
                cb('err')
                return
            end

            local closestPlayerPed = GetPlayerPed(closestPlayer)

            if not IsPedOnFoot(closestPlayerPed) then
                GAME.Notification(i18nU('in_vehicle_give', invItem.label))
                cb('err')
                return
            end

            local amount = wholeAmount(invItem, data.amount)
            m.ExpectOwnChange(data.itemUid, -amount)
            m:EmitServer('giveItem', GetPlayerServerId(closestPlayer), data.itemUid, amount, data.slot, actionInventory.identifier)
            m:Emit('giveItemTriggered')
            cb('ok')
        elseif data.id == 'drop' and not m.StartHandling then
            if not invItem.canRemove then
                GAME.Notification(i18nU('not_droppable', invItem.label))
                cb('err')
                return
            end

            local amount = wholeAmount(invItem, data.amount)
            m.DropOwnItem(invItem, data.itemUid, amount, data.slot, actionInventory.identifier)
            cb('ok')
        elseif data.id == 'delete' then
            local amount = wholeAmount(invItem, data.amount)
            m.ExpectOwnChange(data.itemUid, -amount)
            m:EmitServer('deleteItem', data.itemUid, amount, data.slot, actionInventory.identifier)
            cb('ok')
        else
            m.RunInventoryItemAction(actionInventory, invItem, data.itemUid, data.id, data)
            cb('ok')
        end
    end,
    ['removeDivingMask'] = function(_, cb)
        cb('ok')

        diving?.UnequipDivingMask()
    end,
    ['toggleParachuteVisibility'] = function(data, cb)
        local parachuteState = GetPedParachuteState(CPlayer().Ped)
        local parachuteItem = items.GetEquippedClothItem('gadget_parachute')
        if (parachuteState ~= -1 and parachuteState ~= 0) or items.GetEquippedClothItem('bag') or not parachuteItem then
            cb('err')
            return
        end

        if data.visible then
            local d, t = items.GetComponentDrawableAndTexture(parachuteItem.extra.h, parachuteItem.extra.fh)
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, d, t)
        else
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, 0, 0)
        end

        cb('ok')
        m.SendUiMessage('parachuteVisibilityResult', { visible = data.visible })
    end,
}
