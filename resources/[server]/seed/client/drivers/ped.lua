--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.IsPedAttachedToAnyPlayerPed(ped)
    local attachedEntity = GetEntityAttachedTo(ped)
    if attachedEntity == 0 then
        return false
    end

    if GetEntityType(attachedEntity) ~= rageE.EntityType.Ped then
        return false
    end

    if not IsPedAPlayer(attachedEntity) then
        return false
    end

    return true
end

function SEED.IsClosestPlayerPedAttachedToPed(ped)
    local pedCoords = GetEntityCoords(ped)
    local closestPlayer, closestDistance = SEED.GetClosestPlayer(pedCoords)

    if closestDistance == -1 or closestDistance > 1 then
        return false
    end

    local closestPed = GetPlayerPed(closestPlayer)

    local attachedEntity = GetEntityAttachedTo(closestPed)
    if attachedEntity ~= ped then
        return false
    end

    return true
end

do
    local scaledEntities = Collection.New()
    local wakeScaling

    function SEED.SetEntityScale(entity, scale)
        if scale == 1.0 then
            scale = nil
        end

        if not scale then
            scaledEntities:delete(entity)
            return
        end

        if not DoesEntityExist(entity) then
            return
        end

        local scaledEntity = scaledEntities:get(entity)
        if scaledEntity then
            scaledEntity.scale = scale
        else
            scaledEntities:set(entity, {
                handle = entity,
                scale = scale,
                lastFrameMatrix = {}
            })
        end

        wakeScaling()
    end

    wakeScaling = SEED.WakeThread(function()
        while scaledEntities.size > 0 do
            Wait(0)

            for i = scaledEntities.size, 1, -1 do
                local scaledEntity = scaledEntities:at(i)
                local entity = scaledEntity.handle

                if not DoesEntityExist(entity) then
                    scaledEntities:delete(entity)
                    goto continue
                end

                local forward, right, up, at = GetEntityMatrix(entity)
                local lastFrameMatrix = scaledEntity.lastFrameMatrix
                if lastFrameMatrix[1] == forward and lastFrameMatrix[2] == right and lastFrameMatrix[3] == up and lastFrameMatrix[4] == at then
                    goto continue
                end

                local scale = scaledEntity.scale
                forward, right, up = forward * scale, right * scale, up * scale
                local minDims, maxDims = GetModelDimensions(GetEntityModel(entity))
                local dim = maxDims - minDims
                local defaultHeightAbove = dim.z / 2
                at = at + vec3(0.0, 0.0, defaultHeightAbove * (scale - 1.0))

                SetEntityMatrix(entity, forward.x, forward.y, forward.z, right.x, right.y, right.z, up.x, up.y, up.z, at.x, at.y, at.z)

                lastFrameMatrix[1] = forward
                lastFrameMatrix[2] = right
                lastFrameMatrix[3] = up
                lastFrameMatrix[4] = at

                ::continue::
            end
        end
    end)
end

function SEED.StartPedSequenceTask(ped, addTasks, neededProgressToContinue)
    local sequence = OpenSequenceTask()
    addTasks(0)
    CloseSequenceTask(sequence)
    TaskPerformSequence(ped, sequence)
    ClearSequenceTask(sequence)

    if neededProgressToContinue ~= nil then
        local DEFAULT_TIMEOUT <const> = 15000
        local timeoutTimer = GetGameTimer() + DEFAULT_TIMEOUT
        while GetSequenceProgress(ped) ~= neededProgressToContinue do
            if GetGameTimer() > timeoutTimer then
                IO.Debug('Sequence task timed out')
                return
            end

            Wait(100)
        end
    end
end
