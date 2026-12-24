--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local netAttachedEntities <const> = {}

local peds = SEED.Entities.Peds
local objects = SEED.Entities.Objects
local vehicles = SEED.Entities.Vehicles

function SEED.ClonePed(ped, isNetwork, bScriptHostPed, copyHeadBlendFlag)
    local clonePed = ClonePed(ped, isNetwork, bScriptHostPed, copyHeadBlendFlag)
    peds[clonePed] = true

    return clonePed
end

---@diagnostic disable-next-line: duplicate-set-field
function SEED.DeleteEntity(entityId)
    if not DoesEntityExist(entityId) then
        return
    end

    SetEntityAsMissionEntity(entityId, false, false)
    DeleteEntity(entityId)

    if peds[entityId] then
        peds[entityId] = nil
    elseif objects[entityId] then
        objects[entityId] = nil
    elseif vehicles[entityId] then
        vehicles[entityId] = nil
    end
end

function SEED.GetObjects() return GetGamePool('CObject') end

function SEED.GetVehicles() return GetGamePool('CVehicle') end

function SEED.GetPeds() return GetGamePool('CPed') end

local cachedPlayers = {}
local cachedPlayersLen = 0
local cachedPlayersSeeded = false
local slotToIdx = {}
local netIdToSlot = {}
local slotToNetId = {}

local function removePlayerSlot(slotId)
    local idx <const> = slotToIdx[slotId]
    if not idx then return end

    local lastIdx <const> = cachedPlayersLen
    local lastSlot <const> = cachedPlayers[lastIdx]

    if idx ~= lastIdx then
        cachedPlayers[idx] = lastSlot
        slotToIdx[lastSlot] = idx
    end

    cachedPlayers[lastIdx] = nil
    cachedPlayersLen = lastIdx - 1
    slotToIdx[slotId] = nil

    local oldNetId <const> = slotToNetId[slotId]
    if oldNetId then
        if netIdToSlot[oldNetId] == slotId then
            netIdToSlot[oldNetId] = nil
        end
        slotToNetId[slotId] = nil
    end
end

local function addPlayerSlot(netId, slotId)
    if not slotId or slotId == -1 then return end

    if slotId == PlayerId() or (netId and netId == GetPlayerServerId(PlayerId())) then
        if not slotToIdx[slotId] then
            cachedPlayersLen = cachedPlayersLen + 1
            cachedPlayers[cachedPlayersLen] = slotId
            slotToIdx[slotId] = cachedPlayersLen
        end
        if netId then
            netIdToSlot[netId] = slotId
            slotToNetId[slotId] = netId
        end
        return
    end

    if slotToIdx[slotId] then
        removePlayerSlot(slotId)
    end

    local prevSlot <const> = netId and netIdToSlot[netId]
    if prevSlot then
        removePlayerSlot(prevSlot)
    end

    cachedPlayersLen = cachedPlayersLen + 1
    cachedPlayers[cachedPlayersLen] = slotId
    slotToIdx[slotId] = cachedPlayersLen
    if netId then
        netIdToSlot[netId] = slotId
        slotToNetId[slotId] = netId
    end
end

local function seedCachedPlayers()
    local initial <const> = GetActivePlayers()
    for i = 1, #initial do
        local slotId <const> = initial[i]
        addPlayerSlot(GetPlayerServerId(slotId), slotId)
    end
    cachedPlayersSeeded = cachedPlayersLen > 0
end

CfxRegisterNetEvent('onPlayerJoining', function(serverId, _name, slotId)
    if not cachedPlayersSeeded then
        seedCachedPlayers()
        if slotId and slotToIdx[slotId] then
            return
        end
    end

    if slotId == nil and serverId then
        slotId = GetPlayerFromServerId(serverId)
    end

    addPlayerSlot(serverId, slotId)
end)

CfxRegisterNetEvent('onPlayerDropped', function(serverId, _name, slotId)
    if not cachedPlayersSeeded then return end

    if serverId and serverId == GetPlayerServerId(PlayerId()) then return end

    if (not slotId or slotId == -1) and serverId then
        slotId = netIdToSlot[serverId]
    elseif serverId and slotToNetId[slotId] and slotToNetId[slotId] ~= serverId then
        slotId = netIdToSlot[serverId]
    end

    if not slotId or slotId == -1 or slotId == PlayerId() then return end

    removePlayerSlot(slotId)
end)

function SEED.GetPlayers()
    if not cachedPlayersSeeded then
        seedCachedPlayers()
    end
    return cachedPlayers
end

local HAS_FIND_OBJECT <const> = type(FindFirstObject) == 'function'
local HAS_FIND_VEHICLE <const> = type(FindFirstVehicle) == 'function'
local HAS_FIND_PED <const> = type(FindFirstPed) == 'function'

local cachedStaticObjects = {}
local cachedStaticObjectsLen = 0
local cachedStaticObjectsAt = -10000
local cachedStaticObjectsCoords = nil
function SEED.GetStaticObjects(maxAgeMs, coords)
    local now <const> = GetGameTimer()
    local moved <const> = coords ~= nil and cachedStaticObjectsCoords ~= nil and #(coords - cachedStaticObjectsCoords) >= 3.0
    if cachedStaticObjectsAt < 0 or moved or now - cachedStaticObjectsAt >= (maxAgeMs or 4000) then
        if HAS_FIND_OBJECT then
            local n = 0
            local handle, entity = FindFirstObject()
            if handle ~= -1 then
                local ok = true
                repeat
                    if entity and entity ~= 0 then
                        n = n + 1
                        cachedStaticObjects[n] = entity
                    end
                    ok, entity = FindNextObject(handle)
                until not ok
                EndFindObject(handle)
            end
            for i = n + 1, cachedStaticObjectsLen do
                cachedStaticObjects[i] = nil
            end
            cachedStaticObjectsLen = n
        else
            cachedStaticObjects = GetGamePool('CObject')
            cachedStaticObjectsLen = #cachedStaticObjects
        end
        cachedStaticObjectsAt = now
        cachedStaticObjectsCoords = coords
    end
    return cachedStaticObjects
end

function SEED.GetClosestEntity(entities, coords, modelFilter, filterFn, ignoreEntity)
    local closestEntity = -1
    local closestEntityDistance = -1
    coords = coords or GetEntityCoords(PlayerPedId())

    for i = 1, #entities do
        local entity = entities[i]

        if (not ignoreEntity or ignoreEntity ~= entity) and (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not filterFn or filterFn(entity)) then
            local distance = #(coords - GetEntityCoords(entity))

            if closestEntityDistance == -1 or distance < closestEntityDistance then
                closestEntity, closestEntityDistance = entity, distance
            end
        end
    end

    return closestEntity, closestEntityDistance
end

local function findClosestFromPool(findFirst, findNext, endFind, coords, modelFilter, filterFn, ignoreEntity)
    local closestEntity = -1
    local closestEntityDistance = -1
    coords = coords or GetEntityCoords(PlayerPedId())

    local handle, entity = findFirst()
    if handle ~= -1 then
        local ok = true
        repeat
            if entity and entity ~= 0 and (not ignoreEntity or ignoreEntity ~= entity) and (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not filterFn or filterFn(entity)) then
                local distance = #(coords - GetEntityCoords(entity))

                if closestEntityDistance == -1 or distance < closestEntityDistance then
                    closestEntity, closestEntityDistance = entity, distance
                end
            end
            ok, entity = findNext(handle)
        until not ok
        endFind(handle)
    end

    return closestEntity, closestEntityDistance
end

function SEED.GetClosestObject(coords, modelFilter, filterFn)
    if HAS_FIND_OBJECT then
        return findClosestFromPool(FindFirstObject, FindNextObject, EndFindObject, coords, modelFilter, filterFn)
    end
    return SEED.GetClosestEntity(SEED.GetObjects(), coords, modelFilter, filterFn)
end

function SEED.GetClosestVehicle(coords, modelFilter, filterFn)
    if HAS_FIND_VEHICLE then
        return findClosestFromPool(FindFirstVehicle, FindNextVehicle, EndFindVehicle, coords, modelFilter, filterFn)
    end
    return SEED.GetClosestEntity(SEED.GetVehicles(), coords, modelFilter, filterFn)
end

function SEED.GetClosestPed(coords, modelFilter, filterFn)
    if HAS_FIND_PED then
        return findClosestFromPool(FindFirstPed, FindNextPed, EndFindPed, coords, modelFilter, filterFn, PlayerPedId())
    end
    return SEED.GetClosestEntity(SEED.GetPeds(), coords, modelFilter, filterFn, PlayerPedId())
end

function SEED.GetClosestPlayer(coords, modelFilter, filterFn)
    local players = SEED.GetPlayers()

    local closestPlayer = -1
    local closestPlayerDistance = -1
    coords = coords or GetEntityCoords(PlayerPedId())

    local playerId = PlayerId()

    for i = 1, #players do
        local _player = players[i]
        local _playerPed = GetPlayerPed(_player)

        if _player ~= playerId and (not modelFilter or modelFilter[GetEntityModel(_playerPed)]) and (not filterFn or filterFn(_player, _playerPed)) then
            local distance = #(coords - GetEntityCoords(_playerPed))

            if closestPlayerDistance == -1 or distance < closestPlayerDistance then
                closestPlayer, closestPlayerDistance = _player, distance
            end
        end
    end

    return closestPlayer, closestPlayerDistance
end

function SEED.GetEntitiesInArea(entities, coords, maxDistance, modelFilter, ignoreEntities)
    local nearbyEntities = {}
    local nearbyEntitiesLen = 0
    coords = coords or GetEntityCoords(PlayerPedId())

    for i = 1, #entities do
        local entity = entities[i]

        if (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not ignoreEntities or not ignoreEntities[entity]) then
            if #(coords - GetEntityCoords(entity)) < maxDistance then
                nearbyEntitiesLen = nearbyEntitiesLen + 1
                nearbyEntities[nearbyEntitiesLen] = entity
            end
        end
    end

    return nearbyEntities
end

local function findEntitiesInAreaFromPool(findFirst, findNext, endFind, coords, maxDistance, modelFilter, ignoreEntities)
    local nearbyEntities = {}
    local nearbyEntitiesLen = 0
    coords = coords or GetEntityCoords(PlayerPedId())

    local handle, entity = findFirst()
    if handle ~= -1 then
        local ok = true
        repeat
            if entity and entity ~= 0 and (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not ignoreEntities or not ignoreEntities[entity]) then
                if #(coords - GetEntityCoords(entity)) < maxDistance then
                    nearbyEntitiesLen = nearbyEntitiesLen + 1
                    nearbyEntities[nearbyEntitiesLen] = entity
                end
            end
            ok, entity = findNext(handle)
        until not ok
        endFind(handle)
    end

    return nearbyEntities
end

function SEED.GetObjectsInArea(coords, maxDistance, modelFilter, ignoreEntities)
    if HAS_FIND_OBJECT then
        return findEntitiesInAreaFromPool(FindFirstObject, FindNextObject, EndFindObject, coords, maxDistance, modelFilter, ignoreEntities)
    end
    return SEED.GetEntitiesInArea(SEED.GetObjects(), coords, maxDistance, modelFilter, ignoreEntities)
end

function SEED.GetVehiclesInArea(coords, maxDistance, modelFilter, ignoreEntities)
    if HAS_FIND_VEHICLE then
        return findEntitiesInAreaFromPool(FindFirstVehicle, FindNextVehicle, EndFindVehicle, coords, maxDistance, modelFilter, ignoreEntities)
    end
    return SEED.GetEntitiesInArea(SEED.GetVehicles(), coords, maxDistance, modelFilter, ignoreEntities)
end

function SEED.GetPedsInArea(coords, maxDistance, modelFilter, ignoreEntities)
    if HAS_FIND_PED then
        return findEntitiesInAreaFromPool(FindFirstPed, FindNextPed, EndFindPed, coords, maxDistance, modelFilter, ignoreEntities)
    end
    return SEED.GetEntitiesInArea(SEED.GetPeds(), coords, maxDistance, modelFilter, ignoreEntities)
end

function SEED.GetPlayersInArea(coords, maxDistance, modelFilter, ignorePlayers)
    local players = SEED.GetPlayers()

    local nearbyPlayers = {}
    local nearbyPlayersLen = 0
    coords = coords or GetEntityCoords(PlayerPedId())

    for i = 1, #players do
        local _player = players[i]
        local _playerPed = GetPlayerPed(_player)

        if _playerPed ~= 0 and (not modelFilter or modelFilter[GetEntityModel(_playerPed)]) and (not ignorePlayers or not ignorePlayers[_player]) then
            if #(coords - GetEntityCoords(_playerPed)) < maxDistance then
                nearbyPlayersLen = nearbyPlayersLen + 1
                nearbyPlayers[nearbyPlayersLen] = _player
            end
        end
    end

    return nearbyPlayers
end

local function hasBlockingEntityInPool(findFirst, findNext, endFind, coords, maxDistance, modelFilter, ignoreEntities)
    local handle, entity = findFirst()
    if handle ~= -1 then
        local ok = true
        repeat
            if entity and entity ~= 0 and (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not ignoreEntities or not ignoreEntities[entity]) then
                if #(coords - GetEntityCoords(entity)) < maxDistance then
                    endFind(handle)
                    return true
                end
            end
            ok, entity = findNext(handle)
        until not ok
        endFind(handle)
    end
    return false
end

function SEED.IsSpawnPointClear(coords, maxDistance, checkPeds, modelFilter, ignoreEntities)
    if HAS_FIND_VEHICLE then
        if hasBlockingEntityInPool(FindFirstVehicle, FindNextVehicle, EndFindVehicle, coords, maxDistance, modelFilter, ignoreEntities) then
            return false
        end
    else
        local vehicles = SEED.GetVehicles()
        for i = 1, #vehicles do
            local entity = vehicles[i]
            if (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not ignoreEntities or not ignoreEntities[entity]) then
                if #(coords - GetEntityCoords(entity)) < maxDistance then
                    return false
                end
            end
        end
    end

    if HAS_FIND_PED then
        if hasBlockingEntityInPool(FindFirstPed, FindNextPed, EndFindPed, coords, maxDistance, modelFilter, ignoreEntities) then
            return false
        end
    else
        local peds = SEED.GetPeds()
        for i = 1, #peds do
            local entity = peds[i]
            if (not modelFilter or modelFilter[GetEntityModel(entity)]) and (not ignoreEntities or not ignoreEntities[entity]) then
                if #(coords - GetEntityCoords(entity)) < maxDistance then
                    return false
                end
            end
        end
    end

    return true
end

function SEED.GetVehicleInFront(entity)
    local entityCoords = GetEntityCoords(entity, false)
    local forwardCoords = GetOffsetFromEntityInWorldCoords(entity, 0.0, 4.0, 0.0)

    local shapeTestHandle = StartShapeTestLosProbe(
        entityCoords.x, entityCoords.y, entityCoords.z,
        forwardCoords.x, forwardCoords.y, forwardCoords.z,
        2,
        GetEntityType(entity) == rageE.EntityType.Ped and GetVehiclePedIsIn(entity, false) or 0,
        0
    )

    local shapeTestStatus, hit, _, _, entityHit = GetShapeTestResult(shapeTestHandle)
    while shapeTestStatus ~= 0 and shapeTestStatus ~= 2 do
        Wait(0)
        shapeTestStatus, hit, _, _, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    return (shapeTestStatus == 2 and hit) and entityHit or 0
end

function SEED.GetEntityInScreenView(distance)
    local coords, normal = GetWorldCoordFromScreenCoord(0.5, 0.5)
    local destination = coords + normal * (distance or 100.0)
    local shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y, destination.z, -1, CPlayer().Ped, 4)

    local shapeTestStatus, hit, _, _, _, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    while shapeTestStatus == 1 do
        Wait(0)
        shapeTestStatus, hit, _, _, _, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
    end

    return (shapeTestStatus == 2 and hit) and entityHit or 0
end

function SEED.AlignEntityToNormal(entity, normal)
    local align = Utils.Math.AlignToNormal
    local forward, right, up, at = GetEntityMatrix(entity)

    forward, right, up = align(forward, normal), align(right, normal), align(up, normal)
    SetEntityMatrix(entity, forward.x, forward.y, forward.z, right.x, right.y, right.z, up.x, up.y, up.z, at.x, at.y, at.z)
end

local debugEntity = nil

do
    local entitiesDebugs <const> = {}
    local ENTITY_DEBUGS_TTL <const> = 90 * 1000

    debugEntity = function(_type, netId, ...)
        local entityDebugs = entitiesDebugs[netId]
        local timeNow = GetGameTimer()
        local entityDebug = { type = _type, time = timeNow, args = { ... } }
        if not entityDebugs then
            entityDebugs = { list = { entityDebug }, lastUpdate = timeNow }
            entitiesDebugs[netId] = entityDebugs
        else
            entityDebugs.list[#entityDebugs.list + 1] = entityDebug
            entityDebugs.lastUpdate = timeNow
        end

        if GetConvarInt('debug_entity', 0) == 1 then
            local debugMsg = ('%s: %s'):format(_type, table.concat({ ... }, ', '))
            print('debug_entity:', netId, debugMsg)
        end
    end

    SEED.Thread(function()
        while true do
            local timeNow = GetGameTimer()

            for netId, entityDebugs in pairs(entitiesDebugs) do
                if entityDebugs.lastUpdate and (timeNow - entityDebugs.lastUpdate) > ENTITY_DEBUGS_TTL then
                    table.wipe(entityDebugs.list)
                    entitiesDebugs[netId] = nil
                end
            end

            Wait(1000)
        end
    end)

    SEED.OnNet('getEntityDebugs', function(netId)
        local entityDebugs = entitiesDebugs[netId]

        if entityDebugs then
            SEED.EmitServer('getEntityDebugs:cb', entityDebugs.list)
        end
    end)
end

SEED.setEntityProperties = nil
SEED.prepareNetEntityProperties = nil

function SEED.SetEntityProperties(entity, props)
    SEED.setEntityProperties(entity, props)
end

do
    local function isOwnerOfEntity(entity)
        return NetworkHasControlOfEntity(entity) and NetworkGetEntityOwner(entity) == PlayerId()
    end

    local function getEntityFromNetworkId(netId)
        return toboolean(NetworkDoesNetworkIdExist(netId)) and NetworkGetEntityFromNetworkId(netId) or 0
    end

    local entityPropsApplying <const> = {}

    local function hasEntityPropsApplyingExpired(netId, entity, extraLog)
        if not entityPropsApplying[entity] then
            debugEntity('props_returned', netId, ('entity %d applying has been cancelled - <%s>'):format(entity, extraLog))
            return true
        end

        return false
    end

    local function hasEntityApplyingExpired(netId, entity, extraLog)
        if not DoesEntityExist(entity) then
            entityPropsApplying[entity] = nil
            debugEntity('props_returned', netId, ('entity %d does not exist - <%s>'):format(entity, extraLog))
            return true
        end

        return hasEntityPropsApplyingExpired(netId, entity, extraLog)
    end

    local function handleNetEntityProps(netId, entity, props)
        while not isOwnerOfEntity(entity) do
            Wait(0)
            if hasEntityApplyingExpired(netId, entity, 'owner check') then return end
        end

        entityPropsApplying[entity] = nil

        SEED.prepareNetEntityProperties(entity, props, false)

        local entityState = Entity(entity).state

        SEED.setEntityProperties(entity, props)
        entityState:set('props', nil, true)
        debugEntity('props_success', netId, ('entity %d'):format(entity))
    end

    do
        local function testEntityForProps(entity)
            if not NetworkGetEntityIsNetworked(entity) then return end
            local netId = NetworkGetNetworkIdFromEntity(entity)

            local props = Entity(entity).state.props
            if not props then return end

            Citizen.CreateThreadNow(function()
                entityPropsApplying[entity] = true
                handleNetEntityProps(netId, entity, props)
            end)
        end

        local objects = SEED.GetObjects()
        for i = 1, #objects do testEntityForProps(objects[i]) end

        local peds = SEED.GetPeds()
        for i = 1, #peds do testEntityForProps(peds[i]) end

        local vehicles = SEED.GetVehicles()
        for i = 1, #vehicles do testEntityForProps(vehicles[i]) end
    end

    AddStateBagChangeHandler('props', '', function(bagName, key, value, reserved, replicated)
        if replicated then return end

        local netId = SEED.GetEntityNetIdFromStateBagName(bagName)
        if netId == 0 then return end
        debugEntity('props', netId, bagName, ('data: %s'):format(json.encode(value)))

        local entity = getEntityFromNetworkId(netId)
        local hasWaitedOneTick = false

        if entity == 0 then
            local failTimer = GetGameTimer() + 5000

            while true do
                Wait(0)
                entity = getEntityFromNetworkId(netId)
                if entity ~= 0 then break end

                if failTimer < GetGameTimer() then
                    debugEntity('props_returned', netId, ('entity %d not found after waiting until fail timer'):format(entity))
                    return
                end

                if hasEntityPropsApplyingExpired(netId, entity, 'retry get entity from net id') then return end
            end

            hasWaitedOneTick = true
        end

        debugEntity('props_info', netId, ('entity %d'):format(entity))

        if not value then
            if entityPropsApplying[entity] then
                entityPropsApplying[entity] = nil
            end
            return
        end

        entityPropsApplying[entity] = true

        if not hasWaitedOneTick then
            Wait(0)
            if hasEntityApplyingExpired(netId, entity, 'wait one tick') then return end
        end

        handleNetEntityProps(netId, entity, value)
    end)
end

local function deleteAttachedHandle(handle)
    if not handle or not DoesEntityExist(handle) then
        return
    end

    DetachEntity(handle, true, true)
    DeleteEntity(handle)
end

if IS_GTA5 then
    local ATTACH_BUDGET <const> = 100
    local ATTACH_WEAPON_COST <const> = 1
    local ATTACH_WEAPON_WITH_MAGAZINE_COST <const> = 2
    local ATTACH_COMPONENT_COST <const> = 1
    local ATTACH_PASS_INTERVAL <const> = 750
    local ATTACH_MAX_CHANGES_PER_PASS <const> = 6
    local ATTACH_INCUMBENT_FACTOR <const> = 0.85
    local ATTACH_IN_VEHICLE_FACTOR <const> = 2.0

    local trackedToEntities = {}

    local trackedToEntityHandlesLen = 0
    local trackedToEntityHandles = {}
    local wakeTrackedSweep

    local trackedToPlayers = {}

    local liveUnits = 0
    local attachTotalUnits = 0
    local passRunning = false
    local ownServerId = nil

    local carrierEntries = {}
    local carrierOrder = {}
    local carrierOrderLen = 0
    local despawnQueue = {}
    local spawnQueue = {}

    local function findTrackedToEntityHandle(toEntity)
        for i = 1, trackedToEntityHandlesLen do
            if trackedToEntityHandles[i] == toEntity then
                return i
            end
        end

        return -1
    end

    local function isOwnServerId(serverId)
        if not ownServerId or ownServerId <= 0 then
            ownServerId = CPlayer().ServerID
        end

        return serverId == ownServerId
    end

    local function getAttachCost(netAttachedEntity)
        if netAttachedEntity.type ~= 4 then
            return 1
        end

        local cost = ATTACH_WEAPON_COST
        if GetWeaponClipSize(netAttachedEntity.model) > 0 then
            cost = ATTACH_WEAPON_WITH_MAGAZINE_COST
        end

        local components = netAttachedEntity.extra and netAttachedEntity.extra.components
        if components then
            for i = 1, #components do
                local model = GetWeaponComponentTypeModel(components[i])
                if model ~= 0 and IsModelInCdimage(model) then
                    cost = cost + ATTACH_COMPONENT_COST
                end
            end
        end

        return cost
    end

    local function chargeAttachBudget(netAttachedEntity)
        if not netAttachedEntity.exempt then
            liveUnits = liveUnits + netAttachedEntity.cost
        end
    end

    local function refundAttachBudget(netAttachedEntity)
        if not netAttachedEntity.exempt then
            liveUnits = liveUnits - netAttachedEntity.cost
        end
    end

    local function countAttachRecord(netAttachedEntity)
        if not netAttachedEntity.exempt then
            attachTotalUnits = attachTotalUnits + netAttachedEntity.cost
        end
    end

    local function uncountAttachRecord(netAttachedEntity)
        if not netAttachedEntity.exempt then
            attachTotalUnits = attachTotalUnits - netAttachedEntity.cost
        end
    end

    local function destroyAttachedHandle(handle)
        if IS_GTA5_G9 then
            SEED.Thread(function()
                deleteAttachedHandle(handle)
            end)
        else
            deleteAttachedHandle(handle)
        end
    end

    local function isMaterializing(netAttachedEntity)
        return netAttachedEntity.materializing ~= nil and GetGameTimer() - netAttachedEntity.materializing < 10000
    end

    local function releaseNetAttachedEntity(netAttachedEntity)
        local handle = netAttachedEntity.handle
        if not handle then
            return
        end

        destroyAttachedHandle(handle)
        refundAttachBudget(netAttachedEntity)
        SEED.Emit('netAttachedEntity:deleted', netAttachedEntity)
        netAttachedEntity.handle = nil
    end

    local function deleteNetAttachedEntity(netAttachedEntity, trackedToEntityOrPlayer)
        if not trackedToEntityOrPlayer then
            trackedToEntityOrPlayer = netAttachedEntity.toPlayerServerId and trackedToPlayers[netAttachedEntity.toPlayerServerId] or trackedToEntities[netAttachedEntity.toEntity]
        end

        trackedToEntityOrPlayer.netAttachedEntitiesByKeyIdx[netAttachedEntity.stateKeyIdx] = nil

        netAttachedEntities[netAttachedEntity.id] = nil

        local netAttachedEntitiesLen = #trackedToEntityOrPlayer.netAttachedEntities
        for i = 1, netAttachedEntitiesLen do
            if trackedToEntityOrPlayer.netAttachedEntities[i].id == netAttachedEntity.id then
                netAttachedEntitiesLen = netAttachedEntitiesLen - 1
                table.remove(trackedToEntityOrPlayer.netAttachedEntities, i)
                break
            end
        end

        if netAttachedEntitiesLen == 0 then
            table.wipe(trackedToEntityOrPlayer)

            if netAttachedEntity.toPlayerServerId then
                trackedToPlayers[netAttachedEntity.toPlayerServerId] = nil
            else
                trackedToEntities[netAttachedEntity.toEntity] = nil

                local trackedToEntityHandleIdx = findTrackedToEntityHandle(netAttachedEntity.toEntity)
                if trackedToEntityHandleIdx ~= -1 then
                    trackedToEntityHandlesLen = trackedToEntityHandlesLen - 1
                    table.remove(trackedToEntityHandles, trackedToEntityHandleIdx)
                end
            end
        end

        releaseNetAttachedEntity(netAttachedEntity)
        uncountAttachRecord(netAttachedEntity)
    end

    wakeTrackedSweep = SEED.WakeThread(function()
        while trackedToEntityHandlesLen > 0 do
            for i = 1, trackedToEntityHandlesLen do
                local trackedToEntityHandle = trackedToEntityHandles[i]

                if not DoesEntityExist(trackedToEntityHandle) then
                    local trackedToEntity = trackedToEntities[trackedToEntityHandle]

                    for j = 1, #trackedToEntity.netAttachedEntities do
                        local netAttachedEntity = trackedToEntity.netAttachedEntities[j]

                        if netAttachedEntity.handle then
                            refundAttachBudget(netAttachedEntity)
                        end

                        uncountAttachRecord(netAttachedEntity)
                        deleteAttachedHandle(netAttachedEntity.handle)
                        netAttachedEntities[netAttachedEntity.id] = nil
                    end

                    table.wipe(trackedToEntity)
                    trackedToEntities[trackedToEntityHandle] = nil

                    trackedToEntityHandlesLen = trackedToEntityHandlesLen - 1
                    table.remove(trackedToEntityHandles, i)

                    break
                end
            end

            Wait(0)
        end
    end)

    CfxRegisterNetEvent('onPlayerDropped', function(playerServerId, _playerName, _playerId)
        local trackedToPlayer = trackedToPlayers[playerServerId]
        if not trackedToPlayer then
            return
        end

        local handles = {}
        local handlesLen = 0
        for i = 1, #trackedToPlayer.netAttachedEntities do
            local netAttachedEntity = trackedToPlayer.netAttachedEntities[i]
            IO.Debug('player:netAttachedEntity:deleting', netAttachedEntity.id, 'player dropped')

            if netAttachedEntity.handle then
                handlesLen = handlesLen + 1
                handles[handlesLen] = netAttachedEntity.handle
                refundAttachBudget(netAttachedEntity)
            end

            uncountAttachRecord(netAttachedEntity)
            netAttachedEntities[netAttachedEntity.id] = nil
        end

        table.wipe(trackedToPlayer)
        trackedToPlayers[playerServerId] = nil

        SetTimeout(1000, function()
            for i = 1, handlesLen do
                deleteAttachedHandle(handles[i])
            end
        end)
    end)

    function SEED.GetPlayerNetAttachedEntities(playerServerId)
        local trackedToPlayer = trackedToPlayers[playerServerId]

        return trackedToPlayer and trackedToPlayer.netAttachedEntities or {}
    end

    local attachResolvers = {}

    function SEED.SetNetAttachedAttachResolver(group, resolver)
        attachResolvers[group] = resolver
    end

    local function attachNetAttachedEntity(netAttachedEntity)
        local resolveAttach = attachResolvers[netAttachedEntity.group]
        if resolveAttach then
            resolveAttach(netAttachedEntity)
        end

        local attach = netAttachedEntity.attach
        local boneIdx = 0

        if type(attach.boneTag) == 'number' then
            boneIdx = attach.boneTag <= 0 and attach.boneTag or
                (GetEntityType(netAttachedEntity.toEntity) == rageE.EntityType['Ped'] and GetPedBoneIndex(netAttachedEntity.toEntity, attach.boneTag))
        elseif type(attach.boneTag) == 'string' then
            boneIdx = GetEntityBoneIndexByName(netAttachedEntity.toEntity, attach.boneTag)
        end

        AttachEntityToEntity(
            netAttachedEntity.handle,
            netAttachedEntity.toEntity,
            boneIdx,
            attach.offset.x, attach.offset.y, attach.offset.z,
            attach.rotation.x, attach.rotation.y, attach.rotation.z,
            attach.detachWhenDead,
            attach.detachWhenRagdoll,
            attach.activeCollisions,
            attach.basicAttachIfPed,
            attach.rotOrder,
            attach.attachOffsetIsRelative
        )
    end

    function SEED.ReattachNetAttachedEntity(netAttachedEntity)
        if not netAttachedEntity.handle then
            return
        end

        attachNetAttachedEntity(netAttachedEntity)
    end

    local function createAttachedHandle(netAttachedEntity)
        local entity = nil
        local coords = GetEntityCoords(netAttachedEntity.toEntity) - vec3(0.0, 0.0, 50.0)

        if netAttachedEntity.type == rageE.EntityType.Ped then
            local freeModel = SEED.RequestModel(netAttachedEntity.model)
            entity = CreatePed(4, netAttachedEntity.model, coords.x, coords.y, coords.z, netAttachedEntity.heading, false, false)
            freeModel()
        elseif netAttachedEntity.type == rageE.EntityType.Vehicle then
            local freeModel = SEED.RequestModel(netAttachedEntity.model)
            entity = CreateVehicle(netAttachedEntity.model, coords.x, coords.y, coords.z, netAttachedEntity.heading, false, false)
            freeModel()
        elseif netAttachedEntity.type == rageE.EntityType.Object then
            local freeModel = SEED.RequestModel(netAttachedEntity.model)
            entity = CreateObjectNoOffset(netAttachedEntity.model, coords.x, coords.y, coords.z, false, false, true)
            freeModel()
        elseif netAttachedEntity.type == 4 then
            local extra = netAttachedEntity.extra

            do
                local freeCustomModel = nil

                if extra.customModel ~= 0 then
                    freeCustomModel = SEED.RequestModel(extra.customModel)
                end

                local freeWeaponAsset = SEED.RequestWeaponAsset(netAttachedEntity.model)
                entity = CreateWeaponObject(netAttachedEntity.model, 0, coords.x, coords.y, coords.z, extra.createDefaultComponents, extra.scale, extra.customModel, false, true)
                freeWeaponAsset()

                if freeCustomModel then
                    freeCustomModel()
                end
            end

            ActivatePhysics(entity)

            if extra.tintIndex ~= -1 then
                SetWeaponObjectTintIndex(entity, extra.tintIndex)
            end

            if extra.liveryColor then
                SetWeaponObjectLiveryColor(entity, extra.liveryColor.camoComponentHash, extra.liveryColor.colorIndex)
            end

            for i = 1, #extra.components do
                local componentHash = extra.components[i]
                local weaponComponentModel = GetWeaponComponentTypeModel(componentHash)
                local freeModel = SEED.RequestModel(weaponComponentModel)
                GiveWeaponComponentToWeaponObject(entity, componentHash)
                freeModel()
            end
        end

        return entity
    end

    local function materializeNetAttachedEntity(netAttachedEntity)
        if netAttachedEntity.handle or isMaterializing(netAttachedEntity) then
            return
        end

        netAttachedEntity.materializing = GetGameTimer()
        chargeAttachBudget(netAttachedEntity)
        local entity = createAttachedHandle(netAttachedEntity)
        netAttachedEntity.materializing = nil

        local toEntity = netAttachedEntity.toEntity
        if netAttachedEntities[netAttachedEntity.id] ~= netAttachedEntity or not DoesEntityExist(toEntity) then
            refundAttachBudget(netAttachedEntity)
            destroyAttachedHandle(entity)
            return
        end

        if not entity or entity == 0 or not DoesEntityExist(entity) then
            refundAttachBudget(netAttachedEntity)
            netAttachedEntity.retryAt = GetGameTimer() + 5000
            return
        end

        netAttachedEntity.handle = entity
        netAttachedEntity.retryAt = nil

        attachNetAttachedEntity(netAttachedEntity)

        if netAttachedEntity.toPlayerServerId and not IsEntityVisible(toEntity) then
            SetEntityVisible(entity, false, false)
        end

        SEED.Emit('netAttachedEntityCreated', netAttachedEntity)
    end

    local function materializeIfBudgetAllows(netAttachedEntity)
        if netAttachedEntity.exempt or liveUnits + netAttachedEntity.cost <= ATTACH_BUDGET then
            materializeNetAttachedEntity(netAttachedEntity)
        end
    end

    local function compareCarriers(a, b)
        return a.score < b.score
    end

    local function addCarrier(tracked, carrier, isPlayer, isOwn, playerCoords)
        carrierOrderLen = carrierOrderLen + 1

        local entry = carrierEntries[carrierOrderLen]
        if not entry then
            entry = {}
            carrierEntries[carrierOrderLen] = entry
        end

        carrierOrder[carrierOrderLen] = entry

        local records = tracked.netAttachedEntities
        local units = 0
        local hasLive = false
        local hasDormant = false

        for i = 1, #records do
            local netAttachedEntity = records[i]
            units = units + netAttachedEntity.cost

            if netAttachedEntity.handle then
                hasLive = true
                chargeAttachBudget(netAttachedEntity)
            else
                hasDormant = true

                if isMaterializing(netAttachedEntity) then
                    chargeAttachBudget(netAttachedEntity)
                end
            end
        end

        entry.tracked = tracked
        entry.carrier = carrier
        entry.isOwn = isOwn
        entry.units = units
        entry.hasDormant = hasDormant
        entry.keep = false

        if isOwn then
            entry.score = -1.0
        elseif not carrier then
            entry.score = math.huge
        else
            local score = #(GetEntityCoords(carrier) - playerCoords)
            if isPlayer and GetVehiclePedIsIn(carrier, false) ~= 0 then
                score = score * ATTACH_IN_VEHICLE_FACTOR
            end

            if hasLive then
                score = score * ATTACH_INCUMBENT_FACTOR
            end

            entry.score = score
        end
    end

    local function runAttachPass()
        carrierOrderLen = 0
        liveUnits = 0

        local playerCoords = GetEntityCoords(PlayerPedId())

        for serverId, tracked in pairs(trackedToPlayers) do
            local player = GetPlayerFromServerId(serverId)
            local ped = player ~= -1 and GetPlayerPed(player) or 0
            addCarrier(tracked, DoesEntityExist(ped) and ped or nil, true, isOwnServerId(serverId), playerCoords)
        end

        for entity, tracked in pairs(trackedToEntities) do
            if DoesEntityExist(entity) then
                addCarrier(tracked, entity, false, false, playerCoords)
            end
        end

        for i = #carrierOrder, carrierOrderLen + 1, -1 do
            carrierOrder[i] = nil
        end

        table.sort(carrierOrder, compareCarriers)

        local budgetLeft = ATTACH_BUDGET
        local reachableUnits = 0
        local hasPending = false
        for i = 1, carrierOrderLen do
            local entry = carrierOrder[i]

            if (entry.carrier or entry.isOwn) and entry.hasDormant then
                hasPending = true
            end

            if entry.isOwn then
                entry.keep = true
            elseif entry.carrier then
                reachableUnits = reachableUnits + entry.units

                if entry.units <= budgetLeft then
                    entry.keep = true
                    budgetLeft = budgetLeft - entry.units
                end
            end
        end

        local despawnLen = 0
        for i = carrierOrderLen, 1, -1 do
            local entry = carrierOrder[i]

            if not entry.keep and despawnLen < ATTACH_MAX_CHANGES_PER_PASS then
                local records = entry.tracked.netAttachedEntities

                for j = 1, #records do
                    local netAttachedEntity = records[j]

                    if netAttachedEntity.handle and despawnLen < ATTACH_MAX_CHANGES_PER_PASS then
                        despawnLen = despawnLen + 1
                        despawnQueue[despawnLen] = netAttachedEntity
                    end
                end
            end
        end

        local now = GetGameTimer()
        local spawnLen = 0
        for i = 1, carrierOrderLen do
            local entry = carrierOrder[i]

            if entry.keep and entry.carrier and spawnLen < ATTACH_MAX_CHANGES_PER_PASS then
                local records = entry.tracked.netAttachedEntities

                for j = 1, #records do
                    local netAttachedEntity = records[j]

                    if spawnLen < ATTACH_MAX_CHANGES_PER_PASS
                        and not netAttachedEntity.handle
                        and not isMaterializing(netAttachedEntity)
                        and (not netAttachedEntity.retryAt or now >= netAttachedEntity.retryAt) then
                        netAttachedEntity.toEntity = entry.carrier
                        spawnLen = spawnLen + 1
                        spawnQueue[spawnLen] = netAttachedEntity
                    end
                end
            end
        end

        if despawnLen > 0 or spawnLen > 0 then
            IO.Debug('netAttachedEntity:budget', liveUnits, ATTACH_BUDGET, 'despawn', despawnLen, 'spawn', spawnLen)
        end

        for i = 1, despawnLen do
            releaseNetAttachedEntity(despawnQueue[i])
            despawnQueue[i] = nil
        end

        for i = 1, spawnLen do
            local netAttachedEntity = spawnQueue[i]
            spawnQueue[i] = nil

            SEED.Thread(function()
                if netAttachedEntities[netAttachedEntity.id] == netAttachedEntity then
                    materializeIfBudgetAllows(netAttachedEntity)
                end
            end)
        end

        return hasPending or reachableUnits > ATTACH_BUDGET
    end

    local function requestAttachPass(netAttachedEntity)
        if passRunning or (netAttachedEntity.handle and attachTotalUnits <= ATTACH_BUDGET) then
            return
        end

        passRunning = true

        SEED.Thread(function()
            while runAttachPass() do
                Wait(ATTACH_PASS_INTERVAL)
            end

            passRunning = false
        end)
    end

    local function createAttachedEntity(netAttachedEntity, toEntity, toPlayerServerId)
        local presentNetAttachedEntity = netAttachedEntities[netAttachedEntity.id]
        if presentNetAttachedEntity then
            local oldState = presentNetAttachedEntity.state
            local stateUpdated = netAttachedEntity.state ~= oldState
            if stateUpdated then
                presentNetAttachedEntity.state = netAttachedEntity.state
            end

            local presentAttach = presentNetAttachedEntity.attach
            local attach = netAttachedEntity.attach

            presentAttach.boneTag = attach.boneTag
            presentAttach.offset = attach.offset
            presentAttach.rotation = attach.rotation
            presentAttach.detachWhenDead = attach.detachWhenDead
            presentAttach.detachWhenRagdoll = attach.detachWhenRagdoll
            presentAttach.activeCollisions = attach.activeCollisions
            presentAttach.basicAttachIfPed = attach.basicAttachIfPed
            presentAttach.rotOrder = attach.rotOrder
            presentAttach.attachOffsetIsRelative = attach.attachOffsetIsRelative

            presentNetAttachedEntity.toEntity = toEntity

            if presentNetAttachedEntity.handle then
                attachNetAttachedEntity(presentNetAttachedEntity)

                if stateUpdated then
                    SEED.Emit('netAttachedEntity:stateUpdated', presentNetAttachedEntity, presentNetAttachedEntity.state, oldState)
                end
            else
                materializeIfBudgetAllows(presentNetAttachedEntity)
                requestAttachPass(presentNetAttachedEntity)
            end

            return
        end

        local trackedToEntityOrPlayer = toPlayerServerId and trackedToPlayers[toPlayerServerId] or trackedToEntities[toEntity]
        if trackedToEntityOrPlayer then
            local presentNetAttachedEntityByKey = trackedToEntityOrPlayer.netAttachedEntitiesByKeyIdx[netAttachedEntity.stateKeyIdx]
            if presentNetAttachedEntityByKey and presentNetAttachedEntityByKey.id ~= netAttachedEntity.id then
                deleteNetAttachedEntity(presentNetAttachedEntityByKey, trackedToEntityOrPlayer)
            end
        end

        netAttachedEntity.toEntity = toEntity
        netAttachedEntity.toPlayerServerId = toPlayerServerId
        netAttachedEntity.exempt = isOwnServerId(toPlayerServerId)
        netAttachedEntity.cost = getAttachCost(netAttachedEntity)

        if toPlayerServerId then
            local trackedToPlayer = trackedToPlayers[toPlayerServerId]
            if not trackedToPlayer then
                trackedToPlayer = { netAttachedEntities = {}, netAttachedEntitiesByKeyIdx = {} }
                trackedToPlayers[toPlayerServerId] = trackedToPlayer
            end

            trackedToPlayer.netAttachedEntities[#trackedToPlayer.netAttachedEntities + 1] = netAttachedEntity
            trackedToPlayer.netAttachedEntitiesByKeyIdx[netAttachedEntity.stateKeyIdx] = netAttachedEntity
        else
            local trackedToEntity = trackedToEntities[toEntity]
            if not trackedToEntity then
                trackedToEntity = { netAttachedEntities = {}, netAttachedEntitiesByKeyIdx = {} }
                trackedToEntities[toEntity] = trackedToEntity

                trackedToEntityHandlesLen = trackedToEntityHandlesLen + 1
                trackedToEntityHandles[trackedToEntityHandlesLen] = toEntity
                wakeTrackedSweep()
            end

            trackedToEntity.netAttachedEntities[#trackedToEntity.netAttachedEntities + 1] = netAttachedEntity
            trackedToEntity.netAttachedEntitiesByKeyIdx[netAttachedEntity.stateKeyIdx] = netAttachedEntity
        end

        netAttachedEntities[netAttachedEntity.id] = netAttachedEntity
        countAttachRecord(netAttachedEntity)

        materializeIfBudgetAllows(netAttachedEntity)
        requestAttachPass(netAttachedEntity)
    end

    local NET_ATTACHED_ENTITY_PREFIX <const> = 'netAttachedEntity:'

    local function onNetAttachedEntityChange(bagName, key, value, reserved, replicated)
        if replicated then
            return
        end

        local stateKeyIdx = tonumber(string.sub(key, #NET_ATTACHED_ENTITY_PREFIX + 1))
        IO.Debug(bagName, key, value, reserved, replicated)
        if
            not stateKeyIdx or stateKeyIdx < 0 or stateKeyIdx >= SEED.GetMaxNetAttachedEntities() or
            math.type(stateKeyIdx) ~= 'integer' or key ~= ('netAttachedEntity:%u'):format(stateKeyIdx)
        then
            return
        end

        if string.sub(bagName, 1, ('entity:'):len()) == 'entity:' then
            local toEntityNetId = SEED.GetEntityNetIdFromStateBagName(bagName)
            if toEntityNetId == 0 then
                return
            end

            local toEntity = SEED.GetEntityFromNetworkId(toEntityNetId, -1)
            if toEntity == 0 then
                IO.Debug('entity:netAttachedEntity:returned', toEntityNetId, 'entity not found')
                Wait(0)
                if SEED.GetEntityFromNetworkId(toEntityNetId, -1) > 0 then
                    IO.Debug('entity:netAttachedEntity:returned', key, toEntityNetId, 'entity found after waiting one tick')
                end
                return
            end

            if not value then
                IO.Debug('player:netAttachedEntity:processing', toEntityNetId, 'value is nil')
                local trackedToEntity = trackedToEntities[toEntity]
                if not trackedToEntity then
                    return
                end

                local netAttachedEntity = trackedToEntity.netAttachedEntitiesByKeyIdx[stateKeyIdx]
                if not netAttachedEntity then
                    return
                end

                IO.Debug('player:netAttachedEntity:deleting', key, toEntity, 'deleting attached entity')
                deleteNetAttachedEntity(netAttachedEntity, trackedToEntity)

                return
            end

            local netAttachedEntity = SEED.UnpackNetAttachedEntity(value)
            IO.Debug('player:netAttachedEntity:processing', toEntityNetId, 'spawning entity')

            netAttachedEntity.stateKeyIdx = stateKeyIdx

            createAttachedEntity(netAttachedEntity, toEntity, nil)
        elseif string.sub(bagName, 1, ('player:'):len()) == 'player:' then
            local toPlayerServerId = SEED.GetPlayerServerIdFromStateBagName(bagName)
            if toPlayerServerId == 0 then
                return
            end

            local toPlayer = GetPlayerFromServerId(toPlayerServerId)
            if toPlayer == -1 then
                IO.Debug('entity:netAttachedEntity:returned', toPlayerServerId, 'player not found')
                return
            end

            local toPlayerPed = SEED.GetPlayerPedFromPlayerId(toPlayer)
            if toPlayerPed == 0 then
                IO.Debug('entity:netAttachedEntity:returned', toPlayerServerId, toPlayer, 'player ped not found')
                return
            end

            if not value then
                IO.Debug('player:netAttachedEntity:processing', key, toPlayerServerId, 'value is nil')
                local trackedToPlayer = trackedToPlayers[toPlayerServerId]
                if not trackedToPlayer then
                    return
                end

                local netAttachedEntity = trackedToPlayer.netAttachedEntitiesByKeyIdx[stateKeyIdx]
                if not netAttachedEntity then
                    return
                end

                IO.Debug('player:netAttachedEntity:deleting', key, toPlayerServerId, 'deleting attached entity')
                deleteNetAttachedEntity(netAttachedEntity, trackedToPlayer)

                return
            end

            local netAttachedEntity = SEED.UnpackNetAttachedEntity(value)
            IO.Debug('player:netAttachedEntity:processing', toPlayerServerId, 'spawning entity')

            netAttachedEntity.stateKeyIdx = stateKeyIdx

            createAttachedEntity(netAttachedEntity, toPlayerPed, toPlayerServerId)
        end
    end

    for keyIdx = 0, SEED.GetMaxNetAttachedEntities() - 1 do
        AddStateBagChangeHandler(('%s%u'):format(NET_ATTACHED_ENTITY_PREFIX, keyIdx), '', onNetAttachedEntityChange)
    end
end

do
    local glm = require('glm')

    local function normalizeMat(mat)
        mat[3] = glm.normalize(mat[3])
        mat[1] = glm.cross(mat[2], mat[3])
        mat[1] = glm.normalize(mat[1])
        mat[2] = glm.cross(mat[3], mat[1])
    end

    local function asinf(sine)
        assert(1.0 - (sine * sine) >= 0.0, 'invalid sine')
        return glm.asin(sine)
    end

    local function asinfSafe(sine)
        return (sine > -1.0 and (sine < 1.0 and glm.asin(sine) or 0.5 * glm.pi) or -0.5 * glm.pi)
    end

    local function isNearZero(number, tolerance)
        return glm.abs(number) < tolerance
    end

    local function toEulersYXZ(mat)
        local SMALL_FLOAT = 1e-6

        normalizeMat(mat)

        if ((isNearZero(mat[2].x, SMALL_FLOAT) and isNearZero(mat[2].y, SMALL_FLOAT)) or
                (isNearZero(mat[1].z, SMALL_FLOAT) and isNearZero(mat[3].z, SMALL_FLOAT)) or
                (glm.abs(mat[2].z) > (1.0 - SMALL_FLOAT))) then
            return vec3(asinfSafe(mat[2].z), glm.atan2(mat[3].x, mat[1].x), 0)
        end

        return vec3(
            asinfSafe(mat[2].z),
            glm.atan2(-mat[1].z, mat[3].z),
            glm.atan2(-mat[2].x, mat[2].y)
        )
    end

    local function mat34toMat44(ma)
        return mat4x4(vec4(ma[1].xyz, 0), vec4(ma[2].xyz, 0), vec4(ma[3].xyz, 0), vec4(ma[4].xyz, 1))
    end

    local function calculateRelativeTransform(a, b)
        local aHomogeneous = mat34toMat44(a)
        local bHomogeneous = mat34toMat44(b)

        local aInv = glm.inverse(aHomogeneous)
        local bRelative = aInv * bHomogeneous

        return mat4x3(bRelative)
    end

    local function decomposeTransformMatrix(ma)
        return ma[4], toEulersYXZ(mat3x3(ma[1], ma[2], ma[3]))
    end

    local function getEntityFormattedMatrix(entity)
        local fw, rt, up, at = GetEntityMatrix(entity)
        return mat4x3(rt.xyz, fw.xyz, up.xyz, at.xyz)
    end

    function SEED.AttachEntityToEntityWithoutMoving(entity, toEntity, posOffset)
        local entityMatrix = getEntityFormattedMatrix(entity)
        local toEntityMatrix = getEntityFormattedMatrix(toEntity)
        local entityRelativeMatrix = calculateRelativeTransform(toEntityMatrix, entityMatrix)
        local oRPos, oRRot = decomposeTransformMatrix(entityRelativeMatrix)
        oRRot = glm.degrees(oRRot)

        if posOffset then
            oRPos = oRPos + posOffset
        end

        AttachEntityToEntity(entity, toEntity, 0, oRPos.x, oRPos.y, oRPos.z, oRRot.x, oRRot.y, oRRot.z, false, false, false, false, rageE.EulerRotOrder.YXZ, true)
    end

    local function fromEulersYXZ(e)
        local sx, cx = glm.sincos(e.x)
        local sy, cy = glm.sincos(e.y)
        local sz, cz = glm.sincos(e.z)

        return mat3x3(
            vec3(cy * cz - sy * sx * sz, cy * sz + sy * sx * cz, -sy * cx),
            vec3(-cx * sz, cx * cz, sx),
            vec3(sy * cz + cy * sx * sz, sy * sz - cy * sx * cz, cy * cx)
        )
    end

    local function getBoneFormattedMatrix(entity, boneIndex)
        local rotation = fromEulersYXZ(glm.radians(GetEntityBoneRotation(entity, boneIndex)))
        return mat4x3(rotation[1], rotation[2], rotation[3], GetWorldPositionOfEntityBone(entity, boneIndex))
    end

    function SEED.GetEntityTransformRelativeToBone(entity, toEntity, boneIndex)
        local relative = calculateRelativeTransform(getBoneFormattedMatrix(toEntity, boneIndex), getEntityFormattedMatrix(entity))
        local offset, rotation = decomposeTransformMatrix(relative)
        return offset, glm.degrees(rotation)
    end

    function SEED.GetEntityRightVector(entity)
        local heading = math.rad(GetEntityHeading(entity))
        return vec3(math.cos(heading), math.sin(heading), 0.0)
    end
end

do
    local trackedEntities = {}
    local wakeDeletionSweep

    function SEED.TrackEntityDeletion(entity, onDeletion)
        trackedEntities[#trackedEntities + 1] = { entity, onDeletion }
        wakeDeletionSweep()
    end

    function SEED.UntrackEntityDeletion(entity, onDeletion)
        for i = #trackedEntities, 1, -1 do
            if trackedEntities[i][1] == entity and trackedEntities[i][2] == onDeletion then
                table.remove(trackedEntities, i)
            end
        end
    end

    wakeDeletionSweep = SEED.WakeThread(function()
        while #trackedEntities > 0 do
            Wait(0)

            for i = #trackedEntities, 1, -1 do
                if not DoesEntityExist(trackedEntities[i][1]) then
                    trackedEntities[i][2]()
                    table.remove(trackedEntities, i)
                end
            end
        end
    end)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    for pedId in pairs(peds) do
        SEED.DeleteEntity(pedId)
    end

    for objectId in pairs(objects) do
        SEED.DeleteEntity(objectId)
    end

    for vehicleId in pairs(vehicles) do
        SEED.DeleteEntity(vehicleId)
    end

    for _, netAttachedEntity in pairs(netAttachedEntities) do
        deleteAttachedHandle(netAttachedEntity.handle)
    end
end)
