--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local CONTAINER_DOOR_HEIGHT <const> = 1.41
local CONTAINER_DOORS <const> = {
    { model = "prop_container_door_mb_r", side = 1, handsPushPhases = { 0.2, 0.42 } },
    { model = "prop_container_door_mb_l", side = -1, handsPushPhases = { 0.56, 0.78 } },
}

local function setContainerDoorAngle(container, index, angle)
    local door <const> = CONTAINER_DOORS[index]
    local hingeX <const> = door.side > 0 and container.max.x or container.min.x

    AttachEntityToEntity(
        container.doors[index], container.entity, -1,
        hingeX, container.min.y, CONTAINER_DOOR_HEIGHT,
        0.0, 0.0, door.side * angle,
        false, false, true, false, rageE.EulerRotOrder.YXZ, true
    )

    container.angles[index] = angle
end

local CONTAINER_DECOR_VEHICLE_GAP <const> = 0.3

local function spawnDecorVehicle(container, modelName)
    local model <const> = joaat(modelName)
    local freeModel <const> = GAME.RequestModel(model)
    local vehicleMin <const>, vehicleMax <const> = GetModelDimensions(model)
    local offsetY <const> = container.max.y - CONTAINER_DECOR_VEHICLE_GAP + vehicleMin.y
    local position <const> = GetOffsetFromEntityInWorldCoords(container.entity, 0.0, offsetY, 0.0)
    local vehicle <const> = GAME.SpawnVehicle(model, position, container.coords.w + 180.0, false)

    freeModel()

    SetVehicleOnGroundProperly(vehicle)
    FreezeEntityPosition(vehicle, true)
    SetEntityInvincible(vehicle, true)
    SetVehicleDoorsLocked(vehicle, rageE.VehicleLockState.LOCKED)

    container.freeEndY = offsetY - vehicleMax.y

    return vehicle
end

local CONTAINER_DOOR_OPEN_ANGLE <const> = 90.0

local function spawnContainer(coords, decorVehicleModel, opened)
    local entity <const> = GAME.SpawnObject(m.STEAL_VEHICLE_CONTAINER_MODEL, coords, false, false, true)

    FreezeEntityPosition(entity, true)

    local min <const>, max <const> = GetModelDimensions(GetEntityModel(entity))
    local container <const> = {
        entity = entity,
        coords = coords,
        min = min,
        max = max,
        doors = {},
        angles = {},
    }

    for index, door in ipairs(CONTAINER_DOORS) do
        container.doors[index] = GAME.SpawnObject(door.model, coords.xyz, false, false, true)

        setContainerDoorAngle(container, index, opened and CONTAINER_DOOR_OPEN_ANGLE or 0.0)
    end

    container.decorVehicle = spawnDecorVehicle(container, decorVehicleModel)

    return container
end

local function deleteContainer(container)
    for _, door in ipairs(container.doors) do
        DeleteEntity(door)
    end

    DeleteEntity(container.decorVehicle)
    DeleteEntity(container.entity)
end

local function moveDoorsWithHands(container, ped, phase)
    local rightHand <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_R_Hand, 0.0, 0.0, 0.0)
    local leftHand <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_L_Hand, 0.0, 0.0, 0.0)
    local hands <const> = (rightHand + leftHand) / 2
    local offset <const> = GetOffsetFromEntityGivenWorldCoords(container.entity, hands.x, hands.y, hands.z)

    for index, door in ipairs(CONTAINER_DOORS) do
        local from <const>, to <const> = door.handsPushPhases[1], door.handsPushPhases[2]

        if phase >= from and phase <= to then
            local hingeX <const> = door.side > 0 and container.max.x or container.min.x
            local handAngle <const> = math.deg(math.atan(container.min.y - offset.y, (hingeX - offset.x) * door.side))

            setContainerDoorAngle(container, index, math.max(0.0, math.min(container.angles[index], handAngle)))
        elseif phase > to and container.angles[index] > 0.0 then
            setContainerDoorAngle(container, index, 0.0)
        end
    end
end

local CLOSING_ANIM_DICT <const> = "anim@scripted@npc@mission@pln_ig4_cargo@"
local CLOSING_ANIM <const> = "close_door_dax"

local CLOSING_SCENE_OFFSET <const> = vector3(0.0, 3.9, 1.27)
local CLOSING_WALK_TIMEOUT <const> = 6000

local function closeContainer(container, ped)
    local freeAnim <const> = GAME.RequestAnimDict(CLOSING_ANIM_DICT)
    local heading <const> = container.coords.w
    local origin <const> = GetOffsetFromEntityInWorldCoords(container.entity, CLOSING_SCENE_OFFSET.x, container.min.y + CLOSING_SCENE_OFFSET.y, CLOSING_SCENE_OFFSET.z)
    local start <const> = GetAnimInitialOffsetPosition(
        CLOSING_ANIM_DICT, CLOSING_ANIM,
        origin.x, origin.y, origin.z,
        0.0, 0.0, heading,
        0.0, rageE.EulerRotOrder.YXZ
    )
    local startRotation <const> = GetAnimInitialOffsetRotation(
        CLOSING_ANIM_DICT, CLOSING_ANIM,
        origin.x, origin.y, origin.z,
        0.0, 0.0, heading,
        0.0, rageE.EulerRotOrder.YXZ
    )

    TaskGoStraightToCoord(ped, start.x, start.y, start.z, 1.0, CLOSING_WALK_TIMEOUT, startRotation.z, 0.1)

    local walkDeadline <const> = GetGameTimer() + CLOSING_WALK_TIMEOUT

    while GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and GetGameTimer() < walkDeadline do
        Wait(100)
    end

    local scene <const> = CreateSynchronizedScene(origin.x, origin.y, origin.z, 0.0, 0.0, heading, rageE.EulerRotOrder.YXZ)
    TaskSynchronizedScene(ped, scene, CLOSING_ANIM_DICT, CLOSING_ANIM, 4.0, -4.0, 0, 0, 1000.0, 0)

    while DoesEntityExist(container.entity) and DoesEntityExist(ped) and IsSynchronizedSceneRunning(scene) and GetSynchronizedScenePhase(scene) < 1.0 do
        moveDoorsWithHands(container, ped, GetSynchronizedScenePhase(scene))

        Wait(0)
    end

    if DoesEntityExist(container.entity) then
        for index in ipairs(CONTAINER_DOORS) do
            setContainerDoorAngle(container, index, 0.0)
        end
    end

    freeAnim()
end

local CONTAINER_SPOT_SLACK <const> = 1.0

local function getVehicleHalfLength(vehicle)
    local vehicleMin <const>, vehicleMax <const> = GetModelDimensions(GetEntityModel(vehicle))

    return math.max(-vehicleMin.y, vehicleMax.y)
end

local function getParkingStartY(container, halfLength)
    return math.max(container.min.y, container.freeEndY - 2 * halfLength - CONTAINER_SPOT_SLACK)
end

local function isVehicleInContainer(vehicle, container)
    local coords <const> = GetEntityCoords(vehicle)
    local offset <const> = GetOffsetFromEntityGivenWorldCoords(container.entity, coords.x, coords.y, coords.z)
    local halfLength <const> = getVehicleHalfLength(vehicle)

    return math.abs(offset.x) <= container.max.x
        and offset.y - halfLength >= getParkingStartY(container, halfLength)
        and offset.y + halfLength <= container.freeEndY
end

local CONTAINER_FLOOR_HEIGHT <const> = 0.198
local CONTAINER_SPOT_DISTANCE <const> = 60.0
local CONTAINER_SPOT_HEIGHT <const> = 0.1
local CONTAINER_SPOT_MARGIN <const> = 0.4
local CONTAINER_SPOT_COLOR <const> = { 255, 190, 40, 190 }
local CONTAINER_SPOT_INSIDE_COLOR <const> = { 70, 220, 100, 190 }
local CONTAINER_SPOT_MIN_ALPHA <const> = 50
local CONTAINER_SPOT_PULSE_PERIOD <const> = 1200

local function drawParkingSpot(container, vehicle)
    if not DoesEntityExist(container.entity) or #(CPlayer().Coords - container.coords.xyz) > CONTAINER_SPOT_DISTANCE then
        return false
    end

    local startY <const> = vehicle and getParkingStartY(container, getVehicleHalfLength(vehicle)) or container.min.y
    local endY <const> = container.freeEndY
    local center <const> = GetOffsetFromEntityInWorldCoords(container.entity, 0.0, (startY + endY) / 2, CONTAINER_FLOOR_HEIGHT + CONTAINER_SPOT_HEIGHT)
    local inside <const> = vehicle and isVehicleInContainer(vehicle, container)
    local color <const> = inside and CONTAINER_SPOT_INSIDE_COLOR or CONTAINER_SPOT_COLOR
    local pulse <const> = (1 + math.sin(GetGameTimer() / CONTAINER_SPOT_PULSE_PERIOD * 2 * math.pi)) / 2
    local alpha <const> = math.floor(CONTAINER_SPOT_MIN_ALPHA + (color[4] - CONTAINER_SPOT_MIN_ALPHA) * pulse)

    DrawMarker(
        rageE.MarkerType.BOXES,
        center.x, center.y, center.z,
        0.0, 0.0, 0.0,
        0.0, 0.0, container.coords.w,
        container.max.x - container.min.x - CONTAINER_SPOT_MARGIN, endY - startY, CONTAINER_SPOT_HEIGHT,
        color[1], color[2], color[3], alpha,
        false, false, 2, false, nil, nil, false
    )

    return true
end

local BYE_SPEECH <const> = "GENERIC_BYE"
local BYE_ANIM_DICT <const> = "gestures@m@standing@casual"
local BYE_ANIM <const> = "gesture_bye_soft"

local function sayGoodbye(npc, playerPed)
    local ped <const> = npc.pedHandle

    if not ped or not DoesEntityExist(ped) then
        return
    end

    ClearPedTasks(ped)

    if playerPed then
        TaskTurnPedToFaceEntity(ped, playerPed, 1000)

        Wait(1000)
    end

    npc:PlaySpeech(BYE_SPEECH, "SPEECH_PARAMS_FORCE_NORMAL")

    local freeAnim <const> = GAME.RequestAnimDict(BYE_ANIM_DICT)

    TaskPlayAnim(
        ped, BYE_ANIM_DICT, BYE_ANIM,
        8.0, -8.0, -1,
        rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY,
        0.0, false, false, false
    )

    Wait(math.ceil(GetAnimDuration(BYE_ANIM_DICT, BYE_ANIM) * 1000))

    freeAnim()
end

local BUYER_WANDER_RADIUS <const> = 10.0

m.StealVehicleDeliveryKinds[m.StealVehicleDeliveryNodeTypes.CONTAINER] = {
    objectiveKey = "illegal_events_steal_vehicle_drive_container",

    Spawn = function(delivery, data, isWaiting)
        delivery.container = spawnContainer(data.container, data.decorVehicleModel, isWaiting)
    end,

    Delete = function(delivery)
        deleteContainer(delivery.container)

        delivery.container = nil
    end,

    IsVehicleReady = function(delivery, vehicle)
        return isVehicleInContainer(vehicle, delivery.container)
    end,

    DrawGuide = function(delivery, vehicle)
        return drawParkingSpot(delivery.container, vehicle)
    end,

    PlayAfterHandOver = function(delivery, npc, playerPed)
        if not delivery.container or not npc.pedHandle or not DoesEntityExist(npc.pedHandle) then
            return
        end

        closeContainer(delivery.container, npc.pedHandle)
        sayGoodbye(npc, playerPed)

        if npc.pedHandle and DoesEntityExist(npc.pedHandle) then
            TaskWanderStandard(npc.pedHandle, BUYER_WANDER_RADIUS, rageE.WanderFlags.DEFAULT)
        end
    end,
}
