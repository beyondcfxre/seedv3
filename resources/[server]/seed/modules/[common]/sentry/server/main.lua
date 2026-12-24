--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('sentry')

if not m then
    return
end

local MAX_ERROR_LENGTH <const> = 8 * 1024
local MAX_STACK_LENGTH <const> = 16 * 1024
local DEDUP_MS <const> = 60 * 1000
local RECENT_LIMIT <const> = 50
local SAMPLE_DEFAULT <const> = 1.0

m.Recent = m.Recent or {}

local seen = {}

local allowances = {}

local function allow(playerId)
    local now = GetGameTimer()
    local entry = allowances[playerId]

    if not entry or now - entry.at > 60000 then
        allowances[playerId] = { at = now, count = 1 }
        return true
    end

    if entry.count >= 10 then
        return false
    end

    entry.count = entry.count + 1
    return true
end

local dsn = nil
local dsnString = nil

local stats = {
    captured = 0,
    sent = 0,
    failed = 0,
    dropped = 0,
    deduplicated = 0,
}

local function toErrorString(value)
    if type(value) == 'string' then
        return value
    end

    local ok, encoded = pcall(json.encode, value)
    return ok and encoded or tostring(value)
end

local function truncate(value, max)
    if #value > max then
        return value:sub(1, max)
    end

    return value
end

local function fingerprintOf(err)
    local firstLine = err:match('^[^\n]+') or err

    return firstLine:gsub('%d+', '#'):sub(1, 160)
end

local function sampleRate()
    local rate = tonumber(GetConvar('seed_sentrySampleRate', tostring(SAMPLE_DEFAULT))) or SAMPLE_DEFAULT
    return math.max(0.0, math.min(1.0, rate))
end

local function userFor(playerId)
    local player = playerId and SEED.GetPlayer(playerId)

    if not player then
        return nil
    end

    return {
        id = player:GetCharacterId() or player:GetAccountId(),
        username = player:GetFullName() or player:GetName(),
    }
end

local function buildEvent(level, err, stack, playerId, extra)
    local errorString = truncate(toErrorString(err), MAX_ERROR_LENGTH)
    local event = m.EnvelopeEvent(UUID.V4(), os.date('!%Y-%m-%dT%H:%M:%SZ'), 'other', {
        level = level == 1 and 'error' or 'error',
        logger = 'seed',
        transaction = errorString:match('^[^\n:]+'),
        serverName = SERVER_NAME,
        release = VERSION,
        environment = PROD and 'production' or 'development',
        tags = {
            serverId = SERVER_ID,
            resource = CURRENT_RESOURCE,
            source = level == 1 and 'script' or 'exception',
        },
        extra = extra,
        fingerprint = { fingerprintOf(errorString) },
    })

    local frames = nil

    if type(stack) == 'string' and stack ~= '' then
        local ok, parsed = pcall(m.StackTrace.New, truncate(stack, MAX_STACK_LENGTH))
        if ok and parsed then
            frames = parsed:SerializeToSentry()
        end
    elseif type(stack) == 'table' then
        local ok, parsed = pcall(m.StackTrace.New, stack)
        if ok and parsed then
            frames = parsed:SerializeToSentry()
        end
    end

    event:AddException({
        type = level == 1 and 'ScriptError' or 'Error',
        value = errorString,
        stacktrace = frames or { frames = {} },
        mechanism = { handled = false, type = level == 1 and 'fivem_script' or 'fivem_exception' },
    })

    local user = userFor(playerId)

    if user then
        event:SetUser(user)
    end

    return event
end

local function sendEnvelope(event)
    if not dsn or not dsnString then
        return false
    end

    local envelope = m.Envelope(event.eventId, dsnString, {
        name = 'seed-sentry',
        version = VERSION,
    }, os.date('!%Y-%m-%dT%H:%M:%S.000Z'))

    envelope:AddEventItem(event)

    local payload = envelope:Serialize()
    local auth = ('Sentry sentry_version=7, sentry_client=seed-sentry/%s, sentry_key=%s'):format(VERSION, dsn.publicKey)

    if dsn.pass then
        auth = auth .. ', sentry_secret=' .. dsn.pass
    end

    local base = ('%s://%s%s'):format(dsn.protocol, dsn.host, dsn.port and (':' .. dsn.port) or '')
    local path = dsn.path and ('/' .. dsn.path) or ''
    local url = ('%s%s/api/%s/envelope/'):format(base, path, dsn.projectId)

    local ok = pcall(PerformHttpRequest, url, function(status)
        if status < 200 or status >= 300 then
            stats.failed = stats.failed + 1
            IO.Warn(('sentry: envelope rejected with HTTP %s'):format(tostring(status)))
        end
    end, 'POST', payload, {
        ['Content-Type'] = 'application/x-sentry-envelope',
        ['X-Sentry-Auth'] = auth,
    })

    if not ok then
        stats.failed = stats.failed + 1
        return false
    end

    stats.sent = stats.sent + 1
    return true
end

local function keepRecent(entry)
    m.Recent[#m.Recent + 1] = entry

    if #m.Recent > RECENT_LIMIT then
        table.remove(m.Recent, 1)
    end

    if DB.IsReady() then
        DB.Set('sentry_errors', 'recent', {
            id = 'recent',
            at = os.time(),
            entries = m.Recent,
        })
    end
end

function m.Capture(level, err, stack, playerId, extra)
    stats.captured = stats.captured + 1

    local errorString = truncate(toErrorString(err), MAX_ERROR_LENGTH)

    if errorString == '' then
        stats.dropped = stats.dropped + 1
        return nil
    end

    local fingerprint = fingerprintOf(errorString)
    local now = GetGameTimer()
    local previous = seen[fingerprint]

    if previous and now - previous.at < DEDUP_MS then
        previous.count = previous.count + 1
        stats.deduplicated = stats.deduplicated + 1
        return nil
    end

    seen[fingerprint] = { at = now, count = 1 }

    local event = buildEvent(level, errorString, stack, playerId, extra)

    if not event then
        stats.dropped = stats.dropped + 1
        return nil
    end

    local sent = false

    if math.random() <= sampleRate() then
        sent = sendEnvelope(event)
    else
        stats.dropped = stats.dropped + 1
    end

    keepRecent({
        eventId = event.eventId,
        at = os.time(),
        level = level,
        error = errorString:sub(1, 500),
        source = playerId,
        sent = sent,
    })

    if not sent then
        IO.Warn(('sentry: %s'):format(errorString:sub(1, 300)))
    end

    return event.eventId
end

m:OnNet('sendError', function(playerId, level, err, stack)
    if type(level) ~= 'number' then
        return
    end

    if level ~= 1 and level ~= 2 then
        return
    end

    local player = SEED.GetPlayer(playerId)

    if player then
        if not allow(playerId) then
            return
        end

        m.Capture(level, err, stack, playerId, {
            playerName = player:GetFullName() or player:GetName(),
        })
    end
end)

function m.GetRecent()
    return table.clone(m.Recent)
end

function m.GetStats()
    return {
        enabled = dsn ~= nil,
        dsn = dsn and (dsn.protocol .. '://' .. dsn.host .. '/' .. dsn.projectId) or nil,
        sampledRate = sampleRate(),
        captured = stats.captured,
        sent = stats.sent,
        failed = stats.failed,
        dropped = stats.dropped,
        deduplicated = stats.deduplicated,
        recent = #m.Recent,
    }
end

m:OnStart(function()
    local stored = DB.Get('sentry_errors', 'recent')

    if type(stored) == 'table' and type(stored.entries) == 'table' then
        m.Recent = stored.entries
    end

    local configured = GetConvar('seed_sentryDsn', GetConvar('sentry_dsn', ''))

    if configured ~= '' then
        dsn = m.MakeDsn(configured)
        dsnString = dsn and m.DsnToString(dsn) or nil
    end

    if not dsn then
        IO.Warn('sentry: no valid seed_sentryDsn configured, errors are logged locally only')
    else
        IO.Info(('sentry: ready (%s)'):format(dsn.host))
    end

    CreateThread(function()
        while true do
            Wait(DEDUP_MS)

            local now = GetGameTimer()

            for fingerprint, entry in pairs(seen) do
                if now - entry.at > DEDUP_MS * 5 then
                    seen[fingerprint] = nil
                end
            end

            for playerId, entry in pairs(allowances) do
                if now - entry.at > 60000 and not SEED.GetPlayer(playerId) then
                    allowances[playerId] = nil
                end
            end
        end
    end)
end)
