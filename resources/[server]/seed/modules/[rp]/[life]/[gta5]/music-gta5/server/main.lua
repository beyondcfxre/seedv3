--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('music-gta5')

local CFG <const> = m:CFG()
local COLLECTION <const> = 'music_tracks'
local VALIDATE_PERMISSION <const> = 'validate_music'

local tracks = {}
local loaded = false
local nextId = 1

local lastPublishAt = {}

local function load()
    if loaded or not DB.IsReady() then
        return
    end

    loaded = true

    for id, doc in pairs(DB.All(COLLECTION)) do
        doc.id = tostring(id)
        tracks[doc.id] = doc
        nextId = math.max(nextId, (tonumber(id) or 0) + 1)
    end
end

local function save(track)
    tracks[track.id] = track

    local doc = table.clone(track)
    doc.id = nil
    DB.Set(COLLECTION, track.id, doc)
end

function m.GetTrackById(id)
    load()

    return type(id) == 'string' and tracks[id] or (id ~= nil and tracks[tostring(id)]) or nil
end

local function clientTrack(track)
    return {
        id = track.id,
        title = track.title,
        artist = track.artist,
        cover = track.cover,
        url = track.url,
        createdAt = track.reviewedAt or track.createdAt,
    }
end

function m.GetCatalogue()
    load()

    local list = {}

    for _, track in pairs(tracks) do
        if track.status == 'approved' then
            list[#list + 1] = clientTrack(track)
        end
    end

    table.sort(list, function(a, b) return (a.createdAt or 0) > (b.createdAt or 0) end)

    return list
end

function m.GetPending()
    load()

    local list = {}

    for _, track in pairs(tracks) do
        if track.status == 'pending' then
            list[#list + 1] = track
        end
    end

    table.sort(list, function(a, b) return (a.createdAt or 0) < (b.createdAt or 0) end)

    return list
end

local function emitAll(event, ...)
    m:EmitClient(event, -1, ...)
end

function m.CanModerate(player)
    return player ~= nil and player:HasPermission(VALIDATE_PERMISSION) == true
end

local function emitModerators(event, ...)
    for _, player in pairs(SEED.GetPlayers()) do
        if m.CanModerate(player) then
            m:EmitClient(event, player.source, ...)
        end
    end
end

m.emitAll = emitAll
m.emitModerators = emitModerators
m.save = save
m.clientTrack = clientTrack

SEED.On('player:characterSelected', function(player)
    m:EmitClient('music:catalogue:init', player.source, m.GetCatalogue())

    if m.CanModerate(player) then
        m:EmitClient('music:pending:init', player.source, m.GetPending())
    end
end)

m:OnStart(function()
    CreateThread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        load()

        for _, player in pairs(SEED.GetPlayers()) do
            m:EmitClient('music:catalogue:init', player.source, m.GetCatalogue())

            if m.CanModerate(player) then
                m:EmitClient('music:pending:init', player.source, m.GetPending())
            end
        end
    end)
end)

local function labelCfg()
    local jobsbuilder = Modules.Get('jobsbuilder')
    local schema = jobsbuilder and jobsbuilder.Schema and jobsbuilder.Schema('label')

    return schema and schema:Get('cfg') or {}
end

local function labelOf(player)
    local societyMod = Modules.Get('society')
    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        local society = societyMod and societyMod.GetSociety(entry.id)
        local schema = society and (society.schemaName or (society.extra and society.extra.SchemaName))

        if schema == 'label' then
            return society
        end
    end

    return nil
end

function m.GetRights(player)
    if not player then
        return { allowed = false }
    end

    if player:IsStaff() then
        return { allowed = true, staff = true, autoApprove = m.CanModerate(player), cost = 0 }
    end

    local society = labelOf(player)

    if not society then
        return { allowed = false }
    end

    return {
        allowed = true,
        staff = false,
        autoApprove = false,
        cost = math.floor(tonumber(labelCfg().PublishCost) or 0),
        societyName = society.name,
        societyId = society.id,
    }
end

local function cleanText(value)
    if type(value) ~= 'string' then
        return nil
    end

    value = value:gsub('^%s+', ''):gsub('%s+$', '')

    if #value == 0 or #value > 60 then
        return nil
    end

    return value
end

local function hostAllowed(host)
    local allowed = CFG.AllowedAudioHosts or {}

    if #allowed == 0 then
        return true
    end

    host = host:lower()

    for _, entry in ipairs(allowed) do
        entry = entry:lower()

        if host == entry or host:sub(-(#entry + 1)) == '.' .. entry then
            return true
        end
    end

    return false
end

local AUDIO_EXTENSIONS <const> = { mp3 = true, ogg = true, oga = true, opus = true, wav = true, m4a = true, aac = true, flac = true, weba = true, webm = true }

local function cleanUrl(url)
    if type(url) ~= 'string' then
        return nil, 'INVALID_URL'
    end

    url = url:gsub('^%s+', ''):gsub('%s+$', '')

    local host, path = url:match('^https://([^/%?#]+)(/[^%?#]*)')

    if #url > 500 or not host or not path then
        return nil, 'INVALID_URL'
    end

    local extension = path:match('%.(%w+)$')

    if not extension or not AUDIO_EXTENSIONS[extension:lower()] then
        return nil, 'INVALID_URL'
    end

    if not hostAllowed(host) then
        return nil, 'HOST_REFUSED'
    end

    return url
end

local function cleanCover(cover)
    if cover == nil or cover == '' then
        return nil
    end

    if type(cover) ~= 'string' or #cover > 500 or not cover:match('^https://[^%s]+$') or cover:find('[%c<>"\'`\\]') then
        return false
    end

    return cover
end

local function ownsTrack(track, player)
    local publisher = track.publisher or {}

    if publisher.characterId and publisher.characterId == player:GetCharacterId() then
        return true
    end

    local society = publisher.societyId and labelOf(player)

    return society ~= nil and society.id == publisher.societyId
end

function m.Publish(player, data)
    load()

    if type(data) ~= 'table' then
        return { ok = false, error = 'GENERIC' }
    end

    local rights = m.GetRights(player)

    if not rights.allowed then
        return { ok = false, error = 'NOT_ALLOWED' }
    end

    local title, artist = cleanText(data.title), cleanText(data.artist)

    if not title then
        return { ok = false, error = 'INVALID_TITLE' }
    end

    if not artist then
        return { ok = false, error = 'INVALID_ARTIST' }
    end

    local url, urlError = cleanUrl(data.url)

    if not url then
        return { ok = false, error = urlError }
    end

    local cover = cleanCover(data.cover)

    if cover == false then
        return { ok = false, error = 'INVALID_COVER' }
    end

    local characterId = player:GetCharacterId()
    local now = os.time()

    if lastPublishAt[characterId] and now - lastPublishAt[characterId] < (tonumber(CFG.PublishCooldown) or 30) then
        return { ok = false, error = 'RATE_LIMITED' }
    end

    local pendingCount = 0

    for _, track in pairs(tracks) do
        if track.url == url and track.status ~= 'rejected' and track.status ~= 'removed' then
            return { ok = false, error = 'DUPLICATE_URL' }
        end

        if track.status == 'pending' then
            local publisher = track.publisher or {}

            if (rights.societyId and publisher.societyId == rights.societyId) or (not rights.societyId and publisher.characterId == characterId) then
                pendingCount = pendingCount + 1
            end
        end
    end

    if not rights.autoApprove and pendingCount >= (tonumber(CFG.MaxPendingPerPublisher) or 5) then
        return { ok = false, error = 'RATE_LIMITED' }
    end

    local cost = rights.cost or 0
    local paid = false

    if cost > 0 then
        local bank = Modules.Get('banking-gta5')
        local account = bank and rights.societyId and bank.GetSocietyAccount(rights.societyId)

        if not account then
            return { ok = false, error = 'NO_FUNDS' }
        end

        local purchase = bank.BankActionType and bank.BankActionType.PURCHASE or 6

        if bank.RemoveMoney(account, cost, purchase, { cost, title }, 'Publication musicale') ~= true then
            return { ok = false, error = 'NO_FUNDS' }
        end

        paid = true
    end

    local character = player:GetCharacter() or {}

    local track = {
        id = tostring(nextId),
        title = title,
        artist = artist,
        cover = cover,
        url = url,
        status = rights.autoApprove and 'approved' or 'pending',
        publisher = {
            characterId = characterId,
            name = ('%s %s'):format(character.firstname or '', character.lastname or ''):gsub('^%s+', ''):gsub('%s+$', ''),
            staff = rights.staff == true,
            societyId = rights.societyId,
            societyName = rights.societyName,
        },
        cost = cost,
        paid = paid,
        createdAt = now,
    }

    nextId = nextId + 1
    lastPublishAt[characterId] = now

    if track.status == 'approved' then
        track.reviewedAt = now
        track.reviewedBy = characterId
    end

    save(track)

    if track.status == 'approved' then
        emitAll('music:catalogue:add', clientTrack(track))
    else
        emitModerators('music:pending:add', track)
    end

    return { ok = true, status = track.status }
end

function m.GetPublications(player)
    load()

    local list = {}

    for _, track in pairs(tracks) do
        if ownsTrack(track, player) then
            list[#list + 1] = {
                id = track.id,
                title = track.title,
                artist = track.artist,
                cover = track.cover,
                url = track.url,
                status = track.status,
                reviewNote = track.reviewNote,
                createdAt = track.createdAt,
            }
        end
    end

    table.sort(list, function(a, b) return (a.createdAt or 0) > (b.createdAt or 0) end)

    return list
end

function m.EditPublication(player, data)
    local track = type(data) == 'table' and m.GetTrackById(data.id)

    if not track or not ownsTrack(track, player) or track.status == 'removed' or track.status == 'rejected' then
        return { ok = false, error = 'NOT_ALLOWED' }
    end

    local title = data.title ~= nil and cleanText(data.title) or track.title
    local artist = data.artist ~= nil and cleanText(data.artist) or track.artist
    local cover = data.cover ~= nil and cleanCover(data.cover) or track.cover

    if not title then
        return { ok = false, error = 'INVALID_TITLE' }
    end

    if not artist then
        return { ok = false, error = 'INVALID_ARTIST' }
    end

    if cover == false then
        return { ok = false, error = 'INVALID_COVER' }
    end

    track.title, track.artist, track.cover = title, artist, cover or nil
    save(track)

    if track.status == 'approved' then
        emitAll('music:catalogue:update', clientTrack(track))
    else
        emitModerators('music:pending:update', track)
    end

    return { ok = true }
end

function m.Refund(track)
    if not track.paid or (track.cost or 0) <= 0 or not (track.publisher or {}).societyId then
        return
    end

    local bank = Modules.Get('banking-gta5')
    local account = bank and bank.GetSocietyAccount(track.publisher.societyId)

    if account then
        local refund = bank.BankActionType and bank.BankActionType.REFUND or 11
        bank.AddMoney(account, track.cost, refund, { track.cost, track.title }, 'Remboursement publication musicale')
        track.paid = false
    end
end
