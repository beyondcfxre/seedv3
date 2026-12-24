--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')
local CFG = m:CFG()

local adminMod = Modules.Get('admin')

local keypadMod = Modules.Get('keypad')

local KEYPAD_INTERACTION_DISTANCE <const> = 1.2

local DOOR_OPENED_RATIO <const> = 0.1
local DOOR_CLOSED_RATIO <const> = 0.02
local DOORS_TICK_INTERVAL <const> = 250

local DOOR_INTERACTION_COOLDOWN <const> = 1500
local KEYPAD_RELEASE_DELAY <const> = 600

local doorTurnEndsAt = 0
local keypadGeneration = 0

local pendingDoorRemovals = {}
local removingDoors = {}
local doorRemovalScheduled = false

adminMod.staffDoorsEnabled = false

local activeDoors = {}
local activeDoorsLen = 0

m.FallenLeaves = {}

local doorsThreadRunning = false

function m.GetDoorObject(doorObject)
    local object = doorObject.handle

    if not object or not DoesEntityExist(object) then
        local coords = doorObject[2]
        object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.0, doorObject[1], false, false, false)
        if object == 0 or m.FallenLeaves[object] then object = nil end

        doorObject.handle = object
    end

    return object
end

local function getDoorTypeInfo(door)
    return CFG.DoorTypesInfo[door.type] or CFG.DoorTypesInfo[m.DoorTypes.DOOR]
end

function m.PrepareDoor(door)
    if not door.actionCoords then
        local actionCoords = nil

        if door.secondaryObject then
            actionCoords = Utils.Math.CenterOfVectors({ door.object[2], door.secondaryObject[2] })
        else
            actionCoords = door.object[2]
        end

        if door.actionOffset then
            actionCoords += door.actionOffset
        end

        door.actionCoords = actionCoords
    end

    local interactionCoords = nil

    if door.keypadPosition then
        interactionCoords = door.keypadPosition.coords
        door.interactionDistance = KEYPAD_INTERACTION_DISTANCE
    else
        interactionCoords = door.actionCoords
        door.interactionDistance = getDoorTypeInfo(door).distance
    end

    door.iconAnchored = false
    door.ownInteraction = door.keypadPosition ~= nil

    door.interactionCoords = interactionCoords
    door.hintDistance = math.max(door.interactionDistance, math.min(door.interactionDistance * 2.0, CFG.MaxDoorPromptDistance))

    door.activationDistance = math.max(CFG.DoorActivationDistance, door.hintDistance + 5.0)
    door.deactivationDistance = door.activationDistance + 5.0
end

local function canInteractWithDoor(door)
    return door.canUse or adminMod.staffDoorsEnabled
end

local function isDoorPromptEnabled(door)
    if keypadMod and keypadMod.IsOpen() then
        return false
    end

    if m.IsBreaching() then
        return false
    end

    if door.broken then
        return adminMod.staffDoorsEnabled == true
    end

    return canInteractWithDoor(door)
end

function m.FaceDoor(door)
    local player = CPlayer()
    if player.InVehicle then
        return
    end

    local ped = player.Ped
    if IsPedRunning(ped) or IsPedSprinting(ped) then
        return
    end

    local fromHeading = GetEntityHeading(ped)
    local toHeading = Utils.Math.GetHeadingForCoords(player.Coords, door.interactionCoords)
    local startedAt = GetGameTimer()

    doorTurnEndsAt = startedAt + m.DoorTurnDuration

    m:Thread(function()
        local progress = 0.0

        while progress < 1.0 do
            progress = math.min((GetGameTimer() - startedAt) / m.DoorTurnDuration, 1.0)
            SetEntityHeading(ped, Utils.Math.LerpAngle(fromHeading, toHeading, progress))
            Wait(0)
        end
    end)
end

function m.PlayGestureClip(ped, dict, clip, duration, looping)
    if not DoesAnimDictExist(dict) then
        return
    end

    local flags = rageE.AF.UPPERBODY | rageE.AF.SECONDARY

    if looping then
        flags = flags | rageE.AF.LOOPING
    end

    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(ped, dict, clip, 8.0, 8.0, duration or -1, flags, 0.0, false, false, false)
    freeAnimDict()
end

function m.StartKeypadGesture()
    local gesture = m.DoorGestures.keypad
    local player = CPlayer()

    if player.InVehicle then
        return function() end
    end

    local ped = player.Ped
    keypadGeneration = keypadGeneration + 1
    local generation = keypadGeneration

    m.PlayGestureClip(ped, gesture.dict, gesture.enterClip, gesture.enterDuration, false)

    m:Thread(function()
        Wait(gesture.enterDuration)

        if keypadGeneration == generation then
            m.PlayGestureClip(ped, gesture.dict, gesture.idleClip, -1, true)
        end
    end)

    return function(hold)
        m:Thread(function()
            if hold then
                Wait(KEYPAD_RELEASE_DELAY)
            end

            if keypadGeneration ~= generation then
                return
            end

            keypadGeneration = keypadGeneration + 1
            m.PlayGestureClip(ped, gesture.dict, gesture.exitClip, gesture.exitDuration, false)
        end)
    end
end

local function doorPromptText(door)
    if door.broken then
        return i18n('doors_repair')
    end

    return door.locked and i18n("unlock") or i18n("lock")
end

m.DoorPromptText = doorPromptText

local function getDoorOpenRatio(door)
    local openRatio = math.abs(DoorSystemGetOpenRatio(door.object.doorHash))

    if door.secondaryObject and door.secondaryObject.doorHash then
        local secondaryOpenRatio = math.abs(DoorSystemGetOpenRatio(door.secondaryObject.doorHash))

        if secondaryOpenRatio > openRatio then
            openRatio = secondaryOpenRatio
        end
    end

    return openRatio
end

local function reportAutoLock(door)
    if not door.autoLockPending then
        return
    end

    door.autoLockPending = nil
    m:EmitServer('autoLockDoor', door.groupIdx, door.doorIdx)
end

local function tickAutoLockDoors()
    for i = 1, activeDoorsLen do
        local door = activeDoors[i]

        if door.autoLock and not door.broken and door.object.doorHash and canInteractWithDoor(door) then
            if door.locked then
                door.autoLockPending = nil
            else
                local openRatio = getDoorOpenRatio(door)

                if openRatio >= DOOR_OPENED_RATIO then
                    door.autoLockPending = true
                elseif door.autoLockPending and openRatio <= DOOR_CLOSED_RATIO then
                    reportAutoLock(door)
                end
            end
        end
    end
end

local function deactivateFarDoors()
    local playerCoords = CPlayer().Coords

    for i = activeDoorsLen, 1, -1 do
        local door = activeDoors[i]

        if #(playerCoords - door.actionCoords) >= door.deactivationDistance then
            reportAutoLock(door)
            m.DeactivateDoor(door)
        end
    end
end

local function getDoorObjectCentre(doorObject)
    local entity = m.GetDoorObject(doorObject)
    if not entity then
        return nil
    end

    local minDim, maxDim = GetModelDimensions(doorObject[1])
    local centre = (minDim + maxDim) * 0.5
    local rotated = GetOffsetFromEntityInWorldCoords(entity, centre.x, centre.y, centre.z) - GetEntityCoords(entity)

    return doorObject[2] + rotated
end

local function centerDoorAnchors(door)
    if door.iconAnchored or door.keypadPosition or door.broken then
        return
    end

    if door.object.doorHash and getDoorOpenRatio(door) > DOOR_CLOSED_RATIO then
        return
    end

    local centre = getDoorObjectCentre(door.object)
    if not centre then
        return
    end

    if door.secondaryObject then
        local secondaryCentre = getDoorObjectCentre(door.secondaryObject)
        if not secondaryCentre then
            return
        end

        centre = (centre + secondaryCentre) * 0.5
    end

    door.interactionCoords = centre
    door.ownInteraction = true
    door.iconAnchored = true

    if door.prompt then
        door.prompt.entity = m.GetDoorObject(door.object)
        door.prompt.offset = GetOffsetFromEntityGivenWorldCoords(door.prompt.entity, centre.x, centre.y, centre.z)
    end
end

local function anchorPendingDoors()
    for i = 1, activeDoorsLen do
        centerDoorAnchors(activeDoors[i])
    end
end

local function startDoorsThread()
    if doorsThreadRunning then
        return
    end

    doorsThreadRunning = true

    m:Thread(function()
        while activeDoorsLen > 0 do
            deactivateFarDoors()
            tickAutoLockDoors()
            anchorPendingDoors()

            Wait(DOORS_TICK_INTERVAL)
        end

        doorsThreadRunning = false
    end)
end

function m.ActivateDoor(groupIdx, doorIdx)
    local doorsGroup = m.GetDoorsGroup(groupIdx)
    local door = doorsGroup and doorsGroup.doors[doorIdx]
    if not door then
        return
    end

    if door.targetActive then
        return
    end

    door.groupIdx = groupIdx
    door.doorIdx = doorIdx
    door.targetActive = true

    door.prompt = SEED.AddPrompt3D({
        text = doorPromptText(door),
        coords = (door.keypadPosition and door.interactionCoords) or (door.broken and door.brokenCentre) or nil,
        control = CFG.DoorInteractionControl,
        distance = door.interactionDistance,
        hintDistance = door.hintDistance,
        enabled = function()
            return isDoorPromptEnabled(door)
        end,
        onInteract = function()
            local gameTimer = GetGameTimer()

            if gameTimer < (door.interactionCooldownUntil or 0) then
                return
            end

            door.interactionCooldownUntil = gameTimer + DOOR_INTERACTION_COOLDOWN

            if door.broken then
                m:EmitServer('repairDoor', door.groupIdx, door.doorIdx)
                return
            end

            TriggerEvent(m:EventFormatter('setDoorState'), {
                door = ('%s:%u'):format(door.groupIdx, door.doorIdx),
                locked = not door.locked
            })
        end
    })

    centerDoorAnchors(door)

    activeDoorsLen = activeDoorsLen + 1
    activeDoors[activeDoorsLen] = door

    startDoorsThread()
end

function m.DeactivateDoor(door)
    if not door.targetActive then
        return
    end

    door.targetActive = false
    door.autoLockPending = nil
    door.iconAnchored = false
    door.prompt:Remove()
    door.prompt = nil

    for i = 1, activeDoorsLen do
        if activeDoors[i] == door then
            table.remove(activeDoors, i)
            activeDoorsLen = activeDoorsLen - 1
            break
        end
    end
end

function m.DeactivateAllDoors()
    for i = activeDoorsLen, 1, -1 do
        m.DeactivateDoor(activeDoors[i])
    end
end

function m.SetDoorState(doorHash, locked)
    if locked then
        DoorSystemSetOpenRatio(doorHash, 0.0, false, true)
    end

    DoorSystemSetDoorState(doorHash, locked and 1 or 0, false, true)
end

function m.SyncDoorState(groupIdx, doorIdx, state)
    IO.Debug('SyncDoorState', groupIdx, doorIdx, state)
    local doorsGroup = m.GetDoorsGroup(groupIdx)
    if not doorsGroup then
        return
    end

    local door = doorsGroup.doors[doorIdx]
    if not door then
        return
    end

    door.locked = state
    door.autoLockPending = nil

    if door.prompt then
        door.prompt:SetText(doorPromptText(door))
    end

    if m.DoorsEnabled then
        m.SetDoorState(door.object.doorHash, state)

        if door.secondaryObject then
            m.SetDoorState(door.secondaryObject.doorHash, state)
        end
    end
end

function m.GetDoorCentre(door)
    local centre = getDoorObjectCentre(door.object)
    if not centre then
        return nil
    end

    if door.secondaryObject then
        local secondaryCentre = getDoorObjectCentre(door.secondaryObject)
        if not secondaryCentre then
            return nil
        end

        centre = (centre + secondaryCentre) * 0.5
    end

    return centre
end

local function getDoorHash(door)
    return GetHashKey(('door_%i_%s'):format(door[1], Utils.CoordsToUniqueId(door[2].x, door[2].y, door[2].z)))
end

local function addDoorToSystem(door, doorHash)
    IO.Trace('Register door', doorHash)

    local coords = door[2]
    AddDoorToSystem(doorHash, door[1], coords.x, coords.y, coords.z, false, false, true)
end

local function flushDoorRemovals()
    doorRemovalScheduled = false

    for doorHash in pairs(removingDoors) do
        if not IsDoorRegisteredWithSystem(doorHash) then
            removingDoors[doorHash] = nil
        end
    end

    for doorHash in pairs(pendingDoorRemovals) do
        pendingDoorRemovals[doorHash] = nil

        if IsDoorRegisteredWithSystem(doorHash) then
            m.SetDoorState(doorHash, false)

            IO.Trace('Unregistered door', doorHash)
            RemoveDoorFromSystem(doorHash)
            removingDoors[doorHash] = GetGameTimer()
        end
    end
end

local function addDoorWhenRemoved(door, doorHash, locked)
    m:Thread(function()
        local startedAt = removingDoors[doorHash]

        while removingDoors[doorHash] == startedAt and IsDoorRegisteredWithSystem(doorHash) do
            if GetGameTimer() - startedAt > 10000 then
                IO.Warn(('Door %s never left the door system, giving up'):format(doorHash))
                return
            end

            Wait(50)
        end

        if removingDoors[doorHash] ~= startedAt or door.doorHash ~= doorHash then
            return
        end

        removingDoors[doorHash] = nil

        addDoorToSystem(door, doorHash)
        m.SetDoorState(doorHash, locked == true)
    end)
end

function m.RegisterDoor(door, locked)
    local doorHash = getDoorHash(door)
    door.doorHash = doorHash

    pendingDoorRemovals[doorHash] = nil

    if removingDoors[doorHash] then
        if IsDoorRegisteredWithSystem(doorHash) then
            addDoorWhenRemoved(door, doorHash, locked)
            return
        end

        removingDoors[doorHash] = nil
    end

    if not IsDoorRegisteredWithSystem(doorHash) then
        addDoorToSystem(door, doorHash)
    end

    m.SetDoorState(doorHash, locked == true)
end

function m.UnregisterDoor(door)
    if not door.doorHash or not IsDoorRegisteredWithSystem(door.doorHash) then
        return false
    end

    pendingDoorRemovals[door.doorHash] = true

    if not doorRemovalScheduled then
        doorRemovalScheduled = true

        m:Thread(function()
            Wait(0)
            flushDoorRemovals()
        end)
    end

    return true
end

m:OnNet('staffDoorsToggle', function()
    adminMod.staffDoorsEnabled = not adminMod.staffDoorsEnabled
end)

m:OnNet('playDoorGesture', function(gestureId)
    local gesture = m.DoorGestures[gestureId]
    if not gesture then
        return
    end

    local turnRemaining = doorTurnEndsAt - GetGameTimer()
    if turnRemaining > 0 then
        Wait(turnRemaining)
    end

    local player = CPlayer()
    if player.InVehicle then
        return
    end

    m.PlayGestureClip(player.Ped, gesture.dict, gesture.clip, gesture.duration, false)
end)
