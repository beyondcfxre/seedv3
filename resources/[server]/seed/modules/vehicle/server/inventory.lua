--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local CFG = m:CFG()

local TRUNK_DISTANCE <const> = 8.0
local MAX_TRUNK_SLOTS <const> = 120

function m.GetContainer(vehicle, containerType)
    local key = containerType == 'glovebox' and 'glovebox' or 'trunk'
    local container = vehicle[key]

    if type(container) ~= 'table' then
        container = { items = {} }
        vehicle[key] = container
    end

    container.items = container.items or {}

    if not container.slots then
        if key == 'glovebox' then
            container.slots = 10
        else
            container.slots = (CFG.VehicleModelSlots and CFG.VehicleModelSlots[vehicle.model]) or 40
        end
    end

    if container.illegalSlots == nil and key == 'trunk' then
        container.illegalSlots = CFG.TrunkIllegalSlots or 0
    end

    return container
end

function m.GetContainerId(vehicle, containerType)
    return ('%s:%s'):format(vehicle.id, containerType == 'glovebox' and 'glovebox' or 'trunk')
end

local function findItem(container, name)
    for i = 1, #container.items do
        local item = container.items[i]

        if item.name == name or item.uniqueId == name then
            return item, i
        end
    end

    return nil
end

local function itemName(name)
    return (tostring(name):gsub('%..*$', ''))
end

function m.CanOpenContainer(player, vehicle, containerType, requireKey, netId)
    if containerType ~= 'trunk' and containerType ~= 'glovebox' then
        return 'Invalid container'
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return 'Invalid vehicle'
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > TRUNK_DISTANCE then
        return 'Too far from the vehicle'
    end

    if requireKey and not m.CanAccessVehicle(player, vehicle) then
        return 'You do not have the keys'
    end

    return nil, m.GetContainerId(vehicle, containerType)
end

m:OnNetCb('subscribeToVehicleInv', function(playerId, reply, netId, vehicleClass, containerType, requireKey)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not vehicle or not entity then
        return reply('vehicle_not_owned')
    end

    local err, inventoryId = m.CanOpenContainer(player, vehicle, containerType, requireKey == true, netId)

    if err then
        return reply(err)
    end

    local container = m.GetContainer(vehicle, containerType)

    player:SetSession('vehicleContainer', {
        vehicleId = vehicle.id,
        containerType = containerType,
        inventoryId = inventoryId,
    })

    SEED.Emit('vehicle:containerOpened', player, vehicle, containerType, container, inventoryId)

    local inventory = Modules.Get('inventory')

    if inventory and inventory.OnVehicleContainerOpened then
        inventory.OnVehicleContainerOpened(player, vehicle, containerType, container, inventoryId)
    end

    reply(nil, inventoryId)
end)

m:OnNet('unsubscribeToVehicleInv', function(playerId, netId, containerType)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local session = player:GetSession('vehicleContainer')

    if session and (not containerType or session.containerType == containerType) then
        player:ClearSession('vehicleContainer')
    end

    SEED.Emit('vehicle:containerClosed', player, netId, containerType)
end)

local function openContainer(player, netId, containerType)
    local vehicle = select(1, m.GetOwnedFromNetId(netId))

    if not vehicle or not m.CanAccessVehicle(player, vehicle) then
        return nil
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity or #(player:GetCoords() - GetEntityCoords(entity)) > TRUNK_DISTANCE then
        return nil
    end

    return vehicle, m.GetContainer(vehicle, containerType)
end

m:OnNet('putVehicleItem', function(playerId, netId, name, amount, uniqueId, containerType, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local vehicle, container = openContainer(player, netId, containerType)

    if not vehicle or not container then
        return
    end

    if uniqueId ~= nil and type(uniqueId) ~= 'string' then
        return
    end

    name = itemName(name)
    amount = math.max(1, math.floor(tonumber(amount) or 0))

    if not SEED.GetItem(name) then
        return
    end

    if not player:HasItem(name, amount) then
        return
    end

    if not player:RemoveItem(name, amount) then
        return
    end

    local item = findItem(container, tostring(uniqueId or name))

    if item and item.name ~= name then
        player:AddItem(name, amount)
        return
    end

    if item then
        item.amount = item.amount + amount
    else
        if #container.items >= (container.slots or 40) then
            player:AddItem(name, amount)
            return
        end

        container.items[#container.items + 1] = {
            name = name,
            amount = amount,
            slot = math.tointeger(tonumber(toSlot)) or #container.items,
            uniqueId = uniqueId,
            extra = nil,
        }
    end

    m.Repository.Save(vehicle)

    SEED.Emit('vehicle:containerChanged', player, vehicle, containerType, container)
end)

m:OnNet('getVehicleItem', function(playerId, netId, name, amount, uniqueId, containerType, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local vehicle, container = openContainer(player, netId, containerType)

    if not vehicle or not container then
        return
    end

    if uniqueId ~= nil and type(uniqueId) ~= 'string' then
        return
    end

    name = itemName(name)
    amount = math.max(1, math.floor(tonumber(amount) or 0))

    local item, index = findItem(container, tostring(uniqueId or name))

    if not item then
        return
    end

    name = item.name

    local taken = math.min(item.amount, amount)

    if not player:AddItem(name, taken) then
        return
    end

    item.amount = item.amount - taken

    if item.amount <= 0 then
        table.remove(container.items, index)
    end

    m.Repository.Save(vehicle)

    SEED.Emit('vehicle:containerChanged', player, vehicle, containerType, container)
end)

m:OnNet('dropVehicleItem', function(playerId, netId, name, amount, uniqueId, fromSlot)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local vehicle, container = openContainer(player, netId, 'trunk')

    if not vehicle or not container then
        return
    end

    if uniqueId ~= nil and type(uniqueId) ~= 'string' then
        return
    end

    name = itemName(name)
    amount = math.max(1, math.floor(tonumber(amount) or 0))

    local item, index = findItem(container, tostring(uniqueId or name))

    if not item then
        return
    end

    local taken = math.min(item.amount, amount)

    item.amount = item.amount - taken

    if item.amount <= 0 then
        table.remove(container.items, index)
    end

    amount = taken
    name = item.name

    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return
    end

    SEED.Emit('inventory:dropFromVehicle', player, _G.Entity(entity).state.identifier, name, amount, GetEntityCoords(entity))
    m.Repository.Save(vehicle)
end)

m:OnNet('putVehicleLoot', function(playerId, netId, lootId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local vehicle, container = openContainer(player, netId, 'trunk')

    if not vehicle or not container then
        return
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return
    end

    SEED.Emit('inventory:pickupLootToVehicle', player, _G.Entity(entity).state.identifier, tonumber(lootId), container)

    m.Repository.Save(vehicle)
end)
