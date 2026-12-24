--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')

local adminMod = Modules.Get('admin')

local worldEditorMod = Modules.Get('world-editor')

local keypadMod = Modules.Get('keypad')

local KEYPAD_DEVICE_RADIUS <const> = 1.0

local doorsLoopGeneration = 0
local pendingKeypadCode = nil

m.DoorsEnabled = true

local function getDoorsGroups()
    local manager = worldEditorMod.GetNodeManager('doors-groups')
    return manager and manager:GetAllNodes() or {}
end

function m.GetDoorsGroup(groupId)
    local manager = worldEditorMod.GetNodeManager('doors-groups')
    return manager and manager:GetNode(groupId)  or nil
end

function m.RegisterDoorsGroup(doorsGroup)
    local doorsGroupDoors = doorsGroup.doors
    local reach = 0.0

    for i = 1, #doorsGroupDoors do
        local door = doorsGroupDoors[i]

        m.PrepareDoor(door)

        local doorReach = #(doorsGroup.coords - door.actionCoords) + door.activationDistance
        if doorReach > reach then
            reach = doorReach
        end

        m.RegisterDoor(door.object, door.locked)

        if door.secondaryObject then
            m.RegisterDoor(door.secondaryObject, door.locked)
        end

        if door.broken then
            m.ApplyDoorBreak(door, false)
        end
    end

    doorsGroup.reach = reach
end

function m.UnregisterDoorsGroup(doorsGroup, cb)
    local doorsGroupDoors = doorsGroup.doors
    local pendingUnregisterDoors, pendingUnregisterDoorsLen = {}, 0

    for i = 1, #doorsGroupDoors do
        local door = doorsGroupDoors[i]

        if door.targetActive then
            m.DeactivateDoor(door)
        end

        m.ClearDoorBreak(door)

        if m.UnregisterDoor(door.object) then
            pendingUnregisterDoorsLen = pendingUnregisterDoorsLen + 1
            pendingUnregisterDoors[pendingUnregisterDoorsLen] = door.object.doorHash
        end

        if door.secondaryObject and m.UnregisterDoor(door.secondaryObject) then
            pendingUnregisterDoorsLen = pendingUnregisterDoorsLen + 1
            pendingUnregisterDoors[pendingUnregisterDoorsLen] = door.secondaryObject.doorHash
        end
    end

    if cb then
        local timeout = GetGameTimer() + 10000

        while pendingUnregisterDoorsLen > 0 and GetGameTimer() < timeout do
            for i = pendingUnregisterDoorsLen, 1, -1 do
                if not IsDoorRegisteredWithSystem(pendingUnregisterDoors[i]) then
                    pendingUnregisterDoorsLen -= 1
                    table.remove(pendingUnregisterDoors, i)
                end
            end

            Wait(100)
        end

        cb()
    end
end

local function canUseDoorsGroup(doorsGroup)
    local doorsGroupSocieties = doorsGroup.societies

    if doorsGroupSocieties and #doorsGroupSocieties > 0 then
        for i = 1, #doorsGroupSocieties do
            if CPlayer.IsCharacterInSociety(doorsGroupSocieties[i]) then
                return true
            end
        end

        return false
    end

    return true
end

local function handleDoorsTargets()
    local playerCoords = CPlayer().Coords

    for groupId, doorsGroup in pairs(getDoorsGroups()) do
        if #(playerCoords - doorsGroup.coords) < (doorsGroup.reach or 0.0) then
            local doorsGroupDoors = doorsGroup.doors
            local canUse = canUseDoorsGroup(doorsGroup)

            for j = 1, #doorsGroupDoors do
                local door = doorsGroupDoors[j]

                door.canUse = canUse

                if not door.targetActive and #(playerCoords - door.actionCoords) < door.activationDistance then
                    m.ActivateDoor(groupId, j)
                end
            end
        end
    end
end

local function stopDoorsLoop()
    doorsLoopGeneration = doorsLoopGeneration + 1
end

local function startDoorsLoop()
    stopDoorsLoop()

    local generation = doorsLoopGeneration
    m:Thread(function()
        while doorsLoopGeneration == generation do
            handleDoorsTargets()
            Wait(1000)
        end
    end)
end

function m.SetDoorsEnabled(state)
    if type(state) == 'boolean' and m.DoorsEnabled ~= state then
        m.DoorsEnabled = state

        if m.DoorsEnabled then
            startDoorsLoop()

            for _, doorsGroup in pairs(getDoorsGroups()) do
                local doorsGroupDoors = doorsGroup.doors

                for j = 1, #doorsGroupDoors do
                    local door = doorsGroupDoors[j]

                    m.SetDoorState(door.object.doorHash, door.locked)

                    if door.secondaryObject then
                        m.SetDoorState(door.secondaryObject.doorHash, door.locked)
                    end
                end
            end
        else
            stopDoorsLoop()

            for _, doorsGroup in pairs(getDoorsGroups()) do
                local doorsGroupDoors = doorsGroup.doors

                for j = 1, #doorsGroupDoors do
                    local door = doorsGroupDoors[j]

                    if door.targetActive then
                        m.DeactivateDoor(door)
                    end

                    m.SetDoorState(door.object.doorHash, false)

                    if door.secondaryObject then
                        m.SetDoorState(door.secondaryObject.doorHash, false)
                    end
                end
            end
        end
    end
end

local function findKeypadDevice(door)
    if not keypadMod or not door.keypadPosition or CPlayer().InVehicle then
        return nil
    end

    return (keypadMod.FindDevice(door.keypadPosition.coords, KEYPAD_DEVICE_RADIUS))
end

local function openKeypad(groupId, doorIdx, locked, device, onClose)
    if not keypadMod then
        return false
    end

    return keypadMod.Open({
        entity = device,
        maxDigits = 6,
        verify = function(code, reply)
            pendingKeypadCode = { groupId = groupId, doorIdx = doorIdx, reply = reply }
            m:EmitServer('updateDoorState', groupId, doorIdx, locked, code)
        end,
        onClose = function(result)
            pendingKeypadCode = nil

            if onClose then
                onClose(result)
            end
        end,
    })
end

local function answerKeypadCode(groupId, doorIdx, accepted)
    local pending = pendingKeypadCode

    if not pending or pending.groupId ~= groupId or pending.doorIdx ~= doorIdx then
        return false
    end

    pendingKeypadCode = nil
    pending.reply(accepted)

    return true
end

AddEventHandler(m:EventFormatter('setDoorState'), function(data)
    local parts = Utils.String.Split(data.door, ':')
    local groupId, doorIdx = parts[1], tonumber(parts[2])

    local doorsGroup = m.GetDoorsGroup(groupId)
    if not doorsGroup then
        return
    end

    if not canUseDoorsGroup(doorsGroup) and not adminMod.staffDoorsEnabled then
        GAME.AdvancedNotification(i18n('doors_locked_title'), i18n('doors_keys_title'), i18n('doors_no_keys'), nil, 7)
        return
    end

    local doorsGroupDoor = doorsGroup.doors[doorIdx]
    if not doorsGroupDoor then
        return
    end

    if doorsGroupDoor.keypad then
        local device = findKeypadDevice(doorsGroupDoor)

        if device and openKeypad(groupId, doorIdx, data.locked, device) then
            return
        end
    end

    m.FaceDoor(doorsGroupDoor)

    if doorsGroupDoor.keypad then
        local stopKeypadGesture = nil

        local opened = openKeypad(groupId, doorIdx, data.locked, nil, function(result)
            if stopKeypadGesture then
                stopKeypadGesture(result == 'success')
            end
        end)

        if opened then
            stopKeypadGesture = m.StartKeypadGesture()
        end

        return
    end

    m:EmitServer('updateDoorState', groupId, doorIdx, data.locked)
end)

m:Thread(function()
    while not SEED.Global.SwitchFinished do
        Wait(500)
    end

    PinInteriorInMemory(GetInteriorAtCoords(440.84, -983.14, 30.69))

    if m.DoorsEnabled then
        startDoorsLoop()
    end
end)

local function applySyncedDoorState(groupId, doorIdx, state)
    local nodeData = worldEditorMod.GetNodeData(groupId)
    local nodeDoor = nodeData and nodeData.doors and nodeData.doors[doorIdx]

    if nodeDoor then
        nodeDoor.locked = state
    end

    m.SyncDoorState(groupId, doorIdx, state)
end

local function applySyncedDoorById(syncId)
    local rec = m.DoorsSync:Get(syncId)
    if not rec then
        return
    end

    applySyncedDoorState(rec.groupId, rec.doorIdx, rec.locked)
end

local pendingFlushGen = 0

local function flushAllSyncedDoors(expectedGen)
    if expectedGen and expectedGen ~= pendingFlushGen then
        return
    end
    for _, rec in pairs(m.DoorsSync:GetAll()) do
        applySyncedDoorState(rec.groupId, rec.doorIdx, rec.locked)
    end
end

m.DoorsSync:OnBatchApplied(function(addedIds)
    if worldEditorMod.nodesLoaded then
        for i = 1, #addedIds do
            applySyncedDoorById(addedIds[i])
        end
        return
    end

    pendingFlushGen = pendingFlushGen + 1
    local gen = pendingFlushGen
    worldEditorMod.RunWorldEvent(flushAllSyncedDoors, gen)
end)

worldEditorMod.OnWorldNet(m, 'doorBreakState', function(groupId, doorIdx, fall, locked, animate)
    local nodeData = worldEditorMod.GetNodeData(groupId)
    local nodeDoor = nodeData and nodeData.doors and nodeData.doors[doorIdx]
    local broken = fall or nil

    if nodeDoor then
        nodeDoor.locked = locked
        nodeDoor.broken = broken
    end

    local doorsGroup = m.GetDoorsGroup(groupId)
    local door = doorsGroup and doorsGroup.doors[doorIdx]
    if not door then
        return
    end

    if broken then
        door.broken = broken
        m.ApplyDoorBreak(door, animate)
    else
        m.ClearDoorBreak(door)
    end

    m.SyncDoorState(groupId, doorIdx, locked)
end)

m:OnNet('doorKeypadCodeValid', function(groupIdx, doorIdx, locked)
    if answerKeypadCode(groupIdx, doorIdx, true) then
        return
    end

    PlaySoundFrontend(-1, "Beep_Green", "DLC_HEIST_HACKING_SNAKE_SOUNDS")
end)

m:OnNet('doorKeypadCodeInvalid', function(groupIdx, doorIdx)
    if answerKeypadCode(groupIdx, doorIdx, false) then
        return
    end

    GAME.Notification(i18n('doors_invalid_code'))
end)

if DEV then
    RegisterCommand('setdoorsenabled', function(source, args)
        m.SetDoorsEnabled(tonumber(args[1]) == 1)
    end)
end
