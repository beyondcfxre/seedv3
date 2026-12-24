local m = Modules.Get('territory-raids-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local netEvents = Modules.Get('net-event')

local spots = {}
local raidsByPlayer = {}

local function now()
    return os.time()
end

local function core()
    return Modules.Get('illegal-core-gta5')
end

local function territories()
    local mod = Modules.Get('illegal-territories-gta5')
    return mod and mod.AddActivityInfluence and mod or nil
end

local function toVec3(value)
    if type(value) == 'table' and value.x then
        return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
    end

    if type(value) == 'vector3' or type(value) == 'vector4' then
        return vector3(value.x, value.y, value.z)
    end

    return nil
end

local function territoryOf(spot)
    local mod = territories()
    return mod and mod.GetTerritoryAtCoords(spot.center) or nil
end

local function ownerOf(spot)
    local mod = territories()
    local territory = territoryOf(spot)
    local owner = territory and mod.Owners[territory.id]

    return owner and owner.orgId or nil
end

local function stateOf(spot)
    return {
        phase = spot.phase,
        seed = spot.seed,
        planStartedAt = spot.planStartedAt,
        downed = spot.downed,
        spawned = spot.spawned,
        ownerId = ownerOf(spot) or false,
    }
end

local function pushState(spot)
    spot.netEvent.data = stateOf(spot)
    spot.netEvent:SendEvent('raid:state', spot.id, spot.netEvent.data)
end

local function resetSpot(spot)
    spot.phase = m.ResidentPhase.CALM
    spot.seed = math.random(1, 0x7FFFFFFF)
    spot.planStartedAt = now()
    spot.downed = {}
    spot.spawned = true
    spot.cooldownUntil = spot.cooldownUntil or 0
end

local function refreshSpots()
    local editor = Modules.Get('world-editor')

    if not editor or not netEvents or not netEvents.NetEvent then
        return
    end

    local seen = {}

    for _, node in ipairs(editor.GetNodesOfType('territory-raid-spots') or {}) do
        local center = toVec3(node.center)

        if center and not node.nodeDisabled then
            local spot = spots[node.nodeId]

            if spot and #(spot.center - center) > 0.1 then
                spot.netEvent:Destroy()
                spot = nil
            end

            if not spot then
                spot = { id = node.nodeId, center = center }
                resetSpot(spot)
                spot.netEvent = netEvents.NetEvent(m.SpotNetEventId(spot.id), center, 0, stateOf(spot), CFG.SpotNearbyDistance)
                spots[spot.id] = spot
            end

            spot.patternId = node.patternId
            spot.name = node.name
            seen[spot.id] = true
        end
    end

    for id, spot in pairs(spots) do
        if not seen[id] and not spot.raid then
            spot.netEvent:Destroy()
            spots[id] = nil
        end
    end
end

local function emitToOrg(orgId, eventName, ...)
    local illegal = core()

    for _, player in ipairs(orgId and illegal and illegal.GetOrganizationOnlinePlayers(orgId) or {}) do
        m:EmitClient(eventName, player.source, ...)
    end
end

local function endRaid(spot, reason)
    local raid = spot.raid

    if not raid then
        return
    end

    spot.raid = nil
    raidsByPlayer[raid.playerId] = nil

    local granted = 0
    local success = reason == m.RaidEndReason.SUCCESS

    if success then
        local mod = territories()
        local territory = territoryOf(spot)

        if mod and territory then
            granted = mod.AddActivityInfluence(territory.id, raid.orgId, CFG.RaidInfluencePoints, true)
        end

        spot.phase = m.ResidentPhase.FLEE
        spot.cooldownUntil = now() + CFG.SpotCooldownAfterSuccess

        SetTimeout(CFG.SpotDespawnDelay * 1000, function()
            if spots[spot.id] == spot and not spot.raid then
                spot.spawned = false
                pushState(spot)
            end
        end)

        SetTimeout(CFG.SpotCooldownAfterSuccess * 1000, function()
            if spots[spot.id] == spot and not spot.raid then
                resetSpot(spot)
                pushState(spot)
            end
        end)
    else
        spot.phase = m.ResidentPhase.CALM
        spot.cooldownUntil = now() + CFG.SpotCooldownAfterFailure
    end

    pushState(spot)

    if SEED.GetPlayer(raid.playerId) then
        m:EmitClient('raidEnded', raid.playerId, reason, granted)
    end

    if raid.defenderOrgId then
        emitToOrg(raid.defenderOrgId, 'defenderClear', { spotId = spot.id, success = success })
    end
end

m:OnNet('attemptRaid', function(playerId, spotId)
    local player = SEED.GetPlayer(playerId)
    local spot = type(spotId) == 'string' and spots[spotId]

    if not player or not spot or spot.raid or raidsByPlayer[playerId] then
        return
    end

    if spot.phase ~= m.ResidentPhase.CALM or not spot.spawned or now() < (spot.cooldownUntil or 0) then
        return
    end

    if #(player:GetCoords() - spot.center) > CFG.RaidZoneRadius then
        return
    end

    local illegal = core()
    local orgId = illegal and illegal.GetPlayerOrgId and illegal.GetPlayerOrgId(player)

    if not orgId then
        return player:Notify(i18n('illegal_territories_err_not_in_crew'))
    end

    local defenderOrgId = ownerOf(spot)

    if defenderOrgId == orgId then
        return
    end

    spot.raid = {
        playerId = playerId,
        orgId = orgId,
        defenderOrgId = defenderOrgId,
        endsAt = now() + CFG.RaidDuration,
    }
    raidsByPlayer[playerId] = spot.id
    spot.phase = m.ResidentPhase.RAID
    pushState(spot)

    m:EmitClient('raidStarted', playerId, CFG.RaidDuration, { x = spot.center.x, y = spot.center.y, z = spot.center.z })

    if defenderOrgId then
        local territory = territoryOf(spot)

        emitToOrg(defenderOrgId, 'defenderAlert', {
            spotId = spot.id,
            center = { x = spot.center.x, y = spot.center.y, z = spot.center.z },
            territoryLabel = territory and territory.label or nil,
        })
    end
end)

m:OnNet('residentDown', function(playerId, spotId, index)
    local spot = type(spotId) == 'string' and spots[spotId]
    index = math.floor(tonumber(index) or 0)

    if not spot or not netEvents.IsSubscribedTo(playerId, spot.netEvent:GetId()) then
        return
    end

    local pattern = m.ResidentPatterns[spot.patternId] or {}

    if index < 1 or index > #pattern or spot.downed[index] then
        return
    end

    spot.downed[index] = true

    if spot.phase == m.ResidentPhase.CALM then
        spot.phase = m.ResidentPhase.FLEE
    end

    local alive = 0

    for i = 1, #pattern do
        if not spot.downed[i] then
            alive = alive + 1
        end
    end

    pushState(spot)

    if alive == 0 and not spot.raid then
        spot.cooldownUntil = now() + CFG.SpotCooldownAfterFailure

        SetTimeout(CFG.SpotCooldownAfterFailure * 1000, function()
            if spots[spot.id] == spot and not spot.raid then
                resetSpot(spot)
                pushState(spot)
            end
        end)
    end
end)

local function tickRaids()
    for _, spot in pairs(spots) do
        local raid = spot.raid

        if raid then
            local player = SEED.GetPlayer(raid.playerId)
            local ped = player and GetPlayerPed(raid.playerId) or 0

            if not player or ped == 0 then
                endRaid(spot, m.RaidEndReason.DISCONNECTED)
            elseif GetEntityHealth(ped) <= 0 then
                endRaid(spot, m.RaidEndReason.DIED)
            elseif #(GetEntityCoords(ped) - spot.center) > CFG.RaidZoneRadius then
                endRaid(spot, m.RaidEndReason.LEFT_ZONE)
            elseif now() >= raid.endsAt then
                endRaid(spot, m.RaidEndReason.SUCCESS)
            end
        elseif spot.phase == m.ResidentPhase.FLEE and spot.spawned and now() >= (spot.cooldownUntil or 0) and next(spot.downed) then
            resetSpot(spot)
            pushState(spot)
        end
    end
end

SEED.On('player:dropped', function(player)
    local spotId = raidsByPlayer[player.source]

    if spotId and spots[spotId] then
        endRaid(spots[spotId], m.RaidEndReason.DISCONNECTED)
    end
end)

m:OnStart(function()
    CreateThread(function()
        Wait(8000)

        local lastRefresh = 0

        while true do
            if GetGameTimer() - lastRefresh > 60000 then
                lastRefresh = GetGameTimer()
                pcall(refreshSpots)
            end

            local ok, err = pcall(tickRaids)

            if not ok then
                IO.Warn(('territory-raids-gta5: tick failed: %s'):format(tostring(err)))
            end

            Wait(CFG.RaidTickInterval or 1000)
        end
    end)

    IO.Debug('territory-raids-gta5: server ready')
end)
