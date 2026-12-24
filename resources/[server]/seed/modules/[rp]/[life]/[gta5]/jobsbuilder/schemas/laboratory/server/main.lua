--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('laboratory')

local SCHEMA <const> = 'laboratory'
local SESSIONS <const> = 'laboratory_sessions'
local SEQUENCES <const> = 'laboratory_sequences'
local GROUPS <const> = 5

local ERR <const> = { GENERIC = 0x1, NOT_OWNED = 0x2, IN_USE = 0x3, NOT_READY = 0x5 }

local function cfg()
    return s:Get('cfg') or {}
end

local function drugs()
    return Modules.Get('drugs-gta5')
end

local sessions = {}
local reservations = {}

local function vec(pos)
    return type(pos) == 'table' and tonumber(pos.x) and vector3(pos.x + 0.0, pos.y + 0.0, pos.z + 0.0) or nil
end

local function sessionAt(jobId, pos)
    local radius = cfg().SequencerMatchRadius or 1.0

    for _, session in pairs(sessions) do
        if session.jobId == jobId and #(vec(session.pos) - pos) <= radius then
            return session
        end
    end

    return nil
end

local function reservationKey(jobId, pos)
    return ('%s:%d:%d:%d'):format(jobId, math.floor(pos.x), math.floor(pos.y), math.floor(pos.z))
end

local function persist(session)
    session.touchedAt = os.time()
    DB.Set(SESSIONS, session.id, session)
end

local function check(playerId, jobId, pos)
    local player = SEED.GetPlayer(playerId)
    pos = vec(pos)

    if not player or not pos or not m.CheckJob(player, jobId, SCHEMA, false) then
        return nil
    end

    if #(m.PlayerCoords(playerId) - pos) > (cfg().SequencerInteractDistance or 3.0) + 1.0 then
        return nil
    end

    return player, pos
end

local function sequenceOf(itemName)
    local doc = DB.Get(SEQUENCES, itemName)
    local cooldown = (drugs() and drugs():CFG() and drugs():CFG().RefreshFragmentsCooldown) or (7 * 24 * 3600)

    if not doc or os.time() - (doc.refreshedAt or 0) > cooldown then
        local fragments = {}

        for k = 0, GROUPS - 1 do
            fragments[#fragments + 1] = k * 5 + math.random(1, 5)
        end

        doc = { fragments = fragments, refreshedAt = os.time() }
        DB.Set(SEQUENCES, itemName, doc)
    end

    return doc.fragments
end

local function randomFragments()
    local fragments = {}

    for k = 0, GROUPS - 1 do
        fragments[#fragments + 1] = k * 5 + math.random(1, 5)
    end

    return fragments
end

local function validFragments(list)
    if type(list) ~= 'table' or #list ~= GROUPS then
        return nil
    end

    local out = {}

    for i = 1, GROUPS do
        local value = math.floor(tonumber(list[i]) or -1)
        local group = math.floor((value - 1) / 5)

        if value < 1 or value > GROUPS * 5 or group ~= i - 1 then
            return nil
        end

        out[i] = value
    end

    return out
end

local function toClient(session)
    local duration = session.duration or cfg().SynthesisTime or 300
    local state = session.state
    local timeLeft = duration

    if state == 'running' then
        timeLeft = math.max(0, duration - (os.time() - session.startedAt))

        if timeLeft <= 0 then
            state = 'ready'
        end
    end

    return { state = state, timeLeft = timeLeft, duration = duration, fragmentsIdx = session.fragments }
end

m:OnNetCb('laboratory:getSynthesis', function(playerId, reply, jobId, pos)
    local player, at = check(playerId, jobId, pos)
    if not player then
        return reply(ERR.GENERIC)
    end

    local session = sessionAt(jobId, at)
    reply(nil, session and toClient(session) or nil)
end)

m:OnNetCb('laboratory:reserveSequencer', function(playerId, reply, jobId, pos)
    local player, at = check(playerId, jobId, pos)
    if not player then
        return reply(ERR.GENERIC)
    end

    if sessionAt(jobId, at) then
        return reply(ERR.IN_USE)
    end

    local key = reservationKey(jobId, at)
    local reservation = reservations[key]

    if reservation and reservation.playerId ~= playerId and reservation['until'] > os.time() and SEED.GetPlayer(reservation.playerId) then
        return reply(ERR.IN_USE)
    end

    reservations[key] = { playerId = playerId, ['until'] = os.time() + (cfg().SequencerReserveTime or 60) }
    reply(nil)
end)

m:OnNetCb('laboratory:releaseSequencer', function(playerId, reply, jobId, pos)
    local at = vec(pos)

    if at then
        local key = reservationKey(jobId, at)

        if reservations[key] and reservations[key].playerId == playerId then
            reservations[key] = nil
        end
    end

    reply(nil)
end)

m:OnNetCb('laboratory:openSynthesis', function(playerId, reply, jobId, pos, itemName, uniqueId, amount)
    local player, at = check(playerId, jobId, pos)
    local drugsMod = drugs()

    if not player or not drugsMod or type(itemName) ~= 'string' then
        return reply(ERR.GENERIC)
    end

    if sessionAt(jobId, at) then
        return reply(ERR.IN_USE)
    end

    local reservation = reservations[reservationKey(jobId, at)]
    if reservation and reservation.playerId ~= playerId and reservation['until'] > os.time() then
        return reply(ERR.IN_USE)
    end

    local seedPlant = drugsMod.GetSeedPlant and drugsMod.GetSeedPlant(itemName)
    if not seedPlant or not seedPlant.modifiedName then
        return reply(ERR.GENERIC)
    end

    local count = math.max(1, math.min(math.floor(tonumber(amount) or 1), cfg().SeedsPerSynthesis or 1))
    local inventory = Modules.Get('inventory')

    if not player:HasItem(itemName, count) or not inventory or inventory.RemoveItemFromCharacter(player, itemName, count) == false then
        return reply(ERR.NOT_OWNED)
    end

    reservations[reservationKey(jobId, at)] = nil

    local session = {
        id = DB.GenerateId(),
        jobId = jobId,
        pos = { x = at.x, y = at.y, z = at.z },
        owner = player:GetCharacterId(),
        state = 'seeded',
        itemName = itemName,
        modifiedName = seedPlant.modifiedName,
        count = count,
        fragments = randomFragments(),
        duration = cfg().SynthesisTime or 300,
    }

    sessions[session.id] = session
    persist(session)

    reply(nil, session.fragments)
end)

m:OnNetCb('laboratory:startSynthesis', function(playerId, reply, jobId, pos, fragmentsIdx)
    local player, at = check(playerId, jobId, pos)
    local session = player and sessionAt(jobId, at)
    local fragments = validFragments(fragmentsIdx)

    if not session or session.state ~= 'seeded' then
        return reply(ERR.GENERIC)
    end

    session.fragments = fragments or session.fragments
    session.state = 'running'
    session.startedAt = os.time()
    session.duration = cfg().SynthesisTime or 300
    persist(session)

    reply(nil)
end)

m:OnNetCb('laboratory:synthesisIsOver', function(playerId, reply, jobId, pos)
    local player, at = check(playerId, jobId, pos)
    local session = player and sessionAt(jobId, at)

    if not session or session.state ~= 'running' then
        return reply(ERR.GENERIC)
    end

    if os.time() - session.startedAt < (session.duration or 0) then
        return reply(ERR.NOT_READY)
    end

    sessions[session.id] = nil
    DB.Delete(SESSIONS, session.id)

    local secret = sequenceOf(session.itemName)
    local matches = 0

    for i = 1, GROUPS do
        if session.fragments[i] == secret[i] then
            matches = matches + 1
        end
    end

    local drugsMod = drugs()
    local quality = matches * 20 + (matches > 0 and math.random(0, 19) or 0)
    local tier = drugsMod and drugsMod.GetSeedTier and drugsMod.GetSeedTier(quality) or matches

    if tier <= 0 then
        return reply(nil, true)
    end

    local inventory = Modules.Get('inventory')
    local field = drugsMod and drugsMod.SEED_TIER_STACK_FIELD or 'tier'

    if not inventory or inventory.AddItemToCharacter(player, session.modifiedName, session.count, { [field] = tier }) == false then
        session.state = 'running'
        sessions[session.id] = session
        persist(session)
        return reply(ERR.GENERIC)
    end

    reply(nil, false)
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(500)
    end

    local now = os.time()

    for id, session in pairs(DB.All(SESSIONS) or {}) do
        if now - (session.touchedAt or 0) > (cfg().AbandonedSessionTime or 7 * 24 * 3600) then
            DB.Delete(SESSIONS, id)
        else
            session.id = session.id or id
            sessions[session.id] = session
        end
    end
end)

SEED.On('player:dropped', function(player)
    if not player then
        return
    end

    for key, reservation in pairs(reservations) do
        if reservation.playerId == player.source then
            reservations[key] = nil
        end
    end
end)

IO.Info('jobsbuilder: laboratory server ready')
