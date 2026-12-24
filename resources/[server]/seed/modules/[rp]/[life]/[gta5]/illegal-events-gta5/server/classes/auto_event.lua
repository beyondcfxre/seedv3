local m = Modules.Get('illegal-events-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

m.LastAutoEventId = m.LastAutoEventId or 0
m.runningAutoEvents = m.runningAutoEvents or {}

local function contracts()
    return Modules.Get('contracts-gta5')
end

local participations = {}

local AutoEvent = {}
AutoEvent.__index = AutoEvent

function AutoEvent.New(id)
    local self = setmetatable({}, AutoEvent)

    self.id = id
    self.participants = {}
    self.participantsOrganizations = {}
    self.states = {}
    self.isRunning = false
    self.createdAt = os.time()

    m.runningAutoEvents[id] = self

    return self
end

setmetatable(AutoEvent, {
    __call = function(_, ...)
        return AutoEvent.New(...)
    end
})

function AutoEvent:SetParent(factory)
    self.parent = factory
end

function AutoEvent:PlayerJoin(player)
    if participations[player.source] then
        return
    end

    self.participants[#self.participants + 1] = player
    self.states[player.source] = {}
    participations[player.source] = self
end

function AutoEvent:PlayerLeave(player, silent)
    for i = #self.participants, 1, -1 do
        if self.participants[i].source == player.source then
            table.remove(self.participants, i)
        end
    end

    self.states[player.source] = nil

    if participations[player.source] == self then
        participations[player.source] = nil
    end

    local contractsMod = contracts()
    if contractsMod and contractsMod.Release then
        contractsMod.Release(player.source)
    end

    if self.isRunning then
        self.parent:emitSync('playerLeft', self, player)

        if not silent and SEED.GetPlayer(player.source) then
            m:EmitClient('clearCurrentEvent', player.source)
        end

        if #self.participants == 0 then
            self:Stop()
        end
    end
end

function AutoEvent:GetParticipantsServerIds()
    local ids = {}

    for i, player in ipairs(self.participants) do
        ids[i] = player.source
    end

    return ids
end

function AutoEvent:IsParticipant(player)
    return player ~= nil and participations[player.source] == self
end

function AutoEvent:GetParticipantState(player, key)
    local state = self.states[player.source]
    return state and state[key]
end

function AutoEvent:SetParticipantState(player, key, value)
    local state = self.states[player.source]

    if state then
        state[key] = value
    end
end

function AutoEvent:Start()
    if self.stopped then
        return 0x1
    end

    if #self.participants == 0 then
        self:Cancel()
        return 0x1
    end

    self.isRunning = true
    self.startedAt = GetGameTimer()
    self.endsAt = self.startedAt + (self.parent.duration or 15 * 60 * 1000)

    self.parent:emitSync('started', self)

    for _, player in ipairs(self.participants) do
        local data = self.parent.getClientData and self.parent.getClientData(self, player) or {}
        m:EmitClient('setCurrentEvent', player.source, self.parent.type, self.id, data)
    end

    IO.Info(('illegal-events: event #%u (%s) started with %d player(s)'):format(self.id, tostring(self.parent.label), #self.participants))

    SEED.SetTimeout(self.endsAt - GetGameTimer(), function()
        if not self.stopped then
            self:Stop()
        end
    end)

    return nil
end

function AutoEvent:Cancel()
    self.stopped = true

    for i = #self.participants, 1, -1 do
        self:PlayerLeave(self.participants[i], true)
    end

    for _, organization in ipairs(self.participantsOrganizations) do
        organization.currentAutoEvent = nil
    end

    m.RemoveEventFromRunningList(self.id)
end

function AutoEvent:Stop()
    if self.stopped then
        return
    end

    self.stopped = true

    local wasRunning = self.isRunning
    self.isRunning = false

    if wasRunning then
        local ok, err = pcall(self.parent.emitSync, self.parent, 'stopped', self)

        if not ok then
            IO.Warn(('illegal-events: event #%u stop handler failed: %s'):format(self.id, tostring(err)))
        end
    end

    local contractsMod = contracts()

    for _, player in ipairs(self.participants) do
        if participations[player.source] == self then
            participations[player.source] = nil
        end

        if contractsMod and contractsMod.Release then
            contractsMod.Release(player.source)
        end

        if SEED.GetPlayer(player.source) then
            m:EmitClient('clearCurrentEvent', player.source)
        end
    end

    self.participants = {}

    for _, organization in ipairs(self.participantsOrganizations) do
        organization.currentAutoEvent = nil
    end

    m.RemoveEventFromRunningList(self.id)

    IO.Info(('illegal-events: event #%u (%s) ended'):format(self.id, tostring(self.parent.label)))
end

function AutoEvent:Notify(message)
    for _, player in ipairs(self.participants) do
        m:EmitClient('notify', player.source, message)
    end
end

m.AutoEvent = AutoEvent

function m.RemoveEventFromRunningList(autoEventId)
    m.runningAutoEvents[autoEventId] = nil
end

function m.GetAutoEventPlayerIsParticipatingTo(player)
    return player and participations[player.source] or nil
end

function m.GetRunningEventOfType(eventType)
    for _, autoEvent in pairs(m.runningAutoEvents) do
        if autoEvent.parent and autoEvent.parent.type == eventType and not autoEvent.stopped then
            return autoEvent
        end
    end

    return nil
end

function m.InviteTimeLeft(player, eventType)
    local autoEvent = participations[player.source]

    if not autoEvent or autoEvent.isRunning or autoEvent.parent.type ~= eventType or not autoEvent.invitedUntil then
        return nil
    end

    return math.max(0, autoEvent.invitedUntil - GetGameTimer())
end

function m.AcceptInvite(player, eventType)
    local autoEvent = participations[player.source]

    if not autoEvent or autoEvent.parent.type ~= eventType or autoEvent.isRunning then
        return i18n('illegal_events_no_invitation')
    end

    if autoEvent:GetParticipantState(player, 'accepted') then
        return nil
    end

    local eventCfg = nil

    for _, cfg in ipairs(CFG.Events or {}) do
        if cfg.type == eventType then
            eventCfg = cfg
        end
    end

    local price = eventCfg and tonumber(eventCfg.price) or 0

    if price > 0 then
        if player:HasEnoughCurrency('black_cash', price) then
            player:RemoveCurrency('black_cash', price, 'illegal_event_entry')
        elseif player:HasEnoughCurrency('cash', price) then
            player:RemoveCurrency('cash', price, 'illegal_event_entry')
        else
            return i18n('not_enough_money')
        end
    end

    local requiredItem = eventCfg and eventCfg.extra and eventCfg.extra.requiredItem

    if requiredItem and player:GetItemCount(requiredItem) < 1 then
        return i18n('illegal_events_item_required', requiredItem)
    end

    autoEvent:SetParticipantState(player, 'accepted', true)

    return nil
end

function m.CancelInvite(player, eventType)
    local autoEvent = participations[player.source]

    if autoEvent and autoEvent.parent.type == eventType then
        autoEvent:PlayerLeave(player)
    end
end

local Factory = m.AutoEventFactory

local function participation(playerId, autoEventId)
    local player = SEED.GetPlayer(playerId)
    local autoEvent = player and participations[playerId]

    if not autoEvent or autoEvent.id ~= autoEventId or not autoEvent.isRunning then
        return nil
    end

    return autoEvent, player
end

function Factory:OnServer(eventName, eventHandler)
    m:OnNet(('%s:%s'):format(self.type, eventName), function(playerId, autoEventId, ...)
        local autoEvent, player = participation(playerId, autoEventId)

        if autoEvent and autoEvent.parent == self then
            eventHandler(autoEvent, player, ...)
        end
    end)
end

function Factory:OnServerCb(eventName, eventHandler)
    m:OnNetCb(('%s:%s'):format(self.type, eventName), function(playerId, reply, autoEventId, ...)
        local autoEvent, player = participation(playerId, autoEventId)

        if not autoEvent or autoEvent.parent ~= self then
            return reply()
        end

        reply(eventHandler(autoEvent, player, ...))
    end)
end

local function playersWithCharacter()
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() then
            list[#list + 1] = player
        end
    end

    return list
end

function Factory:PopulatePlayersParticipants(autoEvent)
    local contractsMod = contracts()
    local candidates = {}

    for _, player in ipairs(playersWithCharacter()) do
        local busy = participations[player.source] ~= nil or (contractsMod and contractsMod.HasActive(player))

        if not busy and (not self.canPlayerParticipate or self.canPlayerParticipate(autoEvent, player)) then
            candidates[#candidates + 1] = player
        end
    end

    Utils.Table.Shuffle(candidates)

    for i = 1, math.min(#candidates, (self.maxPlayers or 10) * 2) do
        autoEvent:PlayerJoin(candidates[i])
    end
end

function Factory:PopulateOrganizationsParticipants(autoEvent)
    local illegal = Modules.Get('illegal-core-gta5')

    if not illegal or not illegal.GetOrganizationNodes then
        return
    end

    local factions = Factory.ToFactionSet(self.extra and self.extra.targetFaction)
    local candidates = {}

    for _, node in ipairs(illegal.GetOrganizationNodes()) do
        local organization = { id = node.nodeId, node = node, label = node.orgLabel, faction = node.faction }
        local online = illegal.GetOrganizationOnlinePlayers(node.nodeId)

        if #online > 0 and (not factions or factions[node.faction]) then
            if not self.canOrganizationParticipate or self.canOrganizationParticipate(autoEvent, organization) then
                organization.players = online
                candidates[#candidates + 1] = organization
            end
        end
    end

    Utils.Table.Shuffle(candidates)

    for i = 1, math.min(#candidates, self.maxOrgs or 4) do
        local organization = candidates[i]

        self:emitSync('organizationJoined', autoEvent, organization)
        autoEvent.participantsOrganizations[#autoEvent.participantsOrganizations + 1] = organization

        for _, player in ipairs(organization.players) do
            if not participations[player.source] then
                autoEvent:PlayerJoin(player)
                autoEvent:SetParticipantState(player, 'orgId', organization.id)
            end
        end
    end
end

AddEventHandler('playerDropped', function()
    local playerId = source
    local autoEvent = participations[playerId]

    if autoEvent then
        autoEvent:PlayerLeave({ source = playerId }, true)
    end
end)
