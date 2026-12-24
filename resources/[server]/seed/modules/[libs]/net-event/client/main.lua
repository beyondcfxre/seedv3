--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('net-event')

local NET_EVENT_CHECK_INTERVALS <const> = 1000
local subscribedNetEvents = {}
local retryAfter = {}
local retryBackoffMs = {}
local debugMode = false

local function shouldBeSubcribedToNetEvent(playerCoords, playerInterior, netEvent)
    local distance = #(playerCoords - netEvent.coords)
    if distance > netEvent.syncDistance then
        return false
    end

    if not netEvent.linkedToInterior then
        return true
    end

    local targetInterior = GetInteriorAtCoords(netEvent.coords.x, netEvent.coords.y, netEvent.coords.z)
    return targetInterior ~= 0 and targetInterior == playerInterior
end

local CHECK_CHUNK <const> = 500

local subSeq = {}
local nextGlobalSubSeq = 0

local function nextSubSeq(id)
    nextGlobalSubSeq = nextGlobalSubSeq + 1
    subSeq[id] = nextGlobalSubSeq
    return nextGlobalSubSeq
end

local function checkForNetEvents()
    Wait(500)

    local ids, idsLen = {}, 0

    while true do
        local player = CPlayer()
        local playerCoords = player.Coords
        local playerInterior = GetInteriorFromEntity(player.Ped)
        local list <const> = m.NetEvent.List
        local now = GetGameTimer()

        idsLen = 0

        for id in pairs(list) do
            idsLen = idsLen + 1
            ids[idsLen] = id
        end

        for i = 1, idsLen do
            if i % CHECK_CHUNK == 0 then
                Wait(0)
                now = GetGameTimer()
            end

            local id = ids[i]
            local netEvent = list[id]

            if netEvent then
                local inRange = shouldBeSubcribedToNetEvent(playerCoords, playerInterior, netEvent)

                if subscribedNetEvents[id] ~= netEvent then
                    if inRange then
                        local waitUntil = retryAfter[id]
                        if not waitUntil or now >= waitUntil then
                            local oldEv = subscribedNetEvents[id]
                            if oldEv and oldEv._subscribedSynced then
                                subscribedNetEvents[id] = nil
                                oldEv._subscribedSynced = nil
                                oldEv:emit('unsubscribed')
                            end
                            subscribedNetEvents[id] = netEvent
                            m:EmitServer('subscribeToNetEvent', id, nextSubSeq(id))
                        end
                    else
                        retryAfter[id] = nil
                        retryBackoffMs[id] = nil
                        if subscribedNetEvents[id] then
                            local oldEv = subscribedNetEvents[id]
                            subscribedNetEvents[id] = nil
                            if oldEv._subscribedSynced then
                                oldEv._subscribedSynced = nil
                                oldEv:emit('unsubscribed')
                            end
                            m:EmitServer('unsubscribeFromNetEvent', id, nextSubSeq(id))
                        end
                    end
                elseif not inRange then
                    retryAfter[id] = nil
                    retryBackoffMs[id] = nil
                    subscribedNetEvents[id] = nil
                    if netEvent._subscribedSynced then
                        netEvent._subscribedSynced = nil
                        netEvent:emit('unsubscribed')
                    end
                    m:EmitServer('unsubscribeFromNetEvent', id, nextSubSeq(id))
                end
            end
        end

        for id in pairs(subSeq) do
            if list[id] == nil and subscribedNetEvents[id] == nil then
                subSeq[id] = nil
            end
        end

        for id, oldEv in pairs(subscribedNetEvents) do
            if list[id] == nil then
                subscribedNetEvents[id] = nil
                retryAfter[id] = nil
                retryBackoffMs[id] = nil
                if oldEv._subscribedSynced then
                    oldEv._subscribedSynced = nil
                    oldEv:emit('unsubscribed')
                end
                m:EmitServer('unsubscribeFromNetEvent', id, nextSubSeq(id))
            end
        end
        for id in pairs(retryAfter) do
            if list[id] == nil then
                retryAfter[id] = nil
                retryBackoffMs[id] = nil
            end
        end

        Wait(NET_EVENT_CHECK_INTERVALS)
    end
end

local function startDebug()
    local color <const> = { 255, 255, 255, 255 }
    local xOffset <const> = 0.01
    local yOffset <const> = 0.05
    local fontSize <const> = 0.3
    local yOffsetPerText <const> = 0.02

    while debugMode do
        Wait(0)

        GAME.DrawText('net-event Debug', vec2(xOffset, yOffset), fontSize, 0, color, false)
        GAME.DrawText(('Subscribed to ~y~%d~s~ net event(s)'):format(Utils.Table.Length(subscribedNetEvents)), vec2(xOffset, yOffset + yOffsetPerText), fontSize, 0, color, false)

        local previousNetEventDataCount = 0
        local previousNetEventIndex = 1

        for netEventId in pairs(subscribedNetEvents) do
            local netEventData = m.NetEvent.List[netEventId]
            if not netEventData then
                goto skip
            end

            local netEventIdY = yOffset + yOffsetPerText + (yOffsetPerText * previousNetEventIndex)
            GAME.DrawText(('[~y~%s~s~] :'):format(netEventData.id), vec2(xOffset, netEventIdY + (yOffsetPerText * previousNetEventDataCount)), fontSize, 0, color, false)

            local dataIndex = 1
            for key, data in pairs(netEventData.data) do
                local valueStr = type(data) == 'table' and ('%d (table length)'):format(Utils.Table.Length(data)) or data
                local textY = netEventIdY + (yOffsetPerText * dataIndex)

                GAME.DrawText(('%s : ~y~%s~s~'):format(key, valueStr), vec2(xOffset + 0.005, textY), fontSize, 0, color, false)
                dataIndex += 1
                previousNetEventDataCount += 1
            end

            previousNetEventIndex += 1

            ::skip::
        end
    end
end

local function createNetEventReplicated(id, coords, syncDistance, linkedToInterior)
    retryAfter[id] = nil
    retryBackoffMs[id] = nil

    local existing = m.NetEvent.List[id]
    if existing then
        existing.coords = coords
        existing.syncDistance = syncDistance or existing.syncDistance
        existing.linkedToInterior = linkedToInterior
        existing.replicated = true
        return
    end

    local netEvent = m.NetEvent.New(id, coords, 0, {}, syncDistance, linkedToInterior)
    netEvent.replicated = true

    m:Emit('netEventReplicatedCreated', netEvent)
end

function m.IsSubscribedTo(netEventId)
    return subscribedNetEvents[netEventId] ~= nil
end

m:OnNet('playerSubscribed', function(netEventId, state, data, seq)
    if seq ~= nil and subSeq[netEventId] ~= nil and seq < subSeq[netEventId] then
        return
    end
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent or subscribedNetEvents[netEventId] ~= netEvent then
        local prevSub = subscribedNetEvents[netEventId]
        subscribedNetEvents[netEventId] = nil
        if prevSub and prevSub._subscribedSynced then
            prevSub._subscribedSynced = nil
            prevSub:emit('unsubscribed')
        end
        m:EmitServer('unsubscribeFromNetEvent', netEventId, nextSubSeq(netEventId))
        return
    end

    retryAfter[netEventId] = nil
    retryBackoffMs[netEventId] = nil

    netEvent.state = state
    netEvent.data = data
    if not netEvent._subscribedSynced then
        netEvent._subscribedSynced = true
        netEvent:emit('subscribed', state, data)
    end

    IO.Debug(('Subscribed to net event (ID: ^3%s^0), data : %s'):format(netEventId, Utils.StringSerializer(data)))
end)

m:OnNet('playerUnsubscribed', function(netEventId, seq)
    if seq ~= nil and subSeq[netEventId] ~= nil and seq < subSeq[netEventId] then
        return
    end

    local prevSub = subscribedNetEvents[netEventId]
    local listEv = m.NetEvent.List[netEventId]

    if seq == nil and prevSub ~= nil and not prevSub._subscribedSynced then
        if listEv and listEv ~= prevSub and listEv._subscribedSynced then
            listEv._subscribedSynced = nil
            listEv:emit('unsubscribed')
        end
        return
    end

    subscribedNetEvents[netEventId] = nil
    if prevSub and prevSub._subscribedSynced then
        prevSub._subscribedSynced = nil
        prevSub:emit('unsubscribed')
    end
    if listEv and listEv ~= prevSub and listEv._subscribedSynced then
        listEv._subscribedSynced = nil
        listEv:emit('unsubscribed')
    end
    IO.Debug(('Unsubscribed from net event (ID: ^3%s^0)'):format(netEventId))
end)

m:OnNet('netEventStateUpdated', function(netEventId, state, data)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    netEvent.state = state
    netEvent.data = data
    netEvent:emit('stateUpdated', state, data)
end)

m:OnNet('replicateNetEvent', function(id, coords, syncDistance, linkedToInterior)
    createNetEventReplicated(id, coords, syncDistance, linkedToInterior)
end)

m:OnNet('initNetEventReplicated', function(netEvents)
    for i = 1, #netEvents do
        local netEvent = netEvents[i]
        createNetEventReplicated(netEvent.id, netEvent.coords, netEvent.syncDistance, netEvent.linkedToInterior)
    end
end)

m:OnNet('subscribeRejected', function(netEventId, seq)
    if seq ~= nil and subSeq[netEventId] ~= nil and seq < subSeq[netEventId] then
        return
    end
    local prevSub = subscribedNetEvents[netEventId]
    subscribedNetEvents[netEventId] = nil
    local listEv = m.NetEvent.List[netEventId]
    if prevSub and prevSub._subscribedSynced then
        prevSub._subscribedSynced = nil
        prevSub:emit('unsubscribed')
    end
    if listEv and listEv ~= prevSub and listEv._subscribedSynced then
        listEv._subscribedSynced = nil
        listEv:emit('unsubscribed')
    end
    local backoff = math.min((retryBackoffMs[netEventId] or 500) * 2, 16000)
    retryBackoffMs[netEventId] = backoff
    retryAfter[netEventId] = GetGameTimer() + backoff
end)

AddEventHandler('routingBucketUpdated', function()
    table.wipe(retryAfter)
    table.wipe(retryBackoffMs)
end)

m:OnNet('destroyNetEvent', function(netEventId)
    local netEvent = m.NetEvent.List[netEventId]
    if not netEvent then return end

    subscribedNetEvents[netEventId] = nil
    retryAfter[netEventId] = nil
    retryBackoffMs[netEventId] = nil
    subSeq[netEventId] = nil
    m.NetEvent.List[netEventId] = nil

    netEvent:emit('destroyed')
    m:Emit('netEventReplicatedDestroyed', netEvent)
    if netEvent.removeAllListeners then
        netEvent:removeAllListeners()
    end
end)

m:OnStart(function()
    m:Thread(checkForNetEvents)

    if DEV then
        RegisterCommand('netevent_debug', function()
            debugMode = not debugMode

            if debugMode then
                m:Thread(startDebug)
            end
        end)

        RegisterCommand('netevent_unsubscribe', function(source, args)
            local id = args[1]
            subscribedNetEvents[id] = nil
            m:EmitServer('unsubscribeFromNetEvent', id)
        end)
    end
end)