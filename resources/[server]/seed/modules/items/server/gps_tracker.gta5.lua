--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CFG = m:CFG()

local SLOP <const> = 2000

m.Trackers = m.Trackers or {}

local nextTrackerId = 0

local function loadTrackers()
    local documents = DB.All('gps_trackers')

    for id, tracker in pairs(documents) do
        local numericId = math.tointeger(tonumber(tracker.id) or id)

        if numericId and (tracker.expiresAt or 0) > os.time() then
            m.Trackers[numericId] = tracker

            if numericId > nextTrackerId then
                nextTrackerId = numericId
            end
        else
            DB.Delete('gps_trackers', id)
        end
    end
end

local function countActiveTrackers(characterId)
    local count = 0

    for _, tracker in pairs(m.Trackers) do
        if tracker.ownerCharacterId == characterId and (tracker.expiresAt or 0) > os.time() then
            count = count + 1
        end
    end

    return count
end

local function trackersFor(characterId)
    local trackers = {}
    local now = os.time()

    for id, tracker in pairs(m.Trackers) do
        if tracker.ownerCharacterId == characterId and (tracker.expiresAt or 0) > now then
            local coords = vector3(tracker.coords.x, tracker.coords.y, tracker.coords.z)

            trackers[#trackers + 1] = {
                id = id,
                label = tracker.label or 'Tracker',
                coords = coords,
                signalLost = tracker.signalLost == true,
            }
        end
    end

    table.sort(trackers, function(a, b)
        return a.id < b.id
    end)

    return trackers
end

local function sync(player)
    m:EmitClient('gpsTracker:sync', player.source, trackersFor(player:GetCharacterId()), {})
end

local function saveTracker(player, tracker)
    DB.Set('gps_trackers', tostring(tracker.id), tracker)

    for _, other in pairs(SEED.GetPlayers()) do
        if other:GetCharacterId() == tracker.ownerCharacterId then
            sync(other)
        end
    end
end

S.Register('gps_tracker', i18n('gps_tracker'), {
    category = 'device',
    icon = 'gps_tracker',
    weight = 0.2,
    isUnique = true
})

m:OnNetCb('gpsTracker:beginInstall', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return reply(false)
    end

    if player:GetSession('gpsTracker:pending') then
        return reply(false)
    end

    if not S.HasItem(player, CFG.GpsTracker.ItemName or 'gps_tracker', 1) then
        return reply(false)
    end

    if countActiveTrackers(player:GetCharacterId()) >= (CFG.GpsTracker.MaxActivePerCharacter or 3) then
        player:Notify(i18n('items_gps_tracker_max'))
        return reply(false)
    end

    local entity = S.GetEntity(netId)

    if not entity or GetEntityType(entity) ~= 2 then
        return reply(false)
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > (CFG.GpsTracker.MaxInstallDistance or 5.0) then
        return reply(false)
    end

    player:SetSession('gpsTracker:pending', {
        netId = netId,
        startedAt = GetGameTimer(),
    })

    reply(true)
end)

m:OnNet('gpsTracker:cancelInstall', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('gpsTracker:pending')
    end
end)

m:OnNet('gpsTracker:finishInstall', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local pending = player and player:GetSession('gpsTracker:pending')

    if not player or not pending then
        return
    end

    player:ClearSession('gpsTracker:pending')

    if GetGameTimer() - pending.startedAt < (CFG.GpsTracker.MinInstallTime or 8000) - SLOP then
        return
    end

    local item = S.FindItem(player, nil, CFG.GpsTracker.ItemName or 'gps_tracker')

    if not item then
        return
    end

    local entity = S.GetEntity(pending.netId)

    if not entity then
        player:Notify(i18n('items_gps_tracker_gone'))
        return
    end

    local coords = GetEntityCoords(entity)

    if #(player:GetCoords() - coords) > (CFG.GpsTracker.MaxInstallDistance or 5.0) then
        return
    end

    S.Consume(player, item, 1)

    nextTrackerId = nextTrackerId + 1

    local model = GetEntityModel(entity)
    local label = SEED.GetDisplayNameFromVehicleModel and SEED.GetDisplayNameFromVehicleModel(model) or ('Véhicule %s'):format(GetVehicleNumberPlateText(entity) or '')

    local tracker = {
        id = nextTrackerId,
        ownerCharacterId = player:GetCharacterId(),
        netId = pending.netId,
        label = label,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        createdAt = os.time(),
        expiresAt = os.time() + (CFG.GpsTracker.Duration or 21600),
        signalLost = false,
    }

    m.Trackers[tracker.id] = tracker
    saveTracker(player, tracker)

    player:Notify(i18n('items_gps_tracker_installed'))
    S.Log(player, 'items.gpsTracker.installed', '${actor} a posé un traceur sur ${label}', { label = label })
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    loadTrackers()

    while true do
        Wait(5000)

        local now = os.time()
        local changed = {}

        for id, tracker in pairs(m.Trackers) do
            if (tracker.expiresAt or 0) <= now then
                m.Trackers[id] = nil
                DB.Delete('gps_trackers', tostring(id))
                changed[tracker.ownerCharacterId] = true
            else
                local entity = tracker.netId and S.GetEntity(tracker.netId) or nil

                if entity then
                    local coords = GetEntityCoords(entity)

                    tracker.coords = { x = coords.x, y = coords.y, z = coords.z }
                    tracker.signalLost = false
                end
            end
        end

        for characterId in pairs(changed) do
            for _, player in pairs(SEED.GetPlayers()) do
                if player:GetCharacterId() == characterId then
                    sync(player)
                end
            end
        end
    end
end)

SEED.On('player:characterSelected', function(player)
    sync(player)
end)

SEED.On('player:positionReady', function(player)
    sync(player)
end)
