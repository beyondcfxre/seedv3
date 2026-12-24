--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prospecting-gta5')
local CFG = m:CFG()

local PROP_SLOT <const> = 13
local DEALER_REACH <const> = 8.0

local spots = {}
local nextSpotId = 0
local zones = {}
local prospectors = {}

local function readZones()
    local editor = Modules.Get('world-editor')
    local nodes = editor and editor.GetNodesOfType and editor.GetNodesOfType('prospecting-zones') or {}
    local list = {}

    for _, node in ipairs(nodes) do
        local c = node.coords

        if not node.nodeDisabled and c and c.x then
            list[node.nodeId] = { coords = vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0), radius = tonumber(node.radius) or 200.0, spotCount = tonumber(node.spotCount) or 10, loot = node.loot or 'beach' }
        end
    end

    if next(list) == nil and #nodes == 0 then
        for _, zone in ipairs(CFG.Zones or {}) do
            list['cfg:' .. zone.name] = { coords = zone.coords, radius = zone.radius, spotCount = zone.spotCount, loot = zone.loot }
        end
    end

    return list
end

local function lifetime()
    return GetGameTimer() + CFG.SpotLifetimeMs + math.random(0, CFG.SpotLifetimeJitterMs)
end

local function bury(zoneId, zone)
    local angle = math.random() * math.pi * 2
    local distance = math.sqrt(math.random()) * zone.radius

    nextSpotId = nextSpotId + 1
    spots[nextSpotId] = {
        id = nextSpotId,
        zone = zoneId,
        x = zone.coords.x + math.cos(angle) * distance,
        y = zone.coords.y + math.sin(angle) * distance,
        z = zone.coords.z,
        difficulty = (CFG.DefaultDifficulty or 1.0) * (1.0 + math.random() * 0.5),
        expiresAt = lifetime()
    }
end

local function countSpots(zoneId)
    local count = 0

    for _, spot in pairs(spots) do
        if spot.zone == zoneId then
            count = count + 1
        end
    end

    return count
end

local function forgetSpot(spotId)
    spots[spotId] = nil

    for playerId, session in pairs(prospectors) do
        if session.sent[spotId] then
            session.sent[spotId] = nil
            m:EmitClient('spots', playerId, {}, { spotId }, false)
        end
    end
end

local function refreshZones()
    local fresh = readZones()
    local nowMs = GetGameTimer()

    for zoneId in pairs(zones) do
        if not fresh[zoneId] then
            for spotId, spot in pairs(spots) do
                if spot.zone == zoneId then
                    forgetSpot(spotId)
                end
            end

            zones[zoneId] = nil
        end
    end

    for zoneId, zone in pairs(fresh) do
        local known = zones[zoneId]
        zone.respawns = known and known.respawns or {}
        zones[zoneId] = zone

        for spotId, spot in pairs(spots) do
            if spot.zone == zoneId and nowMs >= spot.expiresAt then
                forgetSpot(spotId)
            end
        end

        local pending = 0

        for i = #zone.respawns, 1, -1 do
            if nowMs >= zone.respawns[i] then
                table.remove(zone.respawns, i)
            else
                pending = pending + 1
            end
        end

        for _ = countSpots(zoneId) + pending + 1, zone.spotCount do
            bury(zoneId, zone)
        end
    end
end

local function setDetector(playerId, on)
    local bag = Player(playerId).state
    local key = ('netAttachedEntity:%d'):format(PROP_SLOT)

    if not on then
        bag:set(key, nil, true)
        return
    end

    local attach = CFG.DetectorAttach

    bag:set(key, SEED.PackNetAttachedEntity({
        id = 0x4E000000 + playerId,
        type = 3,
        group = CFG.DetectorGroup,
        model = CFG.DetectorModel,
        state = 0,
        attach = { boneTag = attach.boneTag, offset = attach.offset, rotation = attach.rotation, rotOrder = 2, detachWhenDead = true }
    }), true)
end

local function stopSession(playerId, notifyClient)
    if not prospectors[playerId] then
        return
    end

    prospectors[playerId] = nil

    if GetPlayerName(playerId) then
        setDetector(playerId, false)

        if notifyClient then
            m:EmitClient('stop', playerId)
        end
    end
end

local function startSession(player)
    local playerId = player.source

    if GetVehiclePedIsIn(GetPlayerPed(playerId), false) ~= 0 then
        return player:Notify(i18n('generic_error'))
    end

    prospectors[playerId] = { sent = {}, lastDig = 0 }
    setDetector(playerId, true)
    m:EmitClient('start', playerId)
end

local function syncSpots(playerId, session)
    local ped = GetPlayerPed(playerId)

    if ped == 0 then
        return
    end

    local coords = GetEntityCoords(ped)
    local added, removed = {}, {}

    for spotId, spot in pairs(spots) do
        local near = #(vector2(spot.x, spot.y) - vector2(coords.x, coords.y)) <= CFG.SpotSyncRange

        if near and not session.sent[spotId] then
            session.sent[spotId] = true
            added[#added + 1] = { spotId, spot.x, spot.y, spot.difficulty }
        end
    end

    for spotId in pairs(session.sent) do
        local spot = spots[spotId]

        if not spot or #(vector2(spot.x, spot.y) - vector2(coords.x, coords.y)) > CFG.SpotSyncRange + 10.0 then
            session.sent[spotId] = nil
            removed[#removed + 1] = spotId
        end
    end

    if #added > 0 or #removed > 0 then
        m:EmitClient('spots', playerId, added, removed, false)
    end
end

m:OnNet('stop', function(playerId)
    stopSession(playerId, false)
end)

m:OnNet('digStart', function(playerId)
    local session = prospectors[playerId]

    if session then
        session.digStartedAt = GetGameTimer()
    end
end)

local function rollLoot(lootName)
    local loot = CFG.LootTables[lootName] or CFG.LootTables.beach or {}
    local total = 0

    for _, entry in ipairs(loot) do
        total = total + (entry.chance or 0)
    end

    local roll = math.random() * total

    for _, entry in ipairs(loot) do
        roll = roll - (entry.chance or 0)

        if roll <= 0 then
            local amount = type(entry.amount) == 'table' and math.random(entry.amount[1], entry.amount[2]) or (entry.amount or 1)
            return entry.item, amount
        end
    end

    return nil
end

m:OnNetCb('dig', function(playerId, reply, spotId)
    local player = SEED.GetPlayer(playerId)
    local session = prospectors[playerId]
    local spot = spots[tonumber(spotId) or -1]
    local nowMs = GetGameTimer()

    if not player or not session or not spot then
        return reply('generic_error')
    end

    local startedAt = session.digStartedAt
    session.digStartedAt = nil

    if not startedAt or nowMs - startedAt < CFG.DigMinDurationMs or nowMs - startedAt > CFG.DigTimeoutMs then
        return reply('generic_error')
    end

    if nowMs - session.lastDig < CFG.DigCooldownMs then
        return reply('action_repeated_too_fast')
    end

    local coords = GetEntityCoords(GetPlayerPed(playerId))

    if #(vector2(coords.x, coords.y) - vector2(spot.x, spot.y)) > CFG.DigDistance + CFG.DigDistanceTolerance then
        return reply('too_far')
    end

    local itemName, amount = rollLoot(zones[spot.zone] and zones[spot.zone].loot)

    if not itemName then
        return reply('generic_error')
    end

    if not player:AddItem(itemName, amount) then
        return reply('not_enough_space')
    end

    session.lastDig = nowMs

    local zone = zones[spot.zone]

    if zone then
        zone.respawns[#zone.respawns + 1] = nowMs + CFG.RespawnDelayMs + math.random(0, CFG.RespawnJitterMs)
    end

    forgetSpot(spot.id)

    local cfgItem = CFG.Items[itemName]
    reply(nil, { label = cfgItem and i18n(cfgItem.labelKey) or itemName, amount = amount })
end)

m:OnNetCb('sell', function(playerId, reply, nodeId, itemName, amount)
    local player = SEED.GetPlayer(playerId)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode and editor.GetNode(nodeId)
    local cfgItem = CFG.Items[itemName]

    amount = math.floor(tonumber(amount) or 0)

    if not player or not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= 'prospecting-resellers') or not cfgItem or amount <= 0 then
        return reply('generic_error')
    end

    local npc = node.npc

    if type(npc) == 'string' then
        npc = editor.GetNode(npc)
    end

    local c = type(npc) == 'table' and npc.coords

    if c and c.x and #(GetEntityCoords(GetPlayerPed(playerId)) - vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)) > DEALER_REACH then
        return reply('too_far')
    end

    amount = math.min(amount, player:GetItemCount(itemName) or 0)

    if amount <= 0 or not player:RemoveItem(itemName, amount) then
        return reply('prospecting_sell_nothing')
    end

    local eco = Modules.Get('economy')
    local unit = eco and eco.SA and eco.SA(cfgItem.price, eco.AT.LEGAL_EARNINGS) or cfgItem.price

    player:AddCurrency('cash', math.floor(unit * amount), 'prospecting_sell')
    reply(nil)
end)

local function registerItem(name, label, weight, description, icon)
    local item = SEED.GetItem(name)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(name, label, { category = 'misc', icon = icon or name, weight = weight or 0.1, description = description })
    end

    return item
end

m:OnStart(function()
    for name, cfgItem in pairs(CFG.Items or {}) do
        registerItem(name, i18n(cfgItem.labelKey), cfgItem.weight, cfgItem.description, cfgItem.icon)
    end

    local detector = registerItem(CFG.DetectorItem, 'Détecteur de métaux', 2.0, 'Pour chercher des trésors enfouis.')

    if detector and detector.Action then
        detector:Action('use', i18n('use'), nil, function(player)
            if not player or not player.source then
                return
            end

            if prospectors[player.source] then
                stopSession(player.source, true)
            else
                startSession(player)
            end
        end)
    end

    m:Thread(function()
        Wait(5000)

        local lastZones = 0

        while true do
            local nowMs = GetGameTimer()

            if nowMs - lastZones >= CFG.RespawnCheckIntervalMs then
                lastZones = nowMs

                local ok, err = pcall(refreshZones)

                if not ok then
                    IO.Warn(('[prospecting] %s'):format(err))
                end
            end

            for playerId, session in pairs(prospectors) do
                if not GetPlayerName(playerId) then
                    prospectors[playerId] = nil
                elseif (SEED.GetPlayer(playerId) and (SEED.GetPlayer(playerId):GetItemCount(CFG.DetectorItem) or 0) < 1) then
                    stopSession(playerId, true)
                else
                    syncSpots(playerId, session)
                end
            end

            Wait(next(prospectors) and CFG.SectorCheckIntervalMs or CFG.IdleCheckIntervalMs)
        end
    end)
end)

m:OnStop(function()
    for playerId in pairs(prospectors) do
        stopSession(playerId, true)
    end
end)

AddEventHandler('playerDropped', function()
    prospectors[source] = nil
end)
