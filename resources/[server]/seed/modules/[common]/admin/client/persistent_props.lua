--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local target = Modules.Get('target')

local entityStreamer = Modules.Get('entity-streamer')

local modifyObjectPlacementTool = m.PlaceObjectTool()
local entitiesTarget = {}

local persistentProps = {}
local spawnedObjects = {}

local drawZoneState = false
local drawZoneRadius = 5.0

local function drawZone()
    m:Thread(function()
        while drawZoneState do
            local coords = CPlayer().Coords
            DrawGlowSphere(coords.x, coords.y, coords.z, drawZoneRadius, 255, 10, 10, 0.25, false, true)
            Wait(0)
        end
    end)
end

local function getEntityProperties(entityHandle, includeNetId)
    local scale = SEED.GetEntityScale(entityHandle)
    return {
        model = GetEntityModel(entityHandle),
        coords = GetEntityCoords(entityHandle),
        rotation = GetEntityRotation(entityHandle, 0),
        scale = SEED.IsScaleModified(scale) and scale or nil,
        freezeState = IsEntityPositionFrozen(entityHandle),
        netId = includeNetId and NetworkGetNetworkIdFromEntity(entityHandle) or nil
    }
end

local function getPersistentPropsInZone(radius)
    local coords = CPlayer().Coords
    local persistentPropsList = {}

    if radius <= 100.0 then
        m.PersistentPropsSync:ForEachNearby(coords, function(key, rec)
            if #(coords - rec.coords) <= radius then
                local id = m.DecodePersistentPropKey(key)
                if persistentProps[id] then
                    persistentPropsList[#persistentPropsList + 1] = id
                end
            end
        end)
    else
        for persistentPropId, persistentPropData in pairs(persistentProps) do
            if #(coords - persistentPropData.coords) <= radius then
                persistentPropsList[#persistentPropsList + 1] = persistentPropId
            end
        end
    end

    return persistentPropsList
end

local function getSpawnedObjectsInZone(radius)
    local spawnedObjetsList = {}

    local playerCoords = CPlayer().Coords

    for netId in pairs(spawnedObjects) do
        if NetworkDoesNetworkIdExist(netId) then
            local entityHandle = NetworkGetEntityFromNetworkId(netId)

            if entityHandle and entityHandle > 0 and DoesEntityExist(entityHandle) then
                local coords = GetEntityCoords(entityHandle)
                if #(playerCoords - coords) <= radius then
                    spawnedObjetsList[#spawnedObjetsList + 1] = getEntityProperties(entityHandle, true)
                end
            end
        end
    end

    return spawnedObjetsList
end

local function canUseStaffActions()
    return CPlayer.HasPermission('spawn_entities')
end

local propsByHandle = {}

local function getTargetedProp(ctx)
    return propsByHandle[ctx.entity]
end

local persistentPropsTarget = nil

local function createPersistentPropsTarget()
    persistentPropsTarget = target.Object({ distance = 45.0 }):ShowWhen(getTargetedProp)

    local persistentPropStaffOption = persistentPropsTarget:AddOption(i18n("staff"), 'user-pen'):ShowWhen(canUseStaffActions)

    persistentPropStaffOption:AddOption(i18n("admin_move_object"), 'square-pen')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            local persistentPropData = getTargetedProp(ctx)
            if not persistentPropData then
                return
            end

            local entity = ctx.entity

            modifyObjectPlacementTool:OnValidate(function(coords, rotation, needFreeze, scale)
                m:EmitServer('updatePersistentProp', persistentPropData.id, coords, rotation, needFreeze, scale)
            end)

            modifyObjectPlacementTool:SetObject(entity, persistentPropData.freezeState, {
                restoreOnCancel = true,
                rotation = persistentPropData.rotation,
                scale = persistentPropData.scale,
            })
            modifyObjectPlacementTool:StartPlaceObject(true)
        end)

    persistentPropStaffOption:AddOption(i18n("admin_make_temporary"), 'x')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            local persistentPropData = getTargetedProp(ctx)
            if not persistentPropData then
                return
            end

            GAME.Notification(i18n("admin_object_now_temporary"))

            m:EmitServer('unregisterPersistentProp', persistentPropData.id)
        end)
end

local onTrackedEntityDeletion = nil

local function setSpawnedObjectTargetOptions(entityHandle)
    if not entityHandle or entityHandle <= 0 or not DoesEntityExist(entityHandle) then
        return
    end
    if entitiesTarget[entityHandle] then
        return
    end

    local entityTarget = target.Entity(entityHandle, { distance = 45.0 })
    local staffOption = entityTarget:AddOption(i18n("staff"), 'user-pen'):ShowWhen(canUseStaffActions)

    staffOption:AddOption(i18n("admin_move_object"), 'square-pen')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            local entity = ctx.entity

            modifyObjectPlacementTool:OnValidate(function(coords, rotation, needFreeze, scale)
                m:EmitServer('updateSpawnedObject', NetworkGetNetworkIdFromEntity(entity), coords, rotation, needFreeze, scale)
            end)

            modifyObjectPlacementTool:SetObject(entity, IsEntityPositionFrozen(entity), {
                restoreOnCancel = true,
            })
            modifyObjectPlacementTool:StartPlaceObject(true)
        end)

    staffOption:AddOption(i18n("admin_delete_object"), 'trash')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            m:EmitServer('removeSpawnedObject', NetworkGetNetworkIdFromEntity(ctx.entity))
        end)

    staffOption:AddOption(i18n("admin_make_permanent"), 'check')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            GAME.Notification(i18n("admin_object_now_permanent"))
            m:EmitServer('registerPersistentProp', getEntityProperties(ctx.entity, true), false)
        end)

    entitiesTarget[entityHandle] = entityTarget

    GAME.TrackEntityDeletion(entityHandle, onTrackedEntityDeletion)
end

onTrackedEntityDeletion = function(entity)
    if not entitiesTarget[entity] then
        return
    end

    entitiesTarget[entity]:Destroy()
    entitiesTarget[entity] = nil
end

local function onPersistentPropStreamedIn(streamableEntity, entityHandle)
    local persistentPropData = streamableEntity.extras
    local coords = persistentPropData.coords
    local rotation = persistentPropData.rotation

    SEED.ApplyEntityScaleMatrix(entityHandle, coords, rotation, persistentPropData.scale, 0)
    FreezeEntityPosition(entityHandle, persistentPropData.freezeState)

    if not persistentPropsTarget then
        createPersistentPropsTarget()
    end

    propsByHandle[entityHandle] = persistentPropData
end

local function onPersistentPropStreamedOut(streamableEntity, entityHandle)
    propsByHandle[entityHandle] = nil
end

local persistentPropEntityMeta = nil

local function getPersistentPropEntityMeta()
    if not persistentPropEntityMeta then
        persistentPropEntityMeta = {
            __index = setmetatable({
                onStreamedIn = onPersistentPropStreamedIn,
                onStreamedOut = onPersistentPropStreamedOut
            }, { __index = entityStreamer.StreamableEntity }),
            __type = 'StreamableEntity'
        }
    end

    return persistentPropEntityMeta
end

local function addStreamableEntity(persistentPropData)
    local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, persistentPropData.model, persistentPropData.coords, persistentPropData)

    setmetatable(streamableEntity, getPersistentPropEntityMeta())
    streamableEntity.noOffset = true

    local ok, err = pcall(m.EmitSync, m, "addedPersistentProp", persistentPropData, streamableEntity)
    if not ok then
        IO.Warn(('addedPersistentProp listener failed for %s: %s'):format(tostring(persistentPropData.id), tostring(err)))
    end

    return streamableEntity
end

function m.ForEachPersistentProp(fn)
    for _, streamable in pairs(persistentProps) do
        fn(streamable.extras, streamable)
    end
end

function m.CreatePersistentPropsMenu()
    m.persistentPropsMenu = SEED.Classes.xMenu('admin_persistent_props_menu', i18n("admin_persistent_props"), '')

    local distancesList = {5, 10, 15, 20, 30, 50, i18n("custom")}
    local zoneRadiusListIndex = 1
    local stateListIndex = 1
    local customZoneRadius = nil

    drawZoneRadius = distancesList[zoneRadiusListIndex]

    local zoneRadiusList = m.persistentPropsMenu:AddList(i18n("area_radius"), distancesList, i18n("admin_persistent_props_radius_desc")):SetIcon("radius")
    zoneRadiusList:on('listChange', function(listIndex)
        zoneRadiusListIndex = listIndex
        if zoneRadiusListIndex == #distancesList then
            drawZoneRadius = customZoneRadius
            return
        end

        drawZoneRadius = distancesList[listIndex]
    end)

    zoneRadiusList:on('buttonPress', function(listIndex)
        if zoneRadiusListIndex == #distancesList then
            local inputBox = SEED.Classes.InputBox(i18n("admin_enter_zone_radius"), { type = "number", maxCharacters = 5 })
            inputBox:on("confirmed", function(result)
                customZoneRadius = result
                drawZoneRadius = result
                inputBox:Close()
            end)
        end
    end)

    local stateList = m.persistentPropsMenu:AddList(i18n("admin_make_objects"), {i18n("permanent"), i18n("temporary")}, ""):SetIcon("timer")
    stateList:on('listChange', function(listIndex)
        stateListIndex = listIndex
    end)

    m.persistentPropsMenu:SetActionButton({ label = i18n("validate") }):on('buttonPress', function()
        local customDist = zoneRadiusListIndex == #distancesList
        if customDist and not customZoneRadius then
            GAME.Notification(i18n("admin_custom_radius_required"))
            return
        end

        if stateListIndex == 1 then
            local temporaryPropsList = getSpawnedObjectsInZone(drawZoneRadius)
            local temporaryPropsListLenght = #temporaryPropsList
            if temporaryPropsListLenght == 0 then
                GAME.Notification(i18n("admin_no_temporary_object"))
                return
            end

            m:EmitServer('registerPersistentProp', temporaryPropsList, true)
            GAME.Notification(i18n("admin_objects_now_permanent", #temporaryPropsList))
        else
            local persistentPropsList = getPersistentPropsInZone(drawZoneRadius)
            local persistentPropsListLenght = #persistentPropsList
            if persistentPropsListLenght == 0 then
                GAME.Notification(i18n("admin_no_persistent_object"))
                return
            end

            m:EmitServer('unregisterPersistentProp', persistentPropsList)
            GAME.Notification(i18n("admin_objects_now_temporary", #persistentPropsList))
        end

        m.persistentPropsMenu:SwitchTo(m.spawnObjectMenu)
    end)

    m.persistentPropsMenu:on('open', function()
        drawZoneState = true
        drawZone()
    end)

    m.persistentPropsMenu:on('close', function()
        drawZoneState = false
    end)
end

m:OnNet('fetchSpawnedObjects', function(fetchedSpawnedObjects)
    for i = 1, #fetchedSpawnedObjects do
        local objNetId = fetchedSpawnedObjects[i]
        spawnedObjects[objNetId] = true

        if NetworkDoesNetworkIdExist(objNetId) then
            local entityHandle = NetworkGetEntityFromNetworkId(objNetId)

            if entityHandle and entityHandle > 0 and DoesEntityExist(entityHandle) then
                setSpawnedObjectTargetOptions(entityHandle)
            end
        end
    end
end)

m:OnNet('objectSpawned', function(objNetId)
    spawnedObjects[objNetId] = true
    local entityHandle = GAME.GetEntityFromNetworkId(objNetId)
    if entityHandle and entityHandle > 0 and DoesEntityExist(entityHandle) then
        setSpawnedObjectTargetOptions(entityHandle)
    end
end)

m:OnNet('objectRemoved', function(objNetId)
    spawnedObjects[objNetId] = nil
end)

m:OnNet('updatedSpawnedObject', function(netId, coords, rotation, needFreeze, scale)
    local entityHandle = GAME.GetEntityFromNetworkId(netId)
    if entityHandle == 0 then
        return
    end

    SEED.ApplyEntityScaleMatrix(entityHandle, coords, rotation, scale, 0)
    FreezeEntityPosition(entityHandle, needFreeze)
end)

m.PersistentPropsSync:OnUpsert(function(key, rec)
    local id = m.DecodePersistentPropKey(key)
    local model = rec.modelSigned and (rec.model - 0x100000000) or rec.model
    local coords = rec.coords
    local rotation = vector3(rec.rx, rec.ry, rec.rz)
    local scale = rec.hasScale and vector3(rec.sx, rec.sy, rec.sz) or nil
    local freezeState = rec.freezeState

    local existing = persistentProps[id]
    if existing then
        local persistentPropData = existing.extras
        persistentPropData.model = model
        persistentPropData.coords = coords
        persistentPropData.rotation = rotation
        persistentPropData.scale = scale
        persistentPropData.freezeState = freezeState

        existing.coords = coords

        local entityHandle = existing:GetHandle()
        if entityHandle ~= -1 then
            SEED.ApplyEntityScaleMatrix(entityHandle, coords, rotation, scale, 0)
            FreezeEntityPosition(entityHandle, freezeState)

            m:Emit("updatedPersistentProp", persistentPropData, existing)
        end
        return
    end

    persistentProps[id] = addStreamableEntity({
        id = id,
        model = model,
        coords = coords,
        rotation = rotation,
        scale = scale,
        freezeState = freezeState,
    })
end)

m.PersistentPropsSync:OnRemove(function(key)
    local id = m.DecodePersistentPropKey(key)
    local pPropStreamableEntity = persistentProps[id]
    if not pPropStreamableEntity then
        return
    end

    pPropStreamableEntity:Delete()
    persistentProps[id] = nil
end)

m:OnStop(function()
    for id, streamable in pairs(persistentProps) do
        streamable:Delete()
        persistentProps[id] = nil
    end
    if persistentPropsTarget then
        persistentPropsTarget:Destroy()
        persistentPropsTarget = nil
    end
end)
