--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('audio')
local CFG = m:CFG()

local CSound = {}
local __instance = {
    __index = CSound,
    __type = "CSound"
}

local nextNuiGen = 0

function CSound.New(id, url, type, options)
    local self = setmetatable(EventBase(), __instance)

    options = options or {}
    options.volume = options.volume and math.min(1.0, math.max(0.0, options.volume)) or 1.0

    self.id = id or m.SoundIID:NextId()
    self.url = url
    self.type = type
    self.volume = options.volume
    self.distance = options.distance or 10.0
    self.loop = options.loop == true
    self.rate = options.rate or 1.0
    self.persistent = options.persistent == true
    self.spatial = options.spatial == true
    self.syncType = m.SyncTypes.EVENT

    self.attachedTo = nil
    self.netZone = nil

    self.routingBucket = nil
    self.coords = nil

    self.initiatorId = nil
    self.neverPlayed = true
    self.startTimestamp = nil
    self.playing = false
    self.paused = false
    self.maxDuration = nil

    return self
end

function CSound:SetVolume(volume)
    if self.destroyed then
        return
    end

    volume = math.min(1.0, math.max(0.0, volume))
    if volume == self.volume then
        return
    end

    local oldVolume = self.volume
    self.volume = volume

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "volume",
            id = self.id,
            volume = SEED.NormalizeVolumeBySoundType(self.type, volume)
        })
    end

    self:emit('volumeUpdated', volume, oldVolume)
end

function CSound:UpdateVolumePreference()
    if self.destroyed then
        return
    end

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "volume",
            id = self.id,
            volume = SEED.NormalizeVolumeBySoundType(self.type, self.volume)
        })
    end
end

function CSound:SetDistance(distance)
    if self.destroyed then
        return
    end

    if distance == self.distance then
        return
    end

    local oldDistance = self.distance
    self.distance = distance

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "distance",
            id = self.id,
            distance = distance
        })
    end

    self:emit('distanceUpdated', distance, oldDistance)
end

function CSound:SetRate(rate)
    if self.destroyed then
        return
    end

    if rate == self.rate then
        return
    end

    local oldRate = self.rate
    self.rate = rate

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "rate",
            id = self.id,
            rate = rate
        })
    end

    self:emit('rateUpdated', rate, oldRate)
end

function CSound:SetCoords(coords)
    if self.destroyed then
        return
    end

    if self.coords then
        if coords and #(coords - self.coords) <= 0.01 then
            return
        end
    else
        if not coords then
            return
        end
    end

    local oldCoords = self.coords
    self.coords = coords

    if not self:IsDynamic() and not self.nuiPlaying then
        if self:IsPlaying() then
            self:PlayNui()
        end
    elseif self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "coords",
            id = self.id,
            coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil
        })
    end

    self:emit('coordsUpdated', coords, oldCoords)
end

function CSound:SetMaxDuration(maxDuration)
    if self.destroyed then
        return
    end

    if maxDuration == self.maxDuration then
        return
    end

    local oldMaxDuration = self.maxDuration
    self.maxDuration = maxDuration
    self:emit('maxDurationUpdated', maxDuration, oldMaxDuration)
end

function CSound:GetSyncType()
    return self.syncType
end

function CSound:GetInitiatorId()
    return self.initiatorId
end

function CSound:IsPlaying()
    return self.playing
end

function CSound:IsDynamic()
    return self.coords ~= nil
end

function CSound:GetAttachedTo()
    return self.attachedTo
end

function CSound:AttachTo(to)
    if self.destroyed then
        return
    end

    if self.attachedTo ~= nil then
        error('Sound is already attached to an entity, you cannot attach it to another entity.')
        return
    end

    if self.netZone ~= nil then
        error('Sound has a net zone, you cannot attach it to an entity.')
        return
    end

    if not self.neverPlayed then
        error('Sound has already been played, you cannot attach it to an entity.')
        return
    end

    self.attachedTo = to
    self.syncType = m.SyncTypes.STATEBAG
    self:emit('attachedToUpdated', to)
end

function CSound:GetNetZone()
    return self.netZone
end

function CSound:SetNetZone(netZone)
    if self.destroyed then
        return
    end

    if self.netZone ~= nil then
        error('Sound already has a net zone, you cannot set another net zone.')
        return
    end

    if self.attachedTo ~= nil then
        error('Sound is attached to an entity, you cannot set a net zone.')
        return
    end

    if not self.neverPlayed then
        error('Sound has already been played, you cannot set a net zone.')
        return
    end

    self.netZone = netZone
    self.syncType = m.SyncTypes.ZONE
    self:emit('netZoneUpdated', netZone)
end

function CSound:Play(coords, initiatorId, routingBucket, timeElapsed)
    if self.destroyed then
        return false
    end

    self.neverPlayed = false

    self.coords = coords
    self.initiatorId = initiatorId
    self.routingBucket = routingBucket

    self.playing = true
    self.paused = false
    self._errorRetries = nil
    self._evictedUntil = nil
    self.startTimestamp = timeElapsed and SEED.GetSvTime() - timeElapsed or SEED.GetSvTime()

    if self:IsRelevantForPlayer(CPlayer().Coords, CPlayer().RoutingBucket) then
        self:PlayNui()
    end

    self:emit('played')
    return true
end

function CSound:Pause()
    if self.destroyed or not self:IsPlaying() then
        return false
    end

    self.playing = false
    self.paused = true

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "pause",
            id = self.id
        })
    end

    self:emit('paused')
    return true
end

function CSound:Resume(timeElapsed)
    if self.destroyed or self:IsPlaying() then
        return false
    end

    self.playing = true
    self.paused = false
    self._errorRetries = nil
    self._evictedUntil = nil
    self.startTimestamp = timeElapsed and SEED.GetSvTime() - timeElapsed or SEED.GetSvTime()

    if self.nuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "resume",
            id = self.id
        })
    elseif self:IsRelevantForPlayer(CPlayer().Coords, CPlayer().RoutingBucket) then
        self:PlayNui()
    end

    self:emit('resumed')
    return true
end

function CSound:GetTimeElapsed()
    return self.startTimestamp and SEED.GetSvTime() - self.startTimestamp or 0
end

local function finiteNumber(v)
    local n = tonumber(v)
    if not n or n ~= n or n == math.huge or n == -math.huge then
        return nil
    end
    return n
end

local function runVolumeFade(self, time, startVol, targetVol)
    self._fadeGen = (self._fadeGen or 0) + 1
    local fadeGen = self._fadeGen

    local durationMs = finiteNumber(time)
    if not durationMs or durationMs <= 0 then
        self:SetVolume(targetVol)
        return
    end

    self:SetVolume(startVol)
    if startVol == targetVol then
        return
    end

    local steps = math.max(1, math.ceil(durationMs / 100))
    local stepDelay = durationMs / steps
    local delta = targetVol - startVol

    for step = 1, steps do
        Wait(stepDelay)
        if self.destroyed or self._fadeGen ~= fadeGen then
            return
        end
        if step == steps then
            self:SetVolume(targetVol)
        else
            self:SetVolume(startVol + delta * (step / steps))
        end
    end
end

function CSound:FadeIn(time, volume_)
    if self.destroyed then
        return
    end

    local target = finiteNumber(volume_) or 0
    if target < 0 then
        target = 0
    elseif target > 1 then
        target = 1
    end

    runVolumeFade(self, time, 0, target)
end

function CSound:FadeOut(time)
    if self.destroyed then
        return
    end

    local start = finiteNumber(self.volume) or 0
    if start < 0 then
        start = 0
    elseif start > 1 then
        start = 1
    end

    runVolumeFade(self, time, start, 0)
end

function CSound:IsRelevantForPlayer(playerCoords, playerRoutingBucket)
    if self.destroyed or not self:IsPlaying() then
        return false
    end

    if not self.coords then
        return true
    end

    if #(self.coords - playerCoords) > (self.distance + CFG.SoundMinDistance) then
        return false
    end

    if self.routingBucket ~= nil and playerRoutingBucket ~= self.routingBucket then
        return false
    end

    return true
end

function CSound:PlayNui()
    if self.destroyed or self.nuiPlaying or not m.frame then
        return
    end

    m._setSoundNuiPlaying(self, true)
    self._evictedUntil = nil
    nextNuiGen = nextNuiGen + 1
    self._nuiGen = nextNuiGen

    if m._forceInfoSync and m._syncListenerNow then
        m._syncListenerNow()
    end

    m.frame:SendMessage({
        action = "play",
        id = self.id,
        nuiGen = self._nuiGen,
        url = self.url,
        coords = self.coords and { x = self.coords.x, y = self.coords.y, z = self.coords.z } or nil,
        volume = SEED.NormalizeVolumeBySoundType(self.type, self.volume),
        loop = self.loop,
        rate = self.rate,
        distance = self.distance,
        timeElapsed = self:GetTimeElapsed(),
        spatial = self.spatial,
        refDistance = self.spatial and self.distance / 3 or nil
    })
end

function CSound:StopNui()
    if self.destroyed or not self.nuiPlaying then
        return
    end

    m._setSoundNuiPlaying(self, false)
    nextNuiGen = nextNuiGen + 1
    self._nuiGen = nextNuiGen

    if m.frame then
        m.frame:SendMessage({
            action = "delete",
            id = self.id
        })
    end
end

function CSound:Destroy()
    if self.destroyed then
        return
    end

    local wasNuiPlaying = self.nuiPlaying
    m._setSoundNuiPlaying(self, false)
    self.destroyed = true
    self._fadeGen = (self._fadeGen or 0) + 1
    nextNuiGen = nextNuiGen + 1
    self._nuiGen = nextNuiGen

    if wasNuiPlaying then
        m.WaitForFrame()
        m.frame:SendMessage({
            action = "delete",
            id = self.id
        })
    end

    self:emit('destroyed')

    SEED.SetTimeout(10000, function()
        table.wipe(self)
    end)
end

setmetatable(CSound, {
    __index = EventBase,
    __call = function(self, ...)
        return CSound.New(...)
    end
})

m.CSound = CSound