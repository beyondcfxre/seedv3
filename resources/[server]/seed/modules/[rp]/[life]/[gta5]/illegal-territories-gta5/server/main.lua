if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = Modules.Get('illegal-territories-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local COLLECTION <const> = 'illegal_territories'
local TICK_MS <const> = 5000
local STAFF_PERMISSION <const> = 'manage_illegal'

local ERR <const> = {
    GENERIC = 0x1,
    NOT_IN_CREW = 0x2,
    NO_PERMISSION = 0x3,
    NOT_ALPHA = 0x4,
    IMPOSSIBLE = 0x5,
    NOT_FOUND = 0xE,
}

local function core()
    return Modules.Get('illegal-core-gta5')
end

local function societyMod()
    return Modules.Get('society')
end

local function now()
    return os.time()
end

local holdings = {}

local function holdingOf(territoryId)
    local holding = holdings[territoryId]

    if not holding then
        holding = { id = territoryId, influences = {}, capturing = {} }
        holdings[territoryId] = holding
    end

    holding.influences = holding.influences or {}
    holding.capturing = holding.capturing or {}

    return holding
end

local function save(territoryId)
    local holding = holdings[territoryId]

    if holding and DB and DB.IsReady() then
        local doc = {
            id = territoryId,
            ownerOrgId = holding.ownerOrgId,
            protectedUntil = holding.protectedUntil,
            influences = holding.influences,
            capturing = holding.capturing,
            nextIncomeAt = holding.nextIncomeAt,
            attack = holding.attack and {
                attackerOrgId = holding.attack.attackerOrgId,
                defenderOrgId = holding.attack.defenderOrgId,
                startedAt = holding.attack.startedAt,
                endsAt = holding.attack.endsAt,
                scores = holding.attack.scores,
            } or nil,
        }

        DB.Set(COLLECTION, territoryId, doc)
    end
end

local function reindex()
    local owners, influences, captures, attacks = {}, {}, {}, {}

    for territoryId, holding in pairs(holdings) do
        if holding.ownerOrgId then
            owners[territoryId] = { orgId = holding.ownerOrgId, protectedUntil = holding.protectedUntil }
        end

        influences[territoryId] = holding.influences

        if next(holding.capturing) then
            captures[territoryId] = holding.capturing
        end

        if holding.attack then
            attacks[territoryId] = holding.attack
        end
    end

    m.Owners, m.Influences, m.Captures, m.Attacks = owners, influences, captures, attacks
end

local function orgNode(orgId)
    local illegal = core()
    return illegal and illegal.GetOrganizationNode and illegal.GetOrganizationNode(orgId) or nil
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

function m.HasOrganization(orgId)
    return type(orgId) == 'string' and orgNode(orgId) ~= nil
end

function m.GetOrgHQ(orgId)
    local node = orgNode(orgId)
    return node and (toVec3(node.recruiter) or toVec3(node.stash)) or nil
end

local function orgLabel(orgId)
    local node = orgNode(orgId)
    return node and node.orgLabel or nil
end

local function organizationsView()
    local illegal = core()
    local colours = Modules.Get('colours')
    local list = {}

    for _, node in ipairs(illegal and illegal.GetOrganizationNodes() or {}) do
        local hq = toVec3(node.recruiter) or toVec3(node.stash)
        local colour = colours and colours.GetColour and colours.GetColour(node.colourIndex) or nil

        if type(colour) ~= 'table' then
            colour = nil
        end

        list[node.nodeId] = {
            id = node.nodeId,
            name = node.orgLabel or 'Organisation',
            hq = hq and { x = hq.x, y = hq.y, z = hq.z } or nil,
            colour = colour and colour.rgbFormat or nil,
            blipColour = colour and colour.blipColour or nil,
            crest = node.crest,
        }
    end

    return list
end

local function orgPlayers(orgId)
    local illegal = core()
    return illegal and illegal.GetOrganizationOnlinePlayers and illegal.GetOrganizationOnlinePlayers(orgId) or {}
end

local function emitToOrg(orgId, eventName, ...)
    for _, player in ipairs(orgPlayers(orgId)) do
        m:EmitClient(eventName, player.source, ...)
    end
end

local function isStaff(player)
    if not player then
        return false
    end

    if player:IsOwner() then
        return true
    end

    local admin = Modules.Get('admin')
    return admin ~= nil and admin.HasPermission ~= nil and admin.HasPermission(player, STAFF_PERMISSION) == true
end

local function actingOrg(player)
    local illegal = core()
    local crew = illegal and illegal.GetPlayerCrew and illegal.GetPlayerCrew(player)

    if not crew or type(crew.extra) ~= 'table' or not crew.extra.orgId then
        return nil, ERR.NOT_IN_CREW
    end

    if not crew.extra.isPrincipal then
        return nil, ERR.NOT_ALPHA
    end

    local societies = societyMod()

    if not societies or not societies.Can(player, crew.id, CFG.CrewMemberManagePermission) then
        return nil, ERR.NO_PERMISSION
    end

    return crew.extra.orgId
end

local function attackZonesOf(territoryId)
    local territory = m.GetCfgTerritoryById(territoryId)
    local editor = Modules.Get('world-editor')
    local zones = {}

    if not territory or not editor then
        return zones
    end

    for _, node in ipairs(editor.GetNodesOfType('territory-attack-zones') or {}) do
        local coords = toVec3(node.coords)

        if coords and not node.nodeDisabled and Utils.Math.IsPointInPolygon(coords, territory.polygon) then
            zones[#zones + 1] = { pos = { x = coords.x, y = coords.y, z = coords.z }, radius = tonumber(node.radius) or CFG.AttackZoneDefaultRadius }
        end
    end

    return zones
end

function m.HasAttackZones(territoryId)
    return #attackZonesOf(territoryId) > 0
end

local function capturingList(holding)
    local list = {}

    for orgId in pairs(holding.capturing) do
        list[#list + 1] = orgId
    end

    table.sort(list)
    return list
end

local function attackView(attack)
    if not attack then
        return false
    end

    local zones = {}

    for i, zone in ipairs(attack.zones or {}) do
        zones[i] = {
            pos = zone.pos,
            radius = zone.radius,
            holderOrgId = zone.holderOrgId or false,
            capturingOrgId = zone.capturingOrgId or false,
            progress = math.floor(zone.progress or 0),
        }
    end

    local captureProgress, zoneOwners = {}, {}
    for i, zone in ipairs(zones) do
        captureProgress[i] = zone.progress
        zoneOwners[i] = zone.holderOrgId or attack.defenderOrgId
    end

    return {
        attackerOrgId = attack.attackerOrgId,
        defenderOrgId = attack.defenderOrgId,
        startedAt = attack.startedAt,
        endsAt = attack.endsAt,
        scores = attack.scores or {},
        zones = zones,
        captureProgress = captureProgress,
        zoneOwners = zoneOwners,
    }
end

local function mapZonesOf(territoryId)
    local list = {}

    for i, zone in ipairs(attackZonesOf(territoryId)) do
        list[i] = { x = zone.pos.x, y = zone.pos.y }
    end

    return list
end

local function holdingView(territoryId)
    local holding = holdingOf(territoryId)
    local claimEndsAt = nil

    if not holding.ownerOrgId and next(holding.capturing) then
        for _, startedAt in pairs(holding.capturing) do
            local endsAt = startedAt + CFG.NeutralClaimDuration
            claimEndsAt = claimEndsAt and math.min(claimEndsAt, endsAt) or endsAt
        end
    end

    local mapZones = mapZonesOf(territoryId)

    return {
        ownerOrgId = holding.ownerOrgId or false,
        protectedUntil = holding.protectedUntil or false,
        influences = holding.influences,
        capturing = capturingList(holding),
        claimEndsAt = claimEndsAt or false,
        neutralClaimEndsAt = claimEndsAt or false,
        attack = attackView(holding.attack),
        zones = mapZones,
        hasAttackZones = #mapZones > 0,
        nextIncomeAt = holding.nextIncomeAt or false,
    }
end

local function allHoldingsView()
    local view = {}

    for _, territory in ipairs(CFG.Territories or {}) do
        view[territory.id] = holdingView(territory.id)
    end

    return view
end

local function zoneStatuses()
    local statuses = {}

    for territoryId, holding in pairs(holdings) do
        if holding.attack then
            statuses[territoryId] = 'war'
        elseif next(holding.capturing) then
            statuses[territoryId] = 'claim'
        end
    end

    return statuses
end

local function attackZonesByTerritory()
    local list = {}

    for territoryId, holding in pairs(holdings) do
        if holding.attack then
            list[territoryId] = holding.attack.zones
        end
    end

    return list
end

local function publish(territoryId)
    reindex()
    save(territoryId)

    local holding = holdingOf(territoryId)
    GlobalState['IllegalTerritoryOwner:' .. territoryId] = holding.ownerOrgId and orgLabel(holding.ownerOrgId) or nil

    m:EmitClient('setHolding', -1, territoryId, holdingView(territoryId))
    m:EmitClient('zoneStatuses', -1, zoneStatuses())
end

local function snapshotFor(player)
    local orgId = nil
    local canManage = false

    if player then
        local acting, err = actingOrg(player)
        orgId = acting or (core() and core().GetPlayerOrgId and core().GetPlayerOrgId(player)) or nil
        canManage = acting ~= nil and err == nil
    end

    return {
        organizations = organizationsView(),
        holdings = allHoldingsView(),
        playerOrgId = orgId or false,
        canManage = canManage,
        isStaff = isStaff(player),
    }
end

local lastLossNotice = {}

function m.AddActivityInfluence(territoryId, orgId, amount, common)
    local territory = m.GetCfgTerritoryById(territoryId)
    amount = math.floor(tonumber(amount) or 0)

    if not territory or not m.HasOrganization(orgId) or amount <= 0 then
        return 0
    end

    local holding = holdingOf(territoryId)

    if not common and holding.ownerOrgId ~= orgId and not holding.capturing[orgId] then
        return 0
    end

    local max = CFG.MaxInfluencePerTerritory
    local influences = holding.influences
    local current = influences[orgId] or 0
    amount = math.min(amount, max - current)

    if amount <= 0 then
        return 0
    end

    influences[orgId] = current + amount

    local total = 0

    for _, points in pairs(influences) do
        total = total + points
    end

    local over = total - max

    if over > 0 then
        local othersTotal = total - influences[orgId]

        for otherId, points in pairs(influences) do
            if otherId ~= orgId and othersTotal > 0 then
                local loss = math.ceil(over * points / othersTotal)
                influences[otherId] = math.max(0, points - loss)

                if influences[otherId] == 0 then
                    influences[otherId] = nil
                end

                local key = territoryId .. ':' .. otherId

                if not lastLossNotice[key] or now() - lastLossNotice[key] > 600 then
                    lastLossNotice[key] = now()
                    emitToOrg(otherId, 'influenceLost', territoryId)
                end
            end
        end
    end

    publish(territoryId)

    return amount
end

function m.SpreadRumor(orgId, coords, rumorKey, common)
    local territory = coords and m.GetTerritoryAtCoords(coords)

    if not territory then
        return
    end

    local holding = holdingOf(territory.id)

    if holding.ownerOrgId and holding.ownerOrgId ~= orgId then
        emitToOrg(holding.ownerOrgId, 'rumor', rumorKey or 'illegal_territories_rumor_activity', territory.id, { x = coords.x, y = coords.y, z = coords.z })
    end
end

local function setOwner(territoryId, orgId)
    local holding = holdingOf(territoryId)

    holding.ownerOrgId = orgId
    holding.protectedUntil = orgId and (now() + CFG.AttackProtectionDuration) or nil
    holding.capturing = {}
    holding.attack = nil
    holding.nextIncomeAt = orgId and (now() + CFG.TerritoryIncomeInterval) or nil
end

local function finishNeutralClaims()
    for territoryId, holding in pairs(holdings) do
        if not holding.ownerOrgId and not holding.attack and next(holding.capturing) then
            local firstStart = nil

            for _, startedAt in pairs(holding.capturing) do
                firstStart = firstStart and math.min(firstStart, startedAt) or startedAt
            end

            if firstStart and now() >= firstStart + CFG.NeutralClaimDuration then
                local winner, best = nil, -1

                for orgId in pairs(holding.capturing) do
                    local points = holding.influences[orgId] or 0

                    if points > best and m.HasOrganization(orgId) then
                        winner, best = orgId, points
                    end
                end

                setOwner(territoryId, winner)
                publish(territoryId)

                if winner then
                    m:EmitClient('alert', -1, 'neutralClaimed', territoryId, winner)
                end
            end
        end
    end
end

local function payIncomes()
    local illegal = core()
    local societies = societyMod()

    if not illegal or not societies then
        return
    end

    for _, territory in ipairs(CFG.Territories or {}) do
        local holding = holdings[territory.id]

        if holding and holding.ownerOrgId and holding.nextIncomeAt and now() >= holding.nextIncomeAt then
            local crew = illegal.GetPrincipalCrew(holding.ownerOrgId)

            if crew and (territory.passiveIncome or 0) > 0 then
                societies.AddTreasury(crew.id, territory.passiveIncome, 'territory_income')
            end

            holding.nextIncomeAt = now() + CFG.TerritoryIncomeInterval
            save(territory.id)
        end
    end
end

local function startAttack(territoryId, attackerOrgId)
    local holding = holdingOf(territoryId)
    local zones = attackZonesOf(territoryId)

    for _, zone in ipairs(zones) do
        zone.progress = 0
    end

    holding.attack = {
        attackerOrgId = attackerOrgId,
        defenderOrgId = holding.ownerOrgId,
        startedAt = now(),
        endsAt = now() + CFG.AttackDuration,
        scores = { [attackerOrgId] = 0, [holding.ownerOrgId] = 0 },
        zones = zones,
        nextScoreAt = now() + CFG.AttackZoneScoreInterval,
    }

    publish(territoryId)
    m:EmitClient('attack:started', -1, territoryId, zones, attackerOrgId)
end

local function endAttack(territoryId, stopped)
    local holding = holdingOf(territoryId)
    local attack = holding.attack

    if not attack then
        return
    end

    if stopped then
        holding.attack = nil
        publish(territoryId)
        m:EmitClient('attack:stopped', -1, territoryId)
        return
    end

    local attackerScore = attack.scores[attack.attackerOrgId] or 0
    local defenderScore = attack.scores[attack.defenderOrgId] or 0
    local winner = attackerScore > defenderScore and attack.attackerOrgId or attack.defenderOrgId

    if winner == attack.attackerOrgId then
        setOwner(territoryId, winner)
    else
        holding.attack = nil
        holding.capturing[attack.attackerOrgId] = nil
        holding.protectedUntil = now() + CFG.AttackProtectionDuration
    end

    publish(territoryId)
    m:EmitClient('attack:ended', -1, territoryId, winner)
end

local function presenceIn(zone, attack)
    local center = vector3(zone.pos.x, zone.pos.y, zone.pos.z)
    local present = {}

    for _, orgId in ipairs({ attack.attackerOrgId, attack.defenderOrgId }) do
        for _, player in ipairs(orgPlayers(orgId)) do
            local ped = GetPlayerPed(player.source)

            if ped ~= 0 and GetEntityHealth(ped) > 0 and #(GetEntityCoords(ped) - center) <= zone.radius then
                present[orgId] = true
                break
            end
        end
    end

    return present
end

local function tickAttack(territoryId, holding, elapsedTicks)
    local attack = holding.attack
    local rate = CFG.AttackZoneCaptureRatePerTick * elapsedTicks
    local decay = CFG.AttackZoneDecayRatePerTick * elapsedTicks

    for zoneIndex, zone in ipairs(attack.zones) do
        local present = presenceIn(zone, attack)
        local attackerIn = present[attack.attackerOrgId] == true
        local defenderIn = present[attack.defenderOrgId] == true
        local alone = attackerIn ~= defenderIn and (attackerIn and attack.attackerOrgId or attack.defenderOrgId) or nil

        if alone and zone.holderOrgId ~= alone then
            if zone.capturingOrgId ~= alone then
                zone.capturingOrgId = alone
                zone.progress = 0
                emitToOrg(attack.attackerOrgId, 'alert', 'zoneCapturing', territoryId, alone, zoneIndex)
                emitToOrg(attack.defenderOrgId, 'alert', 'zoneCapturing', territoryId, alone, zoneIndex)
            end

            zone.progress = math.min(100, (zone.progress or 0) + rate)

            if zone.progress >= 100 then
                zone.holderOrgId = alone
                zone.capturingOrgId = nil
                zone.progress = 0
                emitToOrg(attack.attackerOrgId, 'alert', 'zoneCaptured', territoryId, alone, zoneIndex)
                emitToOrg(attack.defenderOrgId, 'alert', 'zoneCaptured', territoryId, alone, zoneIndex)
            end
        elseif not attackerIn and not defenderIn and zone.capturingOrgId then
            zone.progress = math.max(0, (zone.progress or 0) - decay)

            if zone.progress <= 0 then
                zone.capturingOrgId = nil
            end
        end
    end

    if now() >= attack.nextScoreAt then
        attack.nextScoreAt = now() + CFG.AttackZoneScoreInterval

        for _, zone in ipairs(attack.zones) do
            if zone.holderOrgId then
                attack.scores[zone.holderOrgId] = (attack.scores[zone.holderOrgId] or 0) + 1
            end
        end

        save(territoryId)
    end

    m:EmitClient('attack:tick', -1, territoryId, attackView(attack))
end

m:OnNetCb('watchTerritories', function(playerId, reply, state)
    local player = SEED.GetPlayer(playerId)

    if not player or state ~= true then
        return reply(nil)
    end

    reply(snapshotFor(player))
end)

local lastActionAt = {}

local function orgAction(playerId, reply, territoryId, run)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(ERR.GENERIC)
    end

    if lastActionAt[playerId] and GetGameTimer() - lastActionAt[playerId] < 1500 then
        return reply(ERR.GENERIC)
    end

    lastActionAt[playerId] = GetGameTimer()

    local orgId, err = actingOrg(player)

    if not orgId then
        return reply(err)
    end

    if type(territoryId) ~= 'string' or not m.GetCfgTerritoryById(territoryId) then
        return reply(ERR.NOT_FOUND)
    end

    reply(run(orgId))
end

m:OnNetCb('startCapture', function(playerId, reply, territoryId)
    orgAction(playerId, reply, territoryId, function(orgId)
        local err = m.CanStartCapture(territoryId, orgId)

        if err then
            return err
        end

        local holding = holdingOf(territoryId)
        holding.capturing[orgId] = now()
        publish(territoryId)

        m:EmitClient('alert', -1, 'contestStarted', territoryId, orgId)

        return nil
    end)
end)

m:OnNetCb('cancelCapture', function(playerId, reply, territoryId)
    orgAction(playerId, reply, territoryId, function(orgId)
        local err = m.CanCancelCapture(territoryId, orgId)

        if err then
            return err
        end

        local holding = holdingOf(territoryId)
        holding.capturing[orgId] = nil
        publish(territoryId)

        return nil
    end)
end)

m:OnNetCb('startAttack', function(playerId, reply, territoryId)
    orgAction(playerId, reply, territoryId, function(orgId)
        local err = m.CanStartAttack(territoryId, orgId)

        if err then
            return err
        end

        startAttack(territoryId, orgId)
        return nil
    end)
end)

local function staffAction(playerId, reply, territoryId, run)
    local player = SEED.GetPlayer(playerId)

    if not isStaff(player) then
        return reply(ERR.NO_PERMISSION)
    end

    if type(territoryId) ~= 'string' or not m.GetCfgTerritoryById(territoryId) then
        return reply(ERR.NOT_FOUND)
    end

    reply(run(holdingOf(territoryId), player))
end

m:OnNetCb('admin:claimTerritory', function(playerId, reply, territoryId, orgId)
    staffAction(playerId, reply, territoryId, function()
        if not m.HasOrganization(orgId) then
            return ERR.NOT_FOUND
        end

        setOwner(territoryId, orgId)
        publish(territoryId)
        return nil
    end)
end)

m:OnNetCb('admin:releaseTerritory', function(playerId, reply, territoryId)
    staffAction(playerId, reply, territoryId, function()
        setOwner(territoryId, nil)
        publish(territoryId)
        return nil
    end)
end)

m:OnNetCb('admin:addInfluence', function(playerId, reply, territoryId, orgId, percent)
    staffAction(playerId, reply, territoryId, function()
        percent = tonumber(percent)

        if not m.HasOrganization(orgId) or not percent then
            return ERR.GENERIC
        end

        local points = math.floor(CFG.MaxInfluencePerTerritory * percent / 100)

        if points >= 0 then
            m.AddActivityInfluence(territoryId, orgId, points, true)
        else
            local holding = holdingOf(territoryId)
            holding.influences[orgId] = math.max(0, (holding.influences[orgId] or 0) + points)
            publish(territoryId)
        end

        return nil
    end)
end)

m:OnNetCb('admin:startAttack', function(playerId, reply, territoryId, orgId)
    staffAction(playerId, reply, territoryId, function(holding)
        if not m.HasOrganization(orgId) or not holding.ownerOrgId or holding.ownerOrgId == orgId or holding.attack then
            return ERR.IMPOSSIBLE
        end

        if not m.HasAttackZones(territoryId) then
            return 0xD
        end

        startAttack(territoryId, orgId)
        return nil
    end)
end)

m:OnNetCb('admin:addAttackScore', function(playerId, reply, territoryId, orgId, points)
    staffAction(playerId, reply, territoryId, function(holding)
        if not holding.attack or not holding.attack.scores[orgId] then
            return ERR.IMPOSSIBLE
        end

        holding.attack.scores[orgId] = math.max(0, holding.attack.scores[orgId] + math.floor(tonumber(points) or 0))
        save(territoryId)
        m:EmitClient('attack:tick', -1, territoryId, attackView(holding.attack))
        return nil
    end)
end)

m:OnNetCb('admin:giveAttackZone', function(playerId, reply, territoryId, orgId, zoneIndex)
    staffAction(playerId, reply, territoryId, function(holding)
        local zone = holding.attack and holding.attack.zones[math.floor(tonumber(zoneIndex) or 0)]

        if not zone or not holding.attack.scores[orgId] then
            return ERR.IMPOSSIBLE
        end

        zone.holderOrgId = orgId
        zone.capturingOrgId = nil
        zone.progress = 0
        m:EmitClient('attack:tick', -1, territoryId, attackView(holding.attack))
        return nil
    end)
end)

m:OnNetCb('admin:stopAttack', function(playerId, reply, territoryId)
    staffAction(playerId, reply, territoryId, function(holding)
        if not holding.attack then
            return ERR.IMPOSSIBLE
        end

        endAttack(territoryId, true)
        return nil
    end)
end)

local function load()
    for _, doc in pairs(DB.All(COLLECTION) or {}) do
        if type(doc) == 'table' and doc.id and m.GetCfgTerritoryById(doc.id) then
            local holding = holdingOf(doc.id)

            holding.ownerOrgId = doc.ownerOrgId
            holding.protectedUntil = doc.protectedUntil
            holding.influences = doc.influences or {}
            holding.capturing = doc.capturing or {}
            holding.nextIncomeAt = doc.nextIncomeAt

            if doc.attack and doc.attack.endsAt and doc.attack.endsAt > now() then
                holding.attack = {
                    attackerOrgId = doc.attack.attackerOrgId,
                    defenderOrgId = doc.attack.defenderOrgId,
                    startedAt = doc.attack.startedAt,
                    endsAt = doc.attack.endsAt,
                    scores = doc.attack.scores or {},
                    zones = attackZonesOf(doc.id),
                    nextScoreAt = now() + CFG.AttackZoneScoreInterval,
                }
            end
        end
    end

    reindex()

    for territoryId, holding in pairs(holdings) do
        GlobalState['IllegalTerritoryOwner:' .. territoryId] = holding.ownerOrgId and orgLabel(holding.ownerOrgId) or nil
    end
end

SEED.On('player:characterSelected', function(player)
    SetTimeout(5000, function()
        if not SEED.GetPlayer(player.source) then
            return
        end

        m:EmitClient('snapshot', player.source, snapshotFor(player))
        m:EmitClient('attack:sync', player.source, zoneStatuses(), attackZonesByTerritory())
    end)
end)

SEED.On('player:dropped', function(player)
    lastActionAt[player.source] = nil
end)

m:OnStart(function()
    CreateThread(function()
        while not DB or not DB.IsReady() do
            Wait(500)
        end

        Wait(3000)

        local ok, err = pcall(load)

        if not ok then
            IO.Warn(('illegal-territories-gta5: holdings not loaded: %s'):format(tostring(err)))
        end

        local lastTick = GetGameTimer()

        while true do
            Wait(TICK_MS)

            local elapsedTicks = (GetGameTimer() - lastTick) / (CFG.AttackZoneTickIntervalMs or 1000)
            lastTick = GetGameTimer()

            local tickOk, tickErr = pcall(function()
                finishNeutralClaims()
                payIncomes()

                for territoryId, holding in pairs(holdings) do
                    if holding.attack then
                        if now() >= holding.attack.endsAt then
                            endAttack(territoryId, false)
                        else
                            tickAttack(territoryId, holding, elapsedTicks)
                        end
                    end
                end
            end)

            if not tickOk then
                IO.Warn(('illegal-territories-gta5: tick failed: %s'):format(tostring(tickErr)))
            end
        end
    end)

    IO.Debug('illegal-territories-gta5: server ready')
end)
