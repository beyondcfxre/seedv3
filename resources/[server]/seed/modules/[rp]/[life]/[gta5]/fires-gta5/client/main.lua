--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

m.FLUSH_INTERVAL = 3500

local netEventMod = Modules.Get('net-event')

local runningFireEvents = {}

function m.GetRunningFireEvent(eventId)
    return runningFireEvents[eventId]
end

function m.GetAllRunningFireEvents()
    return runningFireEvents
end

function m.GetCameraForward()
    return Utils.Math.RotAnglesToVec(GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ))
end

function m.IsJetHittingFlame(playerPos, forward, flamePos, range, hitRadius)
    local dx = flamePos.x - playerPos.x
    local dy = flamePos.y - playerPos.y
    local dz = flamePos.z - playerPos.z
    local dot = dx * forward.x + dy * forward.y + dz * forward.z

    if dot <= 0.0 or dot > range then
        return false
    end

    local perpSq = (dx - dot * forward.x) ^ 2 + (dy - dot * forward.y) ^ 2 + (dz - dot * forward.z) ^ 2
    return perpSq < hitRadius * hitRadius
end

local function trackFireEvent(eventId, eventType, coords, extra, fires)
    local manager = m.GetFireEventManager(eventType)
    if not manager then
        return nil
    end

    local fireEvent = {
        id = eventId,
        manager = manager,
        coords = coords,
        extra = extra,
        fires = fires
    }

    runningFireEvents[eventId] = fireEvent
    manager:emit('eventStarted', fireEvent)

    return fireEvent
end

local function enterFireRange(fireEvent)
    fireEvent.manager:emit('eventEntered', fireEvent)
    m:Emit('fires:entered', fireEvent.id)
end

local function leaveFireRange(fireEvent)
    fireEvent.manager:emit('eventLeft', fireEvent)
    m:Emit('fires:left', fireEvent.id)
end

local function removeFireEvent(eventId)
    local fireEvent = runningFireEvents[eventId]
    if not fireEvent then
        return
    end

    runningFireEvents[eventId] = nil
    fireEvent.manager:emit('eventEnded', fireEvent)
    m:Emit('fires:left', eventId)
end

function m.ApplyJetToFires(range, hitRadius, damage)
    local playerPos = CPlayer().Coords + vector3(0, 0, 1.4)
    local forward = m.GetCameraForward()

    for eventId, fireEvent in pairs(runningFireEvents) do
        if fireEvent.fires then
            for i = 1, #fireEvent.fires do
                local fire = fireEvent.fires[i]
                if fire.health > 0 and m.IsJetHittingFlame(playerPos, forward, fire.coords, range, hitRadius) then
                    m.DamageFirePoint(eventId, fire.id, damage)
                end
            end
        end
    end
end

function m.BindBasicFireEffects(manager)
    manager:on('eventEntered', function(event)
        if not event.fires or #event.fires == 0 then
            return
        end

        m.StartFireEffects(event.id, event.fires)
    end)

    manager:on('fireHealthUpdated', function(event, fireId, newHealth)
        m.UpdateFireEffectHealth(event.id, fireId, newHealth, true)
    end)

    local function onStop(event)
        m.StopFireEffects(event.id)
    end

    manager:on('eventEnded', onStop)
    manager:on('eventLeft', onStop)
end

m:OnNet('fireEventStarted', function(eventId, eventType, coords, fires, extra)
    local fireEvent = trackFireEvent(eventId, eventType, coords, extra, fires)
    if not fireEvent then
        return
    end

    enterFireRange(fireEvent)
end)

m:OnNet('fireEventEnded', removeFireEvent)

netEventMod:On('netEventReplicatedCreated', function(netEvent)
    local eventId = m.ParsePublicNetEventId(netEvent.id)
    if not eventId then
        return
    end

    netEvent:on('subscribed', function(_, data)
        local fireEvent = runningFireEvents[eventId] or trackFireEvent(eventId, data.type, netEvent.coords)
        if not fireEvent then
            return
        end

        fireEvent.fires = data.fires
        fireEvent.extra = data.extra
        enterFireRange(fireEvent)
    end)

    netEvent:on('unsubscribed', function()
        local fireEvent = runningFireEvents[eventId]
        if not fireEvent then
            return
        end

        fireEvent.fires = nil
        leaveFireRange(fireEvent)
    end)

    netEvent:on('destroyed', function()
        removeFireEvent(eventId)
    end)
end)

m:OnNet('fireHealthUpdated', function(eventId, updates)
    local fireEvent = runningFireEvents[eventId]
    if not fireEvent or not fireEvent.fires then
        return
    end

    for i = 1, #updates do
        local update = updates[i]
        for j = 1, #fireEvent.fires do
            local fire = fireEvent.fires[j]
            if fire.id == update.id then
                fire.health = update.health
                m.SyncPredictedHealth(eventId, update.id, update.health)
                fireEvent.manager:emit('fireHealthUpdated', fireEvent, update.id, update.health)
                break
            end
        end
    end
end)