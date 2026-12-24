local m = Modules.Get('illegal-events-gta5')

if not m or not IS_SERVER then
    return
end

local event = m.GetEventFactory(m.AutoEventType.GO_FAST)

if not event then
    return
end

local NPC_PREFIX <const> = 'illegal_events_go_fast:'
local CLAIM_DISTANCE <const> = 12.0

local function npcs()
    return Modules.Get('npcs')
end

event:on('starting', function(autoEvent)
    local mission = m.PickMission(m.AutoEventType.GO_FAST)

    if not mission or not m.ToVec4(mission.from) or not m.ToVec4(mission.to) then
        autoEvent.cannotStart = true
        return
    end

    autoEvent.mission = mission
    autoEvent.vehicles = {}
    autoEvent.briefed = {}
end)

event:CanPlayerParticipate(function(autoEvent, player)
    local mission = autoEvent.mission
    local distance = tonumber(mission.participatingDistance) or 0

    return distance <= 0 or #(player:GetCoords() - m.ToVec3(mission.from)) <= distance
end)

event:GetClientData(function(autoEvent)
    local mission = autoEvent.mission

    return {
        from = m.ToVec4(mission.from),
        to = m.ToVec4(mission.to),
        giveBackDistance = tonumber(mission.giveBackDistance) or 17.0,
    }
end)

event:on('started', function(autoEvent)
    local from = m.ToVec4(autoEvent.mission.from)
    local npcMod = npcs()

    autoEvent.npcUid = NPC_PREFIX .. autoEvent.id

    if npcMod then
        npcMod.AddNpc(autoEvent.npcUid, {
            model = GetHashKey(m.ModelName(autoEvent.mission.criminalNpcModel, 'mp_m_bogdangoon')),
            coords = from.xyz,
            heading = from.w,
            name = 'Contact',
            hasInteraction = true,
        })
    end
end)

CreateThread(function()
    local npcMod = npcs()

    if not npcMod or not npcMod.OnInteract then
        return
    end

    npcMod.OnInteract(function(player, npc)
        local uid = tostring(npc.uid)

        if uid:sub(1, #NPC_PREFIX) ~= NPC_PREFIX then
            return
        end

        local autoEvent = m.GetAutoEventPlayerIsParticipatingTo(player)

        if not autoEvent or not autoEvent.isRunning or autoEvent.npcUid ~= uid then
            return
        end

        autoEvent.briefed[player.source] = true
        event:EmitClient('receiveVehicleCoords', player.source, uid)
    end)
end)

event:OnServer('claimVehicle', function(autoEvent, player)
    local mission = autoEvent.mission
    local to = m.ToVec4(mission.to)

    if not autoEvent.briefed[player.source] or autoEvent.vehicles[player.source] then
        return
    end

    if #(player:GetCoords() - to.xyz) > CLAIM_DISTANCE then
        return
    end

    local entity, netId = m.SpawnVehicle(mission.model or 'sultanrs', to)

    if not entity then
        return player:Notify(i18n('generic_error'))
    end

    autoEvent.vehicles[player.source] = entity
    event:EmitClient('vehicleClaimed', player.source, netId)
end)

event:OnServer('giveVehicle', function(autoEvent, player, netId)
    local entity = autoEvent.vehicles[player.source]
    local mission = autoEvent.mission

    if not entity or not DoesEntityExist(entity) or NetworkGetEntityFromNetworkId(tonumber(netId) or 0) ~= entity then
        return
    end

    local from = m.ToVec3(mission.from)
    local distance = (tonumber(mission.giveBackDistance) or 17.0) + 3.0

    if #(GetEntityCoords(entity) - from) > distance or GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(player.source) then
        return
    end

    autoEvent.vehicles[player.source] = nil
    TaskLeaveVehicle(GetPlayerPed(player.source), entity, 0)

    SetTimeout(1500, function()
        m.DeleteEntitySafe(entity)
    end)

    m.PayPlayer(player, mission.reward or 25000, 'go_fast')
    m:EmitClient('notify', player.source, ('~g~Go Fast réussi~s~ : %s$ d\'argent sale'):format(math.floor(tonumber(mission.reward) or 25000)))

    autoEvent:PlayerLeave(player)
end)

event:on('playerLeft', function(autoEvent, player)
    local entity = autoEvent.vehicles and autoEvent.vehicles[player.source]

    if entity then
        autoEvent.vehicles[player.source] = nil
        m.DeleteEntitySafe(entity)
    end
end)

event:on('stopped', function(autoEvent)
    local npcMod = npcs()

    if npcMod and autoEvent.npcUid then
        npcMod.RemoveNpc(autoEvent.npcUid)
    end

    for _, entity in pairs(autoEvent.vehicles or {}) do
        m.DeleteEntitySafe(entity)
    end
end)
