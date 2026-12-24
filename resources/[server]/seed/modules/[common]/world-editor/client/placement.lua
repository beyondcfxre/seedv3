--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local LibraryPreview = m.LibraryPreview
local Placement = m.Placement
local Positions = m.Positions
local Preview = m.Preview
local PropPlacer = m.PropPlacer
local Tree = m.Tree

local ui = Modules.Get('ui')

local adminMod = Modules.Get('admin')

local DEFAULT_MODELS <const> = {
    ped = `a_m_m_skater_01`,
    object = `prop_beachball_02`,
    vehicle = `infernus`,
}

local PLACEMENT_TYPES <const> = {
    ped = function(model, coords, heading)
        local ped = GAME.SpawnPed(model, coords, heading, false, true)
        SetPedDefaultComponentVariation(ped)
        return ped
    end,
    object = function(model, coords)
        return GAME.SpawnObject(model, coords, false, true)
    end,
    vehicle = function(model, coords, heading)
        return GAME.SpawnVehicle(model, coords, heading, false, true)
    end
}

local SPAWN_RAY_DISTANCE <const> = 300.0
local SPAWN_FALLBACK_DISTANCE <const> = 3.0
local SPAWN_FALLBACK_DROP <const> = 1.5

local SELECTION_MAX_DISTANCE <const> = 150.0

local WORLD_RAY_FLAGS <const> = 1
local CURSOR_RAY_DISTANCE <const> = 1500.0
local GROUND_PROBE_UP <const> = 10.0
local GROUND_PROBE_DOWN <const> = 100.0
local SELECTION_PICK_CONTROLS <const> = { 24, 237 }
local SELECTION_CANCEL_CONTROL <const> = 194
local SELECTION_ARM_CONTROL <const> = 19
local SELECTION_PED_ALPHA <const> = 190
local SELECTION_TEXT_COLOR <const> = { 255, 255, 255, 255 }
local SELECTION_OUT_OF_CATALOG_COLOR <const> = { 255, 160, 160, 255 }

local EGG_MODEL <const> = `prop_alien_egg_01`
local GIZMO_CLICK_GRACE_MS <const> = 250
local MIN_COMMIT_DISTANCE <const> = 0.001
local MIN_COMMIT_YAW <const> = 0.01
local MIN_COMMIT_SCALE <const> = 0.002
local TILT_EPSILON <const> = 0.01

local moveSession = {
    active = false,
    generation = 0,
    proxy = nil,
    anchors = {},
    whole = false,
    findEntity = nil,
    eggs = {},
    drag = nil,
    modifiedAt = 0,
    tilt = false,
    scalable = false,
    rot = vector3(0.0, 0.0, 0.0),
    scale = vector3(1.0, 1.0, 1.0),
    tool = 'move',
}

local liveEntities = nil

local findLiveEntities = nil

local livePoints = nil


local selection = {
    active = false,
    kind = nil,
    modal = false,
    cb = nil,
    generation = 0,
}

local nodePicking = {
    active = false,
    generation = 0,
    hoveredEntity = nil,
    hoveredNodeId = nil,
    hoveredPath = nil,
    hoveredPoint = nil,
}

function Placement.IsMoveSessionActive()
    return moveSession.active
end

function Placement.IsMoveGizmoBusy()
    return moveSession.active and (moveSession.drag ~= nil or GetGameTimer() - moveSession.modifiedAt < GIZMO_CLICK_GRACE_MS)
end

function Placement.IsEntitySelectionActive()
    return selection.active
end

function Placement.IsNodePickingActive()
    return nodePicking.active
end

function Placement.IsModalEntitySelectionActive()
    return selection.active and selection.modal
end

function Placement.GetEditorSpawnCoords(point)
    local freeCam = m.EditorFreeCam
    local heading = (freeCam:GetYaw() + 180.0) % 360

    if point then
        return { x = point.x, y = point.y, z = point.z, w = heading }
    end

    local camCoords = freeCam:GetCoords()
    local dest = camCoords + freeCam:GetForwardVector() * SPAWN_RAY_DISTANCE

    local ray = StartExpensiveSynchronousShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, dest.x, dest.y, dest.z, -1, 0, 4)
    local _, hit, hitCoords = GetShapeTestResult(ray)

    if hit then
        return { x = hitCoords.x, y = hitCoords.y, z = hitCoords.z, w = heading }
    end

    local target = freeCam:GetTarget(SPAWN_FALLBACK_DISTANCE)

    return { x = target.x, y = target.y, z = target.z - SPAWN_FALLBACK_DROP, w = heading }
end

local function resolveCoords(coords)
    local isDefault = not coords or (type(coords) == 'table' and tonumber(coords.x) == 0 and tonumber(coords.y) == 0 and tonumber(coords.z) == 0)
    if isDefault then
        return Placement.GetEditorSpawnCoords()
    end

    return coords
end

local function follower(entity)
    local isObj = IsEntityAnObject(entity)
    local rotation = isObj and GetEntityRotation(entity, rageE.EulerRotOrder.YXZ)
    local entScale = isObj and SEED.GetEntityScale(entity) or nil
    if entScale and not SEED.IsScaleModified(entScale) then
        entScale = nil
    end

    if rotation and (math.abs(rotation.x) > TILT_EPSILON or math.abs(rotation.y) > TILT_EPSILON) then
        return { entity = entity, origin = GetEntityCoords(entity), heading = rotation.z, tilt = vector2(rotation.x, rotation.y), scale = entScale }
    end

    return { entity = entity, origin = GetEntityCoords(entity), heading = GetEntityHeading(entity), scale = entScale }
end

local function collectEditorEntity(entries, node)
    local entity = rawtype(node.GetEditorEntity) == 'function' and node:GetEditorEntity()

    if entity and DoesEntityExist(entity) then
        entries[#entries + 1] = follower(entity)
    end
end

local function applyFollowerTransform(entry, point, transform)
    local heading = Positions.TransformHeading(entry.heading, transform)
    local scale = transform.scale or entry.scale

    if scale and SEED.IsScaleModified(scale) then
        local pitch = transform.pitch ~= nil and (transform.pitch + 0.0) or (entry.tilt and entry.tilt.x or 0.0)
        local roll = transform.roll ~= nil and (transform.roll + 0.0) or (entry.tilt and entry.tilt.y or 0.0)
        SEED.ApplyEntityScaleMatrix(entry.entity, point, vector3(pitch, roll, heading), vector3(scale.x + 0.0, scale.y + 0.0, scale.z + 0.0), rageE.EulerRotOrder.YXZ)
        return
    end

    SetEntityCoordsNoOffset(entry.entity, point.x, point.y, point.z, false, false, false)

    if transform.pitch ~= nil and transform.roll ~= nil then
        SetEntityRotation(entry.entity, transform.pitch + 0.0, transform.roll + 0.0, heading, rageE.EulerRotOrder.YXZ, false)
    elseif entry.tilt then
        SetEntityRotation(entry.entity, entry.tilt.x, entry.tilt.y, heading, rageE.EulerRotOrder.YXZ, false)
    else
        SetEntityHeading(entry.entity, heading)
    end
end

function Placement.ApplyLiveMove(transform)
    for _, entry in ipairs(liveEntities or {}) do
        if DoesEntityExist(entry.entity) then
            local point = Positions.TransformPoint(entry.origin, transform)
            applyFollowerTransform(entry, point, transform)
        end
    end

    for ownerId, paths in pairs(livePoints or {}) do
        Preview.MoveVisualizationPoints(ownerId, paths, transform)
    end
end

function Placement.EndLiveMove(restore)
    if restore then
        Placement.ApplyLiveMove(Positions.CreateTransform({}))
    end

    liveEntities = nil
    findLiveEntities = nil
    livePoints = nil
end

function Placement.RefreshLiveEntities()
    if findLiveEntities then
        liveEntities = findLiveEntities()
    end
end

function Placement.FindFieldEntity(nodeId, nodeType, fieldKey, coords)
    local root = nodeId and Preview.GetNodeInstance(nodeId)
    local target = rawtype(coords) == 'table' and tonumber(coords.x) and vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    if not root or not target then
        return nil
    end

    local best, bestDistance

    Tree.Each(root, function(_, node)
        local entity = node.nodeType == nodeType and rawtype(node.GetEditorEntity) == 'function' and node:GetEditorEntity()

        if entity and DoesEntityExist(entity) then
            local value = node[fieldKey]
            local valueType = rawtype(value)
            local positioned = (valueType == 'table' or valueType == 'vector3' or valueType == 'vector4') and tonumber(value.x)
            local distance = positioned
                and #(vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0) - target)
                or #(GetEntityCoords(entity) - target)

            if not bestDistance or distance < bestDistance then
                best, bestDistance = entity, distance
            end
        end
    end)

    return best
end

local function spawnGizmoProxy(placementType, coords)
    local placementFunc = PLACEMENT_TYPES[placementType] or PLACEMENT_TYPES.object
    local hash = DEFAULT_MODELS[placementType] or DEFAULT_MODELS.object

    local proxy = placementFunc(hash, coords, coords.w)
    if not proxy or not DoesEntityExist(proxy) then
        return nil
    end

    SetEntityVisible(proxy, false, false)
    SetEntityCollision(proxy, false, false)
    FreezeEntityPosition(proxy, true)
    SetEntityHeading(proxy, coords.w or 0.0)

    return proxy
end

local function hashText(entity)
    return ('0x%08X'):format(GetEntityModel(entity) & 0xFFFFFFFF)
end

local function makeModelResolver(libraryType, nameFromEntity)
    return function(entity)
        local name = nameFromEntity(entity)
        local lib = m.LIBRARIES and m.LIBRARIES[libraryType]

        if not name or #name == 0 or (lib and not lib.isExisting(name)) then
            return { model = GetEntityModel(entity) & 0xFFFFFFFF, outOfCatalog = true }
        end

        return { model = name }
    end
end

local function modelName(entity)
    local name = GetEntityArchetypeName(entity)
    if name and #name > 0 then
        return name
    end

    return ('0x%08X'):format(GetEntityModel(entity) & 0xFFFFFFFF)
end

local SELECTION_KINDS <const> = {
    prop = {
        entityType = rageE.EntityType.Object,
        hintKey = 'world_editor_hint_aim_world_object',
        display = function(entity)
            return adminMod.GetObjectNameFromHash(GetEntityModel(entity)) or modelName(entity)
        end,
        resolve = function(entity)
            local coords = GetEntityCoords(entity)
            return { model = GetEntityModel(entity), coords = { x = coords.x, y = coords.y, z = coords.z } }
        end
    },
    pedModel = {
        entityType = rageE.EntityType.Ped,
        hintKey = 'world_editor_hint_aim_ped',
        display = modelName,
        resolve = makeModelResolver('pedModel', function(entity)
            return adminMod.GetPedNameFromHash(GetEntityModel(entity))
        end)
    },
    vehicleModel = {
        entityType = rageE.EntityType.Vehicle,
        hintKey = 'world_editor_hint_aim_vehicle',
        display = modelName,
        resolve = makeModelResolver('vehicleModel', GetEntityArchetypeName)
    },
    objectModel = {
        entityType = rageE.EntityType.Object,
        hintKey = 'world_editor_hint_aim_object',
        display = modelName,
        resolve = makeModelResolver('objectModel', function(entity)
            return adminMod.GetObjectNameFromHash(GetEntityModel(entity))
        end)
    },
}

local function toPoint(value)
    return { x = value.x, y = value.y, z = value.z }
end

local function deleteIfExists(entity)
    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function isMoveEgg(entity)
    for _, egg in ipairs(moveSession.eggs) do
        if egg.entity == entity then
            return true
        end
    end

    return false
end

function Placement.SpawnFieldModel(model, coords, noOffset)
    local hash = type(model) == 'string' and joaat(model) or model

    if IsModelAVehicle(hash) then
        return GAME.SpawnVehicle(model, coords, rawtype(coords) == 'vector4' and coords.w or 0.0, false, true)
    end

    return GAME.SpawnObject(model, coords, false, false, noOffset, true)
end

local function spawnEgg(point, model, heading, noOffset, rotation)
    local egg = Placement.SpawnFieldModel(model or EGG_MODEL, vector3(point.x + 0.0, point.y + 0.0, point.z + 0.0), noOffset == true)
    if not egg or not DoesEntityExist(egg) then
        return nil
    end

    if rotation then
        SetEntityRotation(egg, rotation.x + 0.0, rotation.y + 0.0, (heading or rotation.z) + 0.0, rageE.EulerRotOrder.YXZ, false)
    else
        SetEntityHeading(egg, heading or 0.0)
    end

    SetEntityAlpha(egg, 180, false)
    SetEntityCollision(egg, false, false)
    FreezeEntityPosition(egg, true)

    return follower(egg)
end

local function anchorNode(anchor)
    local node = Preview.GetNodeInstance(anchor.masterId or anchor.id)

    for _, step in ipairs(rawtype(anchor.path) == 'table' and anchor.path or {}) do
        local value = rawtype(node) == 'table' and node[step.field]

        if step.index then
            value = value and rawtype(value) == 'table' and value[step.index]
        end

        node = rawtype(value) == 'table' and value or nil
    end

    return node
end

local function anchorEntities(anchors, whole)
    local entries = {}

    for _, anchor in ipairs(anchors) do
        local node = anchorNode(anchor)
        local pointEntity = anchor.owner and rawtype(anchor.point) == 'table' and Preview.GetPointEntity(anchor.owner, anchor.point, anchor)

        if pointEntity and DoesEntityExist(pointEntity) then
            entries[#entries + 1] = follower(pointEntity)
        elseif node and whole then
            Tree.Each(node, collectEditorEntity, entries)
        elseif node then
            collectEditorEntity(entries, node)
        end
    end

    return entries
end

function Placement.GetAnchorsHeading(anchors, whole)
    local entries = anchorEntities(anchors, whole)
    return #entries == 1 and entries[1].heading or 0.0
end

local function anchorPoints(anchors)
    local owners

    for _, anchor in ipairs(anchors) do
        if anchor.owner and rawtype(anchor.point) == 'table' then
            owners = owners or {}
            owners[anchor.owner] = owners[anchor.owner] or {}
            table.insert(owners[anchor.owner], anchor.point)
        end
    end

    return owners
end

function Placement.BeginLiveMove(anchors)
    findLiveEntities = function()
        return anchorEntities(anchors)
    end

    liveEntities = findLiveEntities()
    livePoints = anchorPoints(anchors)
end

local function currentMoveTransform()
    local drag = moveSession.drag
    local yaw = (moveSession.rot.z - drag.heading) % 360.0

    local input = {
        pivot = drag.pivot,
        delta = GetEntityCoords(moveSession.proxy) - drag.pivot,
        yaw = yaw > 180.0 and yaw - 360.0 or yaw,
    }

    if moveSession.tilt then
        input.pitch, input.roll = moveSession.rot.x, moveSession.rot.y
    end

    if moveSession.scalable then
        input.scale = { x = moveSession.scale.x, y = moveSession.scale.y, z = moveSession.scale.z }
    end

    return input
end

local function beginDrag()
    moveSession.drag = {
        pivot = GetEntityCoords(moveSession.proxy),
        heading = moveSession.rot.z,
    }

    if moveSession.tilt then
        moveSession.drag.pitch, moveSession.drag.roll = moveSession.rot.x, moveSession.rot.y
    end

    if moveSession.scalable then
        moveSession.drag.scale = vector3(moveSession.scale.x, moveSession.scale.y, moveSession.scale.z)
    end

    local findEntity, anchors, whole = moveSession.findEntity, moveSession.anchors, moveSession.whole
    local pivot = toPoint(moveSession.drag.pivot)

    if findEntity then
        findLiveEntities = function()
            local entity = findEntity(pivot)

            return entity and { follower(entity) } or {}
        end
    else
        findLiveEntities = function()
            return anchorEntities(anchors, whole)
        end

        livePoints = anchorPoints(anchors)
    end

    liveEntities = findLiveEntities()

    for i, egg in ipairs(moveSession.eggs) do
        if DoesEntityExist(egg.entity) then
            moveSession.eggs[i] = follower(egg.entity)
        end
    end
end

local function pushLiveTransform(input)
    ui.vueUi:SendMessage({
        action = 'worldEditor_moveLive',
        transform = input and { pivot = toPoint(input.pivot), delta = toPoint(input.delta), yaw = input.yaw } or nil,
    })
end

local function hasTiltChanged(input, drag)
    return input.pitch ~= nil
        and (math.abs(input.pitch - (drag.pitch or 0.0)) >= MIN_COMMIT_YAW or math.abs(input.roll - (drag.roll or 0.0)) >= MIN_COMMIT_YAW)
end

local function hasScaleChanged(input, drag)
    if not input.scale then
        return false
    end
    local prev = drag.scale or vector3(1.0, 1.0, 1.0)
    return math.abs(input.scale.x - prev.x) >= MIN_COMMIT_SCALE
        or math.abs(input.scale.y - prev.y) >= MIN_COMMIT_SCALE
        or math.abs(input.scale.z - prev.z) >= MIN_COMMIT_SCALE
end

local function applyDrag()
    local input = currentMoveTransform()
    local transform = Positions.CreateTransform(input)

    pushLiveTransform(input)
    Placement.ApplyLiveMove(transform)

    for _, egg in ipairs(moveSession.eggs) do
        if DoesEntityExist(egg.entity) then
            local point = Positions.TransformPoint(egg.origin, transform)
            applyFollowerTransform(egg, point, transform)
        end
    end
end

local function commitDrag()
    local drag = moveSession.drag
    local input = currentMoveTransform()

    moveSession.drag = nil
    Placement.EndLiveMove(false)

    if #input.delta < MIN_COMMIT_DISTANCE
        and math.abs(input.yaw) < MIN_COMMIT_YAW
        and not hasTiltChanged(input, drag)
        and not hasScaleChanged(input, drag) then
        pushLiveTransform(nil)
        return
    end

    ui.vueUi:SendMessage({
        action = 'worldEditor_moveCommitted',
        transform = {
            pivot = toPoint(input.pivot),
            delta = toPoint(input.delta),
            yaw = input.yaw,
            pitch = input.pitch,
            roll = input.roll,
            scale = input.scale,
        },
    })
end

local function findSessionEntity()
    if moveSession.findEntity then
        local entity = moveSession.findEntity(toPoint(GetEntityCoords(moveSession.proxy)))

        if entity and DoesEntityExist(entity) then
            return entity
        end
    else
        local entries = anchorEntities(moveSession.anchors, moveSession.whole)

        if entries[1] then
            return entries[1].entity
        end
    end

    local egg = moveSession.eggs[1]

    return egg and DoesEntityExist(egg.entity) and egg.entity or nil
end

local function readSessionBounds()
    local entity = findSessionEntity()
    if entity and DoesEntityExist(entity) then
        local mn, mx = GetModelDimensions(GetEntityModel(entity))
        return {
            min = { x = mn.x, y = mn.y, z = mn.z },
            max = { x = mx.x, y = mx.y, z = mx.z },
        }
    end
    return {
        min = { x = -0.45, y = -0.45, z = -0.45 },
        max = { x = 0.45, y = 0.45, z = 0.45 },
    }
end

local function pushMoveGizmoState(active)
    if not ui or not ui.vueUi then
        return
    end
    if not active or not moveSession.active or not moveSession.proxy or not DoesEntityExist(moveSession.proxy) then
        ui.vueUi:SendMessage({
            action = 'worldEditor_gizmoState',
            state = { active = false, kind = 'move' },
        })
        return
    end

    local pos = GetEntityCoords(moveSession.proxy)
    ui.vueUi:SendMessage({
        action = 'worldEditor_gizmoState',
        state = {
            active = true,
            kind = 'move',
            pos = { x = pos.x, y = pos.y, z = pos.z },
            rot = { x = moveSession.rot.x, y = moveSession.rot.y, z = moveSession.rot.z },
            scale = { x = moveSession.scale.x, y = moveSession.scale.y, z = moveSession.scale.z },
            bounds = readSessionBounds(),
            tilt = moveSession.tilt,
            scalable = moveSession.scalable,
        },
    })
end

function Placement.SetMoveTool(tool)
    if tool ~= 'move' and tool ~= 'rotate' then
        return false
    end

    moveSession.tool = tool

    return true
end

local function canTranslateProxy()
    return moveSession.active and moveSession.proxy ~= nil and DoesEntityExist(moveSession.proxy)
end

local function moveProxyTo(point)
    if not moveSession.drag then
        beginDrag()
    end

    moveSession.modifiedAt = GetGameTimer()
    SetEntityCoordsNoOffset(moveSession.proxy, point.x, point.y, point.z, false, false, false)
    applyDrag()
    commitDrag()
    pushMoveGizmoState(true)
end

function Placement.DropOnGround()
    if not canTranslateProxy() then
        return false
    end

    local coords = GetEntityCoords(moveSession.proxy)
    local ground = Placement.FindGroundBelow(coords)

    if not ground then
        return false
    end

    local bounds = readSessionBounds()
    local zOffset = moveSession.scalable and (-bounds.min.z * moveSession.scale.z) or 0.0
    local targetZ = ground.z + (zOffset > 0.0 and zOffset or 0.0)

    moveProxyTo({ x = coords.x, y = coords.y, z = targetZ })

    return true
end

function Placement.BringToView()
    if not canTranslateProxy() then
        return false
    end

    moveProxyTo(Placement.GetEditorSpawnCoords())

    return true
end

function Placement.SetGizmoLocal(enabled)
end

function Placement.BeginGizmoDrag()
    if not moveSession.active or not moveSession.proxy or not DoesEntityExist(moveSession.proxy) then
        return
    end
    if not moveSession.drag then
        beginDrag()
    end
end

function Placement.ApplyGizmoTransform(pos, rot, scale)
    if not moveSession.active or not moveSession.proxy or not DoesEntityExist(moveSession.proxy) then
        return
    end
    if not moveSession.drag then
        beginDrag()
    end

    moveSession.modifiedAt = GetGameTimer()

    if pos then
        SetEntityCoordsNoOffset(moveSession.proxy, (tonumber(pos.x) or 0.0) + 0.0, (tonumber(pos.y) or 0.0) + 0.0, (tonumber(pos.z) or 0.0) + 0.0, false, false, false)
    end

    if rot then
        local pitch = moveSession.tilt and ((tonumber(rot.x) or 0.0) + 0.0) or 0.0
        local roll = moveSession.tilt and ((tonumber(rot.y) or 0.0) + 0.0) or 0.0
        local yaw = (tonumber(rot.z) or 0.0) + 0.0
        moveSession.rot = vector3(pitch, roll, yaw)
        SetEntityRotation(moveSession.proxy, pitch, roll, yaw, rageE.EulerRotOrder.YXZ, false)
    end

    if scale and moveSession.scalable then
        local sx = math.max(0.25, math.min(4.0, tonumber(scale.x) or 1.0))
        local sy = math.max(0.25, math.min(4.0, tonumber(scale.y) or 1.0))
        local sz = math.max(0.25, math.min(4.0, tonumber(scale.z) or 1.0))
        moveSession.scale = vector3(sx, sy, sz)
    end

    applyDrag()
end

function Placement.CommitGizmoDrag()
    if not moveSession.active then
        return
    end
    if moveSession.drag then
        commitDrag()
    end
    pushMoveGizmoState(true)
end

function Placement.ResetGizmoScale()
    if not moveSession.active or not moveSession.scalable or not moveSession.proxy or not DoesEntityExist(moveSession.proxy) then
        return
    end
    if not moveSession.drag then
        beginDrag()
    end

    moveSession.modifiedAt = GetGameTimer()
    moveSession.scale = vector3(1.0, 1.0, 1.0)
    applyDrag()
    commitDrag()
    pushMoveGizmoState(true)
end

function Placement.StopMoveSession()
    if not moveSession.active then
        return
    end

    moveSession.active = false
    moveSession.generation = moveSession.generation + 1

    if moveSession.drag then
        Placement.EndLiveMove(true)
        pushLiveTransform(nil)
    end

    deleteIfExists(moveSession.proxy)

    for _, egg in ipairs(moveSession.eggs) do
        deleteIfExists(egg.entity)
    end

    moveSession.proxy = nil
    moveSession.anchors = {}
    moveSession.whole = false
    moveSession.tilt = false
    moveSession.scalable = false
    moveSession.rot = vector3(0.0, 0.0, 0.0)
    moveSession.scale = vector3(1.0, 1.0, 1.0)
    moveSession.findEntity = nil
    moveSession.eggs = {}
    moveSession.drag = nil

    pushMoveGizmoState(false)
end

function Placement.StartMoveSession(pivot, heading, options)
    Placement.StopMoveSession()

    local center = vector3(pivot.x + 0.0, pivot.y + 0.0, pivot.z + 0.0)
    local proxy = spawnGizmoProxy(options.placementType, { x = center.x, y = center.y, z = center.z, w = heading })
    if not proxy then
        return false
    end

    local tilt = options.tilt
    local pitch, roll = tilt and tonumber(tilt.pitch) or 0.0, tilt and tonumber(tilt.roll) or 0.0
    local scaleOpt = options.scale
    local initScale = scaleOpt
        and vector3(tonumber(scaleOpt.x) or 1.0, tonumber(scaleOpt.y) or 1.0, tonumber(scaleOpt.z) or 1.0)
        or vector3(1.0, 1.0, 1.0)

    SetEntityCoordsNoOffset(proxy, center.x, center.y, center.z, false, false, false)
    SetEntityRotation(proxy, pitch, roll, heading, 2, false)

    local eggs = {}

    if options.anchors then
        for _, anchor in ipairs(options.anchors) do
            if #anchorEntities({ anchor }, options.whole) == 0 then
                eggs[#eggs + 1] = spawnEgg(anchor)
            end
        end
    elseif not (options.findEntity and options.findEntity(toPoint(center))) then
        local rotation = options.rotation or (tilt and { x = pitch, y = roll, z = heading })

        eggs[1] = spawnEgg(center, options.model, options.model and heading, options.noOffset, rotation)
    end

    if moveSession.active then
        deleteIfExists(proxy)

        for _, egg in ipairs(eggs) do
            deleteIfExists(egg.entity)
        end

        return false
    end

    moveSession.generation = moveSession.generation + 1
    moveSession.active = true
    moveSession.proxy = proxy
    moveSession.anchors = options.anchors or {}
    moveSession.whole = options.whole == true
    moveSession.tilt = tilt ~= nil
    moveSession.scalable = scaleOpt ~= nil
    moveSession.rot = vector3(pitch, roll, heading)
    moveSession.scale = initScale
    moveSession.findEntity = options.findEntity
    moveSession.eggs = eggs
    moveSession.drag = nil
    moveSession.modifiedAt = 0

    pushMoveGizmoState(true)

    return true
end

function Placement.ResolveMoveCoords(coords)
    local resolved = resolveCoords(coords)

    return { x = resolved.x + 0.0, y = resolved.y + 0.0, z = resolved.z + 0.0, w = tonumber(resolved.w) or 0.0 }
end


local function finishSelection(result)
    if not selection.active then
        return
    end

    local cb = selection.cb

    selection.active = false
    selection.kind = nil
    selection.cb = nil
    selection.modal = false
    selection.generation = selection.generation + 1

    if cb then
        cb(result)
    end
end

local function setEntityHighlighted(entity, highlighted)
    if not entity or not DoesEntityExist(entity) then
        return
    end

    if IsEntityAPed(entity) then
        if highlighted then
            SetEntityAlpha(entity, SELECTION_PED_ALPHA, false)
        else
            ResetEntityAlpha(entity)
        end

        return
    end

    if highlighted then
        local r, g, b = m.GetPrimaryColor()
        SetEntityDrawOutlineColor(r, g, b, 255)
    end

    SetEntityDrawOutline(entity, highlighted)
end

function Placement.GetCursorRay()
    local screenW, screenH = GetActiveScreenResolution()
    local cursorX, cursorY = GetNuiCursorPosition()

    return GetWorldCoordFromScreenCoord(cursorX / screenW, cursorY / screenH)
end

function Placement.RaycastWorld(from, to)
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, WORLD_RAY_FLAGS, 0, 7)
    local _, hit, coords = GetShapeTestResult(handle)

    return (hit == true or hit == 1) and coords or nil
end

function Placement.RaycastAlongRay(ray)
    local origin = vector3(ray.origin.x + 0.0, ray.origin.y + 0.0, ray.origin.z + 0.0)
    local direction = vector3(ray.direction.x + 0.0, ray.direction.y + 0.0, ray.direction.z + 0.0)
    local length = #direction

    if length < 1e-6 then
        return nil
    end

    return Placement.RaycastWorld(origin, origin + direction / length * CURSOR_RAY_DISTANCE)
end

function Placement.FindGroundBelow(coords)
    local hit = Placement.RaycastWorld(coords + vector3(0.0, 0.0, GROUND_PROBE_UP), coords - vector3(0.0, 0.0, GROUND_PROBE_DOWN))
    if hit then
        return hit
    end

    local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + GROUND_PROBE_UP, false)
    if not found then
        return nil
    end

    return vector3(coords.x, coords.y, groundZ)
end

local function raycastFromCursor(immediate)
    local origin, direction = Placement.GetCursorRay()
    local destination = origin + direction * SELECTION_MAX_DISTANCE
    local startProbe = immediate and StartExpensiveSynchronousShapeTestLosProbe or StartShapeTestLosProbe

    local handle = startProbe(origin.x, origin.y, origin.z, destination.x, destination.y, destination.z, -1, CPlayer().Ped, 4)
    local status, hit, coords, _, entity = GetShapeTestResult(handle)

    while status == 1 do
        Wait(0)
        status, hit, coords, _, entity = GetShapeTestResult(handle)
    end

    if status ~= 2 or not hit or not entity or entity == 0 then
        return nil
    end

    return entity, coords
end

local function isPickControlPressed(justPressed)
    for i = 1, #SELECTION_PICK_CONTROLS do
        local control = SELECTION_PICK_CONTROLS[i]
        local pressed = justPressed and IsDisabledControlJustPressed(0, control) or (not justPressed and IsDisabledControlPressed(0, control))

        if pressed then
            return true
        end
    end

    return false
end

local function isSelectableEntity(entity, entityType)
    if GetEntityType(entity) ~= entityType then
        return false
    end

    return entity ~= moveSession.proxy and not isMoveEgg(entity) and entity ~= LibraryPreview.GetEntity()
end

local function selectionLoop(generation)
    local target = SELECTION_KINDS[selection.kind]
    local modal = selection.modal
    local hovered, hoveredResult = nil, nil
    local pickArmed = false

    local function setHovered(entity)
        if hovered == entity then
            return
        end

        setEntityHighlighted(hovered, false)
        hovered = entity
        hoveredResult = entity and target.resolve(entity) or nil
        setEntityHighlighted(entity, true)
    end

    while selection.active and selection.generation == generation do
        local aiming = not IsDisabledControlPressed(0, 25) and (modal or IsDisabledControlPressed(0, SELECTION_ARM_CONTROL))

        if not pickArmed then
            pickArmed = not isPickControlPressed(false)
        end

        if aiming then
            local entity = raycastFromCursor(true)

            if not selection.active or selection.generation ~= generation then
                break
            end

            setHovered((entity and isSelectableEntity(entity, target.entityType)) and entity or nil)

            if hovered and hoveredResult then
                local above <const> = GetEntityCoords(hovered) + vec3(0.0, 0.0, 0.4)

                if hoveredResult.outOfCatalog then
                    GAME.DrawText3D(i18n('world_editor_out_of_catalog'), above, 0.5, 1, SELECTION_OUT_OF_CATALOG_COLOR, true, false)
                    GAME.DrawText3D(hashText(hovered), above - vec3(0.0, 0.0, 0.14), 0.4, 1, SELECTION_TEXT_COLOR, true, false)
                else
                    GAME.DrawText3D(target.display(hovered), above, 0.5, 1, SELECTION_TEXT_COLOR, true, false)
                end

                if pickArmed and isPickControlPressed(true) then
                    local result = hoveredResult

                    setHovered(nil)
                    finishSelection(result)
                    break
                end
            end
        else
            setHovered(nil)
        end

        if modal then
            GAME.HelpText(i18n('editor_help_select', i18n(target.hintKey)))

            if IsDisabledControlJustReleased(0, SELECTION_CANCEL_CONTROL) then
                break
            end
        elseif aiming then
            GAME.HelpText(i18n('editor_help_pick_model', i18n(target.hintKey)))
        end

        Wait(0)
    end

    setHovered(nil)

    if selection.generation == generation then
        finishSelection(nil)
    end
end

local function beginSelection(kind, cb, modal)
    if not SELECTION_KINDS[kind] then
        return false
    end

    finishSelection(nil)

    selection.active = true
    selection.kind = kind
    selection.cb = cb
    selection.modal = modal
    selection.generation = selection.generation + 1

    local generation = selection.generation
    m:Thread(function()
        selectionLoop(generation)
    end)

    return true
end

function Placement.StartEntitySelection(kind, cb)
    return beginSelection(kind, cb, true)
end

function Placement.ArmModelSelection(libraryType, cb)
    return beginSelection(libraryType, cb, false)
end

function Placement.CancelEntitySelection()
    finishSelection(nil)
end

local function findNodeIdFromEntity(entity)
    local previewId, path = Preview.FindIdByEntity(entity)
    if previewId then
        return previewId, path
    end

    for _, manager in pairs(m.nodeManagers) do
        if rawtype(manager.nodeClass.GetEditorEntity) == 'function' then
            for nodeId, node in pairs(manager:GetAllNodes()) do
                if node:GetEditorEntity() == entity then
                    return nodeId
                end
            end
        end
    end

    return nil
end

local function setPickHovered(entity, nodeId, path)
    if nodePicking.hoveredEntity == entity then
        return
    end

    setEntityHighlighted(nodePicking.hoveredEntity, false)

    nodePicking.hoveredEntity = entity
    nodePicking.hoveredNodeId = nodeId
    nodePicking.hoveredPath = path

    setEntityHighlighted(entity, true)
end

function Placement.ClearPickHover()
    setPickHovered(nil, nil, nil)
end

local function nodePickingLoop(generation)
    local scannedEntity = nil

    while nodePicking.active and nodePicking.generation == generation do
        if moveSession.drag or liveEntities or selection.active or PropPlacer.IsModeActive() or IsDisabledControlPressed(0, 25) then
            scannedEntity = nil
            setPickHovered(nil, nil)
            nodePicking.hoveredPoint = nil
        else
            local entity, point = raycastFromCursor()

            if not nodePicking.active or nodePicking.generation ~= generation then
                break
            end

            if entity ~= scannedEntity then
                scannedEntity = entity

                local nodeId, path

                if entity then
                    nodeId, path = findNodeIdFromEntity(entity)
                end

                setPickHovered(nodeId and entity or nil, nodeId, path)
            end

            nodePicking.hoveredPoint = nodePicking.hoveredEntity and point or nil
        end

        Wait(0)
    end

    setPickHovered(nil, nil)
    nodePicking.hoveredPoint = nil
end

function Placement.SetNodePicking(active)
    if active == nodePicking.active then
        return
    end

    nodePicking.active = active
    nodePicking.generation = nodePicking.generation + 1

    if not active then
        setPickHovered(nil, nil)
        return
    end

    local generation = nodePicking.generation
    m:Thread(function()
        nodePickingLoop(generation)
    end)
end

function Placement.GetPickHover()
    return nodePicking.hoveredNodeId, nodePicking.hoveredPoint, nodePicking.hoveredPath
end

function Placement.PickNodeAtCursor()
    local nodeId = nodePicking.hoveredNodeId
    if not nodeId then
        return false
    end

    if Editor.IsOpen() then
        return true, nodeId, nodePicking.hoveredPath
    end

    if Placement.IsDraftNodeId(nodeId) then
        ui.vueUi:SendMessage({
            action = 'worldEditor_setInterfaceData',
            interfaceId = 'worldEditor',
            data = { reveal = { nodeId = nodeId, folders = {} } },
        })

        return true
    end

    Editor.OpenAtNode(nodeId)

    return true
end

function Placement.IsDraftNodeId(nodeId)
    return type(nodeId) == 'string' and nodeId:sub(1, 6) == 'draft-'
end
