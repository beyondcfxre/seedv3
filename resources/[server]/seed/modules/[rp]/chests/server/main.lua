--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('chests')
if not m then
    return
end

local CHEST_KEY_ITEM <const> = 'chest_key'

local function resolve(playerId, chestId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return nil, nil, 0x1
    end

    local chest = m.GetChest(chestId)

    if not chest then
        return nil, nil, 0x1
    end

    if not chest:AssertDistance(player) then
        return nil, nil, 0x2
    end

    local accessError = chest:CanAccess(player)

    if accessError then
        return nil, nil, accessError
    end

    return player, chest, nil
end

local function heldIn(inventoryModule, inventoryId, name)
    local inventory = inventoryModule.GetInventoryById and inventoryModule.GetInventoryById(inventoryId)
    local total = 0

    for _, record in ipairs(inventory and inventory.items or {}) do
        if record.name == name then
            total = total + (tonumber(record.amount) or 0)
        end
    end

    return total
end

local function validMove(playerId, chest, data)
    local player = SEED.GetPlayer(playerId)

    if not player or type(data) ~= 'table' or type(data.name) ~= 'string' then
        return false
    end

    local item = SEED.GetItem(data.name)

    if not item then
        return false
    end

    local amount = math.floor(tonumber(data.amount) or 0)

    if not (amount >= 1 and amount <= 100000) then
        return false
    end

    return true
end

m:OnNet('getChestItem', function(playerId, chestId, name, amount, uniqueId, toSlot, fromSlot)
    local player, chest = resolve(playerId, chestId)

    if not player or not chest then
        return
    end

    local inventoryModule = Modules.Get('inventory')

    if not inventoryModule or not inventoryModule.RemoveItemFromInventory then
        return
    end

    local data = { name = name, amount = amount }

    if not validMove(playerId, chest, data) then
        return
    end

    local item = SEED.GetItem(name)
    local count = item.isUnique and 1 or math.floor(amount)

    if heldIn(inventoryModule, chest.inventoryId, name) < count then
        return
    end

    if not inventoryModule.RemoveItemFromInventory(chest.inventoryId, name, count) then
        return
    end

    if item.isUnique then
        inventoryModule.AddItemToCharacter(player, name, 1, { uniqueId = uniqueId })
    else
        inventoryModule.AddItemToCharacter(player, name, count)
    end

    player:SaveCharacter()
end)

m:OnNet('putChestItem', function(playerId, chestId, name, amount, uniqueId, toSlot, fromSlot)
    local player, chest = resolve(playerId, chestId)

    if not player or not chest then
        return
    end

    local inventoryModule = Modules.Get('inventory')

    if not inventoryModule or not inventoryModule.AddItemToInventory then
        return
    end

    local data = { name = name, amount = amount }

    if not validMove(playerId, chest, data) then
        return
    end

    local removed = false

    if player:GetItemCount(name) < math.floor(amount) then
        return
    end

    if inventoryModule.RemoveItemFromCharacter then
        removed = inventoryModule.RemoveItemFromCharacter(player, name, math.floor(amount))
    else
        removed = player:RemoveItem(name, math.floor(amount))
    end

    if not removed then
        return
    end

    inventoryModule.AddItemToInventory(chest.inventoryId, name, math.floor(amount))

    player:SaveCharacter()
end)

m:OnNet('dropChestItem', function(playerId, chestId, name, amount, uniqueId, fromSlot)
    local player, chest = resolve(playerId, chestId)

    if not player or not chest then
        return
    end

    local inventoryModule = Modules.Get('inventory')

    if not inventoryModule or not inventoryModule.RemoveItemFromInventory then
        return
    end

    local data = { name = name, amount = amount }

    if not validMove(playerId, chest, data) then
        return
    end

    if heldIn(inventoryModule, chest.inventoryId, name) < math.floor(amount) then
        return
    end

    if inventoryModule.RemoveItemFromInventory(chest.inventoryId, name, math.floor(amount)) then
        SEED.Emit('chests:itemDropped', player, chest.id, name, math.floor(amount), player:GetCoords())
    end
end)

m:OnNet('putChestLoot', function(playerId, chestId, lootId, toSlot)
    local player, chest = resolve(playerId, chestId)

    if not player or not chest then
        return
    end

    SEED.Emit('chests:lootToChest', player, chest.id, tonumber(lootId), toSlot)
end)

m:OnNet('closedChest', function(playerId, chestId)
    local inventoryModule = Modules.Get('inventory')

    if inventoryModule and inventoryModule.CloseInventoryFor then
        inventoryModule.CloseInventoryFor(playerId)
    end
end)

m:OnNetCb('openChest', function(playerId, reply, chestId)
    local player, chest, errorCode = resolve(playerId, chestId)

    if not player or not chest then
        return reply(errorCode or 0x1)
    end

    local inventoryModule = Modules.Get('inventory')

    if not inventoryModule then
        return reply(0x1)
    end

    local inventoryId = chest:GetOrCreateInventory()
    player:SetSession('openedChestId', chest.id)

    inventoryModule.OpenInventoryFor(playerId, inventoryId)

    reply(nil)
end)

m:OnNetCb('giveChestKey', function(playerId, reply, chestId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply(0x1)
    end

    if not player:HasPermission('manage_world_editor') then
        return reply(0x2)
    end

    local chest = m.GetChest(chestId)

    if not chest or chest.data.keyAccess ~= true then
        return reply(0x1)
    end

    local inventoryModule = Modules.Get('inventory')

    if inventoryModule and inventoryModule.AddItemToCharacter then
        inventoryModule.AddItemToCharacter(player, CHEST_KEY_ITEM, 1, { chestId = chestId })
    else
        player:AddItem(CHEST_KEY_ITEM, 1, { chestId = chestId })
    end

    player:SaveCharacter()
    reply(nil)
end)

SEED.AddCommand('createchest', function(playerId, args, player)
    if not player:HasPermission('manage_world_editor') then
        return
    end

    local name = type(args) == 'table' and table.concat(args, ' ', 1) or nil

    if not name or name == '' then
        name = 'Coffre'
    end

    local id = DB.GenerateId()
    local coords = player:GetCoords()

    m.SaveChest(id, {
        name = name,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        weight = 100.0,
        minDistance = 1.5,
        keyAccess = true,
        anyoneAccess = false,
        inventoryId = ('chest:%s'):format(id),
    })

    m:EmitClient('chestCreated', playerId, id)
end, { help = 'Create a chest where you stand' }, { permission = 'manage_world_editor' })
