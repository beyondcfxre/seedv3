--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then return end

local m = iAm('vehicle')
local CFG = m:CFG()

local target = Modules.Get('target')
local rageMenu = Modules.Get('rage-menu')
local inventory = Modules.Get('inventory')

local ENTER_TRUNK_TARGET_LABEL <const> = i18n("vehicle_trunk_enter_target")
local TRUNK_EXIT_DISTANCE <const> = 1.0
local FALLBACK_TRUNK_ANIM <const> = { dict = 'timetable@floyd@cryingonbed@base', name = 'base' }
local TRUNK_ANIM_DEFAULT_DURATION <const> = 3000
local TRUNK_ANIM_LAST_FRAME_PHASE <const> = 0.99
local TRUNK_ANIM_INSTANT_BLEND <const> = 1000.0
local TRUNK_EXIT_EJECT_LEAD <const> = 1000
local TRUNK_EJECT_RAGDOLL_DURATION <const> = 3000
local TRUNK_EJECT_DAMAGE_PER_SPEED <const> = 3.0
local TRUNK_EJECT_MIN_HEALTH <const> = 120
local TRUNK_HELD_OPEN_DOOR_RATIO <const> = 0.5
local TRUNK_HOLD_OPEN_REQUEST_INTERVAL <const> = 1000
local TRUNK_DOOR_OPEN_TIMEOUT <const> = 2000

local TRUNK_VEHICLE_LOST_GRACE <const> = 10000
local TRUNK_TRANSIT_TIMEOUT <const> = 25000
local TRUNK_TRANSIT_RESOLVE_TIMEOUT <const> = 6000
local TRUNK_TRANSIT_FREE_FREEZE <const> = 4000
local TRUNK_TRANSIT_FADE <const> = 750

local trunkTransit = nil
local inVehicleTrunk = nil
local inVehicleTrunkNetId = nil
local forcedExitPromise = nil
local isInventoryLocked = false

local inVehicleTrunkPlace = nil

local function resolveTrunkAnim(place, kind)
    local anim = m.GetTrunkPlaceAnim(place, kind)

    if anim and DoesAnimDictExist(anim.dict) then
        return anim
    end

    IO.Warn(('[vehicle] Animation de coffre introuvable (%s), repli sur la pose par defaut.'):format(anim and anim.dict or 'nil'))

    return FALLBACK_TRUNK_ANIM
end

local function getTrunkAnimTiming(anim)
    local targetDuration = CFG.TrunkAnimDuration or TRUNK_ANIM_DEFAULT_DURATION
    local clipDuration = GetAnimDuration(anim.dict, anim.name)

    if not clipDuration or clipDuration <= 0.0 then
        return { duration = targetDuration, speed = 1.0 }
    end

    return { duration = targetDuration, speed = clipDuration * 1000 / targetDuration }
end

local function playTrunkAnim(ped, anim, startAtLastFrame)
    local freeAnimDict = GAME.RequestAnimDict(anim.dict)
    local timing = getTrunkAnimTiming(anim)

    local blendIn <const> = startAtLastFrame and TRUNK_ANIM_INSTANT_BLEND or 8.0
    local startPhase <const> = startAtLastFrame and TRUNK_ANIM_LAST_FRAME_PHASE or 0.0

    TaskPlayAnim(ped, anim.dict, anim.name, blendIn, -8.0, -1, rageE.AF.HOLD_LAST_FRAME, startPhase, false, false, false)

    freeAnimDict()

    return timing
end

local function waitTrunkAnim(ped, anim, timing, shouldStop)
    local startedAt = GetGameTimer()

    while true do
        local elapsed = GetGameTimer() - startedAt

        if elapsed >= timing.duration then
            return false
        end

        if shouldStop(elapsed) then
            return true
        end

        if timing.speed ~= 1.0 then
            SetEntityAnimSpeed(ped, anim.dict, anim.name, timing.speed)
        end

        Wait(0)
    end
end

local function isVehicleMoving(vehicle)
    return GetEntitySpeed(vehicle) > (CFG.TrunkMovingSpeed or 1.5)
end

local function getTrunkExitCoords(vehicle)
    local playerPed = CPlayer().Ped

    if not DoesEntityExist(vehicle) then
        return GetOffsetFromEntityInWorldCoords(playerPed, 0.0, -0.5, -0.75)
    end

    local trunkBoneIndex = GetEntityBoneIndexByName(vehicle, 'boot')
    local trunkCoords = trunkBoneIndex ~= -1 and GetWorldPositionOfEntityBone(vehicle, trunkBoneIndex) or GetEntityCoords(vehicle)
    local coords = trunkCoords - (GetEntityForwardVector(vehicle) * TRUNK_EXIT_DISTANCE)

    local foundGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 1.0, false)

    return vec3(coords.x, coords.y, foundGround and groundZ or coords.z)
end

local function placePedOutOfTrunk(vehicle)
    local playerPed = CPlayer().Ped
    local coords = getTrunkExitCoords(vehicle)

    DetachEntity(playerPed, true, true)
    SetEntityVisible(playerPed, true, false)
    ClearPedTasks(playerPed)
    SetEntityCoords(playerPed, coords.x, coords.y, coords.z)

    if DoesEntityExist(vehicle) then
        SetEntityHeading(playerPed, GetEntityHeading(vehicle) + 180.0)
    end
end

local function ejectPedFromMovingTrunk(vehicle)
    local playerPed = CPlayer().Ped
    local velocity = GetEntityVelocity(vehicle)
    local coords = m.GetVehicleTrunkCoords(vehicle) - (GetEntityForwardVector(vehicle) * TRUNK_EXIT_DISTANCE)

    DetachEntity(playerPed, true, true)
    SetEntityVisible(playerPed, true, false)
    ClearPedTasksImmediately(playerPed)
    SetEntityCoords(playerPed, coords.x, coords.y, coords.z, false, false, false, false)
    SetEntityHeading(playerPed, GetEntityHeading(vehicle) + 180.0)
    SetEntityVelocity(playerPed, velocity.x, velocity.y, velocity.z)
    Wait(0)
    SetPedToRagdoll(playerPed, TRUNK_EJECT_RAGDOLL_DURATION, TRUNK_EJECT_RAGDOLL_DURATION, 0, false, false, false)
    SetEntityVelocity(playerPed, velocity.x, velocity.y, velocity.z)

    local maxDamage = GetPedArmour(playerPed) + GetEntityHealth(playerPed) - TRUNK_EJECT_MIN_HEALTH
    local damage = math.min(math.floor(#velocity * TRUNK_EJECT_DAMAGE_PER_SPEED), maxDamage)

    if damage > 0 then
        ApplyDamageToPed(playerPed, damage, true)
    end
end

local function waitTrunkDoorOpen(vehicle)
    local timeoutAt = GetGameTimer() + TRUNK_DOOR_OPEN_TIMEOUT

    while DoesEntityExist(vehicle) and not IsVehicleDoorDamaged(vehicle, 5) and GetVehicleDoorAngleRatio(vehicle, 5) <= 0.0 do
        if GetGameTimer() >= timeoutAt then
            return
        end

        Wait(0)
    end
end

local function attachPedToTrunkPlace(ped, vehicle, place)
    AttachEntityToEntity(
        ped, vehicle, -1,
        place.offset.x, place.offset.y, place.offset.z,
        place.rotation.x, place.rotation.y, place.rotation.z,
        false, false, false, false, rageE.EulerRotOrder.YXZ, true
    )
end

local function resolveTrunkVehicle(netId)
    if not netId or not NetworkDoesNetworkIdExist(netId) then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if entity ~= 0 and DoesEntityExist(entity) then
        return entity
    end

    return nil
end

local function releaseTrunk()
    if trunkTransit then
        trunkTransit = nil
        FreezeEntityPosition(CPlayer().Ped, false)
    end

    inVehicleTrunk = nil
    inVehicleTrunkNetId = nil
    inVehicleTrunkPlace = nil
    target.Resume('vehicle')
    m:EmitServer('exitedTrunk')
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

    if isInventoryLocked then
        isInventoryLocked = false
        inventory.SetInventoryOpenable(true)
    end
end

local function exitTrunk()
    local playerPed = CPlayer().Ped
    local vehicle = inVehicleTrunk

    m:EmitServer('exitTrunk')
    SetEntityCollision(playerPed, true, true)

    waitTrunkDoorOpen(vehicle)

    local ejected = false

    if inVehicleTrunkPlace and DoesEntityExist(vehicle) then
        local exitAnim = resolveTrunkAnim(inVehicleTrunkPlace, 'exit')

        SetEntityVisible(playerPed, true, false)
        local exitTiming = playTrunkAnim(playerPed, exitAnim)
        local ejectFrom = exitTiming.duration - TRUNK_EXIT_EJECT_LEAD

        ejected = waitTrunkAnim(playerPed, exitAnim, exitTiming, function(elapsed)
            return elapsed >= ejectFrom and DoesEntityExist(vehicle) and isVehicleMoving(vehicle)
        end)
    else
        Wait(750)
    end

    if ejected then
        ejectPedFromMovingTrunk(vehicle)
    else
        placePedOutOfTrunk(vehicle)
    end

    Wait(250)

    releaseTrunk()
    GAME.Notification(i18n("vehicle_trunk_exited"))

    if forcedExitPromise then
        local pendingExit = forcedExitPromise
        forcedExitPromise = nil
        pendingExit:resolve(true)
    end
end

m:OnNet('trunkTransitBegin', function(transitId, destination)
    local playerPed = CPlayer().Ped

    if inVehicleTrunk then
        SEED.DoScreenFadeOut(TRUNK_TRANSIT_FADE)
        Wait(TRUNK_TRANSIT_FADE)
    end

    DetachEntity(playerPed, true, true)
    SetEntityCoords(playerPed, destination.x, destination.y, destination.z, false, false, false, false)
    FreezeEntityPosition(playerPed, true)

    if inVehicleTrunk then
        trunkTransit = { id = transitId, deadline = GetGameTimer() + TRUNK_TRANSIT_TIMEOUT }
    end

    m:EmitServer('trunkTransitReady')

    if inVehicleTrunk then
        return
    end

    Wait(TRUNK_TRANSIT_FREE_FREEZE)
    FreezeEntityPosition(playerPed, false)
end)

function m.ReportTrunkTransitArrival()
    m:EmitServer('trunkTransitArrived')
end

m:OnNet('trunkTransitEnd', function(transitId, arrived)
    if not trunkTransit or trunkTransit.id ~= transitId then
        return
    end

    trunkTransit.ended = true
    trunkTransit.arrived = arrived == true
    trunkTransit.endedAt = GetGameTimer()
end)

function m.ExitVehicleTrunk()
    if not inVehicleTrunk then
        return false
    end

    forcedExitPromise = forcedExitPromise or promise.new()
    Citizen.Await(forcedExitPromise)

    return true
end

local function updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)
    local trunkBoneIndex = GetEntityBoneIndexByName(vehicle, 'boot')
    local trunkBoneCoords = GetWorldPositionOfEntityBone(vehicle, trunkBoneIndex)

    local camCoords = trunkBoneCoords + trunkCameraOffset
    SetCamCoord(trunkCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(trunkCamera, trunkBoneCoords.x, trunkBoneCoords.y, trunkBoneCoords.z)
end

function m.EnterVehicleTrunk(vehicle, isForced, isRestored)
    if inVehicleTrunk then
        return false
    end

    target.Pause('vehicle')
    local vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)
    local entered = promise.new()

    m:TriggerServerCallback('enterInTrunk', function(err, placeIndex)
        if err then
            if err == 0x2 or err == 0x3 then
                GAME.Notification(i18n("vehicle_trunk_enter_denied"))
            end

            target.Resume('vehicle')
            entered:resolve(false)
            return
        end

        local player = CPlayer()
        local playerPed = player.Ped
        local progressBar

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        if isForced then
            isInventoryLocked = true
            inventory.SetInventoryOpenable(false)
        end

        local place = m.GetTrunkPlace(GetEntityModel(vehicle), placeIndex or 1)
        local entryAnim = resolveTrunkAnim(place, 'entry')

        if not isRestored then
            waitTrunkDoorOpen(vehicle)
        end

        if not DoesEntityExist(vehicle) or IsVehicleDoorDamaged(vehicle, 5) then
            releaseTrunk()
            GAME.Notification(i18n("vehicle_trunk_enter_denied"))
            entered:resolve(false)
            return
        end

        attachPedToTrunkPlace(playerPed, vehicle, place)

        local entryTiming = playTrunkAnim(playerPed, entryAnim, isRestored)
        local entryCoords = GetEntityCoords(vehicle)
        local maxDrift = CFG.TrunkEntryMaxDrift or 1.0
        local vehicleMoved = false

        inVehicleTrunkPlace = place

        if not isRestored then
            progressBar = SEED.Classes.ProgressBar(i18n("vehicle_trunk_entering"), entryTiming.duration)

            vehicleMoved = waitTrunkAnim(playerPed, entryAnim, entryTiming, function()
                return not DoesEntityExist(vehicle) or #(GetEntityCoords(vehicle) - entryCoords) > maxDrift
            end)

            if progressBar then
                progressBar:Cancel()
            end
        end

        if vehicleMoved then
            SetEntityCollision(playerPed, true, true)

            if DoesEntityExist(vehicle) and isVehicleMoving(vehicle) then
                ejectPedFromMovingTrunk(vehicle)
            else
                placePedOutOfTrunk(vehicle)
            end

            releaseTrunk()
            GAME.Notification(i18n("vehicle_trunk_vehicle_moved"))
            entered:resolve(false)
            return
        end

        SetEntityCollision(playerPed, false, false)

        local trunkCamera = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        local trunkCameraOffset = vec3(0.0, -3.0, 1.0)

        AttachCamToEntity(trunkCamera, vehicle, trunkCameraOffset.x, trunkCameraOffset.y, trunkCameraOffset.z, true)
        updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)

        inVehicleTrunk = vehicle
        inVehicleTrunkNetId = vehicleNetId
        m:EmitServer('enteredTrunk')

        if not isRestored then
            GAME.Notification(i18n("vehicle_trunk_entered"))
        end

        local exitInstructional
        if not isForced then
            exitInstructional = rageMenu.InstructionalButton.New()
            exitInstructional:Add(i18n("vehicle_trunk_exit"), 'context_primary')
            exitInstructional:Refresh()
            exitInstructional:Visible(true)
        end

        local leaveControl <const> = GAME.GetControl('context_primary')

        local nextHoldOpenRequestAt = 0
        local vehicleLostAt = nil

        m:Thread(function()
            while inVehicleTrunk do
                Wait(0)

                local leavePressed <const> = leaveControl:JustPressed()

                if exitInstructional then
                    exitInstructional:Draw()
                end

                if trunkTransit then
                    local transit = trunkTransit
                    local transitVehicle = nil

                    if transit.ended and transit.arrived then
                        transitVehicle = DoesEntityExist(vehicle) and vehicle or resolveTrunkVehicle(inVehicleTrunkNetId)
                    end

                    if transitVehicle then
                        trunkTransit = nil
                        FreezeEntityPosition(playerPed, false)

                        vehicle = transitVehicle
                        inVehicleTrunk = transitVehicle
                        vehicleLostAt = nil

                        attachPedToTrunkPlace(playerPed, vehicle, place)
                        AttachCamToEntity(trunkCamera, vehicle, trunkCameraOffset.x, trunkCameraOffset.y, trunkCameraOffset.z, true)
                    else
                        local now = GetGameTimer()
                        local isResolveExpired = transit.ended and now - transit.endedAt > TRUNK_TRANSIT_RESOLVE_TIMEOUT
                        local isGivenUp = transit.ended and not transit.arrived

                        if isResolveExpired or isGivenUp or now >= transit.deadline then
                            trunkTransit = nil
                            FreezeEntityPosition(playerPed, false)
                            vehicleLostAt = now - TRUNK_VEHICLE_LOST_GRACE - 1
                        end
                    end

                    if trunkTransit then
                        goto continue
                    end
                end

                if not DoesEntityExist(vehicle) then
                    local foundVehicle = resolveTrunkVehicle(inVehicleTrunkNetId)

                    if foundVehicle then
                        vehicle = foundVehicle
                        inVehicleTrunk = foundVehicle
                        vehicleLostAt = nil

                        attachPedToTrunkPlace(playerPed, vehicle, place)
                        AttachCamToEntity(trunkCamera, vehicle, trunkCameraOffset.x, trunkCameraOffset.y, trunkCameraOffset.z, true)
                    else
                        vehicleLostAt = vehicleLostAt or GetGameTimer()
                    end
                end

                local isVehicleLost = vehicleLostAt ~= nil and GetGameTimer() - vehicleLostAt > TRUNK_VEHICLE_LOST_GRACE

                if vehicleLostAt ~= nil and not isVehicleLost and not (forcedExitPromise or player.Dead) then
                    goto continue
                end

                local wantsToLeave = not isForced and leavePressed
                if isVehicleLost or forcedExitPromise or wantsToLeave or player.Dead then
                    if exitInstructional then
                        exitInstructional:Destroy()
                    end
                    GAME.DestroyCam(trunkCamera)
                    RenderScriptCams(false, false, 0, true, false)
                    exitTrunk()
                    break
                end

                if not IsEntityAttachedToEntity(playerPed, vehicle) then
                    attachPedToTrunkPlace(playerPed, vehicle, place)
                end

                local doorRatio = GetVehicleDoorAngleRatio(vehicle, 5)

                if place.keepTrunkOpen and doorRatio < TRUNK_HELD_OPEN_DOOR_RATIO and GetGameTimer() >= nextHoldOpenRequestAt then
                    nextHoldOpenRequestAt = GetGameTimer() + TRUNK_HOLD_OPEN_REQUEST_INTERVAL
                    m:EmitServer('holdTrunkOpen')
                end

                if place.hideWhenClosed and not place.keepTrunkOpen and doorRatio < m.TRUNK_HIDE_DOOR_RATIO then
                    if GetRenderingCam() ~= trunkCamera then
                        SetCamActive(trunkCamera, true)
                        RenderScriptCams(true, false, 0, true, false)
                    end

                    updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)
                    DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 125)
                    SetEntityVisible(playerPed, false, false)
                else
                    if GetRenderingCam() == trunkCamera then
                        SetCamActive(trunkCamera, false)
                        RenderScriptCams(false, false, 0, true, false)
                    end

                    if not IsEntityPlayingAnim(playerPed, entryAnim.dict, entryAnim.name, 3) then
                        playTrunkAnim(playerPed, entryAnim, true)
                    end

                    SetEntityVisible(playerPed, true, false)
                end

                ::continue::
            end
        end)

        entered:resolve(true)
    end, vehicleNetId, isForced == true)

    return Citizen.Await(entered)
end

function m.GetVehicleTrunkCoords(vehicle)
    local trunkBoneIndex = GetEntityBoneIndexByName(vehicle, 'boot')
    if trunkBoneIndex ~= -1 then
        return GetWorldPositionOfEntityBone(vehicle, trunkBoneIndex)
    end

    local modelRear = GetModelDimensions(GetEntityModel(vehicle))
    return GetOffsetFromEntityInWorldCoords(vehicle, 0.0, modelRear.y, 0.0)
end

function m.CanEnterVehicleTrunk(vehicle)
    if not m.IsTrunkUsable(GetEntityModel(vehicle)) then
        return false, i18n("vehicle_trunk_not_usable")
    end

    local vehicleHaveTrunk = GetIsDoorValid(vehicle, 5 )
    if not vehicleHaveTrunk then
        return false, i18n("vehicle_no_trunk")
    end

    if IsVehicleDoorDamaged(vehicle, 5 ) then
        return false, i18n("vehicle_trunk_too_damaged")
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        return false, i18n("vehicle_trunk_locked")
    end

    local lockStatus = GetVehicleDoorLockStatus(vehicle)
    if lockStatus ~= 0 and lockStatus ~= 1 and lockStatus ~= 5 then
        return false, i18n("vehicle_trunk_locked")
    end

    return true
end

local function enterIntoVehicleTrunk(vehicle)
    if not m.IsNearVehicleTrunk(vehicle, 1.5) then
        return
    end

    local canEnterTrunk, reason = m.CanEnterVehicleTrunk(vehicle)
    if not canEnterTrunk then
        GAME.Notification(reason)
        return
    end

    local playerPed = CPlayer().Ped
    if GAME.IsClosestPlayerPedAttachedToPed(playerPed) or GAME.IsPedAttachedToAnyPlayerPed(playerPed) then
        GAME.Notification(i18n("vehicle_trunk_enter_attached"))
        return
    end

    m.EnterVehicleTrunk(vehicle)
end

target.Vehicle({ bones = 'boot', distance = 2.5 })
    :AddOption(ENTER_TRUNK_TARGET_LABEL, 'truck')
    :ShowWhen(function(ctx)
        local entity = ctx.entity

        return CPlayer().OnFoot
            and not inVehicleTrunk
            and m.IsTrunkUsable(GetEntityModel(entity))
    end)
    :UnlockWhen(function(ctx)
        return m.IsNearVehicleTrunk(ctx.entity, 1.5), i18n("vehicle_trunk_too_far")
    end)
    :on('select', function(ctx)
        enterIntoVehicleTrunk(ctx.entity)
    end)
