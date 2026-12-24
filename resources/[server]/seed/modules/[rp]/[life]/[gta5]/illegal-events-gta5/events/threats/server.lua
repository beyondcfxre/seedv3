local m = Modules.Get('illegal-events-gta5')

if not m or not IS_SERVER then
    return
end

local event = m.GetEventFactory(m.AutoEventType.THREATS)

if not event then
    return
end

local CFG <const> = m:CFG()

local ZONE_DISTANCE <const> = 150.0
local INTIMIDATE_DISTANCE <const> = 30.0
local TALK_DISTANCE <const> = 6.0
local BOSS_IDLE <const> = { 'amb@world_human_hang_out_street@male_b@base', 'base' }
local DEFAULT_VICTIMS <const> = { 'a_m_m_business_01', 'a_f_y_business_02', 'a_m_y_business_03' }

local function netEvents()
    return Modules.Get('net-event')
end

local function pick(list, fallback)
    if type(list) == 'table' and #list > 0 then
        return list[math.random(#list)]
    end

    return fallback
end

local function tierOf(reward)
    reward = tonumber(reward) or 0

    if reward <= 20000 then
        return 1
    elseif reward <= 35000 then
        return 2
    end

    return 3
end

local function pickStory(tier)
    local candidates = {}

    for index, story in ipairs(m.THREATS_STORIES) do
        if story.tier == tier then
            candidates[#candidates + 1] = index
        end
    end

    return #candidates > 0 and candidates[math.random(#candidates)] or 1
end

local function setZoneData(zone, data)
    zone.data = data
    zone:SendEvent('illegalEventsThreatsState', zone.id, data)
end

event:on('starting', function(autoEvent)
    local mission = m.PickMission(m.AutoEventType.THREATS)
    local criminal = mission and mission.criminal
    local victim = mission and mission.victim

    if not criminal or not victim or not m.ToVec4(criminal.position) or not m.ToVec4(victim.position) then
        autoEvent.cannotStart = true
        return
    end

    local tier = tierOf(mission.reward)
    local guardModels = {}

    for i = 1, tier - 1 do
        guardModels[i] = pick(CFG.ThreatsGuardModels, 's_m_m_highsec_01')
    end

    autoEvent.mission = mission
    autoEvent.reward = math.floor(tonumber(mission.reward) or 15000)
    autoEvent.story = pickStory(tier)
    autoEvent.guardModels = guardModels
    autoEvent.bossModel = m.ModelName(pick(criminal.models), 'mp_m_bogdangoon')
    autoEvent.victimModel = m.ModelName(pick(victim.models), pick(DEFAULT_VICTIMS))
    autoEvent.bossPosition = m.ToVec4(criminal.position)
    autoEvent.victimPosition = m.ToVec4(victim.position)
    autoEvent.progress = {}
end)

event:CanPlayerParticipate(function(autoEvent, player)
    local distance = tonumber(autoEvent.mission.participatingDistance) or 0
    return distance <= 0 or #(player:GetCoords() - autoEvent.bossPosition.xyz) <= distance
end)

event:GetClientData(function(autoEvent)
    return {
        criminal = { position = autoEvent.bossPosition },
        victim = { model = autoEvent.victimModel, position = autoEvent.victimPosition },
        story = autoEvent.story,
        guardModels = autoEvent.guardModels,
        reward = autoEvent.reward,
    }
end)

event:on('started', function(autoEvent)
    local mod = netEvents()

    if not mod or not mod.NetEvent then
        return
    end

    local prefix = ('illegal_events_threats:%u:'):format(autoEvent.id)

    autoEvent.bossZone = mod.NetEvent(prefix .. 'boss', autoEvent.bossPosition.xyz, 0, {
        model = autoEvent.bossModel,
        position = autoEvent.bossPosition,
        idle = BOSS_IDLE,
        leaving = false,
    }, ZONE_DISTANCE):Replicate()

    autoEvent.victimZone = mod.NetEvent(prefix .. 'victim', autoEvent.victimPosition.xyz, 0, {
        model = autoEvent.victimModel,
        position = autoEvent.victimPosition,
        scenario = m.THREATS_STORIES[autoEvent.story].victimScenario,
        guardModels = autoEvent.guardModels,
        downed = {},
        alerted = false,
        fighting = false,
        target = false,
        leaving = false,
        scaredBy = false,
    }, ZONE_DISTANCE):Replicate()
end)

local function guardsDown(autoEvent)
    local downed = autoEvent.victimZone.data.downed

    for index = 1, #autoEvent.guardModels do
        if not downed[index] then
            return false
        end
    end

    return true
end

event:OnServerCb('talk', function(autoEvent, player)
    if #(player:GetCoords() - autoEvent.bossPosition.xyz) > TALK_DISTANCE then
        return nil
    end

    if autoEvent.winner == player.source then
        autoEvent.progress[player.source] = 'payout'
        return 3
    end

    if not autoEvent.progress[player.source] then
        autoEvent.progress[player.source] = 'briefed'
        return 1
    end

    return 2
end)

event:OnServer('guards', function(autoEvent, player, diff)
    local zone = autoEvent.victimZone

    if not zone or type(diff) ~= 'table' or autoEvent.progress[player.source] == nil then
        return
    end

    if #(player:GetCoords() - autoEvent.victimPosition.xyz) > ZONE_DISTANCE then
        return
    end

    local data = zone.data
    local index = math.floor(tonumber(diff.downed) or 0)

    if index >= 1 and index <= #autoEvent.guardModels then
        data.downed[index] = true
    end

    if diff.alerted or diff.fighting then
        data.alerted = true
        data.target = player.source
    end

    if diff.fighting then
        data.fighting = true
    end

    setZoneData(zone, data)
end)

event:OnServerCb('intimidate', function(autoEvent, player)
    if autoEvent.winner or autoEvent.progress[player.source] ~= 'briefed' then
        return false
    end

    if #(player:GetCoords() - autoEvent.victimPosition.xyz) > INTIMIDATE_DISTANCE or not guardsDown(autoEvent) then
        return false
    end

    autoEvent.winner = player.source
    autoEvent.progress[player.source] = 'intimidated'

    for _, other in ipairs(autoEvent.participants) do
        if other.source ~= player.source then
            m:EmitClient('notify', other.source, '~r~Un autre a déjà fait peur à la victime.')
        end
    end

    return true
end)

event:OnServer('scaredOff', function(autoEvent, player)
    local zone = autoEvent.victimZone

    if not zone or autoEvent.winner ~= player.source then
        return
    end

    local data = zone.data
    data.scaredBy = player.source
    setZoneData(zone, data)
end)

event:OnServer('paidOut', function(autoEvent, player)
    if autoEvent.winner ~= player.source or autoEvent.progress[player.source] ~= 'payout' or autoEvent.paid then
        return
    end

    autoEvent.paid = true
    m.PayPlayer(player, autoEvent.reward, 'threats')

    if autoEvent.bossZone then
        local data = autoEvent.bossZone.data
        data.leaving = true
        setZoneData(autoEvent.bossZone, data)
    end

    SetTimeout(8000, function()
        autoEvent:Stop()
    end)
end)

event:on('stopped', function(autoEvent)
    for _, zone in ipairs({ autoEvent.bossZone, autoEvent.victimZone }) do
        if zone then
            local data = zone.data
            data.leaving = true
            setZoneData(zone, data)

            SetTimeout(3000, function()
                zone:Destroy()
            end)
        end
    end
end)
