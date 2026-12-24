--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

local MAX_RANGE_SECONDS <const> = 90 * 24 * 60 * 60
local MAX_BUCKETS <const> = 4000
local MAX_LIMIT <const> = 500
local CACHE_MS <const> = 10 * 1000
local SNAPSHOT_MS <const> = 3 * 1000
local DRIVE_SAMPLE_SECONDS <const> = 15
local HEAT_GRID <const> = 100.0
local ONLINE_SLOT <const> = 3600

local Kind = m.EventKind
local Flow = m.Flow

local cache = {}
local cacheSize = 0
local snapshot = { docs = {}, at = -SNAPSHOT_MS }

local function ledger()
    local now = GetGameTimer()

    if now - snapshot.at >= SNAPSHOT_MS then
        local list = {}

        for _, doc in pairs(DB.All('stats_ledger')) do
            list[#list + 1] = doc
        end

        snapshot.docs = list
        snapshot.at = now
    end

    return snapshot.docs
end

local function allowedPlayer(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return nil, false
    end

    return player, player:HasPermission('access_statistics') or player:HasPermission('statistics.query')
end

local function metaOf(doc, key)
    local meta = doc.meta

    if type(meta) ~= 'table' then
        return nil
    end

    return meta[key]
end

local function cash(doc)
    local value = tonumber(metaOf(doc, 'cashValue'))

    if value then
        return value
    end

    return doc.amount or 0
end

local function set(list)
    local result = {}

    for i = 1, #list do
        result[list[i]] = true
    end

    return result
end

local STAFF_KICK <const> = set({ 'staff:kick', 'staff:kicked' })
local STAFF_BAN <const> = set({ 'staff:ban.permanent', 'staff:ban.temporary', 'staff:banned' })

local function itemFlow(doc)
    if doc.flow and doc.flow ~= Flow.NEUTRAL then
        return doc.flow
    end

    local quantity = doc.quantity or 0

    if quantity > 0 then
        return Flow.FAUCET
    elseif quantity < 0 then
        return Flow.SINK
    end

    return Flow.NEUTRAL
end

local function banKind(doc)
    if doc.source == 'staff:ban.permanent' then
        return 'permanent'
    elseif doc.source == 'staff:ban.temporary' then
        return 'temporary'
    end

    local detail = metaOf(doc, 'detail')
    local duration = type(detail) == 'table' and tonumber(detail.duration) or nil

    return duration and duration > 0 and 'temporary' or 'permanent'
end

local DIM <const> = {
    src = function(doc) return doc.source end,
    dom = function(doc) return doc.domain end,
    flow = function(doc) return doc.flow or Flow.NEUTRAL end,
    cur = function(doc) return doc.currency end,
    item = function(doc) return doc.itemName or metaOf(doc, 'item') end,
    cat = function(doc) return metaOf(doc, 'category') end,
    weapon = function(doc) return metaOf(doc, 'weapon') end,
    zone = function(doc) return doc.zone end,
    model = function(doc) return metaOf(doc, 'model') end,
    staff = function(doc) return metaOf(doc, 'actorName') end,
    subject = function(doc) return metaOf(doc, 'subject') end,
    action = function(doc) return doc.source and doc.source:match('^staff:report%.(.+)$') end,
    kind = banKind,
    mode = function(doc) return metaOf(doc, 'mode') end,
    inf = function(doc) return metaOf(doc, 'exact') == false end,
}

local function dims(names, overrides)
    local result = {}

    for i = 1, #names do
        result[names[i]] = DIM[names[i]]
    end

    for name, fn in pairs(overrides or {}) do
        result[name] = fn
    end

    return result
end

local function one() return 1 end

local METRICS <const> = {
    ['money.flow'] = {
        kind = Kind.MONEY,
        value = cash,
        dims = dims({ 'src', 'dom', 'flow', 'cur' }),
    },
    ['item.flow'] = {
        kind = Kind.ITEM,
        value = function(doc) return doc.quantity or 0 end,
        dims = dims({ 'src', 'dom', 'item', 'cat' }, { flow = itemFlow }),
    },
    ['session.time'] = {
        kind = Kind.SESSION,
        value = function(doc) return doc.amount or 0 end,
        dims = {},
    },
    ['kill.count'] = {
        kind = Kind.KILL,
        value = one,
        dims = dims({ 'weapon' }),
    },
    ['dwell.time'] = {
        kind = Kind.DWELL,
        value = function(doc) return doc.amount or 0 end,
        dims = dims({ 'zone' }),
    },
    ['lifecycle.count'] = {
        kind = Kind.LIFECYCLE,
        value = one,
        dims = dims({ 'src', 'subject' }),
    },
    ['action.count'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.domain ~= 'movement' end,
        value = one,
        dims = dims({ 'src', 'subject' }),
    },
    ['vehicle.time'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source == 'vehicle:drive' end,
        value = function() return DRIVE_SAMPLE_SECONDS end,
        dims = dims({ 'model' }),
    },
    ['vehicle.trade.value'] = {
        kind = Kind.MONEY,
        match = function(doc) return doc.domain == 'vehicle' or doc.domain == 'vehicles' end,
        value = function(doc) return math.abs(cash(doc)) end,
        dims = dims({ 'model' }),
    },
    ['staff.report'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source ~= nil and doc.source:find('^staff:report%.') ~= nil end,
        value = one,
        dims = dims({ 'staff', 'action' }),
    },
    ['staff.report.wait'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source == 'staff:report.taken' end,
        value = function(doc) return tonumber(metaOf(doc, 'wait')) or tonumber(metaOf(doc, 'waitSeconds')) or 0 end,
        dims = dims({ 'staff' }),
    },
    ['staff.ban'] = {
        kind = Kind.ACTION,
        match = function(doc) return STAFF_BAN[doc.source] == true end,
        value = one,
        dims = dims({ 'staff', 'kind' }),
    },
    ['staff.kick'] = {
        kind = Kind.ACTION,
        match = function(doc) return STAFF_KICK[doc.source] == true end,
        value = one,
        dims = dims({ 'staff' }),
    },
    ['staff.spectate.time'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source == 'staff:spectate' end,
        value = function(doc) return doc.amount or 0 end,
        dims = dims({ 'staff', 'mode' }),
    },
    ['staff.item.give'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source == 'staff:item.give' end,
        value = function(doc) return doc.quantity or doc.amount or 1 end,
        dims = dims({ 'staff' }),
    },
    ['staff.item.given'] = {
        kind = Kind.ACTION,
        match = function(doc) return doc.source == 'staff:item.give' end,
        value = function(doc) return doc.quantity or doc.amount or 1 end,
        dims = dims({ 'item' }),
    },
    ['coverage.value'] = {
        kind = Kind.MONEY,
        value = function(doc) return math.abs(cash(doc)) end,
        dims = dims({ 'dom', 'inf' }),
    },
}

local function passes(def, doc, filters)
    for key, expected in pairs(filters) do
        local dim = def.dims[key]

        if dim and tostring(dim(doc)) ~= tostring(expected) then
            return false
        end
    end

    return true
end

local function scan(def, from, to, filters, visit)
    for _, doc in ipairs(ledger()) do
        local at = doc.at

        if at and at >= from and at < to and doc.kind == def.kind
            and (not def.match or def.match(doc))
            and passes(def, doc, filters)
        then
            visit(doc, def.value(doc))
        end
    end
end

local function totalOf(def, from, to, filters)
    local value, count = 0, 0

    scan(def, from, to, filters, function(_, amount)
        value = value + amount
        count = count + 1
    end)

    return value, count
end

local function bucketCount(window)
    return math.max(1, math.min(MAX_BUCKETS, math.ceil((window.to - window.from) / window.size)))
end

local function bucketOf(window, at)
    return math.floor((at - window.from) / window.size)
end

local function newPoints(window)
    local points = {}

    for index = 0, bucketCount(window) - 1 do
        points[index + 1] = { ts = window.from + index * window.size, value = 0, count = 0 }
    end

    return points
end

local function sortedByMagnitude(list, limit)
    table.sort(list, function(a, b)
        return math.abs(a.value) > math.abs(b.value)
    end)

    for index = #list, limit + 1, -1 do
        list[index] = nil
    end

    return list
end

local function groupList(groupBy)
    if type(groupBy) == 'string' then
        local list = {}

        for name in groupBy:gmatch('[^,]+') do
            list[#list + 1] = name
        end

        return list
    end

    if type(groupBy) == 'table' then
        return groupBy
    end

    return {}
end

local function groupKey(def, doc, names)
    local keys = {}
    local parts = {}

    for i = 1, #names do
        local dim = def.dims[names[i]]
        local value = dim and dim(doc)

        if value == nil then
            value = 'unknown'
        end

        keys[names[i]] = value
        parts[i] = tostring(value)
    end

    if #names == 1 then
        return keys[names[1]], keys, parts[1]
    end

    return table.concat(parts, '|'), keys, table.concat(parts, '\0')
end

local function slotInfo(timestamp)
    local date = os.date('!*t', timestamp)
    return date.hour, date.wday - 1
end

local function onlineMatrix(window)
    local concurrency = {}
    local firstSlot = math.floor(window.from / ONLINE_SLOT) * ONLINE_SLOT

    for _, doc in ipairs(ledger()) do
        if doc.kind == Kind.SESSION and doc.at and (doc.amount or 0) > 0 then
            local finish = math.min(doc.at, window.to)
            local start = math.max(doc.at - doc.amount, window.from)

            if finish > start then
                local slot = math.floor(start / ONLINE_SLOT) * ONLINE_SLOT

                while slot < finish do
                    local overlap = math.min(finish, slot + ONLINE_SLOT) - math.max(start, slot)
                    concurrency[slot] = (concurrency[slot] or 0) + overlap / ONLINE_SLOT
                    slot = slot + ONLINE_SLOT
                end
            end
        end
    end

    local cells = {}
    local slots = 0
    local slot = firstSlot

    while slot < window.to and slots < MAX_BUCKETS * 2 do
        local hod, dow = slotInfo(slot)
        local id = dow * 24 + hod
        local cell = cells[id]

        if not cell then
            cell = { keys = { hod = hod, dow = dow }, value = 0, count = 0 }
            cell.key = ('%d|%d'):format(hod, dow)
            cells[id] = cell
        end

        cell.value = cell.value + (concurrency[slot] or 0)
        cell.count = cell.count + 1
        slot = slot + ONLINE_SLOT
        slots = slots + 1
    end

    local rows = {}

    for _, cell in pairs(cells) do
        rows[#rows + 1] = cell
    end

    return rows
end

local function currentOnline()
    return tonumber(m.GetMetrics()['players.online']) or 0
end

local function kpi(request, window)
    if request.metric == 'players.online' then
        return { value = currentOnline(), count = 1, previous = 0 }
    end

    local def = METRICS[request.metric]

    if not def then
        return { value = 0, count = 0, previous = 0 }
    end

    local value, count = totalOf(def, window.from, window.to, window.filters)
    local span = window.to - window.from
    local previous = totalOf(def, window.from - span, window.from, window.filters)
    local deltaPct = nil

    if previous ~= 0 then
        deltaPct = (value - previous) / math.abs(previous) * 100
    end

    return { value = value, count = count, previous = previous, deltaPct = deltaPct }
end

local function series(request, window)
    local def = METRICS[request.metric]
    local points = newPoints(window)

    if def then
        scan(def, window.from, window.to, window.filters, function(doc, amount)
            local point = points[bucketOf(window, doc.at) + 1]

            if point then
                point.value = point.value + amount
                point.count = point.count + 1
            end
        end)
    end

    return { points = points }
end

local function seriesBy(request, window)
    local def = METRICS[request.metric]
    local names = groupList(request.groupBy)

    if not def or #names == 0 then
        return { series = {} }
    end

    local groups = {}
    local totals = {}
    scan(def, window.from, window.to, window.filters, function(doc, amount)
        local key, _, identity = groupKey(def, doc, { names[1] })
        local group = groups[identity]

        if not group then
            group = { key = key, points = newPoints(window), total = 0 }
            groups[identity] = group
            totals[#totals + 1] = group
        end

        local point = group.points[bucketOf(window, doc.at) + 1]

        if point then
            point.value = point.value + amount
            point.count = point.count + 1
        end

        group.total = group.total + amount
    end)

    table.sort(totals, function(a, b)
        return math.abs(a.total) > math.abs(b.total)
    end)

    local result = {}

    for index = 1, math.min(#totals, window.limit) do
        result[index] = { key = totals[index].key, points = totals[index].points }
    end

    return { series = result }
end

local function breakdown(request, window)
    local names = groupList(request.groupBy)

    if request.metric == 'players.online.hod' then
        return { rows = onlineMatrix(window) }
    end

    local def = METRICS[request.metric]

    if not def or #names == 0 then
        return { rows = {} }
    end

    local groups = {}
    local list = {}

    scan(def, window.from, window.to, window.filters, function(doc, amount)
        local key, keys, identity = groupKey(def, doc, names)
        local row = groups[identity]

        if not row then
            row = { key = key, value = 0, count = 0 }

            if #names > 1 then
                row.keys = keys
            end

            groups[identity] = row
            list[#list + 1] = row
        end

        row.value = row.value + amount
        row.count = row.count + 1
    end)

    return { rows = sortedByMagnitude(list, window.limit) }
end

local function uniquePlayers(_, window)
    local seen = {}
    local count = 0

    for _, doc in ipairs(ledger()) do
        local at = doc.at
        local id = doc.accountId or doc.characterId

        if at and at >= window.from and at < window.to and id ~= nil and not seen[id] then
            seen[id] = true
            count = count + 1
        end
    end

    return { value = count }
end

local function coverage(_, window)
    local byDomain = breakdown({ metric = 'coverage.value', groupBy = 'dom' }, { from = window.from, to = window.to, filters = window.filters, limit = 50 })
    local byTagged = breakdown({ metric = 'coverage.value', groupBy = 'inf' }, { from = window.from, to = window.to, filters = window.filters, limit = 4 })

    local undeclared = {}

    for id, count in pairs(m.UnknownSources) do
        if count > 0 then
            undeclared[id] = count
        end
    end

    return {
        byDomain = byDomain.rows,
        byTagged = byTagged.rows,
        undeclaredSources = undeclared,
    }
end

local FIELD_NAMES <const> = { 'earned', 'spent', 'moved', 'play', 'drive', 'dwell', 'kills', 'acts', 'itemIn', 'itemOut', 'deaths' }

local function newFields()
    local fields = {}

    for i = 1, #FIELD_NAMES do
        fields[FIELD_NAMES[i]] = 0
    end

    return fields
end

local function actorOf(doc, level)
    if level == 'account' then
        return doc.accountId
    end

    return doc.characterId
end

local function victimOf(doc, level)
    if doc.kind ~= Kind.KILL then
        return nil
    end

    return metaOf(doc, level == 'account' and 'victimAccountId' or 'victimId')
end

local function addActor(fields, doc)
    local kind = doc.kind

    if kind == Kind.MONEY then
        local value = cash(doc)

        if value > 0 then
            fields.earned = fields.earned + value
        elseif value < 0 then
            fields.spent = fields.spent - value
        end

        if doc.flow == Flow.TRANSFER then
            fields.moved = fields.moved + math.abs(value)
        end
    elseif kind == Kind.ITEM then
        local quantity = doc.quantity or 0

        if quantity > 0 then
            fields.itemIn = fields.itemIn + quantity
        else
            fields.itemOut = fields.itemOut - quantity
        end
    elseif kind == Kind.SESSION then
        fields.play = fields.play + (doc.amount or 0)
    elseif kind == Kind.DWELL then
        fields.dwell = fields.dwell + (doc.amount or 0)
    elseif kind == Kind.KILL then
        fields.kills = fields.kills + 1
    elseif kind == Kind.ACTION then
        if doc.source == 'vehicle:drive' then
            fields.drive = fields.drive + DRIVE_SAMPLE_SECONDS
        elseif doc.domain ~= 'movement' then
            fields.acts = fields.acts + 1
        end
    end
end

local function playerLeaderboard(request, window)
    local level = request.level == 'account' and 'account' or 'character'
    local sort = type(request.sort) == 'string' and request.sort or 'earned'
    local byId = {}
    local list = {}

    local function entry(id)
        id = tostring(id)
        local row = byId[id]

        if not row then
            row = { id = id, fields = newFields() }
            byId[id] = row
            list[#list + 1] = row
        end

        return row
    end

    for _, doc in ipairs(ledger()) do
        local at = doc.at

        if at and at >= window.from and at < window.to then
            local actor = actorOf(doc, level)

            if actor ~= nil then
                addActor(entry(actor).fields, doc)
            end

            local victim = victimOf(doc, level)

            if victim ~= nil then
                local fields = entry(victim).fields
                fields.deaths = fields.deaths + 1
            end
        end
    end

    table.sort(list, function(a, b)
        return (a.fields[sort] or 0) > (b.fields[sort] or 0)
    end)

    for index = #list, window.limit + 1, -1 do
        list[index] = nil
    end

    return { rows = list }
end

local function playerProfile(request, window)
    local level = request.level == 'account' and 'account' or 'character'
    local id = tostring(request.id)
    local fields = newFields()
    local points = newPoints(window)
    local characters = {}
    local characterList = {}
    local found = false

    for _, point in ipairs(points) do
        for i = 1, #FIELD_NAMES do
            point[FIELD_NAMES[i]] = 0
        end
    end

    for _, doc in ipairs(ledger()) do
        local at = doc.at

        if at and at >= window.from and at < window.to then
            local actor = actorOf(doc, level)
            local victim = victimOf(doc, level)

            if actor ~= nil and tostring(actor) == id then
                found = true
                addActor(fields, doc)

                local point = points[bucketOf(window, at) + 1]

                if point then
                    addActor(point, doc)
                end

                if level == 'account' and doc.characterId ~= nil then
                    local characterId = tostring(doc.characterId)
                    local character = characters[characterId]

                    if not character then
                        character = { id = characterId, play = 0, earned = 0 }
                        characters[characterId] = character
                        characterList[#characterList + 1] = character
                    end

                    local partial = newFields()
                    addActor(partial, doc)
                    character.play = character.play + partial.play
                    character.earned = character.earned + partial.earned
                end
            end

            if victim ~= nil and tostring(victim) == id then
                found = true
                fields.deaths = fields.deaths + 1
            end
        end
    end

    if not found then
        return {}
    end

    table.sort(characterList, function(a, b)
        return a.play > b.play
    end)

    return { profile = { fields = fields, series = points, characters = characterList } }
end

local function playerEvents(request, window)
    local level = request.level == 'account' and 'account' or 'character'
    local id = tostring(request.id)
    local rows = {}

    for _, doc in ipairs(ledger()) do
        local at = doc.at
        local actor = actorOf(doc, level)

        if at and at >= window.from and at < window.to and doc.kind == Kind.MONEY
            and actor ~= nil and tostring(actor) == id
        then
            rows[#rows + 1] = { ts = at, src = doc.source, value = cash(doc) }
        end
    end

    table.sort(rows, function(a, b)
        return a.ts > b.ts
    end)

    for index = #rows, window.limit + 1, -1 do
        rows[index] = nil
    end

    return { rows = rows }
end

local function binCoords(x, y)
    return math.floor(x / HEAT_GRID), math.floor(y / HEAT_GRID)
end

local function heatSources(window, visit)
    for _, doc in ipairs(ledger()) do
        local at = doc.at

        if at and at >= window.from and at < window.to and doc.x and doc.y then
            local source = doc.source and m.Sources[doc.source]
            local layer = source and source.heat

            if layer then
                local weight = doc.kind == Kind.MONEY and math.abs(cash(doc)) or math.abs(doc.amount or 0)
                visit(layer, doc.x, doc.y, weight)
            end
        end
    end

    for _, doc in pairs(DB.All('stats_heat')) do
        local at = doc.at

        if at and at >= window.from and at < window.to and doc.layer then
            for bin, count in pairs(doc.bins or {}) do
                local gx, gy = tostring(bin):match('^(-?%d+):(-?%d+)$')

                if gx then
                    visit(doc.layer, tonumber(gx) * HEAT_GRID, tonumber(gy) * HEAT_GRID, 0, count)
                end
            end
        end
    end
end

local function heat(request, window)
    local layer = tostring(request.layer or 'movement')
    local cells = {}
    local list = {}
    local peak = 0

    heatSources(window, function(id, x, y, weight, count)
        if id ~= layer then
            return
        end

        local gx, gy = binCoords(x, y)
        local identity = gx .. ':' .. gy
        local cell = cells[identity]

        if not cell then
            cell = { x = gx, y = gy, c = 0, v = 0 }
            cells[identity] = cell
            list[#list + 1] = cell
        end

        cell.c = cell.c + (count or 1)
        cell.v = cell.v + weight
        peak = math.max(peak, cell.c)
    end)

    return { cells = list, size = HEAT_GRID, max = peak }
end

local function heatLayers(_, window)
    local seen = {}
    local layers = {}

    heatSources(window, function(id)
        if not seen[id] then
            seen[id] = true
            layers[#layers + 1] = { id = id }
        end
    end)

    return { layers = layers }
end

local HANDLERS <const> = {
    kpi = kpi,
    series = series,
    seriesBy = seriesBy,
    breakdown = breakdown,
    uniquePlayers = uniquePlayers,
    playerLeaderboard = playerLeaderboard,
    playerProfile = playerProfile,
    playerEvents = playerEvents,
    coverage = coverage,
    heat = heat,
    heatLayers = heatLayers,
}

function m.BuildBootstrap()
    local first = nil

    for _, doc in ipairs(ledger()) do
        if doc.at and (not first or doc.at < first) then
            first = doc.at
        end
    end

    local retention = GlobalCFG.LogRetentionDays or 30

    return {
        serverName = GetConvar('sv_projectName', GetConvar('sv_hostname', 'SEED')),
        firstBucket = first,
        retentionDays = retention,
        heatRetentionDays = retention,
        territories = {},
        enabled = (m:CFG() or {}).Enabled ~= false,
    }
end

function m.RunQuery(request)
    local handler = HANDLERS[request.kind]

    if not handler then
        return nil
    end

    local now = os.time()
    local from = math.floor(tonumber(request.from) or now - 24 * 60 * 60)
    local to = math.floor(tonumber(request.to) or now)

    to = math.min(to, now + 2 * 24 * 60 * 60)
    from = math.max(now - MAX_RANGE_SECONDS, math.min(from, to))

    local cacheKey = json.encode(request)
    local cached = cache[cacheKey]

    if cached and GetGameTimer() - cached.at < CACHE_MS then
        return cached.data
    end

    local window = {
        from = from,
        to = math.max(to, from + 1),
        size = m.GranularitySeconds[request.granularity] or m.GranularitySeconds.d,
        filters = type(request.filters) == 'table' and request.filters or {},
        limit = math.max(1, math.min(MAX_LIMIT, math.floor(tonumber(request.limit) or 25))),
    }

    local data = handler(request, window)

    if cacheSize >= 128 then
        cache = {}
        cacheSize = 0
    end

    cache[cacheKey] = { at = GetGameTimer(), data = data }
    cacheSize = cacheSize + 1

    return data
end

m:OnNetCb('bootstrap', function(playerId, reply)
    local player, allowed = allowedPlayer(playerId)

    if not player or not allowed then
        return reply({ error = 'forbidden' })
    end

    reply({ data = m.BuildBootstrap() })
end)

m:OnNetCb('query', function(playerId, reply, request)
    local player, allowed = allowedPlayer(playerId)

    if not player or not allowed then
        return reply({ error = 'forbidden' })
    end

    if type(request) ~= 'table' then
        return reply({ error = 'invalid_request' })
    end

    local ok, data = pcall(m.RunQuery, request)

    if not ok then
        IO.Warn(('statistics query failed: %s'):format(tostring(data)))
        return reply({ error = 'query_failed' })
    end

    if data == nil then
        return reply({ error = 'unknown_kind' })
    end

    reply({ data = data })
end)
