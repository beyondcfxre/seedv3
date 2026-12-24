--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local lastTasks = {}
local AWAITING_TEV_QUEUE_MAX_LEN = 20

local function addLastTask(task, entity, args)
    local lastTasksLen = #lastTasks
    local lastTask = { task = task, time = GetGameTimer(), entity = entity, args = args }

    if lastTasksLen == AWAITING_TEV_QUEUE_MAX_LEN then
        table.remove(lastTasks, 1)
        lastTasks[lastTasksLen] = lastTask
    else
        lastTasks[lastTasksLen + 1] = lastTask
    end
end

function SEED.TaskEnterVehicle(ped, vehicle, time, seat, moveBlendRatio, flags, overridenClipSet)
    if flags then
        flags = flags & ~(rageE.EVF.WARP_IF_SHUFFLE_LINK_IS_BLOCKED)
    end

    addLastTask(`SCRIPT_TASK_ENTER_VEHICLE`, ped, {
        vehicle = vehicle,
        time = time,
        seat = seat,
        moveBlendRatio = moveBlendRatio,
        flags = flags,
        overridenClipSet = overridenClipSet
    })

    TaskEnterVehicle(ped, vehicle, time, seat, moveBlendRatio, flags, overridenClipSet)
end

function SEED.TaskWarpPedIntoVehicle(ped, vehicle, seat)
    addLastTask(`SCRIPT_TASK_WARP_PED_INTO_VEHICLE`, ped, {
        vehicle = vehicle,
        seat = seat
    })

    TaskWarpPedIntoVehicle(ped, vehicle, seat)
end

function SEED.WasTaskPlayed(task, entity, minTime)
    minTime = minTime or 0

    for i = #lastTasks, 1, -1 do
        local lastTask = lastTasks[i]

        if lastTask.task == task and lastTask.entity == entity and minTime < lastTask.time then
            return true
        end
    end

    return false
end

local function setPlayerPedWalkStyle(walkStyle)
    local freeAnimSet = GTA5 and GTA5.RequestAnimSet and GTA5.RequestAnimSet(walkStyle) or function() end
    SetPedMovementClipset(CPlayer().Ped, walkStyle, 0.2)
    freeAnimSet()
end

function SEED.ForcePlayerPedWalkStyle(walkStyle)
    CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, true)

    if CPlayer.Get('PersistentMovementClipset') then
        CPlayer.Set('PersistentMovementClipset', nil)
    end

    setPlayerPedWalkStyle(walkStyle)

    return function()
        ResetPedMovementClipset(CPlayer().Ped, 0.2)
        CPlayer.SetFlag(E.PlayerFlags.BlockMovementClipsetChanges, nil)
    end
end
