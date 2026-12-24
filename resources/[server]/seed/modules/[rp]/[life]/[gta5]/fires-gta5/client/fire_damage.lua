--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local pendingDamage = {}
local predictedHealth = {}
local lastFlush = 0

local function flush(force)
    if not next(pendingDamage) then
        return
    end

    local now = GetGameTimer()
    if not force and lastFlush > 0 and (now - lastFlush) < m.FLUSH_INTERVAL then
        return
    end

    local runningEvents = m.GetAllRunningFireEvents()
    for eventId, fires in pairs(pendingDamage) do
        if runningEvents[eventId] then
            local batch = {}
            for fireId, damage in pairs(fires) do
                if damage > 0 then
                    batch[#batch + 1] = { id = fireId, damage = damage }
                end
            end
            if #batch > 0 then
                m:EmitServer('setDamageFirePoints', eventId, batch)
            end
        end
        pendingDamage[eventId] = nil
    end

    lastFlush = now
end

function m.DamageFirePoint(eventId, fireId, damage)
    if not pendingDamage[eventId] then
        pendingDamage[eventId] = {}
    end
    if not predictedHealth[eventId] then
        predictedHealth[eventId] = {}
    end

    pendingDamage[eventId][fireId] = (pendingDamage[eventId][fireId] or 0) + damage

    local putOut = false

    local fireEvent = m.GetAllRunningFireEvents()[eventId]
    if fireEvent and fireEvent.fires then
        for i = 1, #fireEvent.fires do
            local fire = fireEvent.fires[i]
            if fire.id == fireId then
                local previous = predictedHealth[eventId][fireId] or fire.health
                local predicted = math.max(0, previous - damage)
                predictedHealth[eventId][fireId] = predicted
                putOut = previous > 0 and predicted == 0
                m.UpdateFireEffectHealth(eventId, fireId, predicted)
                break
            end
        end
    end

    flush(putOut)
end

function m.SyncPredictedHealth(eventId, fireId, health)
    if predictedHealth[eventId] then
        predictedHealth[eventId][fireId] = health
    end

    m.UpdateFireEffectHealth(eventId, fireId, health)
end
