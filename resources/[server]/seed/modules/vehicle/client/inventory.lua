--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local inventory = Modules.Get('inventory')

local items = Modules.Get('items')

local targetMod = Modules.Get('target')

local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local TRUNK_ACCESS <const> = CFG.TrunkAccess

local TRUNK_LABEL <const> = i18n("vehicle_trunk_access")

local TRUNK_BONE <const> = 'boot'

local TRUNK_PROMPT_DISTANCE <const> = 1.5
local TRUNK_HINT_DISTANCE <const> = 3.5

local TRUNK_SCAN_RANGE <const> = 8.0
local TRUNK_SCAN_MS <const> = 500

local ANIM_START_GRACE_MS <const> = 150

local IN_TRUNK_DICT <const> = 'amb@prop_human_bum_bin@base'
local IN_TRUNK_ANIM <const> = 'base'

local function startTrunkClip(clip)
    local dict, anim = clip.dict, clip.anim
    local playerPed <const> = CPlayer().Ped
    local freeAnimDict <const> = GAME.RequestAnimDict(dict)
    local duration <const> = GetAnimDuration(dict, anim)

    TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, 48)
    freeAnimDict()

    local askedAt <const> = GetGameTimer()

    while GetGameTimer() - askedAt <= ANIM_START_GRACE_MS do
        if IsEntityPlayingAnim(playerPed, dict, anim, 3) then
            if clip.startAt then
                SetEntityAnimCurrentTime(playerPed, dict, anim, clip.startAt)
            end

            SetEntityAnimSpeed(playerPed, dict, anim, clip.speed or 1.0)

            if not clip.startAt or GetEntityAnimCurrentTime(playerPed, dict, anim) >= clip.startAt - 0.02 then
                break
            end
        end

        Wait(0)
    end

    return duration
end

local function trunkClipMs(clip, duration, at)
    return math.max(0.0, (at - (clip.startAt or 0.0)) * duration / (clip.speed or 1.0) * 1000.0)
end

local function playTrunkInAnim()
    local freeAnimDict = GAME.RequestAnimDict(IN_TRUNK_DICT)

    TaskPlayAnim(CPlayer().Ped, IN_TRUNK_DICT, IN_TRUNK_ANIM, 8.0, -8.0, -1, 1)
    freeAnimDict()
end

local OPEN_CLIP <const> = { dict = 'rcmnigel3_trunk', anim = 'out_trunk_trevor', stopAt = TRUNK_ACCESS.OpenAnimStopAt }

local gesture = nil

local function beginGesture()
    if gesture then
        gesture.cancelled = true

        if not gesture.done then
            ClearPedTasks(CPlayer().Ped)
        end
    end

    gesture = { cancelled = false, done = false }

    return gesture
end

local function dropGesture()
    if gesture then
        gesture.cancelled = true
    end

    local playerPed <const> = CPlayer().Ped
    StopAnimTask(playerPed, OPEN_CLIP.dict, OPEN_CLIP.anim, 1.0)
    StopAnimTask(playerPed, IN_TRUNK_DICT, IN_TRUNK_ANIM, 1.0)
end

local function turnPlayerToward(point, current)
    local playerPed <const> = CPlayer().Ped
    local coords <const> = GetEntityCoords(playerPed)
    local from <const> = GetEntityHeading(playerPed)
    local to <const> = GetHeadingFromVector_2d(point.x - coords.x, point.y - coords.y)
    local startedAt <const> = GetGameTimer()

    repeat
        local progress <const> = (GetGameTimer() - startedAt) / TRUNK_ACCESS.TurnDuration

        SetEntityHeading(playerPed, Utils.Math.LerpAngle(from, to, Utils.Math.SmoothStep(progress)))
        Wait(0)
    until progress >= 1.0 or current.cancelled
end

local function hasBootlessTrunk(model)
    return m.HasNonPhysicalTrunk(model)
        or IsThisModelABoat(model)
        or IsThisModelAHeli(model)
        or IsThisModelAPlane(model)
        or IsThisModelATrain(model)
end

local function trunkAnchor(vehicle)
    local model <const> = GetEntityModel(vehicle)
    local trunkPoint <const> = m.GetTrunkPoint(model)

    if trunkPoint then
        return nil, trunkPoint
    end

    local trunkBone <const> = GetEntityBoneIndexByName(vehicle, TRUNK_BONE)

    if trunkBone ~= -1 then
        return trunkBone
    end

    if hasBootlessTrunk(model) then
        local min <const> = GetModelDimensions(model)

        return nil, vector3(0.0, min.y, 0.0)
    end
end

local function trunkCoords(vehicle)
    local trunkBone <const>, offset <const> = trunkAnchor(vehicle)

    if trunkBone then
        return GetWorldPositionOfEntityBone(vehicle, trunkBone)
    end

    return offset and GetOffsetFromEntityInWorldCoords(vehicle, offset.x, offset.y, offset.z)
end

local function playTrunkOpenAnim(vehicle)
    local current <const> = beginGesture()
    local boot <const> = trunkCoords(vehicle)

    m:ThreadNow(function()
        turnPlayerToward(boot, current)
    end)

    local duration <const> = startTrunkClip(OPEN_CLIP)

    Wait(trunkClipMs(OPEN_CLIP, duration, OPEN_CLIP.stopAt))

    if not current.cancelled then
        StopAnimTask(CPlayer().Ped, OPEN_CLIP.dict, OPEN_CLIP.anim, 1.0)
        playTrunkInAnim()
    end

    current.done = true
end

local CLOSE_CLIP <const> = {
    dict = 'rcmepsilonism8',
    anim = 'bag_handler_close_trunk_walk_left',
    startAt = TRUNK_ACCESS.CloseAnimStartAt,
    stopAt = TRUNK_ACCESS.CloseAnimStopAt,
    speed = TRUNK_ACCESS.CloseAnimSpeed,
    callAt = TRUNK_ACCESS.CloseDoorAt
}

local function playTrunkCloseAnim(shutBoot)
    local current <const> = beginGesture()

    ClearPedTasks(CPlayer().Ped)

    local duration <const> = startTrunkClip(CLOSE_CLIP)

    SEED.SetTimeout(math.max(0.0, trunkClipMs(CLOSE_CLIP, duration, CLOSE_CLIP.callAt) - TRUNK_ACCESS.CloseDoorLead), function()
        if not current.cancelled then
            shutBoot()
        end
    end)

    Wait(trunkClipMs(CLOSE_CLIP, duration, CLOSE_CLIP.stopAt))

    if not current.cancelled then
        StopAnimTask(CPlayer().Ped, CLOSE_CLIP.dict, CLOSE_CLIP.anim, 1.0)
    end

    current.done = true
end

local function isPlayerCuffed()
    return items ~= nil and items.IsPlayerCuffed()
end

function m.OpenVehicleInventory(containerType, vehicle, open, requireKey, refused)
    if not vehicle or not DoesEntityExist(vehicle) then
        return false
    end

    local vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)

    m:TriggerServerCallback('subscribeToVehicleInv', function(err, inventoryId)
        if err or not inventoryId then
            if refused then
                refused(err)
            elseif type(err) == 'string' then
                GAME.Notification(err)
            end

            return
        end

        local target = {
            id = inventoryId,
            containerType = containerType,
            name = containerType == 'glovebox'
                and i18n("vehicle_inventory_glovebox", GetVehicleNumberPlateText(vehicle))
                or i18n("vehicle_inventory_trunk", GetVehicleNumberPlateText(vehicle)),
            hooks = {
                ['addTargetItem'] = function(data, cb)
                    m:EmitServer('putVehicleItem', vehicleNetId, data.name, data.amount, data.uniqueId, containerType, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['removeTargetItem'] = function(data, cb)
                    m:EmitServer('getVehicleItem', vehicleNetId, data.name, data.amount, data.uniqueId, containerType, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['closed'] = function()
                    local function unsubscribe()
                        m:EmitServer('unsubscribeToVehicleInv', vehicleNetId, containerType)
                    end

                    if containerType ~= 'trunk' then
                        unsubscribe()
                    elseif isPlayerCuffed() then
                        dropGesture()
                        unsubscribe()
                    else
                        m:ThreadNow(function()
                            playTrunkCloseAnim(unsubscribe)
                        end)
                    end
                end
            }
        }

        if containerType == 'glovebox' then
            target.maxWeight = 0.0
            target.items = {}
        end

        if containerType == 'trunk' then
            target.hooks['dropTargetItem'] = function(data, cb)
                m:EmitServer('dropVehicleItem', vehicleNetId, data.name, data.amount, data.uniqueId, data.fromSlot)
                cb()
            end

            target.hooks['pickupToTarget'] = function(data, cb)
                m:EmitServer('putVehicleLoot', vehicleNetId, data.lootId, data.toSlot)
                cb()
            end
        end

        open(target)
    end, vehicleNetId, GetVehicleClass(vehicle), containerType, requireKey)
    return true
end

local function isBoat(vehicle)
    local model <const> = GetEntityModel(vehicle)

    return IsThisModelABoat(model) or IsThisModelAJetski(model)
end

local function isFlatTrunk(vehicle)
    return isBoat(vehicle) and not m.GetTrunkPoint(GetEntityModel(vehicle))
end

function m.IsNearVehicleTrunk(vehicle, maxDistance)
    local coords <const> = trunkCoords(vehicle)

    if not coords then
        return false
    end

    local fromPlayer <const> = CPlayer().Coords - coords

    return (isFlatTrunk(vehicle) and #fromPlayer.xy or #fromPlayer) <= maxDistance
end

function m.DoesVehicleHaveTrunk(vehicle)
    local model <const> = GetEntityModel(vehicle)

    return GetIsDoorValid(vehicle, 5 ) or m.GetTrunkPoint(model) ~= nil or hasBootlessTrunk(model)
end

function m.OpenTrunkInventory(vehicle, requireKey)
    if not m.IsNearVehicleTrunk(vehicle, 1.5) then return end

    if rageE.RandomPopulation[GetEntityPopulationType(vehicle)] then
        GAME.Notification(i18n("vehicle_no_trunk"))
        return
    end

    if not m.DoesVehicleHaveTrunk(vehicle) then
        GAME.Notification(i18n("vehicle_no_trunk"))
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification(i18n("vehicle_trunk_locked"))
        return
    end

    local lockStatus = GetVehicleDoorLockStatus(vehicle)
    if lockStatus ~= 0 and lockStatus ~= 1 and lockStatus ~= 5 then
        GAME.Notification(i18n("vehicle_trunk_locked"))
        return
    end

    m.OpenVehicleInventory('trunk', vehicle, function(target)
        m:ThreadNow(function()
            playTrunkOpenAnim(vehicle)
        end)
        inventory.OpenInventory({ target = target, hooks = target.hooks })
    end, requireKey)
end

local trunkTargets = {}

local function trunkScanRange(vehicle)
    local trunkPoint <const> = m.GetTrunkPoint(GetEntityModel(vehicle))

    return trunkPoint and TRUNK_SCAN_RANGE + #trunkPoint or TRUNK_SCAN_RANGE
end

m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'VehicleTrunkPoints') then
        return
    end

    for vehicle, trunkTarget in pairs(trunkTargets) do
        trunkTarget:Destroy()
        trunkTargets[vehicle] = nil
    end
end)

local function makeTrunkTarget(vehicle)
    local trunkBone <const>, offset <const> = trunkAnchor(vehicle)

    if not trunkBone and not offset then return end

    local trunkTarget = targetMod.Entity(vehicle, {
        mode = 'prompt',
        distance = TRUNK_PROMPT_DISTANCE,
        hintDistance = TRUNK_HINT_DISTANCE,
        promptBone = trunkBone and TRUNK_BONE,
        promptOffset = offset,
        promptFlat = isFlatTrunk(vehicle)
    })

    trunkTarget:AddOption(TRUNK_LABEL, 'vault')
        :ShowWhen(function(ctx)
            local entity = ctx.entity
            local state = Entity(entity).state

            return CPlayer().OnFoot and not isPlayerCuffed() and (state.identifier or state.tempTrunk) and not state.pushedBy and m.DoesVehicleHaveTrunk(entity) and not m.IsFlipped(entity)
        end)
        :on('select', function(ctx)
            m.OpenTrunkInventory(ctx.entity)
        end)

    return trunkTarget
end

local function scanTrunks()
    local playerCoords <const> = CPlayer().Coords
    local maxRange <const> = TRUNK_SCAN_RANGE + m.GetTrunkPointsReach()
    local vehicles <const> = m.GetStreamedVehicles()

    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        if not trunkTargets[vehicle] and DoesEntityExist(vehicle) then
            local dist <const> = #(playerCoords - GetEntityCoords(vehicle))
            if dist < maxRange and dist < trunkScanRange(vehicle) and NetworkGetEntityIsNetworked(vehicle) and not rageE.RandomPopulation[GetEntityPopulationType(vehicle)] then
                trunkTargets[vehicle] = makeTrunkTarget(vehicle)
            end
        end
    end

    for vehicle, trunkTarget in pairs(trunkTargets) do
        if not DoesEntityExist(vehicle) or #(playerCoords - GetEntityCoords(vehicle)) > trunkScanRange(vehicle) + 2.0 then
            trunkTarget:Destroy()
            trunkTargets[vehicle] = nil
        end
    end
end

SEED.On('handcuffs:cuffed', function()
    if inventory.IsUiVisible() and inventory.currentInventoryData?.target?.containerType == 'trunk' then
        inventory.CloseInventory()
    end
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            scanTrunks()
            Wait(TRUNK_SCAN_MS)
        end
    end)
end)

m:OnStop(function()
    for _, trunkTarget in pairs(trunkTargets) do
        trunkTarget:Destroy()
    end
end)

if DEV then
    local FULL_CLOSE_CLIP <const> = { dict = CLOSE_CLIP.dict, anim = CLOSE_CLIP.anim, stopAt = 1.0 }
    local CLIPS <const> = {
        close = CLOSE_CLIP,
        full = FULL_CLOSE_CLIP,
        open = { dict = 'rcmnigel3_trunk', anim = 'out_trunk_trevor', stopAt = 1.0 }
    }

    local SKEL_L_HAND <const> = 18905
    local SKEL_R_HAND <const> = 57005

    RegisterCommand('trunkclip', function(_, args)
        local mode <const> = args[1] or 'close'
        local clip <const> = CLIPS[mode]
        local vehicle <const> = GAME.GetClosestVehicle(CPlayer().Coords)
        local bone <const> = vehicle ~= -1 and GetEntityBoneIndexByName(vehicle, TRUNK_BONE) or -1

        if not clip or bone == -1 then
            print('trunkclip: /trunkclip close|full|open, next to a vehicle that has a boot')
            return
        end

        m:Thread(function()
            local ped <const> = CPlayer().Ped
            local freeAnimDict <const> = GAME.RequestAnimDict(clip.dict)
            local duration <const> = GetAnimDuration(clip.dict, clip.anim)

            ClearPedTasks(ped)
            TaskPlayAnim(ped, clip.dict, clip.anim, 8.0, -8.0, -1, 48)
            freeAnimDict()

            print(('trunkclip %s: %s / %s lasts %.2f s, from %.2f at x%.1f, the player is %.2f m from the boot'):format(
                mode, clip.dict, clip.anim, duration, clip.startAt or 0.0, clip.speed or 1.0, #(CPlayer().Coords - GetWorldPositionOfEntityBone(vehicle, bone))
            ))

            local askedAt <const> = GetGameTimer()
            local startedAt, nextLog = nil, 0
            local closest, closestPhase = nil, nil

            while true do
                if IsEntityPlayingAnim(ped, clip.dict, clip.anim, 3) then
                    if not startedAt then
                        startedAt = GetGameTimer()

                        if clip.startAt then
                            SetEntityAnimCurrentTime(ped, clip.dict, clip.anim, clip.startAt)
                        end

                        SetEntityAnimSpeed(ped, clip.dict, clip.anim, clip.speed or 1.0)
                    end

                    local phase <const> = GetEntityAnimCurrentTime(ped, clip.dict, clip.anim)
                    local elapsed <const> = GetGameTimer() - startedAt

                    if elapsed >= nextLog then
                        nextLog = nextLog + 100

                        local boot <const> = GetWorldPositionOfEntityBone(vehicle, bone)
                        local left <const> = #(GetPedBoneCoords(ped, SKEL_L_HAND, 0.0, 0.0, 0.0) - boot)
                        local right <const> = #(GetPedBoneCoords(ped, SKEL_R_HAND, 0.0, 0.0, 0.0) - boot)

                        print(('  t=%4d ms  phase=%.3f  left hand %.2f m  right hand %.2f m'):format(elapsed, phase, left, right))

                        if not closest or math.min(left, right) < closest then
                            closest, closestPhase = math.min(left, right), phase
                        end
                    end

                    if phase >= clip.stopAt then
                        break
                    end
                elseif startedAt or GetGameTimer() - askedAt > ANIM_START_GRACE_MS then
                    break
                end

                Wait(0)
            end

            StopAnimTask(ped, clip.dict, clip.anim, 1.0)

            if closest then
                print(('trunkclip %s: a hand was the closest to the boot (%.2f m) at phase %.3f -> CloseDoorAt = %.2f'):format(mode, closest, closestPhase, closestPhase))
            end
        end)
    end, false)
end
