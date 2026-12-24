--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")

local vehicleMod = Modules.Get('vehicle')

local sitprops = Modules.Get('sitprops')

local items = Modules.Get('items')

local rageMenu = Modules.Get('rage-menu')

local pedMod = Modules.Get('ped')

local cuffedDict = 'mp_arresting'

local MAX_DISTANCE_FROM_VEHICLE <const> = 20.0
local DOOR_TARGETS_VEHICLE_MARGIN <const> = 12.0
local DOOR_SIDE_DEADBAND <const> = 0.35
local SHOVE_ANIM_DURATION <const> = 2000
local SHOVE_SYNC_DELAY <const> = 400
local SHOVE_DICT <const> = 'reaction@shove'
local SHOVE_ANIM <const> = 'shove_var_a'

local FORCED_EXIT_TURN_DURATION <const> = 600
local FORCED_EXIT_PUNCH_DICT <const> = 'melee@unarmed@streamed_core'
local FORCED_EXIT_PUNCH_CLIP <const> = 'short_0_punch'
local FORCED_EXIT_PUNCH_IMPACT <const> = 0.3
local FORCED_EXIT_PUNCH_END <const> = 0.6
local FORCED_EXIT_PUNCH_DISTANCE <const> = 0.6
local FORCED_EXIT_BREAK_TIMEOUT <const> = 4000
local FORCED_EXIT_SCENE_FLAGS <const> = 4 | 8 | 1024 | 2048
local FORCED_EXIT_ALIGN_LEG_TIMEOUT <const> = 4000
local FORCED_EXIT_ALIGN_TURN_DURATION <const> = 500
local FORCED_EXIT_CANCEL_CONTROL <const> = 22
local FORCED_EXIT_DISABLED_CONTROLS <const> = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 37, 44, 45, 47, 58, 140, 141, 142, 257, 263, 264 }

local FORCED_OUT_TALL_HEIGHT <const> = 1.15
local FORCED_OUT_TURN_DURATION <const> = 650
local FORCED_OUT_DOWN_DURATION <const> = 3500

local FORCED_EXIT_TRUCK_SEAT_HEIGHT <const> = 1.3
local FORCED_EXIT_VAN_SEAT_HEIGHT <const> = 0.85
local FORCED_EXIT_MAX_SEAT_HEIGHT <const> = 2.4
local FORCED_EXIT_MAX_DOOR_GAP <const> = 1.4
local FORCED_EXIT_DOOR_END_PHASE <const> = 0.97
local FORCED_EXIT_DOOR_BLEND_IN <const> = 8.0
local FORCED_EXIT_DOOR_MOVER_BLEND <const> = 6.0

local SEAT_BONES <const> = {
    [-1] = { 'seat_dside_f', 'seat_f' },
    [0] = { 'seat_pside_f', 'seat_r' },
    { 'seat_dside_r' },
    { 'seat_pside_r' },
    { 'seat_dside_r1' },
    { 'seat_pside_r1' },
    { 'seat_dside_r2' },
    { 'seat_pside_r2' },
    { 'seat_dside_r3' },
    { 'seat_pside_r3' },
}

local WINDOW_BONES <const> = { [0] = 'window_lf', 'window_rf', 'window_lr', 'window_rr' }

local function getSeatBoneIndex(vehicle, seatIndex)
    local boneNames <const> = SEAT_BONES[seatIndex]
    if not boneNames then
        return -1
    end

    for i = 1, #boneNames do
        local boneIndex <const> = GetEntityBoneIndexByName(vehicle, boneNames[i])

        if boneIndex ~= -1 then
            return boneIndex
        end
    end

    return -1
end

local function getSeatCoords(vehicle, seatIndex)
    local boneIndex <const> = getSeatBoneIndex(vehicle, seatIndex)

    if boneIndex == -1 then
        return GetEntityCoords(vehicle)
    end

    return GetWorldPositionOfEntityBone(vehicle, boneIndex)
end

function m.GetLastFreeVehicleSeat(vehicle)
    for seatIndex = GetVehicleMaxNumberOfPassengers(vehicle) - 1, 0, -1 do
        if IsVehicleSeatFree(vehicle, seatIndex) then
            return seatIndex
        end
    end

    return nil
end

function m.GetClosestFreeVehicleSeat(vehicle, coords)
    local closestSeat, closestDistance = nil, nil

    for seatIndex = 0, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if IsVehicleSeatFree(vehicle, seatIndex) then
            local distance = #(coords - getSeatCoords(vehicle, seatIndex))

            if not closestDistance or distance < closestDistance then
                closestSeat, closestDistance = seatIndex, distance
            end
        end
    end

    return closestSeat
end

local function getFreeSeatByDoor(vehicle)
    local seatByDoor <const> = {}

    for seatIndex = 0, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        local door <const> = m.GetDoorOfSeat(seatIndex)

        if door and not seatByDoor[door] and IsVehicleSeatFree(vehicle, seatIndex) then
            seatByDoor[door] = seatIndex
        end
    end

    return seatByDoor
end

function m.GetFreeSeatDoorTargets(coords, reach, distance)
    local found <const> = {}

    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if #(GetEntityCoords(vehicle) - coords) <= DOOR_TARGETS_VEHICLE_MARGIN + reach and NetworkGetEntityIsNetworked(vehicle) then
            local playerSide <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z).x

            for door, seatIndex in pairs(getFreeSeatByDoor(vehicle)) do
                local handle <const> = vehicleMod.GetVehicleDoorHandleCoords(vehicle, door)
                local anchor <const> = handle or getSeatCoords(vehicle, seatIndex)
                local offset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, anchor.x, anchor.y, anchor.z)

                if not handle or math.abs(playerSide) < DOOR_SIDE_DEADBAND or offset.x * playerSide > 0.0 then
                    found[('%d:%d'):format(vehicle, door)] = {
                        entity = vehicle,
                        offset = offset,
                        distance = distance,
                        data = { vehicle = vehicle, seatIndex = seatIndex }
                    }
                end
            end
        end
    end

    return found
end

function m.GetVehiclePlayerOccupants(vehicle, coords)
    local playerPed = CPlayer().Ped
    local occupants = {}

    for seatIndex = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        local occupantPed = GetPedInVehicleSeat(vehicle, seatIndex)

        if occupantPed ~= 0 and occupantPed ~= playerPed and IsPedAPlayer(occupantPed) then
            occupants[#occupants + 1] = {
                serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(occupantPed)),
                distance = #(coords - getSeatCoords(vehicle, seatIndex))
            }
        end
    end

    table.sort(occupants, function(a, b)
        return a.distance < b.distance
    end)

    local serverIds = {}
    for i = 1, #occupants do
        serverIds[i] = occupants[i].serverId
    end

    return serverIds
end

function m.PlayVehicleShoveAnim(cb)
    m.PlayAnim(CPlayer().Ped, SHOVE_DICT, SHOVE_ANIM, 8.0, -8.0, SHOVE_ANIM_DURATION, 120)

    if cb then
        SetTimeout(SHOVE_SYNC_DELAY, cb)
    end
end

local function putIntoVehicle(playerPed, vehicleNetId, intoTrunk, seatIndex)
    if CPlayer().InVehicle then
        return
    end

    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if vehicle <= 0 then
        return
    end

    if #(GetEntityCoords(vehicle) - GetEntityCoords(playerPed)) > MAX_DISTANCE_FROM_VEHICLE then
        return
    end

    if GetVehicleDoorLockStatus(vehicle) == 2 then
        return
    end

    if sitprops and sitprops.IsHeld() then
        sitprops.StandUp()
    end

    local attachInfos = m.AttachInfos
    attachInfos.isHolded = false
    DetachEntity(playerPed, true, false)

    Wait(SHOVE_SYNC_DELAY)

    if not DoesEntityExist(vehicle) then
        return
    end

    if intoTrunk then
        vehicleMod.EnterVehicleTrunk(vehicle, true)
        return
    end

    if not seatIndex or not IsVehicleSeatFree(vehicle, seatIndex) then
        seatIndex = m.GetLastFreeVehicleSeat(vehicle)
    end

    if not seatIndex then
        return
    end

    GAME.TaskWarpPedIntoVehicle(playerPed, vehicle, seatIndex)
end

local function takeOutOfVehicle(playerPed)
    if not vehicleMod.ExitVehicleTrunk() and not CPlayer().InVehicle then
        return
    end

    if CPlayer().InVehicle then
        TaskLeaveVehicle(playerPed, CPlayer().Vehicle, rageE.EVF.WARP_PED | rageE.EVF.DONT_WAIT_FOR_VEHICLE_TO_STOP)
    end

    Wait(SHOVE_SYNC_DELAY)

    local freeDict = GAME.RequestAnimDict(cuffedDict)
    TaskPlayAnim(playerPed, cuffedDict, 'idle', 8.0, -8.0, -1, 49, 0.0, false, false, false)
    freeDict()
end

m:OnNet('getPutInVehicle', function(_, vehicleNetId, intoTrunk, seatIndex)
    putIntoVehicle(CPlayer().Ped, vehicleNetId, intoTrunk, seatIndex)
end)

m:OnNet('getTakenOutVehicle', function()
    takeOutOfVehicle(CPlayer().Ped)
end)

function m.GetClosestVehicleOccupant(vehicle, coords, reach)
    local playerPed <const> = CPlayer().Ped
    local closest = nil

    for seatIndex = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        local occupantPed <const> = GetPedInVehicleSeat(vehicle, seatIndex)

        if occupantPed ~= 0 and occupantPed ~= playerPed and IsPedAPlayer(occupantPed) then
            local distance <const> = #(coords - getSeatCoords(vehicle, seatIndex))

            if distance <= reach and (not closest or distance < closest.distance) then
                closest = {
                    ped = occupantPed,
                    serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(occupantPed)),
                    seatIndex = seatIndex,
                    distance = distance
                }
            end
        end
    end

    return closest
end

local function isDoorUnlocked(vehicle, door)
    local unlockedDoors <const> = Entity(vehicle).state.unlockedDoors or {}
    for i = 1, #unlockedDoors do
        if unlockedDoors[i] == door then
            return true
        end
    end

    return false
end

local function resolveForcedExitSceneId(vehicle, seatIndex, copCoords)
    local model <const> = GetEntityModel(vehicle)
    local vehicleClass <const> = GetVehicleClass(vehicle)

    if not m.IsForcedExitVehicleClassSupported(vehicleClass) then
        return nil
    end

    local sceneId = nil
    if IsThisModelAQuadbike(model) or IsThisModelABike(model) then
        local family <const> = IsThisModelAQuadbike(model) and 'quad' or m.GetBikeFamily(model)
        if not family or seatIndex > 0 or (family == 'quad' and seatIndex ~= -1) then
            return nil
        end

        local copOffset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, copCoords.x, copCoords.y, copCoords.z)
        sceneId = m.GetForcedExitSceneId('bike', family, copOffset.x < 0.0 and -1 or 1, seatIndex == 0)
    else
        local door <const> = m.GetDoorOfSeat(seatIndex)
        local handle <const> = door and vehicleMod.GetVehicleDoorHandleCoords(vehicle, door)
        if getSeatBoneIndex(vehicle, seatIndex) == -1 or not handle then
            return nil
        end

        local seatCoords <const> = getSeatCoords(vehicle, seatIndex)
        local seat <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, seatCoords.x, seatCoords.y, seatCoords.z)
        local doorOffset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, handle.x, handle.y, handle.z)

        if math.abs(doorOffset.y - seat.y) > FORCED_EXIT_MAX_DOOR_GAP or (math.abs(seat.x) > 0.15 and seat.x * doorOffset.x < 0.0) then
            return nil
        end

        local minDimensions <const> = GetModelDimensions(model)
        local seatHeight <const> = seat.z - minDimensions.z

        if seatHeight > FORCED_EXIT_MAX_SEAT_HEIGHT then
            return nil
        end

        local variant = 'std'
        if seatHeight >= FORCED_EXIT_TRUCK_SEAT_HEIGHT then
            variant = 'truck'
        elseif vehicleClass == rageE.VehicleClass.VAN or seatHeight >= FORCED_EXIT_VAN_SEAT_HEIGHT then
            variant = 'van'
        elseif vehicleClass >= rageE.VehicleClass.SPORT_CLASSIC and vehicleClass <= rageE.VehicleClass.SUPER then
            variant = 'low'
        end

        sceneId = m.GetForcedExitSceneId('car', variant, doorOffset.x < 0.0 and -1 or 1, false)
    end

    if sceneId and DoesAnimDictExist(m.ForcedExitScenes[sceneId].dict) then
        return sceneId
    end

    return nil
end

local function getScenePose(vehicle, seatIndex, scene, start)
    local seatCoords <const> = getSeatCoords(vehicle, seatIndex)
    local seat <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, seatCoords.x, seatCoords.y, seatCoords.z)
    return GetOffsetFromEntityInWorldCoords(vehicle, seat.x + start.x - scene.seat.x, seat.y + start.y - scene.seat.y, 0.0), (GetEntityHeading(vehicle) + start.heading) % 360.0
end

local function isOnSceneSide(vehicle, pedCoords, scene)
    local pedOffset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, pedCoords.x, pedCoords.y, pedCoords.z)
    return pedOffset.x * scene.side >= 0.3
end

local function canReachThroughWindow(vehicle, door, scene)
    local gesture <const> = scene.door
    return door ~= nil and gesture ~= nil and gesture.reach ~= nil and DoesAnimDictExist(gesture.dict) and not IsVehicleWindowIntact(vehicle, door)
end

local function getWindowPunchPose(vehicle, door, scene, ped)
    local boneName <const> = door and WINDOW_BONES[door]
    local boneIndex <const> = boneName and GetEntityBoneIndexByName(vehicle, boneName) or -1
    if boneIndex == -1 then
        return nil, nil
    end

    local boneCoords <const> = GetWorldPositionOfEntityBone(vehicle, boneIndex)
    local window <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, boneCoords.x, boneCoords.y, boneCoords.z)
    local side <const> = window.x < 0.0 and -1 or 1
    if side ~= scene.side then
        return nil, nil
    end

    local distance = math.abs(window.x) + FORCED_EXIT_PUNCH_DISTANCE
    local handle <const> = vehicleMod.GetVehicleDoorHandleCoords(vehicle, door)
    if handle then
        local handleOffset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, handle.x, handle.y, handle.z)
        distance = math.max(distance, math.abs(handleOffset.x) + 0.35)
    end

    local coords <const> = GetOffsetFromEntityInWorldCoords(vehicle, side * distance, window.y, 0.0)

    return vector3(coords.x, coords.y, GetEntityCoords(ped).z), (GetEntityHeading(vehicle) + side * 90.0) % 360.0
end

local function getRunningLocalScene(netSceneId)
    local localScene <const> = NetworkGetLocalSceneFromNetworkId(netSceneId)
    if localScene == -1 or not IsSynchronizedSceneRunning(localScene) then
        return nil
    end

    return localScene
end

local function playForcedExitScene(ped, dict, clip, origin, heading, options)
    local endPhase <const> = options.endPhase
    local shouldAbort <const> = options.shouldAbort
    local shouldFinish <const> = options.shouldFinish
    local freeDict <const> = GAME.RequestAnimDict(dict)
    local netSceneId <const> = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, heading, rageE.EulerRotOrder.YXZ, false, false, 1.0, options.startPhase or 0.0, 1.0)

    NetworkAddPedToSynchronisedScene(ped, netSceneId, dict, clip, options.blendIn, -2.0, options.flags or FORCED_EXIT_SCENE_FLAGS, 16, options.moverBlend, 0)
    NetworkStartSynchronisedScene(netSceneId)

    local startedAt <const> = GetGameTimer()
    local timeout <const> = GetAnimDuration(dict, clip) * 1000 + 1500
    local phase = 0.0
    local running = false
    local completed = false

    while GetGameTimer() - startedAt < timeout do
        local localScene <const> = getRunningLocalScene(netSceneId)

        if localScene then
            running = true
            phase = GetSynchronizedScenePhase(localScene)

            if phase >= endPhase then
                completed = true
                break
            end

            if shouldAbort(phase) then
                break
            end

            if shouldFinish and shouldFinish(phase) then
                completed = true
                break
            end
        elseif running then
            completed = phase >= 0.9
            break
        elseif GetGameTimer() - startedAt > 2000 then
            break
        end

        Wait(0)
    end

    NetworkStopSynchronisedScene(netSceneId)
    freeDict()

    return completed
end

local forcingOut = false
local pendingSceneId = nil
local pendingDoor = false
local pendingReach = false

m:OnNet('startForcedExitScene', function(sceneId)
    pendingSceneId = sceneId
end)

m:OnNet('startForcedExitDoor', function()
    pendingDoor = true
end)

m:OnNet('startForcedExitReach', function()
    pendingReach = true
end)

local function playForcedExit(vehicle, targetServerId, seatIndex, locked, sceneId)
    local playerPed <const> = CPlayer().Ped
    local scene <const> = m.ForcedExitScenes[sceneId]
    local door <const> = scene.kind == 'car' and m.GetDoorOfSeat(seatIndex) or nil
    local ends <const> = m.ForcedExitEnds
    local cancelled = false
    local running = true
    local pulled = false

    local function isInterrupted()
        if cancelled or CPlayer().Dead or IsPedRagdoll(playerPed) or items.IsPlayerCuffed() then
            return true
        end

        if not DoesEntityExist(vehicle) or GetEntitySpeed(vehicle) > 1.1 then
            return true
        end

        local targetPlayer <const> = GetPlayerFromServerId(targetServerId)
        if targetPlayer == -1 then
            return true
        end

        local targetPed <const> = GetPlayerPed(targetPlayer)

        return IsEntityDead(targetPed) or (not pulled and GetPedInVehicleSeat(vehicle, seatIndex) ~= targetPed)
    end

    local function sleep(duration)
        local deadline <const> = GetGameTimer() + duration

        while GetGameTimer() < deadline do
            if isInterrupted() then
                return false
            end

            Wait(0)
        end

        return true
    end

    local function waitFor(condition, timeout)
        local deadline <const> = GetGameTimer() + timeout

        while GetGameTimer() < deadline do
            if isInterrupted() then
                return false
            end

            if condition() then
                return true
            end

            Wait(0)
        end

        return false
    end

    local function breakWindow()
        local hasAnim <const> = DoesAnimDictExist(FORCED_EXIT_PUNCH_DICT)
        local freeDict <const> = hasAnim and GAME.RequestAnimDict(FORCED_EXIT_PUNCH_DICT) or nil

        if hasAnim then
            TaskPlayAnim(playerPed, FORCED_EXIT_PUNCH_DICT, FORCED_EXIT_PUNCH_CLIP, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON, 0.0, false, false, false)

            waitFor(function()
                return GetEntityAnimCurrentTime(playerPed, FORCED_EXIT_PUNCH_DICT, FORCED_EXIT_PUNCH_CLIP) >= FORCED_EXIT_PUNCH_IMPACT
            end, FORCED_EXIT_BREAK_TIMEOUT)
        end

        if isInterrupted() then
            if freeDict then
                freeDict()
            end

            return false
        end

        SmashVehicleWindow(vehicle, door)
        m:EmitServer('forceOut:smash')

        if hasAnim then
            waitFor(function()
                return GetEntityAnimCurrentTime(playerPed, FORCED_EXIT_PUNCH_DICT, FORCED_EXIT_PUNCH_CLIP) >= FORCED_EXIT_PUNCH_END or not IsEntityPlayingAnim(playerPed, FORCED_EXIT_PUNCH_DICT, FORCED_EXIT_PUNCH_CLIP, 3)
            end, FORCED_EXIT_BREAK_TIMEOUT)

            StopAnimTask(playerPed, FORCED_EXIT_PUNCH_DICT, FORCED_EXIT_PUNCH_CLIP, -3.0)
            freeDict()
        end

        return waitFor(function()
            return isDoorUnlocked(vehicle, door)
        end, 2500)
    end

    local function reachThroughWindow()
        local gesture <const> = scene.door
        local reach <const> = gesture.reach

        pendingReach = false
        m:EmitServer('forceOut:reach')

        local started <const> = waitFor(function()
            return pendingReach
        end, 2500)

        if not started then
            return false
        end

        local coords <const>, heading <const> = getScenePose(vehicle, seatIndex, scene, gesture.start)
        local origin <const> = vector3(coords.x, coords.y, GetEntityCoords(playerPed).z)

        local completed <const> = playForcedExitScene(playerPed, gesture.dict, reach.clip, origin, heading, {
            blendIn = 4.0,
            moverBlend = 4.0,
            startPhase = reach.from,
            endPhase = reach.to,
            shouldAbort = isInterrupted
        })

        if not completed then
            return false
        end

        m:EmitServer('forceOut:smash')

        return waitFor(function()
            return isDoorUnlocked(vehicle, door)
        end, 2500)
    end

    local function openLock()
        if canReachThroughWindow(vehicle, door, scene) then
            return reachThroughWindow()
        end

        return breakWindow()
    end

    local function walkTo(goal, heading, precise)
        TaskGoStraightToCoord(playerPed, goal.x, goal.y, goal.z, 1.0, FORCED_EXIT_ALIGN_LEG_TIMEOUT, heading, precise and 0.3 or 0.0)

        local tolerance <const> = precise and 0.15 or 0.45
        local sampledAt = GetGameTimer()
        local sampled = GetEntityCoords(playerPed)
        local stalledSince = nil

        waitFor(function()
            local coords <const> = GetEntityCoords(playerPed)
            local remaining <const> = #(vec2(coords.x, coords.y) - vec2(goal.x, goal.y))

            if remaining <= tolerance then
                return true
            end

            local now <const> = GetGameTimer()
            if now - sampledAt >= 250 then
                stalledSince = #(coords - sampled) < 0.05 and (stalledSince or now) or nil
                sampled = coords
                sampledAt = now
            end

            return stalledSince ~= nil and now - stalledSince >= 500 and remaining <= 0.5
        end, FORCED_EXIT_ALIGN_LEG_TIMEOUT)
    end

    local function faceHeading(heading)
        TaskAchieveHeading(playerPed, heading, FORCED_EXIT_ALIGN_TURN_DURATION)
        return sleep(FORCED_EXIT_ALIGN_TURN_DURATION)
    end

    local function getApproachPose()
        return getScenePose(vehicle, seatIndex, scene, scene.door and scene.door.start or scene.copStart)
    end

    local function alignToScene(goalCoords, goalHeading, direct)
        local startCoords, startHeading = goalCoords, goalHeading
        if not startCoords then
            startCoords, startHeading = getApproachPose()
        end

        local precise <const> = goalCoords ~= nil or direct == true
        local pedCoords <const> = GetEntityCoords(playerPed)
        local pedOffset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, pedCoords.x, pedCoords.y, pedCoords.z)
        local side <const> = scene.side
        local _, maxDimensions <const> = GetModelDimensions(GetEntityModel(vehicle))

        if not direct and math.abs(pedOffset.x) < maxDimensions.x + 0.25 then
            local clearance <const> = GetOffsetFromEntityInWorldCoords(vehicle, side * (maxDimensions.x + 0.9), pedOffset.y, pedOffset.z)

            walkTo(vector3(clearance.x, clearance.y, pedCoords.z), GetEntityHeading(playerPed))

            if isInterrupted() then
                return false
            end
        end

        local goal <const> = vector3(startCoords.x, startCoords.y, GetEntityCoords(playerPed).z)
        walkTo(goal, startHeading, precise)

        if isInterrupted() then
            return false
        end

        local reached <const> = GetEntityCoords(playerPed)
        if #(vec2(reached.x, reached.y) - vec2(goal.x, goal.y)) > (precise and 0.4 or 0.8) then
            return false
        end

        return faceHeading(startHeading)
    end

    local function playDoorGesture()
        local gesture <const> = scene.door
        if not gesture or not DoesAnimDictExist(gesture.dict) then
            return
        end

        local coords <const>, heading <const> = getScenePose(vehicle, seatIndex, scene, gesture.start)
        local origin <const> = vector3(coords.x, coords.y, GetEntityCoords(playerPed).z)

        playForcedExitScene(playerPed, gesture.dict, gesture.clip, origin, heading, {
            blendIn = FORCED_EXIT_DOOR_BLEND_IN,
            moverBlend = FORCED_EXIT_DOOR_MOVER_BLEND,
            endPhase = FORCED_EXIT_DOOR_END_PHASE,
            shouldAbort = isInterrupted
        })
    end

    local function pullOut()
        local targetPlayer <const> = GetPlayerFromServerId(targetServerId)
        if targetPlayer == -1 then
            return ends.CANCEL
        end

        if GetVehiclePedIsIn(GetPlayerPed(targetPlayer), false) ~= vehicle then
            return ends.CANCEL
        end

        pendingSceneId = nil
        pendingDoor = false
        pulled = true
        m:EmitServer('forceOut:pull', sceneId)

        if scene.door then
            local doorStarted <const> = waitFor(function()
                return pendingDoor
            end, 2500)

            if not doorStarted then
                return isInterrupted() and ends.CANCEL or ends.FAILED
            end

            playDoorGesture()

            if isInterrupted() then
                return ends.CANCEL
            end
        end

        local started <const> = waitFor(function()
            return pendingSceneId ~= nil
        end, 2500)

        if not started then
            return isInterrupted() and ends.CANCEL or ends.FAILED
        end

        local startCoords <const>, startHeading <const> = getScenePose(vehicle, seatIndex, scene, scene.copStart)
        local origin <const> = vector3(startCoords.x, startCoords.y, GetEntityCoords(playerPed).z)

        local completed <const> = playForcedExitScene(playerPed, scene.dict, scene.cop, origin, startHeading, {
            blendIn = 2.0,
            moverBlend = 6.0,
            endPhase = scene.copStopPhase,
            shouldAbort = function(phase)
                return phase < scene.commitPhase and isInterrupted()
            end
        })

        return completed and ends.DONE or ends.CANCEL
    end

    local function run()
        local punchCoords, punchHeading = nil, nil
        if locked and not canReachThroughWindow(vehicle, door, scene) then
            punchCoords, punchHeading = getWindowPunchPose(vehicle, door, scene, playerPed)
        end

        if not alignToScene(punchCoords, punchHeading) then
            return ends.CANCEL
        end

        if punchCoords then
            if not breakWindow() or not alignToScene(nil, nil, true) then
                return ends.CANCEL
            end
        elseif locked then
            local _, startHeading <const> = getApproachPose()
            local handle <const> = door and vehicleMod.GetVehicleDoorHandleCoords(vehicle, door) or getSeatCoords(vehicle, seatIndex)

            TaskTurnPedToFaceCoord(playerPed, handle.x, handle.y, handle.z, FORCED_EXIT_TURN_DURATION)

            if not sleep(FORCED_EXIT_TURN_DURATION) or not openLock() or not faceHeading(startHeading) then
                return ends.CANCEL
            end
        end

        return pullOut()
    end

    local buttons <const> = rageMenu.InstructionalButton.New()

    buttons:Add(i18n('cancel'), FORCED_EXIT_CANCEL_CONTROL)
    buttons:Refresh()
    buttons:Visible(true)

    m:Thread(function()
        while running do
            DisablePlayerFiring(PlayerId(), true)

            for i = 1, #FORCED_EXIT_DISABLED_CONTROLS do
                DisableControlAction(0, FORCED_EXIT_DISABLED_CONTROLS[i], true)
            end

            if IsDisabledControlJustPressed(0, FORCED_EXIT_CANCEL_CONTROL) then
                cancelled = true
            end

            buttons:Draw()
            Wait(0)
        end

        buttons:Destroy()
    end)

    local succeeded <const>, result <const> = pcall(run)
    local status <const> = succeeded and result or ends.CANCEL
    if not succeeded then
        IO.Warn('Forced exit failed', result)
    end

    if status ~= ends.DONE then
        ClearPedTasks(playerPed)
    end

    running = false

    return status
end

function m.ForceOutOfVehicle(vehicle, request)
    if forcingOut then
        GAME.Notification(m.ERRORS[0x3])
        return
    end

    local copCoords <const> = GetEntityCoords(CPlayer().Ped)
    local occupant <const> = m.GetClosestVehicleOccupant(vehicle, copCoords, 2.2)
    if not occupant then
        GAME.Notification(i18n('police_no_player_in_vehicle'))
        return
    end

    if not m.ChecksBeforeAction(occupant.ped) then
        return
    end

    local sceneId <const> = resolveForcedExitSceneId(vehicle, occupant.seatIndex, copCoords)
    if not sceneId then
        GAME.Notification(m.ERRORS[0x4])
        return
    end

    local scene <const> = m.ForcedExitScenes[sceneId]
    if scene.kind == 'car' and not isOnSceneSide(vehicle, copCoords, scene) then
        GAME.Notification(i18n('police_force_out_wrong_side'))
        return
    end

    forcingOut = true

    m:Thread(function()
        local err <const>, locked <const> = request(occupant.serverId, NetworkGetNetworkIdFromEntity(vehicle), occupant.seatIndex, sceneId)

        if err or locked == nil then
            GAME.Notification(m.ERRORS[err or 0x0] or m.ERRORS[0x0])
            forcingOut = false
            return
        end

        local status <const> = playForcedExit(vehicle, occupant.serverId, occupant.seatIndex, locked, sceneId)

        if status == m.ForcedExitEnds.CANCEL then
            GAME.Notification(i18n('police_force_out_cancelled'))
        end

        m:EmitServer('forceOut:end', status)

        forcingOut = false
    end)
end

local forcedOutGeneration = 0
local forcedOutCancelled = false
local forcedOutRunning = false

local function isSettledOutside(ped)
    return not IsPedInAnyVehicle(ped, true) and not IsPedFalling(ped) and not IsPedRagdoll(ped) and not GetIsTaskActive(ped, rageE.TaskTypes.ExitVehicle) and not GetIsTaskActive(ped, rageE.TaskTypes.ReactToBeingJacked) and not GetIsTaskActive(ped, rageE.TaskTypes.GetUp)
end

local function releaseForcedOut()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
end

local function stayDown(ped)
    SetPedToRagdoll(ped, FORCED_OUT_DOWN_DURATION, FORCED_OUT_DOWN_DURATION, 0, false, false, false)

    local endsAt <const> = GetGameTimer() + FORCED_OUT_DOWN_DURATION
    while GetGameTimer() < endsAt and not CPlayer().Dead do
        Wait(50)
    end
end

local function settleAndRaiseHands(copServerId)
    local deadline <const> = GetGameTimer() + 12000
    while GetGameTimer() < deadline and not isSettledOutside(CPlayer().Ped) do
        Wait(100)
    end

    releaseForcedOut()

    local ped <const> = CPlayer().Ped
    if CPlayer().Dead or items.IsPlayerCuffed() or not isSettledOutside(ped) then
        return
    end

    local copPlayer <const> = GetPlayerFromServerId(copServerId)
    if copPlayer ~= -1 then
        TaskTurnPedToFaceEntity(ped, GetPlayerPed(copPlayer), FORCED_OUT_TURN_DURATION)
        Wait(FORCED_OUT_TURN_DURATION)
    end

    if CPlayer().Dead then
        return
    end

    if pedMod and pedMod.RaiseHands then
        pedMod.RaiseHands()
    end
end

local function getSeatedOrigin(ped, vehicle, seatIndex)
    local pelvis <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Pelvis, 0.0, 0.0, 0.0)
    local seat <const> = getSeatCoords(vehicle, seatIndex)
    if #(pelvis - seat) <= 1.0 then
        return pelvis
    end

    return seat
end

local function getBodyClearance(vehicle, seatIndex)
    local door <const> = m.GetDoorOfSeat(seatIndex)
    local handle <const> = door and vehicleMod.GetVehicleDoorHandleCoords(vehicle, door)
    local reference <const> = handle or getSeatCoords(vehicle, seatIndex)
    local offset <const> = GetOffsetFromEntityGivenWorldCoords(vehicle, reference.x, reference.y, reference.z)
    return math.abs(offset.x) + (handle and 0.0 or 0.8) + 0.4
end

local function playForcedOutScene(copServerId, vehicleNetId, seatIndex, sceneId)
    local ped <const> = CPlayer().Ped
    local vehicle <const> = NetworkGetEntityFromNetworkId(vehicleNetId)
    local scene <const> = m.ForcedExitScenes[sceneId]
    if forcedOutRunning or not scene or vehicle == 0 or not DoesEntityExist(vehicle) or not DoesAnimDictExist(scene.dict) or not IsPedInAnyVehicle(ped, false) then
        return
    end

    forcedOutRunning = true
    forcedOutCancelled = false

    local seatedCoords <const> = getSeatedOrigin(ped, vehicle, seatIndex)
    local seatedHeading <const> = GetEntityHeading(vehicle)
    local isTall <const> = scene.kind == 'car' and not scene.tall and GetEntityHeightAboveGround(ped) > FORCED_OUT_TALL_HEIGHT
    local bodyClearance <const> = isTall and getBodyClearance(vehicle, seatIndex) or 0.0
    local commitPhase <const> = scene.crimCommitPhase or scene.commitPhase

    local completed <const> = playForcedExitScene(ped, scene.dict, scene.crim, seatedCoords, seatedHeading, {
        blendIn = 1000.0,
        moverBlend = 1000.0,
        endPhase = 0.99,
        flags = FORCED_EXIT_SCENE_FLAGS | 65536,
        shouldAbort = function(phase)
            return forcedOutCancelled and phase < commitPhase
        end,
        shouldFinish = function(phase)
            if not isTall or phase < commitPhase then
                return false
            end

            local coords <const> = GetEntityCoords(ped)

            return math.abs(GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z).x) >= bodyClearance
        end
    })

    forcedOutRunning = false

    if not completed then
        ClearPedTasks(ped)
        GAME.TaskWarpPedIntoVehicle(ped, vehicle, seatIndex)
        releaseForcedOut()
        return
    end

    stayDown(ped)
    settleAndRaiseHands(copServerId)
end

m:OnNet('getForcedOutVehicle', function(stage, copServerId, vehicleNetId, seatIndex, sceneId)
    local stages <const> = m.ForcedExitStages

    if stage == stages.BEGIN then
        forcedOutGeneration = forcedOutGeneration + 1
        forcedOutCancelled = false

        local generation <const> = forcedOutGeneration

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        SetTimeout(45000, function()
            if forcedOutGeneration == generation and not forcedOutRunning then
                releaseForcedOut()
            end
        end)
    elseif stage == stages.PULL then
        playForcedOutScene(copServerId, vehicleNetId, seatIndex, sceneId)
    elseif stage == stages.CANCEL then
        forcedOutGeneration = forcedOutGeneration + 1
        forcedOutCancelled = true

        if not forcedOutRunning then
            releaseForcedOut()
        end
    elseif stage == stages.DONE then
        forcedOutGeneration = forcedOutGeneration + 1

        if not forcedOutRunning then
            releaseForcedOut()
        end
    elseif stage == stages.EJECT then
        forcedOutGeneration = forcedOutGeneration + 1

        local ped <const> = CPlayer().Ped

        if IsPedInAnyVehicle(ped, false) then
            TaskLeaveVehicle(ped, GetVehiclePedIsIn(ped, false), rageE.EVF.JUMP_OUT | rageE.EVF.DONT_WAIT_FOR_VEHICLE_TO_STOP)
        end

        settleAndRaiseHands(copServerId)
    end
end)