--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('logs')

if not m then
    return
end

local COLLECTION <const> = 'logs'
local MAX_FIELDS_LENGTH <const> = 2000
local MAX_STORED <const> = 5000

local webhooks = {}

local function webhookFor(category)
    local perCategory = webhooks[category] or GetConvar(('seed_logsWebhook_%s'):format(category), '')

    if perCategory and perCategory ~= '' then
        return perCategory
    end

    return GetConvar('seed_discordLogsWebhook', '')
end

local function describe(value)
    if type(value) == 'Player' then
        local name = value:GetFullName() or value:GetName()
        local license = value:GetIdentifier('license') or 'unknown'

        return ('%s (%s)'):format(name, license)
    end

    if isInstance and isInstance(value) then
        return tostring(value)
    end

    if type(value) == 'table' then
        local ok, encoded = pcall(json.encode, value)
        return ok and encoded:sub(1, MAX_FIELDS_LENGTH) or '[table]'
    end

    return tostring(value)
end

local function interpolate(text, data)
    if not data then
        return text
    end

    return (text:gsub('%${([%w_%.]+)}', function(key)
        local value = data[key]
        return value ~= nil and describe(value) or ('${%s}'):format(key)
    end))
end

local function actorSuffix(category, actor)
    if not actor then
        return ''
    end

    return (' | %s | %s'):format(actor:GetFullName() or actor:GetName(), actor:GetCharacterId() or '-')
end

local function sendDiscord(category, message, fields)
    local url = webhookFor(category)

    if not url or url == '' then
        return
    end

    local lines = { message }

    if fields then
        for key, value in pairs(fields) do
            if key ~= 'actor' then
                lines[#lines + 1] = ('%s: %s'):format(key, describe(value))
            end
        end
    end

    local payload = json.encode({
        username = ('SEED · %s'):format(category),
        allowed_mentions = { parse = {} },
        embeds = {
            {
                description = table.concat(lines, '\n'):sub(1, 3800),
                color = 0x2F80ED,
                timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
            },
        },
    })

    PerformHttpRequest(url, function() end, 'POST', payload, {
        ['Content-Type'] = 'application/json',
    })
end

function m.Write(category, template, data, level)
    category = tostring(category or 'default')
    template = tostring(template or '')

    local message = interpolate(template, data)
    local actor = type(data) == 'table' and type(data.actor) == 'Player' and data.actor or nil

    local log = {
        id = DB.GenerateId(),
        category = category,
        message = message,
        level = level or 'info',
        actorName = actor and (actor:GetFullName() or actor:GetName()) or nil,
        actorId = actor and actor:GetAccountId() or nil,
        characterId = actor and actor:GetCharacterId() or nil,
        fields = {},
        at = os.time(),
    }

    if type(data) == 'table' then
        for key, value in pairs(data) do
            if key ~= 'actor' then
                log.fields[key] = describe(value)
            end
        end
    end

    IO.Debug(('[%s] %s'):format(category, message .. actorSuffix(category, actor)))

    if DB.IsReady() then
        DB.Set(COLLECTION, log.id, log)
    end

    sendDiscord(category, message, data)

    SEED.Emit('logs:written', log)
    return log
end

function m.WriteConsole(category, template, data)
    IO.Debug(('[%s] %s'):format(category, interpolate(template, data)))
end

function m.SetWebhook(category, url)
    assert(type(category) == 'string' and type(url) == 'string', 'logs.SetWebhook expects a category and a url')

    webhooks[category] = url
end

function m.Get(category, limit)
    local logs = {}

    for _, log in pairs(DB.All(COLLECTION)) do
        if not category or log.category == category then
            logs[#logs + 1] = log
        end
    end

    table.sort(logs, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    local count = math.min(#logs, limit or 100)
    local sliced = {}

    for i = 1, count do
        sliced[i] = logs[i]
    end

    return sliced
end

CreateThread(function()
    while true do
        Wait(60 * 60 * 1000)

        local logs = {}

        for id, log in pairs(DB.All(COLLECTION)) do
            logs[#logs + 1] = { id = id, at = log.at or 0 }
        end

        if #logs > MAX_STORED then
            table.sort(logs, function(a, b)
                return a.at < b.at
            end)

            for i = 1, #logs - MAX_STORED do
                DB.Delete(COLLECTION, logs[i].id)
            end
        end
    end
end)

m:OnStart(function()
    IO.Debug('logs: ready')
end)

exports('Write', m.Write)
exports('SetWebhook', m.SetWebhook)
exports('Get', m.Get)

LOGS = m
