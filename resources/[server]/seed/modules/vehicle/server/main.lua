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

local BLIP_REFRESH_MS <const> = 15000

m.ActiveVehicles = m.ActiveVehicles or {}
m.ActiveVehiclesByDoc = m.ActiveVehiclesByDoc or {}

local function isVehicleModel(model)
    if type(model) ~= 'string' or model == '' then
        return false
    end

    local hash = GetHashKey(model)
    return IsModelInCdimage and IsModelInCdimage(hash) or true
end

local function isVehicleEntity(entity)
    if entity == nil or entity == 0 or not DoesEntityExist(entity) then
        return false
    end

    if GetEntityType then
        return GetEntityType(entity) == 2
    end

    return true
end

function m.GetEntityFromNetId(netId)
    netId = tonumber(netId)

    if not netId or netId <= 0 then
        return nil
    end

    if NetworkDoesNetworkIdExist and not NetworkDoesNetworkIdExist(netId) then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not isVehicleEntity(entity) then
        return nil
    end

    return entity
end

function m.GetOwnedFromNetId(netId)
    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return nil, nil
    end

    local identifier = Entity(entity).state.identifier
    local vehicle = identifier and m.Repository.Get(identifier) or nil

    return vehicle, entity
end

function m.GetNetIdOfVehicle(vehicle)
    return m.ActiveVehiclesByDoc[vehicle.id]
end

function m.CanAccessVehicle(player, vehicle)
    local characterId = player:GetCharacterId()

    if not characterId then
        return false
    end

    if vehicle:IsOwnedByCharacter(characterId) or vehicle:HasKey(characterId) then
        return true
    end

    if vehicle:IsOwnedBySociety(vehicle.ownerSocietyId) then
        local societies = player.character and player.character.societies or {}

        for i = 1, #societies do
            if societies[i].id == vehicle.ownerSocietyId then
                return true
            end
        end
    end

    return player:HasPermission('manage_vehicles')
end

function m.ApplyVehicleState(entity, vehicle, rank)
    if not isVehicleEntity(entity) then
        return
    end

    local state = Entity(entity).state

    state:set('identifier', vehicle.id, true)
    state:set('lockId', vehicle.GetLockId and vehicle:GetLockId() or vehicle.id, true)
    state:set('locked', vehicle.locked == true, true)
    state:set('spawnedRank', rank, true)

    if vehicle.ownerSocietyId then
        state:set('societyId', vehicle.ownerSocietyId, true)
    end

    local tempKeys = {}

    for characterId in pairs(vehicle.keys) do
        tempKeys[characterId] = true
    end

    state:set('tempKeys', tempKeys, true)
end

function m.RegisterVehicleEntity(netId, vehicleId, rank)
    local entity = m.GetEntityFromNetId(netId)
    local vehicle = m.Repository.Get(vehicleId)

    if not entity or not vehicle then
        return false
    end

    local previous = m.ActiveVehiclesByDoc[vehicle.id]

    if previous and previous ~= netId then
        m.ActiveVehicles[previous] = nil
    end

    m.ActiveVehicles[netId] = vehicle.id
    m.ActiveVehiclesByDoc[vehicle.id] = netId

    m.ApplyVehicleState(entity, vehicle, rank)

    if SetVehicleNumberPlateText then
        SetVehicleNumberPlateText(entity, vehicle.plate)
    end

    Entity(entity).state:set('fuelLevel', vehicle.fuel or 100.0, true)

    vehicle.stored = false
    m.Repository.Save(vehicle)

    return true
end

function m.UnregisterVehicleEntity(netId)
    local vehicleId = m.ActiveVehicles[netId]

    if not vehicleId then
        return
    end

    m.ActiveVehicles[netId] = nil
    m.ActiveVehiclesByDoc[vehicleId] = nil
end

function m.SyncVehicleBlips(player)
    if not player or not player:GetCharacterId() then
        return
    end

    local data = {}

    for netId, vehicleId in pairs(m.ActiveVehicles) do
        local vehicle = m.Repository.Get(vehicleId)

        if vehicle and vehicle:IsOwnedByCharacter(player:GetCharacterId()) then
            local entity = m.GetEntityFromNetId(netId)

            if entity then
                data[#data + 1] = { vehicleId, GetEntityCoords(entity) }
            end
        end
    end

    if #data > 0 then
        m:EmitClient('ensureVehiclesBlips', player.source, data)
    end
end

function m.RemoveVehicleBlipForAll(vehicle)
    for _, player in pairs(SEED.GetPlayers()) do
        if vehicle:IsOwnedByCharacter(player:GetCharacterId()) then
            m:EmitClient('removeVehicleBlip', player.source, vehicle.id)
        end
    end
end

function m.PushVehicleSummary(player, vehicle)
    if not player or not vehicle then
        return
    end

    local summary = vehicle:GetSummary()

    if player.character then
        player.character.vehicles = player.character.vehicles or {}

        local found = false

        for i = 1, #player.character.vehicles do
            if player.character.vehicles[i].id == vehicle.id then
                player.character.vehicles[i] = summary
                found = true
                break
            end
        end

        if not found then
            player.character.vehicles[#player.character.vehicles + 1] = summary
        end

        player:SaveCharacter()
    end

    SEED.EmitClient('gm:data', player.source, 'vehicleAdded', summary)
end

function m.RemoveVehicleSummary(player, vehicleId)
    if not player or not player.character then
        return
    end

    local vehicles = player.character.vehicles or {}

    for i = #vehicles, 1, -1 do
        if vehicles[i].id == vehicleId then
            table.remove(vehicles, i)
        end
    end

    player:SaveCharacter()
    SEED.EmitClient('gm:data', player.source, 'vehicleRemoved', vehicleId)
end

function m.SyncCharacterVehicles(player)
    local characterId = player:GetCharacterId()

    if not characterId then
        return
    end

    local summaries = {}
    local vehicles = m.Repository.ListByCharacter(characterId)

    for i = 1, #vehicles do
        summaries[#summaries + 1] = vehicles[i]:GetSummary()
    end

    player.character.vehicles = summaries
    player:SaveCharacter()

    for i = 1, #summaries do
        SEED.EmitClient('gm:data', player.source, 'vehicleAdded', summaries[i])
    end
end

local ENTITY_WAIT_MS <const> = 5000
local adminSpawned = {}

local function deleteAdminVehicle(netId)
    local entity = netId and NetworkGetEntityFromNetworkId(netId)

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

function m.SpawnAdminVehicle(admin, model, heading, keepOld)
    local source = admin and admin.source

    if not source then
        return nil
    end

    local hash = type(model) == 'number' and model or (type(model) == 'string' and model ~= '' and GetHashKey(model)) or nil

    if not hash then
        return nil
    end

    local ped = GetPlayerPed(source)

    if not ped or ped == 0 then
        return nil
    end

    local coords = GetEntityCoords(ped)
    heading = tonumber(heading) or GetEntityHeading(ped)

    if not keepOld then
        deleteAdminVehicle(adminSpawned[source])
        adminSpawned[source] = nil
    end

    local entity = CreateVehicle(hash, coords.x, coords.y, coords.z, heading, true, true)
    local deadline = GetGameTimer() + ENTITY_WAIT_MS

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        IO.Warn(('vehicle: admin spawn of %s failed'):format(tostring(model)))
        return nil
    end

    SetEntityRoutingBucket(entity, GetPlayerRoutingBucket(source))
    SetVehicleNumberPlateText(entity, 'ADMIN')

    local state = Entity(entity).state
    state:set('fuelLevel', 100.0, true)
    state:set('adminSpawned', true, true)

    local netId = NetworkGetNetworkIdFromEntity(entity)
    adminSpawned[source] = netId

    local admins = Modules.Get('admin')

    if admins then
        admins:EmitClient('warpIntoVehicle', source, coords, netId, -1)
    else
        TaskWarpPedIntoVehicle(ped, entity, -1)
    end

    return netId
end

AddEventHandler('playerDropped', function()
    adminSpawned[source] = nil
end)

SEED.On('player:characterSelected', function(player)
    m.SyncCharacterVehicles(player)
    m.SyncVehicleBlips(player)
end)

SEED.On('player:dropped', function(player)
    for netId, vehicleId in pairs(m.ActiveVehicles) do
        if not DoesEntityExist(NetworkGetEntityFromNetworkId(netId)) then
            m.ActiveVehicles[netId] = nil
            m.ActiveVehiclesByDoc[vehicleId] = nil
        end
    end
end)

m:OnNet('registerOwnedVehicle', function(playerId, netId, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = m.Repository.Get(vehicleId)

    if not player or not vehicle or not m.CanAccessVehicle(player, vehicle) then
        return
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity or (m.ActiveVehicles[netId] and m.ActiveVehicles[netId] ~= vehicle.id) then
        return
    end

    if GetEntityModel(entity) ~= GetHashKey(vehicle.model) or #(GetEntityCoords(entity) - player:GetCoords()) > 100.0 then
        return
    end

    m.RegisterVehicleEntity(netId, vehicleId)
end)

m:OnNetCb('getVehicleDocument', function(playerId, reply, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = m.Repository.Get(vehicleId)

    if not player or not vehicle or not m.CanAccessVehicle(player, vehicle) then
        return reply(false)
    end

    reply(vehicle:GetSummary())
end)

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    m.Repository.LoadAll()

    m:Thread(function()
        while true do
            Wait(BLIP_REFRESH_MS)

            for _, player in pairs(SEED.GetPlayers()) do
                if player:GetCharacter() then
                    m.SyncVehicleBlips(player)
                end
            end
        end
    end)

    m:Thread(function()
        while true do
            Wait(30000)

            for netId, vehicleId in pairs(m.ActiveVehicles) do
                if not m.GetEntityFromNetId(netId) then
                    m.ActiveVehicles[netId] = nil
                    m.ActiveVehiclesByDoc[vehicleId] = nil
                end
            end
        end
    end)

    IO.Info('vehicle: server ready')
end)

exports('registerVehicleEntity', function(netId, vehicleId, rank)
    return m.RegisterVehicleEntity(netId, vehicleId, rank)
end)

exports('getOwnedVehicle', function(vehicleId)
    local vehicle = m.Repository.Get(vehicleId)
    return vehicle and vehicle:ToDocument() or nil
end)

exports('giveOwnedVehicle', function(playerId, model, options)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return nil
    end

    return m.GiveOwnedVehicle and m.GiveOwnedVehicle(player, model, nil, options) or nil
end)

m:OnNetCb('repairVehicle', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('repair_vehicle') then
        return reply(0x5)
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        return reply(0x1)
    end

    Entity(entity).state:set('props', {
        meta = {
            setFixed = true,
            setDeformationFixed = true,
            removeDecalsFromVehicle = true,
        },
    }, true)

    local vehicle = m.GetOwnedFromNetId(netId)

    if vehicle then
        vehicle.damages = {}
        m.Repository.Save(vehicle)
    end

    reply(nil)
end)

local function activeEntityOf(vehicleId)
    local netId = vehicleId and m.ActiveVehiclesByDoc[vehicleId]

    if not netId then
        return nil
    end

    local entity = m.GetEntityFromNetId(netId)

    if not entity then
        m.UnregisterVehicleEntity(netId)
        return nil
    end

    return entity
end

function m.DeleteSpawnedVehicle(vehicleId)
    local netId = m.ActiveVehiclesByDoc[vehicleId]
    local entity = activeEntityOf(vehicleId)

    if not entity then
        error('vehicle not spawned')
    end

    DeleteEntity(entity)
    m.UnregisterVehicleEntity(netId)

    local vehicle = m.Repository.Get(vehicleId)

    if vehicle then
        vehicle.stored = true
        m.Repository.Save(vehicle)
    end
end

function m.GetVehicleCoords(vehicleId)
    local entity = activeEntityOf(vehicleId)
    return entity and GetEntityCoords(entity) or nil
end

function m.BringVehicle(vehicleId, coords, heading)
    local entity = activeEntityOf(vehicleId)

    if not entity or not coords then
        error('vehicle not spawned')
    end

    SetEntityCoords(entity, coords.x + 0.0, coords.y + 0.0, coords.z + 0.0, false, false, false, false)

    if heading then
        SetEntityHeading(entity, heading + 0.0)
    end
end

function m.SearchVehicleCoords(search)
    if type(search) ~= 'string' or search == '' then
        return nil
    end

    local wanted = search:upper():gsub('%s+', '')

    for netId, vehicleId in pairs(m.ActiveVehicles) do
        local vehicle = m.Repository.Get(vehicleId)
        local plate = vehicle and vehicle.plate and tostring(vehicle.plate):upper():gsub('%s+', '') or nil

        if vehicleId == search or plate == wanted then
            local entity = m.GetEntityFromNetId(netId)

            if entity then
                return GetEntityCoords(entity)
            end
        end
    end

    return nil
end

if m.state ~= 'started' and m.state ~= 'starting' then
    m:Start()
end
