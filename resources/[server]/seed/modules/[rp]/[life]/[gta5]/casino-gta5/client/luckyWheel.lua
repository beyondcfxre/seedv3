--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local entityStreamer = Modules.Get('entity-streamer')

local netEventMod = Modules.Get('net-event')

local PLAY_LUCKY_WHEEL_LABEL <const> = i18n('casino_spin_wheel')

local activeSpins = {}
local pendingSpinAttempts = {}

local function getBaseEntity(luckyWheel)
    if not luckyWheel.baseStreamable then
        return nil
    end

    return luckyWheel.baseStreamable:GetHandle()
end

local function getWheelEntity(luckyWheel)
    if not luckyWheel.wheelStreamable then
        return nil
    end

    return luckyWheel.wheelStreamable:GetHandle()
end

local SPIN_ACCEL_PHASE <const> = 0.05

local function wheelEasing(t)
    if t <= 0.0 then return 0.0 end
    if t >= 1.0 then return 1.0 end

    if t < SPIN_ACCEL_PHASE then
        local u = t / SPIN_ACCEL_PHASE
        return (u * u) * SPIN_ACCEL_PHASE
    end

    local u = (t - SPIN_ACCEL_PHASE) / (1.0 - SPIN_ACCEL_PHASE)
    local inv = 1.0 - u
    local eased = 1.0 - inv * inv * inv
    return SPIN_ACCEL_PHASE + eased * (1.0 - SPIN_ACCEL_PHASE)
end

local function getPlayerAnimDict()
    return CPlayer.IsPedMale() and m.LuckyWheelAnimDict or m.LuckyWheelAnimDictFemale
end

local function playWheelRotation(wheelId, luckyWheel, segmentIndex, fullRotations, spinDurationMs, onComplete)
    local wheelEntity = getWheelEntity(luckyWheel)
    if not wheelEntity or wheelEntity == 0 then
        if onComplete then onComplete() end
        return
    end

    local activeKey = wheelId
    local segmentsCount = #luckyWheel.segments
    local anglePerSegment = 360.0 / segmentsCount

    local initialHeading = luckyWheel.heading or 0.0
    SetEntityRotation(wheelEntity, 0.0, 0.0, initialHeading, 2, true)

    local baseRot = GetEntityRotation(wheelEntity, 2)
    local totalDegrees = fullRotations * 360.0 + anglePerSegment * (segmentIndex - 1)
    local localStartTime = GetGameTimer()

    activeSpins[activeKey] = { wheelEntity = wheelEntity, baseRot = baseRot }

    m:Thread(function()
        while true do
            local elapsed = GetGameTimer() - localStartTime
            local t = elapsed / spinDurationMs

            if t >= 1.0 then
                t = 1.0
            end

            local eased = wheelEasing(t)
            local currentDeg = totalDegrees * eased

            if activeSpins[activeKey] and DoesEntityExist(activeSpins[activeKey].wheelEntity) then
                SetEntityRotation(activeSpins[activeKey].wheelEntity, baseRot.x, baseRot.y - currentDeg, baseRot.z, 2, true)
            end

            if t >= 1.0 then
                activeSpins[activeKey] = nil
                if onComplete then onComplete() end
                break
            end

            Wait(0)
        end
    end)
end

local function stopWheelRotation(wheelId)
    activeSpins[wheelId] = nil
end

local function playSpinnerFirstAnim(luckyWheel)
    local baseEntity = getBaseEntity(luckyWheel)
    if not baseEntity or baseEntity == 0 then
        return false
    end

    local wheelCoords = GetEntityCoords(baseEntity)
    local wheelHeading = GetEntityHeading(baseEntity)

    local playerPed = CPlayer().Ped
    local alignCoords = GetOffsetFromCoordAndHeadingInWorldCoords(wheelCoords.x, wheelCoords.y, wheelCoords.z, wheelHeading, -0.55, -0.95, 0.0)
    TaskGoStraightToCoord(playerPed, alignCoords.x, alignCoords.y, alignCoords.z, 0.5, -1, wheelHeading, 0.0)

    local taskHash = `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`
    local started = GetGameTimer()
    while GetScriptTaskStatus(playerPed, taskHash) == 0 or GetScriptTaskStatus(playerPed, taskHash) == 1 do
        if (GetGameTimer() - started) > 10000 then
            return false
        end

        Wait(0)
    end

    SetEntityHeading(playerPed, wheelHeading)
    local dict = getPlayerAnimDict()
    local freeAnimDict = m.RequestAnimDict(dict)
    TaskPlayAnim(playerPed, dict, m.LuckyWheelSpinAnim, 8.0, -8.0, -1, 0, 0, false, false, false)
    Wait(1000)
    freeAnimDict()

    return true
end

local function attemptSpin(wheelId, luckyWheel)
    if pendingSpinAttempts[wheelId] then
        return
    end

    pendingSpinAttempts[wheelId] = true

    m:Thread(function()
        local playerPed = CPlayer().Ped
        if not playSpinnerFirstAnim(luckyWheel) then
            pendingSpinAttempts[wheelId] = nil
            return
        end

        m:EmitServerCb('spinLuckyWheel', function(errorCode, remainingCooldown)
            pendingSpinAttempts[wheelId] = nil

            if errorCode then
                ClearPedTasks(playerPed)
                if errorCode == 0xD and remainingCooldown then
                    local days = math.floor(remainingCooldown / 86400)
                    local hours = math.floor((remainingCooldown % 86400) / 3600)
                    local minutes = math.floor((remainingCooldown % 3600) / 60)
                    local formattedTime = days > 0 and i18n("casino_cooldown_days", days, hours, minutes) or hours > 0 and ("%dh %dm"):format(hours, minutes) or ("%dm"):format(minutes)
                    GAME.Notification(m.Errors[errorCode] .. '\n' .. formattedTime)
                else
                    GAME.Notification(m.Errors[errorCode])
                end
                return
            end

            ClearPedTasks(playerPed)
        end, wheelId)
    end)
end

m:On('luckyWheelStateUpdated', function(wheelId, state, data)
    local luckyWheel = m.GetLuckyWheel(wheelId)
    if not luckyWheel then return end

    if state == m.LuckyWheelStates.SPINNING then
        local isSpinner = data.playerId == CPlayer().ServerID
        playWheelRotation(wheelId, luckyWheel, data.segmentIndex, data.fullRotations, data.spinDurationMs, function()
            if isSpinner and data.rolledItemLabel then
                GAME.Notification(i18n('casino_wheel_won', data.rolledItemLabel, data.rolledQuantity or 1))
            end
        end)
    elseif state == m.LuckyWheelStates.IDLE then
        stopWheelRotation(wheelId)
    end
end)

function m.SpawnLuckyWheel(luckyWheel)
    local wheelId = luckyWheel.id

    luckyWheel.netEvent = netEventMod.NetEvent(('lucky_wheel:%s'):format(wheelId), luckyWheel.coords, m.LuckyWheelStates.IDLE, {}, 100.0)

    luckyWheel.netEvent:on('stateUpdated', function(state, data)
        m:Emit('luckyWheelStateUpdated', wheelId, state, data)
    end)

    luckyWheel.baseStreamable = entityStreamer.StreamableEntity(rageE.EntityType.Object, luckyWheel.baseModel, luckyWheel.coords)
    luckyWheel.wheelStreamable = entityStreamer.StreamableEntity(rageE.EntityType.Object, luckyWheel.wheelModel, vector3(luckyWheel.coords.x, luckyWheel.coords.y, luckyWheel.coords.z + 0.30))

    luckyWheel.baseStreamable:on('streamedIn', function(entityHandle)
        SetEntityHeading(entityHandle, luckyWheel.heading or 0.0)
        FreezeEntityPosition(entityHandle, true)
        SetEntityCollision(entityHandle, true, true)
        SetEntityInvincible(entityHandle, true)

        luckyWheel.target = target.Entity(entityHandle, { distance = 5.0, mode = 'prompt' })
        luckyWheel.target:AddOption(PLAY_LUCKY_WHEEL_LABEL, 'loader-circle')
            :on('select', function()
                if luckyWheel.netEvent and luckyWheel.netEvent.state ~= m.LuckyWheelStates.IDLE then
                    GAME.Notification(m.Errors[0xC])
                    return
                end
                attemptSpin(wheelId, luckyWheel)
            end)
            :UnlockWhen(function()
                return not luckyWheel.netEvent or luckyWheel.netEvent.state == m.LuckyWheelStates.IDLE, i18n('casino_wheel_already_spinning')
            end)
    end)

    luckyWheel.baseStreamable:on('streamedOut', function()
        if luckyWheel.target then
            luckyWheel.target:Destroy()
            luckyWheel.target = nil
        end
    end)

    luckyWheel.wheelStreamable:on('streamedIn', function(entityHandle)
        SetEntityHeading(entityHandle, luckyWheel.heading or 0.0)
        FreezeEntityPosition(entityHandle, true)
        SetEntityCollision(entityHandle, false, false)
        SetEntityInvincible(entityHandle, true)
    end)
end

function m.DestroyLuckyWheel(luckyWheel)
    stopWheelRotation(luckyWheel.id)
    pendingSpinAttempts[luckyWheel.id] = nil

    if luckyWheel.baseStreamable then
        luckyWheel.baseStreamable:Delete()
        luckyWheel.baseStreamable = nil
    end

    if luckyWheel.wheelStreamable then
        luckyWheel.wheelStreamable:Delete()
        luckyWheel.wheelStreamable = nil
    end

    luckyWheel.netEvent = nil
end
