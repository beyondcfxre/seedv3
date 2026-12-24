--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shooting-range-gta5')
local CFG = m:CFG()

local SCORES <const> = 'shooting_range_scores'
local CHECK_MS <const> = 1000

local ERR_GENERIC <const> = 0x1
local ERR_NOT_ON_DUTY <const> = 0x2
local ERR_LANE_BUSY <const> = 0x3
local ERR_ALREADY <const> = 0x4
local ERR_TOO_FAR <const> = 0x5

local watchers = {}
local watching = {}
local sessions = {}
local byPlayer = {}
local busyLanes = {}
local nextSessionId = 0
local nextTargetId = 0

local function getRange(rangeId)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode(rangeId)

    if not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= 'shooting-ranges') then
        return nil
    end

    return node
end

local function toVec3(c)
    return c and vector3((c.x or 0) + 0.0, (c.y or 0) + 0.0, (c.z or 0) + 0.0) or nil
end

local function emitRange(rangeId, event, ...)
    for playerId in pairs(watchers[rangeId] or {}) do
        m:EmitClient(event, playerId, ...)
    end
end

local function isPoliceOnDuty(player)
    local jobsbuilder = Modules.Get('jobsbuilder')
    return jobsbuilder ~= nil and jobsbuilder.GetPlayerJobOfSchema ~= nil and jobsbuilder.GetPlayerJobOfSchema(player, 'police', true) ~= nil
end

local function monthKey()
    return os.date('%Y-%m')
end

local MONTHS <const> = { 'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre' }

local function monthLabel()
    local t = os.date('*t')
    return ('%s %d'):format(MONTHS[t.month], t.year)
end

local function monthEntries()
    local list = {}

    for _, entry in pairs(DB.Find(SCORES, { month = monthKey() }) or {}) do
        list[#list + 1] = entry
    end

    table.sort(list, function(a, b)
        return (a.score or 0) > (b.score or 0)
    end)

    return list
end

local function recordScore(player, session, accuracy)
    local character = player:GetCharacter()

    if not character or session.score <= 0 then
        return false, nil
    end

    local id = ('%s:%s'):format(monthKey(), character.id)
    local previous = DB.Get(SCORES, id)
    local isBest = not previous or session.score > (previous.score or 0)

    if isBest then
        DB.Set(SCORES, id, {
            id = id,
            month = monthKey(),
            characterId = character.id,
            name = ('%s %s'):format(character.firstname or '', character.lastname or ''),
            score = session.score,
            difficulty = session.difficulty.id,
            accuracy = accuracy,
            date = os.date('%d/%m'),
        })
    end

    for rank, entry in ipairs(monthEntries()) do
        if entry.characterId == character.id then
            return isBest, rank
        end
    end

    return isBest, nil
end

m:OnNetCb('getBoard', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local charId = player and player:GetCharacterId()
    local entries, own = {}, nil

    for rank, entry in ipairs(monthEntries()) do
        if rank <= (CFG.LeaderboardSize or 10) then
            entries[#entries + 1] = { name = entry.name, score = entry.score, difficulty = entry.difficulty, accuracy = entry.accuracy or 0, date = entry.date or '' }
        end

        if charId and entry.characterId == charId then
            own = { rank = rank, score = entry.score }
        end
    end

    reply({ month = monthLabel(), entries = entries, own = own })
end)

local function laneKey(rangeId, laneIndex)
    return ('%s:%d'):format(rangeId, laneIndex)
end

local function endSession(session, abortReason)
    if session.ended then
        return
    end

    session.ended = true
    sessions[session.id] = nil
    busyLanes[laneKey(session.rangeId, session.laneIndex)] = nil

    if byPlayer[session.playerId] == session.id then
        byPlayer[session.playerId] = nil
    end

    if session.target then
        session.target = nil
        emitRange(session.rangeId, 'targetHidden', session.rangeId, session.laneIndex)
    end

    emitRange(session.rangeId, 'laneStowed', session.rangeId, session.laneIndex)

    if not GetPlayerName(session.playerId) then
        return
    end

    if abortReason ~= nil then
        m:EmitClient('sessionAborted', session.playerId, session.id, abortReason or nil)
        return
    end

    local player = SEED.GetPlayer(session.playerId)
    local shots = math.max(session.shots or 0, session.hits)
    local accuracy = shots > 0 and math.floor(session.hits / shots * 100 + 0.5) or 0
    local isBest, rank = false, nil

    if player then
        isBest, rank = recordScore(player, session, accuracy)
    end

    m:EmitClient('sessionEnded', session.playerId, session.id, {
        score = session.score,
        hits = session.hits,
        targets = session.targets,
        accuracy = accuracy,
        isBest = isBest,
        rank = rank,
    })
end

local function hideTarget(session)
    if session.target then
        session.target.hiddenAt = GetGameTimer()
        session.lastTarget = session.target
        session.target = nil
        emitRange(session.rangeId, 'targetHidden', session.rangeId, session.laneIndex)
    end
end

local function runSession(session)
    CreateThread(function()
        Wait(CFG.PreparationMs + CFG.CountdownSteps * 1000)

        if session.ended then
            return
        end

        session.live = true
        session.endsAt = GetGameTimer() + session.difficulty.duration * 1000
        m:EmitClient('sessionLive', session.playerId, session.id)

        local slots = #session.lane.targets
        local lastSlot = nil

        while not session.ended and GetGameTimer() < session.endsAt do
            local slot = math.random(1, slots)

            if slots > 1 and slot == lastSlot then
                slot = (slot % slots) + 1
            end

            lastSlot = slot
            nextTargetId = nextTargetId + 1

            local isCivilian = session.difficulty.civilianChance ~= nil and math.random() < session.difficulty.civilianChance
            local direction = math.random(0, 1) == 0 and -1 or 1

            session.target = { id = nextTargetId, slot = slot, isCivilian = isCivilian, direction = direction, shownAt = GetGameTimer() }

            if not isCivilian then
                session.targets = session.targets + 1
            end

            emitRange(session.rangeId, 'targetShown', session.rangeId, session.laneIndex, nextTargetId, isCivilian, slot, direction)

            local target = session.target
            local hideAt = GetGameTimer() + session.difficulty.lifetimeMs

            while not session.ended and session.target == target and GetGameTimer() < hideAt do
                Wait(50)
            end

            if session.ended then
                return
            end

            hideTarget(session)
            Wait(session.difficulty.gapMs or 500)
        end

        if session.ended then
            return
        end

        session.live = false
        hideTarget(session)
        m:EmitClient('timeUp', session.playerId, session.id)

        local graceUntil = GetGameTimer() + (CFG.FinishGraceMs or 1000)

        while not session.ended and not session.reported and GetGameTimer() < graceUntil do
            Wait(50)
        end

        endSession(session)
    end)
end

m:OnNetCb('startSession', function(playerId, reply, rangeId, laneIndex, difficultyIndex, weaponIndex)
    local player = SEED.GetPlayer(playerId)
    local range = player and getRange(rangeId)
    local lane = range and type(range.lanes) == 'table' and range.lanes[tonumber(laneIndex) or -1]
    local difficulty = CFG.Difficulties[tonumber(difficultyIndex) or -1]
    local weaponName = CFG.Weapons[tonumber(weaponIndex) or -1]

    laneIndex = tonumber(laneIndex)

    if not lane or not difficulty or not weaponName or type(lane.targets) ~= 'table' or #lane.targets == 0 then
        return reply(ERR_GENERIC)
    end

    if not isPoliceOnDuty(player) then
        return reply(ERR_NOT_ON_DUTY)
    end

    if byPlayer[playerId] then
        return reply(ERR_ALREADY)
    end

    if busyLanes[laneKey(rangeId, laneIndex)] then
        return reply(ERR_LANE_BUSY)
    end

    local firing = toVec3(lane.firing)

    if not firing or #(GetEntityCoords(GetPlayerPed(playerId)) - firing) > CFG.LaneRadius + 0.5 then
        return reply(ERR_TOO_FAR)
    end

    nextSessionId = nextSessionId + 1

    local session = {
        id = nextSessionId,
        playerId = playerId,
        rangeId = rangeId,
        laneIndex = laneIndex,
        lane = lane,
        firing = firing,
        difficultyIndex = tonumber(difficultyIndex),
        difficulty = difficulty,
        score = 0,
        hits = 0,
        targets = 0,
        shots = 0,
    }

    sessions[session.id] = session
    byPlayer[playerId] = session.id
    busyLanes[laneKey(rangeId, laneIndex)] = session.id

    watchers[rangeId] = watchers[rangeId] or {}

    reply(nil)

    m:EmitClient('sessionStarted', playerId, session.id, rangeId, laneIndex, session.difficultyIndex, weaponName)
    emitRange(rangeId, 'laneDeployed', rangeId, laneIndex, session.difficultyIndex)

    if not watchers[rangeId][playerId] then
        m:EmitClient('laneDeployed', playerId, rangeId, laneIndex, session.difficultyIndex)
    end

    runSession(session)
end)

m:OnNet('hit', function(playerId, sessionId, targetId, zoneId, shots)
    local session = sessions[tonumber(sessionId) or -1]

    if not session or session.playerId ~= playerId or not session.live then
        return
    end

    session.shots = math.max(session.shots, math.floor(tonumber(shots) or 0))

    local nowMs = GetGameTimer()
    local target = session.target

    if not target or target.id ~= targetId then
        local last = session.lastTarget

        if last and last.id == targetId and not last.hit and nowMs - (last.hiddenAt or 0) <= CFG.LateHitToleranceMs then
            target = last
        else
            return
        end
    end

    if target.hit or nowMs - target.shownAt < CFG.MinReactionMs then
        return
    end

    local base = CFG.ZonePoints[zoneId]

    if not base then
        return
    end

    target.hit = true

    local points

    if target.isCivilian then
        points = -(CFG.CivilianPenalty or 150)
    else
        points = math.floor(base * (session.difficulty.multiplier or 1.0) + 0.5)
        session.hits = session.hits + 1
    end

    session.score = math.max(0, session.score + points)

    m:EmitClient('scored', playerId, session.id, points, zoneId, session.score, session.hits, session.targets)

    if session.target == target then
        hideTarget(session)
    end
end)

m:OnNet('reportShots', function(playerId, sessionId, shots)
    local session = sessions[tonumber(sessionId) or -1]

    if session and session.playerId == playerId then
        session.shots = math.max(session.shots, math.floor(tonumber(shots) or 0))
        session.reported = true
    end
end)

local function unwatch(playerId)
    local rangeId = watching[playerId]

    if rangeId then
        watching[playerId] = nil

        if watchers[rangeId] then
            watchers[rangeId][playerId] = nil
        end
    end
end

m:OnNet('watchRange', function(playerId, rangeId)
    local range = getRange(rangeId)

    unwatch(playerId)

    if not range then
        return
    end

    watching[playerId] = rangeId
    watchers[rangeId] = watchers[rangeId] or {}
    watchers[rangeId][playerId] = true

    local lanes = {}
    local nowMs = GetGameTimer()

    for _, session in pairs(sessions) do
        if session.rangeId == rangeId then
            local target = session.target

            lanes[#lanes + 1] = {
                lane = session.laneIndex,
                difficulty = session.difficultyIndex,
                slot = target and target.slot or nil,
                isCivilian = target and target.isCivilian or nil,
                direction = target and target.direction or nil,
                elapsedMs = target and (nowMs - target.shownAt) or nil,
            }
        end
    end

    if #lanes > 0 then
        m:EmitClient('rangeState', playerId, rangeId, lanes)
    end
end)

m:OnNet('unwatchRange', function(playerId)
    unwatch(playerId)
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(CHECK_MS)

            for _, session in pairs(sessions) do
                local ped = GetPlayerPed(session.playerId)

                if ped == 0 or not GetPlayerName(session.playerId) then
                    endSession(session, false)
                elseif #(GetEntityCoords(ped) - session.firing) > CFG.LaneRadius + 1.0 then
                    endSession(session, 'shooting_range_err_too_far')
                end
            end
        end
    end)
end)

m:OnStop(function()
    for _, session in pairs(sessions) do
        endSession(session, false)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local sessionId = byPlayer[playerId]

    unwatch(playerId)

    if sessionId and sessions[sessionId] then
        endSession(sessions[sessionId], false)
    end
end)
