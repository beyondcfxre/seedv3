--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('net-event')

if not m then
    return
end

if not SEED.GetRegisteredPlayersCount then
    function SEED.GetRegisteredPlayersCount()
        local count = 0

        for _, player in pairs(SEED.GetPlayers()) do
            if player:GetCharacter() then
                count = count + 1
            end
        end

        return count
    end
end

local DISTANCE_CHECK_INTERVAL <const> = 5 * 1000

local function isInRange(netEvent, playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return false
    end

    local coords = player:GetCoords()
    local distance = #(coords - netEvent.coords)

    return distance <= (netEvent.syncDistance or 20.0)
end

local function subscribe(playerId, netEventId, seq)
    local netEvent = m.NetEvent.List[netEventId]

    if not netEvent or netEvent.destroyed then
        m:EmitClient('subscribeRejected', playerId, netEventId, seq)
        return nil
    end

    if not isInRange(netEvent, playerId) then
        m:EmitClient('subscribeRejected', playerId, netEventId, seq)
        return nil
    end

    if not netEvent:hasSubscriber(playerId) then
        netEvent:addSubscriber(playerId, true)
    end

    m:EmitClient('playerSubscribed', playerId, netEventId, netEvent.state, netEvent.data, seq)

    return netEvent
end

m:OnNet('subscribeToNetEvent', function(playerId, netEventId, seq)
    if type(netEventId) ~= 'string' then
        return
    end

    subscribe(playerId, netEventId, tonumber(seq))
end)

m:OnNet('unsubscribeFromNetEvent', function(playerId, netEventId, seq)
    if type(netEventId) ~= 'string' then
        return
    end

    local netEvent = m.NetEvent.List[netEventId]

    if netEvent and netEvent:hasSubscriber(playerId) then
        netEvent:removeSubscriber(playerId, true)
    end

    m:EmitClient('playerUnsubscribed', playerId, netEventId, tonumber(seq))
end)

CreateThread(function()
    while true do
        Wait(DISTANCE_CHECK_INTERVAL)

        local list = m.NetEvent.List

        for id, netEvent in pairs(list) do
            if netEvent.destroyed then
                list[id] = nil
            else
                local subscriberIds = netEvent:getSubscribersServerIds()

                for i = 1, #subscriberIds do
                    local playerId = subscriberIds[i]

                    if not isInRange(netEvent, playerId) then
                        netEvent:removeSubscriber(playerId, false)
                        m:EmitClient('playerUnsubscribed', playerId, id)
                    end
                end
            end
        end
    end
end)

function m.IsSubscribedTo(playerId, netEventId)
    local netEvent = m.NetEvent.List[netEventId]
    return netEvent ~= nil and netEvent:hasSubscriber(playerId)
end

function m.GetSubscribedNetEventIds(playerId)
    local ids = {}

    for id, netEvent in pairs(m.NetEvent.List) do
        if netEvent:hasSubscriber(playerId) then
            ids[#ids + 1] = id
        end
    end

    return ids
end

function m.SendReplicatedTo(playerId)
    local batch = {}

    for id, netEvent in pairs(m.NetEvent.List) do
        if netEvent.replicated and not netEvent.destroyed then
            batch[#batch + 1] = {
                id = id,
                coords = netEvent.coords,
                syncDistance = netEvent.syncDistance,
                linkedToInterior = netEvent.linkedToInterior
            }
        end
    end

    if #batch > 0 then
        m:EmitClient('initNetEventReplicated', playerId, batch)
    end
end

SEED.On('player:characterSelected', function(player)
    if player and player.source then
        m.SendReplicatedTo(player.source)
    end
end)

m:OnStart(function()
    IO.Debug('net-event: subscription gate ready')
end)
