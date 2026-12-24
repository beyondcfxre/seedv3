--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Networkable = {}
local __instance = {
    __index = Networkable,
    __type = "Networkable"
}

local trackedSubscriptions = {}

local function trackSubscription(playerId, networkable)
    local tracked = trackedSubscriptions[playerId]

    if not tracked then
        tracked = setmetatable({}, { __mode = 'k' })
        trackedSubscriptions[playerId] = tracked
    end

    tracked[networkable] = true
end

local function untrackSubscription(playerId, networkable)
    local tracked = trackedSubscriptions[playerId]

    if tracked then
        tracked[networkable] = nil
    end
end

function Networkable.New()
    local self = setmetatable(EventBase(), __instance)

    self.subscribers = Collection()

    self.subscriberAddNet = nil
    self.subscriberRemoveNet = nil

    return self
end

function Networkable:netInfo(add, remove)
    self.subscriberAddNet = add
    self.subscriberRemoveNet = remove
    return self
end

function Networkable:hasSubscriber(playerId)
    return self.subscribers:has(playerId)
end

function Networkable:getSubscriber(playerId)
    return self.subscribers:get(playerId)
end

function Networkable:getSubscribersCount()
    return self.subscribers.size
end

function Networkable:addSubscriber(playerId, shouldNet, filter)
    local subscribers = self.subscribers

    if subscribers:has(playerId) then
        return false
    end

    subscribers:set(playerId, {
        playerId = playerId,
        filter = filter
    })

    trackSubscription(playerId, self)

    if shouldNet and self.subscriberAddNet then
        if type(shouldNet) == 'function' then
            self.subscriberAddNet(playerId, shouldNet)
        else
            self.subscriberAddNet(playerId, nil)
        end
    end

    return true
end

function Networkable:removeSubscribers(shouldNet)
    local subscribers = self.subscribers
    local netHandler = shouldNet and self.subscriberRemoveNet
    local netArg = type(shouldNet) == 'function' and shouldNet or nil
    local playerIds = subscribers:keys()

    for i = subscribers.size, 1, -1 do
        local playerId = playerIds[i]
        untrackSubscription(playerId, self)

        if netHandler then
            netHandler(playerId, netArg)
        end
    end

    subscribers:clear()
end

function Networkable:removeSubscriber(playerId, shouldNet, _cleanup)
    if not self.subscribers:delete(playerId) then
        return false
    end

    if not _cleanup then
        untrackSubscription(playerId, self)
    end

    if shouldNet and self.subscriberRemoveNet then
        if type(shouldNet) == 'function' then
            self.subscriberRemoveNet(playerId, shouldNet)
        else
            self.subscriberRemoveNet(playerId, nil)
        end
    end

    return true
end

function Networkable:getSubscribersServerIds()
    return table.clone(self.subscribers:keys())
end

function Networkable:toAllSubscribers(fn)
    local subscribers = self.subscribers
    local values = subscribers:values()

    for i = subscribers.size, 1, -1 do
        local subscriber = values[i]
        fn(subscriber.playerId, subscriber.filter)
    end

    return self
end

setmetatable(Networkable, {
    __index = EventBase,
    __call = function(self, ...)
        return Networkable.New(...)
    end
})

SEED.Classes.Networkable = Networkable

AddEventHandler('playerDropped', function(r)
    local src = source
    local tracked = trackedSubscriptions[src]
    if not tracked then
        return
    end

    for networkable in pairs(tracked) do
        if networkable.subscribers then
            networkable:removeSubscriber(src, false, true)
        end
    end

    trackedSubscriptions[src] = nil
end)