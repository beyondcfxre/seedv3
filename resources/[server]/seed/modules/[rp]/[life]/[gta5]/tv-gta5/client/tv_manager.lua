--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tv-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local DUI_URL <const> = ('%s/ui/index.html'):format(m:GetCfxNuiPath())

local PAGE_STEAL_MARGIN <const> = 5.0

local TvManager = {}

local __instance = {
    __index = TvManager,
    __type = "TvManager"
}

function TvManager.New()
    local self = setmetatable(EventBase(), __instance)

    self.tvs = {}
    self.activeBucket = nil
    self.pendingDurationRequests = {}

    return self
end

function TvManager:CreateTvData(data, replicationMode)
    return {
        id = data.id,
        routingBucket = data.routingBucket,
        globalScope = data.globalScope == true,
        replicationMode = replicationMode,
        coords = data.coords,
        model = data.model,
        netId = data.netId,
        url = data.url,
        startedAt = data.startedAt,
        maxVolume = CFG.DefaultMaxVolume,
        requestDuration = self.pendingDurationRequests[data.id] == true,
        duiId = nil,
        duiReady = false,
        videoLoaded = false,
        renderGeneration = 0
    }
end

function TvManager:ShouldBeActive(tv)
    if tv.replicationMode == 'statebag' then
        return true
    end

    return tv.routingBucket == (self.activeBucket or CPlayer().RoutingBucket)
end

function TvManager:ResolveEntity(tv)
    if tv.entity and DoesEntityExist(tv.entity) then
        return true
    end

    tv.entity = nil

    if tv.netId and NetworkDoesEntityExistWithNetworkId(tv.netId) then
        tv.entity = NetworkGetEntityFromNetworkId(tv.netId)
        return true
    end

    local ent = GetClosestObjectOfType(tv.coords.x, tv.coords.y, tv.coords.z, 2.0, tv.model, false, false, false)
    if ent and ent ~= 0 then
        tv.entity = ent
        return true
    end

    return false
end

function TvManager:CalculateVolume(dist, maxVolume, renderDist)
    local clamped = math.max(1.5, math.min(dist, renderDist))
    return math.floor((renderDist - clamped) / (renderDist - 1.5) * maxVolume)
end

local function getTwitchChannel(url)
    if not url then return nil end

    local channel = url:match('twitch%.tv/([%w_]+)')
    return channel and channel:lower() or nil
end

local sharedTwitchDuis = {}

function TvManager:FreeFarthestPageFor(tv)
    local playerCoords <const> = CPlayer().Coords
    local farthest, farthestDistance = nil, #(playerCoords - tv.coords) + PAGE_STEAL_MARGIN

    for i = 1, #self.tvs do
        local other = self.tvs[i]

        if other ~= tv and other.dui and not other.sharedChannel then
            local distance <const> = #(playerCoords - other.coords)

            if distance > farthestDistance then
                farthest, farthestDistance = other, distance
            end
        end
    end

    if not farthest then
        return false
    end

    self:DestroyDui(farthest)
    return true
end

function TvManager:AcquirePage(tv)
    local options <const> = { url = DUI_URL, width = CFG.DuiWidth, height = CFG.DuiHeight, pool = 'tv' }

    local dui = SEED.Classes.Dui(options)

    if not dui and self:FreeFarthestPageFor(tv) then
        dui = SEED.Classes.Dui(options)
    end

    return dui
end

function TvManager:AcquireSharedTwitchDui(channel, tv)
    local entry = sharedTwitchDuis[channel]

    if not entry then
        entry = { dui = nil, refs = 0, ready = false, videoLoaded = false, volumes = {} }
        sharedTwitchDuis[channel] = entry

        local dui = self:AcquirePage(tv)

        if not dui then
            if sharedTwitchDuis[channel] == entry then
                sharedTwitchDuis[channel] = nil
            end

            return nil
        end

        entry.dui = dui
        dui:SetUrl(('%s?duiId=%d'):format(DUI_URL, dui.id))

        CreateThread(function()
            local volumeMessage = { setVolume = true, data = 0 }

            while sharedTwitchDuis[channel] == entry do
                if entry.ready and entry.videoLoaded then
                    local maxVolume = 0
                    for _, volume in pairs(entry.volumes) do
                        if volume > maxVolume then maxVolume = volume end
                    end

                    volumeMessage.data = maxVolume
                    entry.dui:SendMessage(volumeMessage)
                    table.wipe(entry.volumes)
                end

                Wait(250)
            end
        end)
    end

    while not entry.dui do
        Wait(50)

        if sharedTwitchDuis[channel] ~= entry then
            return nil
        end
    end

    entry.refs = entry.refs + 1
    return entry.dui
end

function TvManager:ReleaseSharedTwitchDui(channel)
    local entry = sharedTwitchDuis[channel]
    if not entry then return end

    entry.refs = entry.refs - 1

    if entry.refs <= 0 then
        sharedTwitchDuis[channel] = nil

        if entry.dui then
            entry.dui:Remove()
        end
    end
end

function TvManager:CreateDui(tv)
    if tv.dui then return end
    if not tv.entity or not DoesEntityExist(tv.entity) then return end

    local twitchChannel = getTwitchChannel(tv.url)
    if twitchChannel then
        local dui = self:AcquireSharedTwitchDui(twitchChannel, tv)

        if dui and not tv.zone then
            self:ReleaseSharedTwitchDui(twitchChannel)
            return
        end

        tv.dui = dui
        tv.sharedChannel = dui and twitchChannel or nil
        tv.duiReady = false
        tv.videoLoaded = false
        return
    end

    local dui = self:AcquirePage(tv)

    if not dui then
        return
    end

    tv.dui = dui
    tv.duiReady = false
    tv.videoLoaded = false
    dui:SetUrl(('%s?duiId=%d'):format(DUI_URL, dui.id))
end

function TvManager:DestroyDui(tv)
    if not tv.dui and not tv.entity then
        return
    end

    if tv.dui then
        if tv.sharedChannel then
            self:ReleaseSharedTwitchDui(tv.sharedChannel)
            tv.sharedChannel = nil
        else
            tv.dui:Remove()
        end

        tv.dui = nil
    end

    tv.duiReady = false
    tv.videoLoaded = false
    tv.entity = nil
end

function TvManager:StartRenderThread(tv, zone)
    tv.renderGeneration = tv.renderGeneration + 1
    local myGeneration = tv.renderGeneration

    CreateThread(function()
        local wasAvailable = false
        local tvConfig = m.GetTvModelConfig(tv.model)
        if not tvConfig then
            return
        end

        local renderDist = tvConfig.renderDist or CFG.DefaultRenderDist
        local volumeMessage = { setVolume = true, data = 0 }

        while tv.zone == zone and tv.renderGeneration == myGeneration do
            local shouldRender = self:ShouldBeActive(tv) and zone:IsIn()
            local entityExist = self:ResolveEntity(tv)
            local isAvailable = shouldRender and entityExist

            if not isAvailable then
                if tv.replicationMode == 'statebag' and not entityExist then
                    self:DestroyTv(tv)
                    break
                end

                if wasAvailable then
                    self:DestroyDui(tv)
                    wasAvailable = false
                end

                Wait(500)
            else
                wasAvailable = true

                if not tv.dui then
                    self:CreateDui(tv)
                end

                local sharedEntry = tv.sharedChannel and sharedTwitchDuis[tv.sharedChannel] or nil
                if sharedEntry then
                    if sharedEntry.dui ~= tv.dui then
                        self:DestroyDui(tv)
                        sharedEntry = nil
                    else
                        tv.duiReady = sharedEntry.ready
                    end
                end

                if not tv.dui or not tv.duiReady then
                    Wait(100)
                else
                    if sharedEntry then
                        if not sharedEntry.videoLoaded then
                            sharedEntry.dui:SendMessage({
                                setVideo = true,
                                data = {
                                    tvId = tv.id,
                                    url = tv.url,
                                    time = 0,
                                    returnDuration = false,
                                    twitchApiUrl = CFG.TwitchApiPublicUrl,
                                },
                            })
                            sharedEntry.videoLoaded = true
                        end
                    elseif not tv.videoLoaded then
                        tv.dui:SendMessage({
                            setVideo = true,
                            data = {
                                tvId = tv.id,
                                url = tv.url,
                                time = SEED.GetSvTime() - tv.startedAt,
                                entity = tv.entity,
                                returnDuration = tv.requestDuration,
                                twitchApiUrl = CFG.TwitchApiPublicUrl,
                            },
                        })
                        tv.videoLoaded = true
                    end

                    local offset = tvConfig.offset or vec3(0.0, 0.0, 0.0)
                    local rotation = tvConfig.rotation or vec3(0.0, 0.0, 0.0)

                    local right, forward, up, center = GetEntityMatrix(tv.entity)
                    forward, right, up = m.ApplyRotationOffset(forward, right, up, rotation)
                    local pos = center + right * offset.x + forward * offset.y + up * offset.z

                    local fwdX = right.y * up.z - right.z * up.y
                    local fwdY = right.z * up.x - right.x * up.z
                    local fwdZ = right.x * up.y - right.y * up.x

                    local rot = vec3(
                        math.deg(math.asin(math.max(-1.0, math.min(1.0, -fwdY)))),
                        math.deg(math.atan(fwdX, fwdZ)),
                        math.deg(math.atan(right.y, up.y))
                    )

                    tv.dui:DrawInWorld(pos, rot, tvConfig.scale / CFG.DuiWidth)

                    local dist = #(CPlayer().Coords - tv.coords)
                    local volume = self:CalculateVolume(dist, tv.maxVolume, renderDist)

                    if sharedEntry then
                        sharedEntry.volumes[tv.id] = volume
                    else
                        volumeMessage.data = volume
                        tv.dui:SendMessage(volumeMessage)
                    end

                    Wait(0)
                end
            end
        end

        if tv.renderGeneration == myGeneration then
            self:DestroyDui(tv)
        end
    end)
end

function TvManager:CreateZone(tv)
    if tv.zone then return end

    local tvConfig = m.GetTvModelConfig(tv.model)
    local renderDist = tvConfig and tvConfig.renderDist or CFG.DefaultRenderDist

    local zone = target.Circle({ coords = tv.coords, radius = renderDist, z = { -renderDist, renderDist } })

    tv.zone = zone
    self:StartRenderThread(tv, zone)
end

function TvManager:DestroyTv(tv)
    if tv.zone then
        tv.zone:Destroy()
        tv.zone = nil
    end
    self:DestroyDui(tv)
end

function TvManager:FindByPosition(coords, includeInactive)
    for i = 1, #self.tvs do
        local tv = self.tvs[i]
        if (includeInactive or self:ShouldBeActive(tv)) and #(tv.coords - coords) < 1.0 then
            return tv, i
        end
    end

    return nil, nil
end

function TvManager:FindById(id)
    for i = 1, #self.tvs do
        local tv = self.tvs[i]
        if tv.id == id then
            return tv, i
        end
    end

    return nil, nil
end

function TvManager:FindByNetId(netId, replicationMode)
    for i = 1, #self.tvs do
        local tv = self.tvs[i]
        if tv.netId == netId and (replicationMode == nil or tv.replicationMode == replicationMode) then
            return tv, i
        end
    end

    return nil, nil
end

function TvManager:FindByEntity(entity)
    if not DoesEntityExist(entity) then
        return nil
    end

    local tv, _ = self:FindByPosition(GetEntityCoords(entity))
    return tv
end

function TvManager:SyncActivation(tv)
    if self:ShouldBeActive(tv) then
        self:CreateZone(tv)
        return
    end

    self:DestroyTv(tv)
end

function TvManager:SetActiveBucket(routingBucket)
    self.activeBucket = routingBucket or CPlayer().RoutingBucket

    for i = #self.tvs, 1, -1 do
        local tv = self.tvs[i]
        if tv.replicationMode == 'event' and not tv.globalScope and tv.routingBucket ~= self.activeBucket then
            self.pendingDurationRequests[tv.id] = nil
            self:DestroyTv(tv)
            table.remove(self.tvs, i)
        end
    end

    for i = 1, #self.tvs do
        self:SyncActivation(self.tvs[i])
    end
end

function TvManager:AddOrUpdate(data, replicationMode)
    replicationMode = replicationMode or 'event'

    local existing = self:FindById(data.id)

    if existing then
        local playbackChanged = existing.url ~= data.url or existing.startedAt ~= data.startedAt

        if existing.netId ~= data.netId or existing.model ~= data.model or #(existing.coords - data.coords) > 0.01 then
            self:DestroyTv(existing)
        elseif playbackChanged and existing.dui then
            self:DestroyDui(existing)
        end

        existing.routingBucket = data.routingBucket
        existing.globalScope = data.globalScope == true
        existing.replicationMode = replicationMode
        existing.coords = data.coords
        existing.model = data.model
        existing.url = data.url
        existing.startedAt = data.startedAt
        existing.netId = data.netId
        existing.requestDuration = self.pendingDurationRequests[data.id] == true

        self:SyncActivation(existing)
    else
        local tv = self:CreateTvData(data, replicationMode)

        self.tvs[#self.tvs + 1] = tv
        self:SyncActivation(tv)
    end
end

function TvManager:Remove(id)
    local tv, idx = self:FindById(id)
    if tv and idx then
        self.pendingDurationRequests[id] = nil
        self:DestroyTv(tv)
        table.remove(self.tvs, idx)
    end
end

function TvManager:RemoveByNetId(netId, replicationMode)
    local tv, idx = self:FindByNetId(netId, replicationMode)
    if tv and idx then
        self.pendingDurationRequests[tv.id] = nil
        self:DestroyTv(tv)
        table.remove(self.tvs, idx)
    end
end

function TvManager:LoadAll(list, routingBucket)
    for i = #self.tvs, 1, -1 do
        if self.tvs[i].replicationMode == 'event' and not self.tvs[i].globalScope then
            self.pendingDurationRequests[self.tvs[i].id] = nil
            self:DestroyTv(self.tvs[i])
            table.remove(self.tvs, i)
        end
    end

    self:SetActiveBucket(routingBucket)

    for i = 1, #list do
        local data = list[i]
        self:AddOrUpdate(data, 'event')
    end
end

function TvManager:RequestDuration(id)
    self.pendingDurationRequests[id] = true

    local tv = self:FindById(id)
    if not tv then
        return
    end

    tv.requestDuration = true

    if tv.videoLoaded then
        self:DestroyDui(tv)
    end
end

function TvManager:MarkDurationReported(id)
    self.pendingDurationRequests[id] = nil

    local tv = self:FindById(id)
    if tv then
        tv.requestDuration = false
    end
end

function TvManager:Clear()
    for i = #self.tvs, 1, -1 do
        self.pendingDurationRequests[self.tvs[i].id] = nil
        self:DestroyTv(self.tvs[i])
    end
    table.wipe(self.tvs)
end

function TvManager:IsActive(entity)
    return self:FindByEntity(entity) ~= nil
end

function TvManager:SetMaxVolume(entity, maxVolume)
    local tv = self:FindByEntity(entity)
    if tv then
        tv.maxVolume = maxVolume
    end
end

function TvManager:OnDuiReady(duiId)
    for _, entry in pairs(sharedTwitchDuis) do
        if entry.dui and entry.dui.id == duiId then
            entry.ready = true
            return
        end
    end

    for i = 1, #self.tvs do
        local tv = self.tvs[i]
        if tv.dui and tv.dui.id == duiId then
            tv.duiReady = true
            return
        end
    end
end

setmetatable(TvManager, {
    __index = EventBase,
    __call = function(self, ...)
        return TvManager.New()
    end
})

m.TvManager = TvManager
