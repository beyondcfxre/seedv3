--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local CFG = m:CFG()

local contracts = Modules.Get("contracts-gta5")

local illegalCore = Modules.Get("illegal-core-gta5")

local AutoEventFactory = {}

local __instance = {
    __index = AutoEventFactory,
    __type = "AutoEventFactory"
}

function AutoEventFactory.New(type, target, label, duration, invitationDetails, maxPlayers, maxOrgs, extra)
    local self = setmetatable(EventBase(), __instance)
    self.type = type
    self.target = target
    self.label = label
    self.duration = duration
    self.invitationDetails = invitationDetails
    self.maxPlayers = maxPlayers
    self.maxOrgs = maxOrgs
    self.extra = extra
    self.onRequestClientData = function() return {} end
    return self
end

function AutoEventFactory:GetClientData(getClientDataFn)
    self.getClientData = getClientDataFn
end

function AutoEventFactory:CanPlayerParticipate(canPlayerParticipateFn)
    self.canPlayerParticipate = canPlayerParticipateFn
end

function AutoEventFactory:CanOrganizationParticipate(canOrganizationParticipateFn)
    self.canOrganizationParticipate = canOrganizationParticipateFn
end

function AutoEventFactory:StartEvent(missionId)
    m.LastAutoEventId = m.LastAutoEventId + 1

    local autoEvent = m.AutoEvent(m.LastAutoEventId)
    autoEvent:SetParent(self)

    IO.Debug(("Event #%u starting..."):format(autoEvent.id))
    self:emitSync('starting', autoEvent, missionId)

    if autoEvent.cannotStart then
        m.RemoveEventFromRunningList(autoEvent.id)
        return nil
    end

    local startedPromise = promise.new()

    if self.target == m.AutoEventTarget.PLAYER then
        self:PopulatePlayersParticipants(autoEvent)
    elseif self.target == m.AutoEventTarget.ORGANIZATION then
        self:PopulateOrganizationsParticipants(autoEvent)
    end

    if #autoEvent.participants == 0 then
        autoEvent:Cancel()
        startedPromise:resolve(0x1)
        return autoEvent, startedPromise
    end

    self.lastLaunch = GetGameTimer()

    autoEvent.invitedUntil = self.lastLaunch + CFG.InvitationTimeout

    m:EmitClients("invited", autoEvent:GetParticipantsServerIds(), autoEvent.id, self.label, self.invitationDetails, m.ContractId(self.type))
    contracts.Refresh(m.ContractId(self.type))

    SEED.SetTimeout(CFG.InvitationTimeout, function()
        for i = #autoEvent.participants, 1, -1 do
            local participant = autoEvent.participants[i]

            if not autoEvent:GetParticipantState(participant, "accepted") then
                autoEvent:PlayerLeave(participant)
            end
        end

        startedPromise:resolve(autoEvent:Start())
    end)

    return autoEvent, startedPromise
end

if not IS_SERVER then
    function AutoEventFactory:SetCurrentEvent(autoEventId, data)
        self.currentAutoEventId = autoEventId
        self.currentAutoEventData = data
    end

    function AutoEventFactory:GetCurrentEventData()
        return self.currentAutoEventData
    end
    
    function AutoEventFactory:GetCurrentEventId()
        return self.currentAutoEventId
    end

    function AutoEventFactory:OnClient(eventName, eventHandler)
        m:OnNet(("%s:%s"):format(self.type, eventName), eventHandler)
    end

    function AutoEventFactory:EmitServer(eventName, ...)
        m:EmitServer(("%s:%s"):format(self.type, eventName), self:GetCurrentEventId(), ...)
    end

    function AutoEventFactory:EmitServerCb(eventName, cb, ...)
        m:EmitServerCb(("%s:%s"):format(self.type, eventName), cb, self:GetCurrentEventId(), ...)
    end
end

if IS_SERVER then
    local function getParticipation(src, autoEventId)
        local player = SEED.GetPlayer(src)
        if not player or type(player.character) ~= "Character" then
            return
        end
        local autoEvent = m.GetAutoEventPlayerIsParticipatingTo(player)
        if not autoEvent or autoEvent.id ~= autoEventId then
            return
        end
        return autoEvent, player
    end

    function AutoEventFactory:OnServer(eventName, eventHandler)
        m:OnNet(("%s:%s"):format(self.type, eventName), function(autoEventId, ...)
            local autoEvent, player = getParticipation(source, autoEventId)
            if not autoEvent then
                return
            end
            eventHandler(autoEvent, player, ...)
        end)
    end

    function AutoEventFactory:OnServerCb(eventName, eventHandler)
        m:OnNetCb(("%s:%s"):format(self.type, eventName), function(src, cb, autoEventId, ...)
            local autoEvent, player = getParticipation(src, autoEventId)
            if not autoEvent then
                return cb()
            end
            cb(eventHandler(autoEvent, player, ...))
        end)
    end

    function AutoEventFactory:EmitClient(eventName, playerId, ...)
        m:EmitClient(("%s:%s"):format(self.type, eventName), playerId, ...)
    end

    function AutoEventFactory:EmitClients(eventName, playersId, ...)
        m:EmitClients(("%s:%s"):format(self.type, eventName), playersId, ...)
    end
end

function AutoEventFactory:PopulatePlayersParticipants(autoEvent)
    local participantPlayers, participantPlayersLen = {}, 0
    local players = SEED.GetPlayersWithCharacter()

    for i = 1, #players do
        local player = players[i]
        local character = player.character
        if character.currentAutoEvent or contracts.HasActive(player) then
            goto continue
        end

        if not contracts.IsUnlocked(character, m.ContractId(autoEvent.parent.type)) then
            goto continue
        end

        if autoEvent.parent.canPlayerParticipate and not autoEvent.parent.canPlayerParticipate(autoEvent, player) then
            goto continue
        end

        participantPlayersLen = participantPlayersLen + 1
        participantPlayers[participantPlayersLen] = player
        :: continue ::
    end

    Utils.Table.Shuffle(participantPlayers)

    for i = 1, participantPlayersLen do
        if i > (self.maxPlayers * 2) then
            break
        end

        autoEvent:PlayerJoin(participantPlayers[i])
    end
end

function AutoEventFactory.ToFactionSet(targetFaction)
    local factions <const> = type(targetFaction) == "table" and targetFaction or { targetFaction }
    local set, count = {}, 0

    for i = 1, #factions do
        local factionId <const> = factions[i]

        if type(factionId) == "string" and factionId ~= "" then
            set[factionId] = true
            count = count + 1
        end
    end

    return count > 0 and set or nil
end

function AutoEventFactory:PopulateOrganizationsParticipants(autoEvent)
    local processedParticipantOrgs = {}
    local participantOrgs, participantOrgsLen = {}, 0
    local targetFactions <const> = AutoEventFactory.ToFactionSet(autoEvent.parent.extra.targetFaction)

    for factionId in pairs(targetFactions or {}) do
        if illegalCore.GetFaction and not illegalCore.GetFaction(factionId) then
            IO.Warn(("Event \"%s\" targets the unknown faction \"%s\""):format(self.label, factionId))
        end
    end

    for _, society in pairs(SEED.Societies) do
        if society.type ~= "crew" or not society.parent or society.parent.currentAutoEvent or processedParticipantOrgs[society.parent.id] then
            goto continue
        end

        processedParticipantOrgs[society.parent.id] = true

        if targetFactions and not (society.parent.parent and targetFactions[society.parent.parent.id]) then
            goto continue
        end

        if autoEvent.parent.canOrganizationParticipate and not autoEvent.parent.canOrganizationParticipate(autoEvent, society.parent) then
            goto continue
        end

        participantOrgsLen = participantOrgsLen + 1
        participantOrgs[participantOrgsLen] = society.parent
        :: continue ::
    end

    Utils.Table.Shuffle(participantOrgs)

    local finalParticipantOrgsById = {}

    for i = 1, participantOrgsLen do
        if i > self.maxOrgs then
            break
        end

        local organization = participantOrgs[i]
        self:emitSync("organizationJoined", autoEvent, organization)
        organization.currentAutoEvent = autoEvent
        autoEvent.participantsOrganizations[#autoEvent.participantsOrganizations + 1] = organization
        finalParticipantOrgsById[organization.id] = true
    end

    local players = SEED.GetPlayersWithCharacter()
    for i = 1, #players do
        local player = players[i]

        local crew = player.character:GetCrew()
        if not crew or not finalParticipantOrgsById[crew.parent.id] or player.character.currentAutoEvent then
            goto continue
        end

        autoEvent:PlayerJoin(player)
        :: continue ::
    end
end

setmetatable(AutoEventFactory, {
    __index = EventBase,
    __call = function(self, ...)
        return AutoEventFactory.New(...)
    end
})

m.AutoEventFactory = AutoEventFactory
