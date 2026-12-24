--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')
local CFG = m:CFG()

local weaponsMod = Modules.Get('weapons')

local droppedLoots = {}
local spawnedLoots = {}

local PICKUP_DISTANCE <const> = 1.5
local PROMPT_OFFSET <const> = vec3(0.0, 0.0, 0.15)

local function canPickup()
    local player = CPlayer()

    return not player.InVehicle and m.isOpenable and not m.IsUiVisible()
end

local function addLootPrompt(droppedLootId, droppedLoot)
    local item = droppedLoot.item

    droppedLoot.prompt = GAME.AddPrompt3D({
        text = item.amount == 1 and i18n('inventory_pickup', item.label) or i18n('inventory_pickup_amount', item.amount, item.label),
        coords = droppedLoot.coords + PROMPT_OFFSET,
        distance = PICKUP_DISTANCE,
        scale = 1.0,
        enabled = canPickup,
        onInteract = function(prompt)
            prompt.enabled = false
            m:EmitServerCb('pickupLoot', function(err, refusal)
                if err then
                    prompt.enabled = canPickup

                    if type(refusal) == 'string' then
                        prompt:ShowNote((refusal:gsub('%.$', '')), 3000)
                    end
                end
            end, droppedLootId)
            m:Emit('lootPickedUp')
        end
    })
end

local function applyPose(object, coords, pose)
    local forward, up = pose.forward, pose.up
    local rx = forward.y * up.z - forward.z * up.y
    local ry = forward.z * up.x - forward.x * up.z
    local rz = forward.x * up.y - forward.y * up.x
    local rLen = math.sqrt(rx * rx + ry * ry + rz * rz)
    if rLen > 1e-5 then
        local inv = 1.0 / rLen
        rx, ry, rz = rx * inv, ry * inv, rz * inv
        up = vec3(ry * forward.z - rz * forward.y, rz * forward.x - rx * forward.z, rx * forward.y - ry * forward.x)
    end

    SetEntityMatrix(object, forward.x, forward.y, forward.z, rx, ry, rz, up.x, up.y, up.z, coords.x, coords.y, coords.z)
end

local toSpawnIds = {}

local MAX_GROUND_SNAP_ATTEMPTS <const> = 3

local function placeDroppedLootOnGround(object, droppedLoot, placeOnGround, objectPlacement)
    local collisionReady = HasCollisionLoadedAroundEntity(object)
    if not collisionReady then
        local rot = objectPlacement.rot
        SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)
        return false, false
    end

    if not placeOnGround then
        local foundGround, groundZ, normal = GetGroundZAndNormalFor_3dCoord(droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z + 0.98)
        if foundGround then
            local rot = normal + objectPlacement.rot
            local coords = vec3(droppedLoot.coords.x, droppedLoot.coords.y, groundZ) + objectPlacement.offset
            SetEntityCoords(object, coords.x, coords.y, coords.z)
            SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)
            return true, true
        end
        SetEntityCoordsNoOffset(object, droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z, false, false, false)
        local placed = PlaceObjectOnGroundProperly_2(object)
        local rot = objectPlacement.rot
        SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)
        return placed == true or placed == 1, true
    end

    SetEntityCoordsNoOffset(object, droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z, false, false, false)
    local placed = PlaceObjectOnGroundProperly_2(object)
    local rot = objectPlacement.rot
    SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)
    return placed == true or placed == 1, true
end

local function spawnDroppedLootObjectInner(droppedLootId, droppedLoot, spawnState)
    local droppedLootItem = droppedLoot.item
    local droppedLootItemName = droppedLootItem.name
    local object = nil
    local objectPlacement = { rot = vec3(0.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.0) }
    local placeOnGround = true
    local weapon = droppedLootItem.category == 'weapon' and weaponsMod.GetWeapon(droppedLootItemName)

    local function abortSpawn()
        if spawnState.freeModel then
            spawnState.freeModel()
            spawnState.freeModel = nil
        end
        if spawnState.freeAsset then
            spawnState.freeAsset()
            spawnState.freeAsset = nil
        end
        local obj = spawnState.object or object
        spawnState.object = nil
        if obj and obj ~= 0 and DoesEntityExist(obj) then
            GAME.DeleteEntity(obj)
        end
        if droppedLoot.object == obj then
            droppedLoot.object = nil
        end
        if spawnedLoots[droppedLootId] == droppedLoot then
            spawnedLoots[droppedLootId] = nil
        end
        return nil
    end

    if weapon then
        spawnState.freeAsset = GAME.RequestWeaponAsset(weapon.hash)
        if droppedLoots[droppedLootId] ~= droppedLoot then
            return abortSpawn()
        end

        local extra = type(droppedLootItem.extra) == 'table' and droppedLootItem.extra or nil
        local components, componentsLen = {}, 0
        local tintIdx = extra and extra.tintIdx or -1
        local customModel = 0

        if extra then
            for k, v in pairs(extra) do
                if string.sub(k, 1, 3) == 'cs:' then
                    local componentName = string.sub(k, 4)
                    local weaponComponent = weapon:GetComponent(componentName, true)

                    if weaponComponent then
                        componentsLen = componentsLen + 1
                        components[componentsLen] = weaponComponent.hash

                        if weaponComponent.type == 'CWeaponComponentVariantModelInfo' then
                            customModel = GetHashKey(weaponComponent.modelHashKey)
                        end
                    end
                end
            end
        end

        local coords = droppedLoot.coords
        object = CreateWeaponObject(weapon.hash, 0, coords.x, coords.y, coords.z, true, 1.0, customModel, false, true)
        spawnState.object = object
        if not object or object == 0 then
            return abortSpawn()
        end
        FreezeEntityPosition(object, true)
        SetEntityCollision(object, false)

        placeOnGround = false
        objectPlacement = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.02) }

        for i = 1, componentsLen do
            local componentHash = components[i]

            local weaponComponentModel = GetWeaponComponentTypeModel(componentHash)
            spawnState.freeModel = GAME.RequestModel(weaponComponentModel)
            if droppedLoots[droppedLootId] ~= droppedLoot then
                return abortSpawn()
            end
            GiveWeaponComponentToWeaponObject(object, componentHash)
            spawnState.freeModel()
            spawnState.freeModel = nil
        end

        spawnState.freeAsset()
        spawnState.freeAsset = nil
    elseif m.ITEM_VEHICLES and m.ITEM_VEHICLES[droppedLootItemName] and IsModelInCdimage(m.ITEM_VEHICLES[droppedLootItemName]) then
        local coords = droppedLoot.coords
        local heading = (coords.x * 37.0 + coords.y * 53.0) % 360.0
        object = GAME.SpawnVehicle(m.ITEM_VEHICLES[droppedLootItemName], coords, heading, false, true)
        spawnState.object = object
        if not object or object == 0 or droppedLoots[droppedLootId] ~= droppedLoot then
            return abortSpawn()
        end
        SetVehicleOnGroundProperly(object)
        SetVehicleDoorsLocked(object, 2)
        SetVehicleUndriveable(object, true)
        SetEntityInvincible(object, true)
        FreezeEntityPosition(object, true)
        SetEntityCollision(object, false, false)
        droppedLoot.object = object
        spawnedLoots[droppedLootId] = droppedLoot

        return object
    else
        local placement = CFG.DroppableItemsModelsPlacement[droppedLootItemName]
        if placement then
            placeOnGround = false
            objectPlacement = placement
        end

        local model = droppedLoot.objectModel
        if not model or not IsModelInCdimage(model) then
            model = m.GetDefaultItemModel()
        end

        object = GAME.SpawnObject(model, droppedLoot.coords, false, false, true, true)
        spawnState.object = object
        if not object or object == 0 or droppedLoots[droppedLootId] ~= droppedLoot then
            return abortSpawn()
        end
        FreezeEntityPosition(object, true)
        SetEntityCollision(object, false)
    end

    if droppedLoot.pose then
        applyPose(object, droppedLoot.coords, droppedLoot.pose)
        droppedLoot.needsGroundSnap = nil
    else
        local snapped, collisionReady = placeDroppedLootOnGround(object, droppedLoot, placeOnGround, objectPlacement)
        if not snapped then
            RequestCollisionAtCoord(droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z)
            droppedLoot.needsGroundSnap = {
                placeOnGround = placeOnGround,
                objectPlacement = objectPlacement,
                attempts = collisionReady and 1 or 0,
            }
        else
            droppedLoot.needsGroundSnap = nil
        end
    end

    droppedLoot.object = object
    spawnedLoots[droppedLootId] = droppedLoot
    return object
end

local function spawnDroppedLootObject(droppedLootId, droppedLoot)
    if droppedLoot.object or droppedLoot.spawning or droppedLoots[droppedLootId] ~= droppedLoot then
        return droppedLoot.object
    end

    droppedLoot.spawning = true
    local spawnState = {}
    local ok, result = xpcall(spawnDroppedLootObjectInner, debug.traceback, droppedLootId, droppedLoot, spawnState)
    droppedLoot.spawning = nil

    if not ok then
        if spawnState.freeModel then
            spawnState.freeModel()
        end
        if spawnState.freeAsset then
            spawnState.freeAsset()
        end
        if spawnState.object and spawnState.object ~= 0 and DoesEntityExist(spawnState.object) then
            GAME.DeleteEntity(spawnState.object)
        end
        if droppedLoot.object == spawnState.object then
            droppedLoot.object = nil
        end
        if spawnedLoots[droppedLootId] == droppedLoot then
            spawnedLoots[droppedLootId] = nil
        end
        local backoff = math.min((droppedLoot.retryBackoffMs or 1000) * 2, 16000)
        droppedLoot.retryBackoffMs = backoff
        droppedLoot.retryAt = GetGameTimer() + backoff
        IO.Warn(('[inventory] spawnDroppedLootObject failed for %s: %s'):format(tostring(droppedLootId), tostring(result)))
        return nil
    end

    if not result then
        local backoff = math.min((droppedLoot.retryBackoffMs or 1000) * 2, 16000)
        droppedLoot.retryBackoffMs = backoff
        droppedLoot.retryAt = GetGameTimer() + backoff
        return nil
    end

    droppedLoot.retryBackoffMs = nil
    droppedLoot.retryAt = nil
    return result
end

local THROW_CLIP <const> = "drop_grenade"
local THROW_DICTS <const> = {
    [-1] = "veh@drivebystd_ds_grenades",
    [0] = "veh@drivebystd_ps_grenades",
    [1] = "veh@drivebystd_rds_grenades",
    [2] = "veh@drivebystd_rps_grenades"
}

local function throwDroppedLoot(droppedLootId, droppedLoot)
    if #(CPlayer().Coords - droppedLoot.coords) > 70.0 then
        return
    end

    local playerIdx = GetPlayerFromServerId(droppedLoot.thrownBy)
    local ped = playerIdx ~= -1 and GetPlayerPed(playerIdx) or 0
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 then
        return
    end

    local windowOffset, seat = m.GetVehicleWindowOffset(ped, vehicle)

    if not windowOffset then
        return
    end

    local object = spawnDroppedLootObject(droppedLootId, droppedLoot)
    if not object or droppedLoots[droppedLootId] ~= droppedLoot then
        return
    end

    if droppedLoot.needsGroundSnap then
        local snap = droppedLoot.needsGroundSnap
        RequestCollisionAtCoord(droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z)
        local deadline = GetGameTimer() + 300
        while droppedLoot.object == object and not HasCollisionLoadedAroundEntity(object) and GetGameTimer() < deadline do
            Wait(0)
        end
        if droppedLoot.object ~= object then
            return
        end
        if HasCollisionLoadedAroundEntity(object) then
            local snapped = placeDroppedLootOnGround(object, droppedLoot, snap.placeOnGround, snap.objectPlacement)
            if snapped then
                droppedLoot.needsGroundSnap = nil
            end
        end
    end

    local restCoords = GetEntityCoords(object)
    local restRot = GetEntityRotation(object, rageE.EulerRotOrder.YXZ)
    local hand = windowOffset.x < 0.0 and rageE.PedBoneTag.SKEL_L_Hand or rageE.PedBoneTag.SKEL_R_Hand

    FreezeEntityPosition(object, false)
    AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, hand), 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

    local dict <const> = THROW_DICTS[seat]

    if ped == CPlayer().Ped then
        local freeAnimDict = GAME.RequestAnimDict(dict)
        if droppedLoot.object ~= object then
            freeAnimDict()
            return
        end

        TaskPlayAnim(ped, dict, THROW_CLIP, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY)
        freeAnimDict()
    end

    local releaseTimeoutAt = GetGameTimer() + 2000

    while droppedLoot.object == object and GetEntityAnimCurrentTime(ped, dict, THROW_CLIP) < CFG.ThrowReleasePhase and GetGameTimer() < releaseTimeoutAt do
        Wait(0)
    end

    if droppedLoot.object ~= object then
        return
    end

    DetachEntity(object, false, false)
    FreezeEntityPosition(object, true)

    local start = GetEntityCoords(object)
    local gravity <const> = 9.81
    local distance <const> = #(restCoords.xy - start.xy)
    local height <const> = start.z - restCoords.z
    local speed <const> = distance * math.sqrt(gravity / (2.0 * math.max(distance + height, 0.01)))
    local flightS <const> = speed > 0.0 and distance / speed or math.sqrt(2.0 * math.max(height, 0.0) / gravity)
    local startedAt = GetGameTimer()

    repeat
        local s = math.min((GetGameTimer() - startedAt) / 1000.0, flightS)
        local t = flightS > 0.0 and s / flightS or 1.0
        local pos = start + (restCoords - start) * t

        SetEntityCoordsNoOffset(object, pos.x, pos.y, start.z + speed * s - 0.5 * gravity * s * s, false, false, false)
        Wait(0)
    until t >= 1.0 or droppedLoot.object ~= object

    if droppedLoot.object == object then
        SetEntityCoordsNoOffset(object, restCoords.x, restCoords.y, restCoords.z, false, false, false)
        SetEntityRotation(object, restRot.x, restRot.y, restRot.z, rageE.EulerRotOrder.YXZ, false)
    end
end

local wakeLootStreamLoop = SEED.WakeThread(function()
    while true do
        if next(droppedLoots) == nil and next(spawnedLoots) == nil then
            break
        end

        local playerCoords = CPlayer().Coords

        for droppedLootId, droppedLoot in pairs(spawnedLoots) do
            local dist = #(playerCoords - droppedLoot.coords)
            if dist > 70.0 then
                if droppedLoot.object then
                    GAME.DeleteEntity(droppedLoot.object)
                    droppedLoot.object = nil
                end
                droppedLoot.needsGroundSnap = nil
                spawnedLoots[droppedLootId] = nil
            elseif droppedLoot.needsGroundSnap and droppedLoot.object and not droppedLoot.throwing and DoesEntityExist(droppedLoot.object) then
                if HasCollisionLoadedAroundEntity(droppedLoot.object) then
                    local snap = droppedLoot.needsGroundSnap
                    local snapped = placeDroppedLootOnGround(droppedLoot.object, droppedLoot, snap.placeOnGround, snap.objectPlacement)
                    snap.attempts = (snap.attempts or 0) + 1
                    if snapped or snap.attempts >= MAX_GROUND_SNAP_ATTEMPTS then
                        droppedLoot.needsGroundSnap = nil
                    end
                elseif dist <= 35.0 then
                    RequestCollisionAtCoord(droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z)
                end
            end
        end

        local now = GetGameTimer()
        local toSpawnLen = 0
        m.DroppedLootsSync:ForEachNearby(playerCoords, function(droppedLootId)
            local droppedLoot = droppedLoots[droppedLootId]
            if droppedLoot and not droppedLoot.object and not droppedLoot.spawning and not droppedLoot.throwing
                and (not droppedLoot.retryAt or now >= droppedLoot.retryAt)
                and #(playerCoords - droppedLoot.coords) <= 50.0 then
                toSpawnLen = toSpawnLen + 1
                toSpawnIds[toSpawnLen] = droppedLootId
            end
        end)

        for i = 1, toSpawnLen do
            local droppedLootId = toSpawnIds[i]
            toSpawnIds[i] = nil
            local droppedLoot = droppedLoots[droppedLootId]
            if droppedLoot and not droppedLoot.object and not droppedLoot.spawning and not droppedLoot.throwing
                and (not droppedLoot.retryAt or GetGameTimer() >= droppedLoot.retryAt)
                and #(CPlayer().Coords - droppedLoot.coords) <= 50.0 then
                spawnDroppedLootObject(droppedLootId, droppedLoot)
            end
        end

        Wait(500)
    end
end)

local function removeDroppedLoot(id)
    local droppedLoot = droppedLoots[id]
    if not droppedLoot then
        return
    end

    if droppedLoot.object then
        GAME.DeleteEntity(droppedLoot.object)
        droppedLoot.object = nil
    end
    spawnedLoots[id] = nil

    if droppedLoot.prompt then
        droppedLoot.prompt:Remove()
        droppedLoot.prompt = nil
    end

    droppedLoots[id] = nil
end

m.DroppedLootsSync:OnUpsert(function(droppedLootId, rec, isSnapshot)
    local ok, item = pcall(msgpack.unpack, rec.itemBlob)
    if not ok or type(item) ~= 'table' then
        return
    end

    local existing = droppedLoots[droppedLootId]
    if existing then
        existing.item = item
        existing.coords = rec.coords
        existing.objectModel = rec.objectModel ~= 0 and rec.objectModel or nil
        existing.thrownBy = rec.thrownBy ~= 0 and rec.thrownBy or nil
        existing.pose = rec.hasPose and { forward = rec.poseFwd, up = rec.poseUp } or nil

        if existing.prompt then
            existing.prompt:Remove()
        end
        addLootPrompt(droppedLootId, existing)
        return
    end

    local droppedLoot = {
        item = item,
        coords = rec.coords,
        objectModel = rec.objectModel ~= 0 and rec.objectModel or nil,
        thrownBy = rec.thrownBy ~= 0 and rec.thrownBy or nil,
        pose = rec.hasPose and { forward = rec.poseFwd, up = rec.poseUp } or nil,
    }

    droppedLoots[droppedLootId] = droppedLoot
    addLootPrompt(droppedLootId, droppedLoot)

    if not isSnapshot then
        if droppedLoot.thrownBy then
            droppedLoot.throwing = true
            m:Thread(function()
                local ok, err = xpcall(throwDroppedLoot, debug.traceback, droppedLootId, droppedLoot)
                droppedLoot.throwing = nil
                if not ok then
                    IO.Warn(('[inventory] throwDroppedLoot failed for %s: %s'):format(tostring(droppedLootId), tostring(err)))
                end
            end)
        end

        m:Emit('createdDroppedLoot', droppedLootId, droppedLoot)
    end
end)

m.DroppedLootsSync:OnRemove(function(droppedLootId)
    removeDroppedLoot(droppedLootId)
end)

m.DroppedLootsSync:OnBatchApplied(function()
    if m.DroppedLootsSync:Count() > 0 or next(spawnedLoots) ~= nil then
        wakeLootStreamLoop()
    end

    m:Emit('droppedLootsChanged')
end)

m:OnStop(function()
    for id in pairs(droppedLoots) do
        removeDroppedLoot(id)
    end
end)

function m.IsDroppedLootCreated(droppedLootId)
    return droppedLoots[droppedLootId] ~= nil
end

function m.GetPickupAsItem(droppedLootId, droppedLoot)
    local deleteAction = m.GetDeleteAction()

    return {
        actions = deleteAction and { deleteAction } or nil,
        name = droppedLoot.name,
        category = droppedLoot.category,
        isIllegal = droppedLoot.isIllegal,
        equippable = m.IsEquippable(droppedLoot.name) or nil,
        label = droppedLoot.label,
        icon = droppedLoot.icon,
        description = droppedLoot.description,
        amount = droppedLoot.amount,
        weight = droppedLoot.weight,
        uniqueId = droppedLoot.uniqueId,
        stackKey = droppedLoot.stackKey,
        extra = droppedLoot.extra,
        cannotPickAmount = true,
        metaUi = { pickupId = droppedLootId }
    }
end

local function isNearer(a, b)
    if a.distance ~= b.distance then
        return a.distance < b.distance
    end

    if a.label ~= b.label then
        return a.label < b.label
    end

    if type(a.id) == type(b.id) then
        return a.id < b.id
    end

    return tostring(a.id) < tostring(b.id)
end

function m.GetNearestPickupsAsItems(dist, limit)
    local playerCoords = CPlayer().Coords
    local near = {}

    local function consider(droppedLootId, droppedLoot)
        local distance = #(playerCoords - droppedLoot.coords)

        if distance < dist then
            near[#near + 1] = {
                id = droppedLootId,
                item = droppedLoot.item,
                distance = math.floor(distance * 100.0 + 0.5),
                label = (droppedLoot.item.label or droppedLoot.item.name or ''):lower()
            }
        end
    end

    local maxSectorDist = math.min(Sectorization.SECTOR_SIZE_X, Sectorization.SECTOR_SIZE_Y)
    if dist <= maxSectorDist then
        m.DroppedLootsSync:ForEachNearby(playerCoords, function(droppedLootId)
            local droppedLoot = droppedLoots[droppedLootId]
            if droppedLoot then
                consider(droppedLootId, droppedLoot)
            end
        end)
    else
        for droppedLootId, droppedLoot in pairs(droppedLoots) do
            consider(droppedLootId, droppedLoot)
        end
    end

    table.sort(near, isNearer)

    local invItems = {}

    for i = 1, math.min(#near, limit or #near) do
        local invItem = m.GetPickupAsItem(near[i].id, near[i].item)
        invItem.piles = { { slot = i, amount = invItem.amount } }
        invItems[i] = invItem
    end

    return invItems
end

function m.GetNearbyTargetData()
    return {
        id = 'proximity',
        name = i18n('proximity_inventory'),
        maxWeight = 0.0,
        slots = CFG.NearbySlots,
        illegalSlots = false,
        items = m.GetNearestPickupsAsItems(CFG.PickupRadius, CFG.NearbySlots)
    }
end

function m.GetShownGround()
    local data = m.currentInventoryData

    if not data then
        return nil
    end

    if data.nearby then
        return data.nearby, 'nearby'
    end

    if data.target?.id == 'proximity' then
        return data.target, 'target'
    end

    return nil
end

function m.GetGroundTransferRules()
    local data = m.currentInventoryData

    if not data or not data.nearby or not data.hooks then
        return false, false
    end

    return data.hooks.dropTargetItem ~= nil, data.hooks.pickupToTarget ~= nil
end
