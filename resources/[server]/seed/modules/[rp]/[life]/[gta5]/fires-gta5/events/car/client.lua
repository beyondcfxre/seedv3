--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local CarFireManager = m.GetFireEventManager(m.FireEventType.CAR)

local spawnedProps = {}

local function deleteCarProp(eventId, ended)
    local obj = spawnedProps[eventId]
    if not obj then
        return
    end

    if ended then
        SEED.SetTimeout(30 * 1000, function()
            SEED.DeleteEntity(obj)
        end)
    else 
        SEED.DeleteEntity(obj)
    end

    spawnedProps[eventId] = nil
end

CarFireManager:on('eventEntered', function(event)
    m.StartFireEffects(event.id, event.fires)

    m:Thread(function()
        local obj = SEED.SpawnObject(event.extra.model, event.coords)
        if not obj then
            return
        end

        if not m.GetRunningFireEvent(event.id) then
            SEED.DeleteEntity(obj)
            return
        end

        FreezeEntityPosition(obj, true)
        spawnedProps[event.id] = obj
    end)
end)

CarFireManager:on('fireHealthUpdated', function(event, fireId, newHealth)
    m.UpdateFireEffectHealth(event.id, fireId, newHealth, true)
end)

local function onStop(event, ended)
    deleteCarProp(event.id, ended)
    m.StopFireEffects(event.id)
end

CarFireManager:on('eventLeft', onStop)
CarFireManager:on('eventEnded', function(event)
    local obj = spawnedProps[event.id]
    local deleteTransition = false

    if obj then
        if IsEntityOnScreen(obj) then
            deleteTransition = true
            SEED.Notification('Le feu de voiture a été éteint.')
        end
    end

    onStop(event, deleteTransition)
end)
