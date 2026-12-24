local m = Modules.Get('illegal-events-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local STAFF_PERMISSION <const> = 'access_admin_menu'
local DEFAULT_STOLEN_VEHICLE_VALUE <const> = 75000

function m.ToVec3(value)
    if value == nil then
        return nil
    end

    local x, y, z = tonumber(value.x), tonumber(value.y), tonumber(value.z)

    if not x or not y then
        return nil
    end

    return vector3(x, y, z or 0.0)
end

function m.ToVec4(value)
    local v = m.ToVec3(value)
    return v and vector4(v.x, v.y, v.z, tonumber(value.w) or 0.0) or nil
end

local knownModels = {}

local function rememberModel(name)
    if type(name) == 'string' and name ~= '' then
        knownModels[GetHashKey(name) & 0xFFFFFFFF] = name
        knownModels[GetHashKey(name)] = name
    end
end

for _, name in ipairs({
    'mp_m_bogdangoon', 'g_m_m_armboss_01', 'g_m_m_chiboss_01', 'g_m_y_mexgoon_03', 'g_m_m_korboss_01',
    'a_m_y_busicas_01', 'a_m_m_business_01', 'a_f_y_business_02', 'a_m_y_business_03', 'a_f_m_bevhills_01',
    'a_m_m_prolhost_01', 'g_m_y_lost_01', 'g_m_y_famca_01', 'a_m_m_hillbilly_01', 's_m_m_highsec_01',
    's_m_m_highsec_02', 's_m_m_chemsec_01',
}) do
    rememberModel(name)
end

for _, eventCfg in ipairs(CFG.Events or {}) do
    for _, mission in ipairs(eventCfg.extra and eventCfg.extra.missions or {}) do
        rememberModel(mission.criminalNpcModel)

        for _, role in ipairs({ mission.criminal, mission.victim }) do
            for _, name in ipairs(role and role.models or {}) do
                rememberModel(name)
            end
        end
    end
end

function m.ModelName(model, fallback)
    if type(model) == 'string' and model ~= '' then
        return model
    end

    return knownModels[tonumber(model) or -1] or fallback
end

function m.GetEventCfg(eventType)
    for index, eventCfg in ipairs(CFG.Events or {}) do
        if eventCfg.type == eventType then
            return eventCfg, index
        end
    end

    return nil
end

local function editorNodes(nodeType)
    local editor = Modules.Get('world-editor')
    local list = {}

    for _, node in ipairs(editor and nodeType and editor.GetNodesOfType(nodeType) or {}) do
        if not node.nodeDisabled then
            list[#list + 1] = node
        end
    end

    return list
end

function m.GetRandomMission(autoEventType, getWeight)
    local pool, total = {}, 0

    for _, node in ipairs(editorNodes(m.MissionNodeTypes[autoEventType])) do
        local weight = getWeight and getWeight(node) or 1

        if weight > 0 then
            total = total + weight
            pool[#pool + 1] = { node = node, weight = weight }
        end
    end

    if #pool == 0 then
        return nil
    end

    local roll = math.random() * total

    for _, entry in ipairs(pool) do
        roll = roll - entry.weight

        if roll <= 0 then
            return entry.node
        end
    end

    return pool[#pool].node
end

function m.GetRandomNode(nodeTypes, canPick)
    local pool = {}

    for _, nodeType in ipairs(nodeTypes) do
        for _, node in ipairs(editorNodes(nodeType)) do
            if not canPick or canPick(node) then
                pool[#pool + 1] = { node = node, nodeType = nodeType }
            end
        end
    end

    if #pool == 0 then
        return nil
    end

    local entry = pool[math.random(#pool)]
    return entry.node, entry.nodeType, entry.node
end

m.DeliveryZones = {}

function m.RefreshDeliveryZones()
    local netEvents = Modules.Get('net-event')

    if not netEvents or not netEvents.NetEvent then
        return
    end

    local seen = {}

    for _, nodeType in pairs(m.StealVehicleDeliveryNodeTypes) do
        for _, node in ipairs(editorNodes(nodeType)) do
            local buyer = type(node.buyer) == 'table' and node.buyer or nil
            local coords = buyer and m.ToVec3(buyer.coords)

            if coords then
                local entry = m.DeliveryZones[node.nodeId]

                if entry and #(entry.zone.coords - coords) > 0.1 and (entry.zone.state or 0) == m.StealVehicleDeliveryStates.IDLE then
                    entry.zone:Destroy()
                    entry = nil
                end

                if not entry then
                    entry = {
                        zone = netEvents.NetEvent(m.STEAL_VEHICLE_DELIVERY_ZONE_PREFIX .. node.nodeId, coords, m.StealVehicleDeliveryStates.IDLE, {}, m.STEAL_VEHICLE_DELIVERY_ZONE_DISTANCE),
                    }
                    m.DeliveryZones[node.nodeId] = entry
                end

                entry.nodeId = node.nodeId
                entry.nodeType = nodeType
                entry.buyer = buyer
                entry.container = node.container
                seen[node.nodeId] = true
            end
        end
    end

    for nodeId, entry in pairs(m.DeliveryZones) do
        if not seen[nodeId] and (entry.zone.state or 0) == m.StealVehicleDeliveryStates.IDLE then
            entry.zone:Destroy()
            m.DeliveryZones[nodeId] = nil
        end
    end
end

function m.GetFreeDelivery()
    m.RefreshDeliveryZones()

    local free = {}

    for _, entry in pairs(m.DeliveryZones) do
        if (entry.zone.state or 0) == m.StealVehicleDeliveryStates.IDLE and not entry.reserved then
            free[#free + 1] = entry
        end
    end

    return #free > 0 and free[math.random(#free)] or nil
end

function m.PickMission(eventType)
    local mission = m.GetRandomMission(eventType)

    if mission then
        return mission
    end

    local eventCfg = m.GetEventCfg(eventType)
    local missions = eventCfg and eventCfg.extra and eventCfg.extra.missions or {}

    return #missions > 0 and missions[math.random(#missions)] or nil
end

function m.SpawnVehicle(model, coords)
    local hash = type(model) == 'string' and GetHashKey(model) or tonumber(model)

    if not hash or not coords then
        return nil
    end

    local entity = CreateVehicleServerSetter(hash, 'automobile', coords.x, coords.y, coords.z + 0.5, coords.w or 0.0)
    local deadline = GetGameTimer() + 5000

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < deadline do
        Wait(50)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    if SetEntityOrphanMode then
        SetEntityOrphanMode(entity, 2)
    end

    return entity, NetworkGetNetworkIdFromEntity(entity)
end

function m.DeleteEntitySafe(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

function m.PayPlayer(player, amount, reason)
    amount = math.floor(tonumber(amount) or 0)

    if amount > 0 then
        player:AddCurrency('black_cash', amount, reason or 'illegal_event')
    end
end

function m.GetStolenVehicleReward(vehicleModel)
    local percent = tonumber(CFG.StolenVehiclePayPercent) or 20
    return math.floor(DEFAULT_STOLEN_VEHICLE_VALUE * percent / 100)
end

function m.RewardOrganization(orgId, crewXp, influencePercent, coords)
    local illegal = Modules.Get('illegal-core-gta5')

    if illegal and illegal.GetOrganizationCrews and (crewXp or 0) > 0 then
        for _, crew in ipairs(illegal.GetOrganizationCrews(orgId)) do
            illegal.AddCrewXp(crew.id, crewXp)
        end
    end

    local territories = Modules.Get('illegal-territories-gta5')

    if territories and territories.AddActivityInfluence and coords and (influencePercent or 0) > 0 then
        local territory = territories.GetTerritoryAtCoords(coords)
        local max = territories:CFG().MaxInfluencePerTerritory or 100000

        if territory then
            territories.AddActivityInfluence(territory.id, orgId, math.floor(max * influencePercent / 100), true)
        end
    end
end

function m.StartEventOfType(eventType)
    if m.GetRunningEventOfType(eventType) then
        return nil, 'already running'
    end

    local factory = m.GetEventFactory(eventType)

    if not factory then
        return nil, 'unknown event'
    end

    local autoEvent = factory:StartEvent()

    if not autoEvent then
        return nil, 'no mission available'
    end

    if autoEvent.stopped then
        return nil, 'nobody can take part'
    end

    return autoEvent
end

local function scheduler()
    if CFG.EventsDisabled then
        IO.Info('illegal-events: disabled on this server')
        return
    end

    while true do
        local interval = CFG.IntervalMaxAndMin or { 40 * 60 * 1000, 60 * 60 * 1000 }
        Wait(math.random(math.min(interval[1], interval[2]), math.max(interval[1], interval[2])))

        local candidates = {}

        for _, eventCfg in ipairs(CFG.Events or {}) do
            if not m.GetRunningEventOfType(eventCfg.type) and m.GetEventFactory(eventCfg.type) then
                candidates[#candidates + 1] = eventCfg.type
            end
        end

        if #candidates > 0 then
            local ok, err = pcall(m.StartEventOfType, candidates[math.random(#candidates)])

            if not ok then
                IO.Warn(('illegal-events: automatic start failed: %s'):format(tostring(err)))
            end
        end
    end
end

local function isStaff(player)
    return player ~= nil and (player:IsOwner() or player:HasPermission(STAFF_PERMISSION))
end

m:OnNetCb('admin:getEventStates', function(playerId, reply)
    if not isStaff(SEED.GetPlayer(playerId)) then
        return reply({})
    end

    local states = {}

    for id, autoEvent in pairs(m.runningAutoEvents) do
        if autoEvent.parent and not autoEvent.stopped then
            states[autoEvent.parent.type] = { id = id, isRunning = autoEvent.isRunning == true }
        end
    end

    reply(states)
end)

m:OnNetCb('getOwnedEvents', function(playerId, reply)
    local owned = {}

    for _, eventCfg in ipairs(CFG.Events or {}) do
        owned[#owned + 1] = eventCfg.type
    end

    reply(owned)
end)

SEED.AddCommand('startevent', function(playerId, args, player, reply)
    local eventCfg = (CFG.Events or {})[math.floor(tonumber(args[1]) or 0)]

    if not eventCfg then
        return reply('Événement inconnu')
    end

    local autoEvent, err = m.StartEventOfType(eventCfg.type)

    if not autoEvent then
        return reply(('%s : impossible de lancer (%s)'):format(eventCfg.label, err or '?'))
    end

    reply(('%s lancé (#%u) : les invitations sont envoyées'):format(eventCfg.label, autoEvent.id))
end, {
    help = 'Lancer un événement illégal',
    params = { { name = 'index', help = "Numéro de l'événement" } },
}, {
    permission = STAFF_PERMISSION,
})

SEED.AddCommand('stopevent', function(playerId, args, player, reply)
    local autoEvent = m.runningAutoEvents[math.floor(tonumber(args[1]) or 0)]

    if not autoEvent then
        return reply('Aucun événement en cours avec ce numéro')
    end

    if autoEvent.isRunning then
        autoEvent:Stop()
    else
        autoEvent:Cancel()
    end

    reply(('Événement #%u arrêté'):format(autoEvent.id))
end, {
    help = 'Arrêter un événement illégal',
    params = { { name = 'id', help = "Numéro de l'événement en cours" } },
}, {
    permission = STAFF_PERMISSION,
})

m:OnStart(function()
    CreateThread(scheduler)

    CreateThread(function()
        Wait(10000)

        while true do
            pcall(m.RefreshDeliveryZones)
            Wait(60000)
        end
    end)

    IO.Debug(('illegal-events-gta5: server ready (%d event(s))'):format(#(CFG.Events or {})))
end)
