--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tv-gta5')

local REACH <const> = 8.0
local BIG_SCREEN_REACH <const> = 60.0
local MAX_URL <const> = 512

local tvs = {}
local nextId = 0

local function publicData(tv)
    return {
        id = tv.id,
        coords = tv.coords,
        model = tv.model,
        url = tv.url,
        startedAt = tv.startedAt,
        netId = tv.netId,
        routingBucket = tv.routingBucket,
        globalScope = tv.globalScope
    }
end

local function playersFor(tv)
    local list = {}

    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)

        if tv.globalScope or GetPlayerRoutingBucket(id) == tv.routingBucket then
            list[#list + 1] = id
        end
    end

    return list
end

local function entityOf(tv)
    if not tv.netId then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(tv.netId)

    return entity ~= 0 and DoesEntityExist(entity) and entity or nil
end

local function remove(tv)
    if not tvs[tv.id] then
        return
    end

    tvs[tv.id] = nil

    local entity = entityOf(tv)

    if tv.stateBag and entity then
        Entity(entity).state:set(m.StateBagKey, nil, true)
    else
        for _, id in ipairs(playersFor(tv)) do
            m:EmitClient('tv:remove', id, tv.id)
        end
    end
end

local function publish(tv)
    local entity = entityOf(tv)

    if entity then
        tv.stateBag = true
        Entity(entity).state:set(m.StateBagKey, publicData(tv), true)
        return
    end

    tv.stateBag = false

    for _, id in ipairs(playersFor(tv)) do
        m:EmitClient('tv:sync', id, publicData(tv))
    end
end

local function findAt(coords)
    for _, tv in pairs(tvs) do
        if #(tv.coords - coords) < 0.5 then
            return tv
        end
    end

    return nil
end

m:OnNet('startTv', function(playerId, coords, model, url, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(coords) ~= 'vector3' or type(url) ~= 'string' then
        return
    end

    url = url:gsub('^%s+', ''):gsub('%s+$', '')

    if #url == 0 or #url > MAX_URL or not url:match('^https?://') or url:find('[%s%c<>"\'`\\]') then
        player:Notify('Lien de vidéo invalide (http:// ou https://).')
        return
    end

    model = tonumber(model)

    local config = m.GetTvModelConfig(model)

    if #m.GetTvModelHashes() > 0 and not config then
        return
    end

    local bigScreen = config ~= nil and config.bigScreen == true
    local at = player:GetCoords()

    if not at or not (#(at - coords) <= (bigScreen and BIG_SCREEN_REACH or REACH)) then
        return
    end

    local existing = findAt(coords)

    if existing then
        remove(existing)
    end

    nextId = nextId + 1

    local tv = {
        id = nextId,
        coords = coords,
        model = model,
        url = url,
        startedAt = os.time(),
        netId = tonumber(netId),
        routingBucket = GetPlayerRoutingBucket(playerId),
        globalScope = bigScreen,
        starter = playerId
    }

    tvs[tv.id] = tv
    publish(tv)

    m:EmitClient('tv:requestDuration', playerId, tv.id)
end)

m:OnNet('setTvDuration', function(playerId, tvId, duration)
    local tv = tvs[tonumber(tvId)]
    duration = tonumber(duration)

    if not tv or tv.duration or not duration or duration <= 0 or duration ~= duration or duration == math.huge then
        return
    end

    tv.duration = math.floor(duration)

    local id, startedAt = tv.id, tv.startedAt

    SetTimeout((tv.duration + 3) * 1000, function()
        local current = tvs[id]

        if current and current.startedAt == startedAt then
            remove(current)
        end
    end)
end)

m:OnNet('stopTv', function(playerId, tvId)
    local player = SEED.GetPlayer(playerId)
    local tv = tvs[tonumber(tvId)]

    if not player or not tv then
        return
    end

    local at = player:GetCoords()

    if not at or not (#(at - tv.coords) <= (tv.globalScope and BIG_SCREEN_REACH or REACH)) then
        return
    end

    remove(tv)
end)

local function sendAll(playerId)
    local list, bucket = {}, GetPlayerRoutingBucket(playerId)

    for _, tv in pairs(tvs) do
        if not tv.stateBag and (tv.globalScope or tv.routingBucket == bucket) then
            list[#list + 1] = publicData(tv)
        end
    end

    m:EmitClient('tv:load', playerId, list, bucket)
end

SEED.On('player:characterSelected', function(player)
    if player then
        sendAll(player.source)
    end
end)

local lastBuckets = {}

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(2000)

            for _, id in ipairs(GetPlayers()) do
                id = tonumber(id)

                local bucket = GetPlayerRoutingBucket(id)

                if lastBuckets[id] ~= nil and lastBuckets[id] ~= bucket and next(tvs) then
                    sendAll(id)
                end

                lastBuckets[id] = bucket
            end

            for _, tv in pairs(tvs) do
                if tv.stateBag and not entityOf(tv) then
                    tvs[tv.id] = nil
                end
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    lastBuckets[source] = nil
end)
