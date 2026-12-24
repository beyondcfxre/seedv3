local m = Modules.Get('illegal-events-gta5')

if not m or not IS_SERVER then
    return
end

local event = m.GetEventFactory(m.AutoEventType.KOTH)

if not event then
    return
end

local TICK_MS <const> = 1000
local SCOREBOARD_EVERY <const> = 2
local MAX_ROWS <const> = 4

local function rewardsOf(autoEvent)
    return autoEvent.mission.rewards or (event.extra and event.extra.rewards) or {}
end

event:on('starting', function(autoEvent)
    local mission = m.PickMission(m.AutoEventType.KOTH)

    if not mission or not m.ToVec3(mission.center) then
        autoEvent.cannotStart = true
        return
    end

    autoEvent.mission = mission
    autoEvent.scores = {}
    autoEvent.inZone = {}
end)

event:GetClientData(function(autoEvent)
    return {
        center = m.ToVec3(autoEvent.mission.center),
        radius = (tonumber(autoEvent.mission.radius) or 75.0) + 0.0,
        label = autoEvent.mission.label,
    }
end)

event:OnServer('setInZone', function(autoEvent, player, state)
    autoEvent.inZone[player.source] = state == true
end)

local function orgLabel(autoEvent, orgId)
    for _, organization in ipairs(autoEvent.participantsOrganizations) do
        if organization.id == orgId then
            return organization.label
        end
    end

    return 'Organisation'
end

local function sortedScores(autoEvent)
    local list = {}

    for _, organization in ipairs(autoEvent.participantsOrganizations) do
        list[#list + 1] = { orgId = organization.id, label = organization.label, score = autoEvent.scores[organization.id] or 0 }
    end

    table.sort(list, function(a, b)
        return a.score > b.score
    end)

    for rank, entry in ipairs(list) do
        entry.rank = rank
    end

    return list
end

local function pushScoreboard(autoEvent)
    local list = sortedScores(autoEvent)

    for _, player in ipairs(autoEvent.participants) do
        local orgId = autoEvent:GetParticipantState(player, 'orgId')
        local rows = {}

        for i = 1, math.min(#list, MAX_ROWS - 1) do
            rows[#rows + 1] = list[i]
        end

        for i = MAX_ROWS, #list do
            if list[i].orgId == orgId then
                rows[#rows + 1] = list[i]
            end
        end

        event:EmitClient('updateScoreboard', player.source, rows)
    end
end

local function tick(autoEvent, step)
    local center = m.ToVec3(autoEvent.mission.center)
    local radius = (tonumber(autoEvent.mission.radius) or 75.0) / 2 + 5.0
    local present = {}
    local count = 0

    for _, player in ipairs(autoEvent.participants) do
        local ped = GetPlayerPed(player.source)
        local orgId = autoEvent:GetParticipantState(player, 'orgId')

        if orgId and autoEvent.inZone[player.source] and ped ~= 0 and GetEntityHealth(ped) > 0 and #(GetEntityCoords(ped) - center) <= radius then
            if not present[orgId] then
                present[orgId] = true
                count = count + 1
            end
        end
    end

    if count == 1 then
        local orgId = next(present)
        autoEvent.scores[orgId] = (autoEvent.scores[orgId] or 0) + 1
    end

    if step % SCOREBOARD_EVERY == 0 then
        pushScoreboard(autoEvent)
    end
end

event:on('started', function(autoEvent)
    CreateThread(function()
        local step = 0

        while autoEvent.isRunning do
            Wait(TICK_MS)
            step = step + 1

            if autoEvent.isRunning then
                local ok, err = pcall(tick, autoEvent, step)

                if not ok then
                    IO.Warn(('illegal-events koth: %s'):format(tostring(err)))
                end
            end
        end
    end)
end)

event:on('stopped', function(autoEvent)
    local list = sortedScores(autoEvent)
    local rewards = rewardsOf(autoEvent)
    local center = m.ToVec3(autoEvent.mission.center)
    local winner = list[1] and list[1].score > 0 and list[1] or nil

    for _, entry in ipairs(list) do
        if entry.score > 0 then
            local isWinner = winner and entry.orgId == winner.orgId
            local xp = (rewards.crewXpForParticipant or 0) + (isWinner and (rewards.crewXpForWinner or 0) or 0)

            m.RewardOrganization(entry.orgId, xp, isWinner and rewards.influenceForWinner or 0, center)
        end
    end

    local message = winner
        and ('~y~King Of The Hill~s~ : ~g~%s~s~ remporte la zone (%d pts)'):format(orgLabel(autoEvent, winner.orgId), winner.score)
        or '~y~King Of The Hill~s~ : personne n\'a tenu la zone'

    autoEvent:Notify(message)
end)
