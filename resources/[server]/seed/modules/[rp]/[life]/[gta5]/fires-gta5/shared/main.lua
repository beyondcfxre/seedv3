--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local PUBLIC_NET_EVENT_PREFIX <const> = 'fire:'

local fireEventManagers = {}

m:LoadConfigs({ FireEventType = m.FireEventType })

function m.GetFireEventManager(eventType)
    return fireEventManagers[eventType]
end

function m.SetFireEventManager(eventType, manager)
    fireEventManagers[eventType] = manager
end

function m.GetPublicNetEventId(eventId)
    return PUBLIC_NET_EVENT_PREFIX .. eventId
end

function m.ParsePublicNetEventId(netEventId)
    local eventId = netEventId:match('^' .. PUBLIC_NET_EVENT_PREFIX .. '(%d+)$')
    return eventId and tonumber(eventId) or nil
end

m.WATER_SPRAY_STATE = 'fires:waterSpraying'
m.WATER_ROPE_STATE = 'fires:waterRope'
m.WATER_CANNON_ITEM = 'water_cannon'