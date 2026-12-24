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

local ORIGIN = m.OwnedVehiclePurchaseOrigin
local RESPAWN_RATE_LIMIT <const> = CFG.VehicleRespawnRateLimit or 30000

local function normalizePlate(plate, model)
    local value = type(plate) == 'string' and plate:upper():gsub('%s+', '') or ''

    if value == '' then
        value = ('%s%04d'):format(model:sub(1, 3):upper(), math.random(1, 9999))
    end

    return value:sub(1, 8)
end

local function defaultName(data)
    return data.name or (data.model:gsub('^%l', string.upper))
end

function m.GiveOwnedVehicle(player, model, props, options)
    options = options or {}

    if not player or not player:GetCharacterId() then
        return nil
    end

    if type(model) ~= 'string' or model == '' then
        return nil
    end

    props = props or {}

    local document = {
        ownerCharacterId = (not options.societyId) and player:GetCharacterId() or nil,
        ownerSocietyId = options.societyId,
        model = model,
        name = options.name,
        plate = normalizePlate(options.plate or props.plate, model),
        props = props,
        purchaseOrigin = options.purchaseOrigin or ORIGIN.GIVE,
        price = options.price or 0,
        stored = true,
        keys = {},
        trunk = { items = {} },
        glovebox = { items = {} },
        damages = {},
        mileage = 0.0,
        fuel = 100.0,
    }

    document.name = defaultName(document)

    local vehicle = m.Repository.Create(document)

    if not vehicle then
        return nil
    end

    if vehicle.ownerCharacterId then
        m.PushVehicleSummary(player, vehicle)
    end

    SEED.Emit('vehicle:created', vehicle, player)

    return vehicle
end

function m.TransferVehicle(vehicle, newCharacterId, givenBy)
    if not vehicle or not newCharacterId then
        return false
    end

    local previousOwnerId = vehicle.ownerCharacterId
    local previousOwner = SEED.GetPlayerByCharacterId(previousOwnerId)

    vehicle.ownerCharacterId = newCharacterId
    vehicle.ownerSocietyId = nil
    vehicle.keys = {}
    vehicle.keys[newCharacterId] = { givenAt = os.time(), givenBy = givenBy and givenBy:GetCharacterId() or nil }

    m.Repository.Save(vehicle)

    if previousOwner then
        m.RemoveVehicleSummary(previousOwner, vehicle.id)
    end

    local newOwner = SEED.GetPlayerByCharacterId(newCharacterId)

    if newOwner then
        m.PushVehicleSummary(newOwner, vehicle)
    end

    SEED.Emit('vehicle:transferred', vehicle, previousOwnerId, newCharacterId)

    return true
end

function m.RemoveOwnedVehicle(vehicle, reason)
    if not vehicle then
        return
    end

    local owner = SEED.GetPlayerByCharacterId(vehicle.ownerCharacterId)

    if owner then
        m.RemoveVehicleSummary(owner, vehicle.id)
    end

    local netId = m.ActiveVehiclesByDoc[vehicle.id]

    if netId then
        local entity = m.GetEntityFromNetId(netId)

        if entity then
            DeleteEntity(entity)
        end

        m.UnregisterVehicleEntity(netId)
    end

    m.Repository.Delete(vehicle.id)

    SEED.Emit('vehicle:removed', vehicle, reason)
end

m:OnNetCb('respawnPlayerVehicle', function(playerId, reply, netId, damages, onAllWheels)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player then
        return reply(0x1)
    end

    if not vehicle or not entity then
        return reply(0x3)
    end

    if not m.CanAccessVehicle(player, vehicle) then
        return reply(0x3)
    end

    local now = os.time() * 1000

    if vehicle.startTimeRepair and vehicle.startTimeRepair > now then
        return reply(0x2)
    end

    if type(damages) == 'table' then
        vehicle.damages = vehicle.damages or {}
        vehicle.damages.windowsIntact = damages.windowsIntact
        vehicle.damages.tyresBurst = damages.tyresBurst
        vehicle.damages.deformation = damages.deformation
    end

    vehicle.startTimeRepair = now + RESPAWN_RATE_LIMIT
    m.Repository.Save(vehicle)

    SEED.EmitClient('gm:data', player.source, 'vehicleRepairTimeUpdated', {
        id = vehicle.id,
        startTimeRepair = vehicle.startTimeRepair,
    })

    SEED.Emit('vehicle:respawn', player, vehicle, entity, onAllWheels == true)

    reply(nil)
end)

m:OnNetCb('receiveVehicleKeys', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local vehicle, entity = m.GetOwnedFromNetId(netId)

    if not player or not vehicle or not entity then
        return reply(0x1)
    end

    if not (player:IsStaff() or player:HasPermission('manage_vehicles')) then
        return reply(0x1)
    end

    local characterId = player:GetCharacterId()
    local distance = #(player:GetCoords() - GetEntityCoords(entity))

    if distance > 6.0 then
        return reply(0x1)
    end

    if vehicle:HasKey(characterId) then
        return reply(0x6)
    end

    vehicle:AddKey(characterId, playerId)
    m.Repository.Save(vehicle)

    local state = Entity(entity).state
    local tempKeys = state.tempKeys or {}
    tempKeys[characterId] = true
    state:set('tempKeys', tempKeys, true)

    reply(nil)
end)
