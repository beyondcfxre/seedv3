--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('automod')

if not m then
    return
end

local MAX_TEXT <const> = 500
local MAX_EVIDENCE <const> = 160

m.Detectors = {}

m.Score = m.Score or {}

local function normalize(text)
    text = text:gsub('[%z\1-\31]', ' ')
    text = text:gsub('\226\128[\128-\139]', '')
    text = text:gsub('%s+', ' ')

    return text:sub(1, MAX_TEXT)
end

local function capsRatio(text)
    local letters, caps = 0, 0

    for i = 1, #text do
        local byte = text:byte(i)

        if byte >= 65 and byte <= 90 then
            letters = letters + 1
            caps = caps + 1
        elseif byte >= 97 and byte <= 122 then
            letters = letters + 1
        end
    end

    if letters < 12 then
        return 0.0
    end

    return caps / letters
end

local function repeatedRuns(text)
    local longest = 0
    local run = 1
    local previous = nil

    for i = 1, #text do
        local char = text:sub(i, i)

        if char == previous then
            run = run + 1
        else
            run = 1
            previous = char
        end

        if run > longest then
            longest = run
        end
    end

    return longest
end

local function linkCount(text)
    local count = 0

    for _ in text:gmatch('https?://[%w%.%-_/%%%?%=&]+') do
        count = count + 1
    end

    return count
end

local function invited(text)
    if text:find('discord%.gg/') or text:find('discord%.com/invite') or text:find('discordapp%.com/invite') then
        return 100
    end

    return 0
end

local function profanity(text, words)
    local lowered = text:lower()
    local found = nil

    for word in pairs(words) do
        if lowered:find(word, 1, true) then
            found = word
        end
    end

    return found and 70 or 0, found
end

function m.RegisterDetector(id, weight, fn)
    m.Detectors[id] = { id = id, weight = weight, fn = fn }
end

local blockedWords = {}

do
    local configured = GetConvar('seed_automodWords', '')

    for rawWord in configured:gmatch('[^,]+') do
        local word = rawWord:lower():gsub('^%s+', ''):gsub('%s+$', '')

        if #word >= 3 then
            blockedWords[word] = true
        end
    end
end

m.RegisterDetector('invite', 100, function(text)
    local score = invited(text)
    return score, score > 0 and 'discord invite' or nil
end)

m.RegisterDetector('links', 30, function(text)
    local count = linkCount(text)

    if count > 2 then
        return math.min(60, (count - 2) * 20), ('%d links'):format(count)
    end

    return 0
end)

m.RegisterDetector('caps', 25, function(text)
    local ratio = capsRatio(text)

    if ratio > 0.7 then
        return math.min(40, math.floor(ratio * 50)), ('%.0f%% caps'):format(ratio * 100)
    end

    return 0
end)

m.RegisterDetector('repeat', 20, function(text)
    local longest = repeatedRuns(text)

    if longest >= 8 then
        return math.min(40, longest * 3), ('run of %d'):format(longest)
    end

    return 0
end)

m.RegisterDetector('words', 70, function(text)
    return profanity(text, blockedWords)
end)

function m.Analyze(text, context)
    if type(text) ~= 'string' or text == '' then
        return { score = 0, flagged = false, categories = {}, text = '' }
    end

    text = normalize(text)
    context = context or {}

    local score = 0
    local categories = {}

    for id, detector in pairs(m.Detectors) do
        local ok, value, evidence = pcall(detector.fn, text, context)

        if ok and type(value) == 'number' and value > 0 then
            score = score + value * (detector.weight / 100)
            categories[#categories + 1] = {
                id = id,
                score = value,
                evidence = type(evidence) == 'string' and evidence:sub(1, MAX_EVIDENCE) or nil,
            }
        end
    end

    score = math.max(0, math.min(100, math.floor(score + 0.5)))

    return {
        score = score,
        flagged = score >= (tonumber(GetConvar('seed_automodThreshold', '60')) or 60),
        categories = categories,
        text = text,
    }
end

function m.Check(playerId, text, context)
    if not GetConvarBool('seed_automodEnabled', true) then
        return { score = 0, flagged = false, categories = {}, text = tostring(text) }
    end

    local player = SEED.GetPlayer(playerId)

    if player and player:HasPermission('automod_bypass') then
        return { score = 0, flagged = false, categories = {}, text = tostring(text) }
    end

    context = context or {}
    context.playerId = playerId

    local result = m.Analyze(text, context)

    m.Score[playerId] = (m.Score[playerId] or 0) + result.score

    if result.flagged then
        local logs = Modules.Get('logs')

        if logs and logs.Write then
            logs.Write('automod.flagged', '${actor} a été signalé par automod (${score}, ${reason})', {
                actor = player or ('player %d'):format(playerId),
                score = result.score,
                reason = result.categories[1] and result.categories[1].id or 'unknown',
            })
        end

        SEED.Emit('automod:flagged', playerId, result, context)

        local action = GetConvar('seed_automodAction', 'log')

        if action == 'kick' and result.score >= 90 and player then
            player:Kick('Automod: message non conforme')
        end
    end

    return result
end

function m.GetScore(playerId)
    return m.Score[playerId] or 0
end

function m.ResetScore(playerId)
    m.Score[playerId] = nil
end

function m.GetStats()
    local byCategory = {}

    for id in pairs(m.Detectors) do
        byCategory[id] = 0
    end

    return {
        enabled = GetConvarBool('seed_automodEnabled', true),
        threshold = tonumber(GetConvar('seed_automodThreshold', '60')) or 60,
        action = GetConvar('seed_automodAction', 'log'),
        detectors = byCategory,
        watchedWords = (function()
            local count = 0
            for _ in pairs(blockedWords) do count = count + 1 end
            return count
        end)(),
    }
end

local messageAllowance = {}

local function allowMessage(playerId)
    local now = GetGameTimer()
    local entry = messageAllowance[playerId]

    if not entry or now - entry.at > 10000 then
        messageAllowance[playerId] = { at = now, count = 1 }
        return true
    end

    if entry.count >= 10 then
        return false
    end

    entry.count = entry.count + 1
    return true
end

m:OnNet('message', function(playerId, text, channel)
    if type(text) ~= 'string' or #text > MAX_TEXT then
        return
    end

    if not allowMessage(playerId) then
        return
    end

    m.Check(playerId, text, { channel = type(channel) == 'string' and channel or 'chat' })
end)

AddEventHandler('playerDropped', function()
    m.ResetScore(source)
    messageAllowance[source] = nil
end)

exports('analyze', m.Analyze)
exports('check', m.Check)
exports('stats', m.GetStats)
