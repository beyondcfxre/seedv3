--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")

local guardian = Modules.Get("guardian")

local rageMenu = Modules.Get('rage-menu')

local items = Modules.Get('items')

local inventory = Modules.Get('inventory')

local sitprops = Modules.Get('sitprops')

local ESCORT_DOOR_DISTANCE <const> = 1.0
local ESCORT_ELBOW_DISTANCE <const> = 1.05
local ESCORT_ELBOW_BONE <const> = rageE.PedBoneTag.SKEL_L_Forearm
local ESCORT_PROMPTS_INTERVAL <const> = 100
local HANDCUFFS_CONTEXT_ID <const> = 'handcuffs'

local DRAGGED_ANIM_DICT <const> = 'anim@move_m@prisoner_cuffed'
local DRAGGED_ANIM_NAME <const> = 'walk'

local DRAGGER_ANIM_DICT <const> = 'amb@world_human_drinking@coffee@female@base'
local DRAGGER_ANIM_NAME <const> = 'base'

local DRAG_BONE <const> = 11816
local DRAG_OFFSET <const> = vec3(0.38, 0.4, 0.0)

local function getDraggedAnimSpeed(draggerPed)
    if IsPedSprinting(draggerPed) then
        return 2.0
    elseif IsPedRunning(draggerPed) then
        return 1.6
    elseif IsPedWalking(draggerPed) then
        return 1.0
    end

    return nil
end

local function startDragThread(draggerServerId)
    local attachInfos = m.AttachInfos
    local playerPed = CPlayer().Ped
    local playerId = CPlayer().ID

    m:Thread(function()
        local freeDict = GAME.RequestAnimDict(DRAGGED_ANIM_DICT)

        while attachInfos.isHolded and items.IsPlayerCuffed() do
            local pairId = attachInfos.pairId
            if not pairId or pairId == playerId then
                break
            end

            local draggerId = GetPlayerFromServerId(draggerServerId)
            if draggerId == -1 then
                break
            end

            local draggerPed = GetPlayerPed(draggerId)
            if IsPedInAnyVehicle(draggerPed, false) then
                break
            end

            if not IsEntityAttachedToEntity(playerPed, draggerPed) then
                AttachEntityToEntity(playerPed, draggerPed, DRAG_BONE, DRAG_OFFSET.x, DRAG_OFFSET.y, DRAG_OFFSET.z, 0.0, 0.0, 0.0, false, false, false, true, 2, true)
            end

            local animSpeed = getDraggedAnimSpeed(draggerPed)
            local isPlayingWalk = IsEntityPlayingAnim(playerPed, DRAGGED_ANIM_DICT, DRAGGED_ANIM_NAME, 3)

            if animSpeed then
                if not isPlayingWalk then
                    TaskPlayAnim(playerPed, DRAGGED_ANIM_DICT, DRAGGED_ANIM_NAME, 8.0, 8.0, -1, 1, 0, false, false, false)
                end

                SetEntityAnimSpeed(playerPed, DRAGGED_ANIM_DICT, DRAGGED_ANIM_NAME, animSpeed)
            elseif isPlayingWalk then
                StopAnimTask(playerPed, DRAGGED_ANIM_DICT, DRAGGED_ANIM_NAME, -4.0)
            end

            Wait(0)
        end

        attachInfos.isHolded = false
        attachInfos.pairId = nil

        local draggerPlayer <const> = GetPlayerFromServerId(draggerServerId)
        if draggerPlayer == -1 or IsEntityAttachedToEntity(playerPed, GetPlayerPed(draggerPlayer)) then
            DetachEntity(playerPed, true, false)
        end

        StopAnimTask(playerPed, DRAGGED_ANIM_DICT, DRAGGED_ANIM_NAME, -4.0)
        freeDict()
    end)
end

local function createDoorPrompts(putInVehicle)
    local attachInfos <const> = m.AttachInfos
    local busy = false

    return inventory.AddNearbyPrompts({
        targets = m.GetFreeSeatDoorTargets,
        label = i18n('send_in_vehicle'),
        distance = ESCORT_DOOR_DISTANCE,
        enabled = function()
            return not busy
        end,
        onInteract = function(door)
            local targetServerId <const> = attachInfos.pairId
            if busy or not attachInfos.isHolder or not targetServerId then
                return
            end

            if GetVehicleDoorLockStatus(door.vehicle) == 2 then
                GAME.Notification(i18n('the_vehicle_is_locked'))
                return
            end

            busy = true

            m:Thread(function()
                putInVehicle(targetServerId, door.vehicle, door.seatIndex)
                busy = false
            end)
        end
    })
end

function m.StartInstructionnalThread(hookFunction, putInVehicle)
    local attachInfos = m.AttachInfos

    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18n("stop_escorting"), 22)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    m:ThreadNow(function()
        local playerPed = CPlayer().Ped
        local freeDict = GAME.RequestAnimDict(DRAGGER_ANIM_DICT)
        local doorPrompts <const> = putInVehicle and createDoorPrompts(putInVehicle)

        while attachInfos.isHolder do
            DisableControlAction(0, 22, true)
            if not items.IsPedCuffed(GetPlayerPed(GetPlayerFromServerId(attachInfos.pairId))) then
                attachInfos.isHolder = false
                break
            end

            if IsControlJustReleased(0, 22) or IsDisabledControlJustPressed(0, 22) or IsPedRagdoll(playerPed) or IsPedRunning(playerPed) or IsPedSprinting(playerPed) then
                hookFunction(attachInfos.pairId)
                break
            end

            if not IsEntityPlayingAnim(playerPed, DRAGGER_ANIM_DICT, DRAGGER_ANIM_NAME, 3) then
                TaskPlayAnim(playerPed, DRAGGER_ANIM_DICT, DRAGGER_ANIM_NAME, 8.0, 8.0, -1, 50, 0, false, false, false)
            end

            if guardian and guardian.AllowRemoteAttachment then
                guardian.AllowRemoteAttachment()
            end

            if doorPrompts then
                doorPrompts.Update()
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        if doorPrompts then
            doorPrompts.Clear()
        end

        StopAnimTask(playerPed, DRAGGER_ANIM_DICT, DRAGGER_ANIM_NAME, -4.0)
        freeDict()

        instructionalButtonsMgr:Destroy()
        attachInfos.pairId = nil
    end)
end

local function setEscort(targetServerId, request, isEscorting, putInVehicle)
    local attachInfos <const> = m.AttachInfos
    local err <const> = request(targetServerId, isEscorting)

    if err then
        local errorLabel <const> = m.ERRORS[err]

        if errorLabel then
            GAME.Notification(errorLabel)
        end

        return
    end

    attachInfos.isHolder = isEscorting
    attachInfos.pairId = isEscorting and targetServerId or nil

    if isEscorting then
        m.StartInstructionnalThread(function()
            setEscort(targetServerId, request, false)
        end, putInVehicle)
    end
end

function m.Escort(targetServerId, request, putInVehicle)
    if m.AttachInfos.isHolder then
        GAME.Notification(i18n('police_already_escorting'))
        return
    end

    setEscort(targetServerId, request, true, putInVehicle)
end

local escorters <const> = {}
local escortersCount = 0

local cuffedServerIds <const> = {}

local escortLoopRunning = false
local escortSleeper = nil

local function wakeEscortLoop()
    local sleeper <const> = escortSleeper

    if sleeper then
        escortSleeper = nil
        sleeper:resolve()
    end
end

AddStateBagChangeHandler('cuffs', nil, function(bagName, _, value)
    local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))
    if not serverId or serverId == CPlayer().ServerID then
        return
    end

    cuffedServerIds[serverId] = value ~= nil or nil

    if value ~= nil then
        wakeEscortLoop()
    end
end)

local function canEscort()
    local attachInfos <const> = m.AttachInfos
    return not attachInfos.isHolder and not attachInfos.isHolded and not items.IsPlayerCuffed() and CPlayer().OnFoot and inventory.GetHeldContextId() ~= HANDCUFFS_CONTEXT_ID
end

local function isEscortable(ped)
    return items.IsCuffingAlmostDone(ped) and not IsPedInAnyVehicle(ped, true) and not GAME.IsPedAttachedToAnyPlayerPed(ped) and not (sitprops and sitprops.IsPedAttached(ped))
end

local function getCuffedTargets(coords, reach, distance)
    local found <const> = {}
    local playerId <const> = CPlayer().ID

    for serverId in pairs(cuffedServerIds) do
        local otherId <const> = GetPlayerFromServerId(serverId)
        local ped <const> = otherId ~= -1 and otherId ~= playerId and GetPlayerPed(otherId) or 0

        if ped ~= 0 and #(GetEntityCoords(ped) - coords) <= reach and items.IsPedCuffed(ped) then
            found[ped] = { entity = ped, bone = GetPedBoneIndex(ped, ESCORT_ELBOW_BONE), distance = distance, data = serverId }
        end
    end

    return found
end

local function seedCuffedServerIds()
    local playerId <const> = CPlayer().ID

    for _, otherId in ipairs(GetActivePlayers()) do
        if otherId ~= playerId and items.IsPedCuffed(GetPlayerPed(otherId)) then
            cuffedServerIds[GetPlayerServerId(otherId)] = true
        end
    end
end

local function runEscortLoop()
    escortLoopRunning = true

    m:Thread(function()
        local busy = false

        local prompts <const> = inventory.AddNearbyPrompts({
            targets = getCuffedTargets,
            label = i18n('escort'),
            distance = ESCORT_ELBOW_DISTANCE,
            canTarget = isEscortable,
            enabled = function()
                return not busy and canEscort()
            end,
            onInteract = function(serverId)
                local onEscort <const> = next(escorters)

                if busy or not onEscort then
                    return
                end

                busy = true

                m:Thread(function()
                    onEscort(serverId)
                    busy = false
                end)
            end
        })

        seedCuffedServerIds()

        while escortersCount > 0 do
            if next(cuffedServerIds) then
                prompts.Update()
                Wait(ESCORT_PROMPTS_INTERVAL)
            else
                prompts.Clear()
                escortSleeper = promise.new()
                Citizen.Await(escortSleeper)
            end
        end

        prompts.Clear()
        escortLoopRunning = false
    end)
end

function m.AddEscorter(onEscort)
    if escorters[onEscort] then
        return
    end

    escorters[onEscort] = true
    escortersCount = escortersCount + 1

    if escortLoopRunning then
        wakeEscortLoop()
    else
        runEscortLoop()
    end
end

function m.RemoveEscorter(onEscort)
    if not escorters[onEscort] then
        return
    end

    escorters[onEscort] = nil
    escortersCount = escortersCount - 1

    wakeEscortLoop()
end

m:OnNet('getDragged', function(draggerServerId)
    local attachInfos = m.AttachInfos

    if draggerServerId ~= nil and attachInfos.isHolded then
        return
    end

    attachInfos.isHolded = draggerServerId ~= nil
    attachInfos.pairId = tonumber(draggerServerId)

    if attachInfos.isHolded then
        startDragThread(attachInfos.pairId)
    end
end)
