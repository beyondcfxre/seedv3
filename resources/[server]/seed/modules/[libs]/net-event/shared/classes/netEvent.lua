--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('net-event')
local CFG = m:CFG()

local NetEvent = { List = {} }
local __instance = {
    __index = NetEvent,
    __type = 'NetEvent'
}

function NetEvent.New(id, coords, defaultState, defaultData, customSyncDistance, linkedToInterior)
    local self = IS_SERVER and setmetatable(SEED.Classes.Networkable(), __instance) or setmetatable(EventBase(), __instance)

    assert(type(coords) == 'vector3', 'NetEvent expects coords to be a vector3.')

    self.id = id
    self.coords = coords
    self.state = defaultState
    self.data = defaultData or {}
    self.syncDistance = customSyncDistance or CFG.DefaultNetEventSyncDistance
    self.linkedToInterior = linkedToInterior
    self.destroyed = false

    NetEvent.List[self.id] = self

    return self
end

function NetEvent:GetId()
    return self.id
end

if IS_SERVER then
    local pendingReplicate = {}
    local replicateFlushScheduled = false

    local function hasRegisteredPlayers()
        return SEED.GetRegisteredPlayersCount() > 0
    end

    local function flushPendingReplicates()
        replicateFlushScheduled = false

        if not next(pendingReplicate) then
            return
        end

        local queued = pendingReplicate
        pendingReplicate = {}

        if not hasRegisteredPlayers() then
            return
        end

        local batch = {}
        for _, netEvent in pairs(queued) do
            if not netEvent.destroyed and netEvent.replicated and NetEvent.List[netEvent.id] == netEvent then
                batch[#batch + 1] = {
                    id = netEvent.id,
                    coords = netEvent.coords,
                    syncDistance = netEvent.syncDistance,
                    linkedToInterior = netEvent.linkedToInterior
                }
            end
        end

        if #batch == 1 then
            local ev = batch[1]
            m:EmitClient('replicateNetEvent', -1, ev.id, ev.coords, ev.syncDistance, ev.linkedToInterior)
        elseif #batch > 1 then
            m:EmitClient('initNetEventReplicated', -1, batch)
        end
    end

    function NetEvent:SendEvent(eventName, ...)
        local playerIds = self:getSubscribersServerIds()
        if #playerIds == 0 then
            return false
        end

        m:EmitClients(eventName, playerIds, ...)
        return true
    end

    function NetEvent:SetState(state, data)
        self.state = state

        if data then
            self.data = data
        end

        self:SendEvent('netEventStateUpdated', self.id, self.state, self.data)
    end

    function NetEvent:Replicate()
        if self.destroyed then
            return self
        end
        self.replicated = true
        if hasRegisteredPlayers() then
            pendingReplicate[self.id] = self
            if not replicateFlushScheduled then
                replicateFlushScheduled = true
                SetTimeout(0, flushPendingReplicates)
            end
        end
        return self
    end

    function NetEvent:removeSubscriber(playerId, shouldNet, _cleanup)
        local removed = SEED.Classes.Networkable.removeSubscriber(self, playerId, shouldNet, _cleanup)
        if removed and _cleanup then
            self:emit('unsubscribed', playerId)
        end
        return removed
    end

    function NetEvent:Destroy()
        if self.destroyed then
            return
        end

        self.destroyed = true
        local wasReplicated = self.replicated == true
        self.replicated = false

        if pendingReplicate[self.id] == self then
            pendingReplicate[self.id] = nil
        end

        local subscriberIds = self:getSubscribersServerIds()
        for i = 1, #subscriberIds do
            self:removeSubscriber(subscriberIds[i], false)
        end

        local isActive = NetEvent.List[self.id] == self
        if isActive then
            NetEvent.List[self.id] = nil
        end

        self:emit('destroyed')
        if self.removeAllListeners then
            self:removeAllListeners()
        end
        if wasReplicated and isActive and hasRegisteredPlayers() then
            m:EmitClient('destroyNetEvent', -1, self.id)
        end
    end

    setmetatable(NetEvent, {
        __index = SEED.Classes.Networkable,
        __call = function(self, ...)
            return NetEvent.New(...)
        end
    })
else
    setmetatable(NetEvent, {
        __index = EventBase,
        __call = function(self, ...)
            return NetEvent.New(...)
        end
    })
end

m.NetEvent = NetEvent