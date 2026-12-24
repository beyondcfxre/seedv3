--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('events')

if not m then
    return
end

local COLLECTION <const> = 'events'
local MAX_STORED <const> = 100000

local function serializeValue(value)
    if value == nil then
        return nil
    end

    if type(value) == 'Player' then
        return value:GetFullName() or value:GetName()
    end

    if type(value) == 'table' then
        local ok, encoded = pcall(json.encode, value)
        return ok and encoded:sub(1, 4000) or nil
    end

    return tostring(value):sub(1, 4000)
end

function m.Log(act, payload, options)
    assert(type(act) == 'string' and #act > 0, 'events.Log expects an act string')

    payload = payload or {}
    options = options or {}

    local action = m.ActionOfAct(act)
    local category = m.CategoryOfAction(action)
    local level = options.level or m.Level.INFO

    if not m.IsCategory(category) then
        category = m.Category.DEFAULT
    end

    local player = payload.player
    if type(player) ~= 'Player' then
        player = type(payload.source) == 'number' and SEED.GetPlayer(payload.source) or nil
    end

    local coords = payload.coords or payload.position

    if not coords and player then
        coords = player:GetCoords()
    end

    local fields = {}

    for key, value in pairs(payload) do
        if key ~= 'player' and key ~= 'source' and key ~= 'coords' and key ~= 'position' and key ~= 'message' then
            local serialized = serializeValue(value)

            if serialized then
                fields[key] = serialized
            end
        end
    end

    local event = {
        id = DB.GenerateId(),
        act = act,
        action = action,
        category = category,
        level = level,
        at = options.at or os.time(),
        message = payload.message and tostring(payload.message):sub(1, 4000) or nil,
        subject = payload.subject and tostring(payload.subject):sub(1, 255) or nil,
        accountId = player and player:GetAccountId() or nil,
        characterId = player and player:GetCharacterId() or nil,
        playerName = player and (player:GetFullName() or player:GetName()) or nil,
        source = player and player.source or (tonumber(payload.source) or nil),
        position = coords and {
            x = math.floor((coords.x or 0.0) * 100) / 100,
            y = math.floor((coords.y or 0.0) * 100) / 100,
            z = math.floor((coords.z or 0.0) * 100) / 100,
        } or nil,
        fields = fields,
    }

    if DB.IsReady() then
        DB.Set(COLLECTION, event.id, event)
    end

    m:Emit('logged', event)
    SEED.Emit('event:logged', event)

    local ingestUrl = GetConvar('seed_apiEventsUrl', '')

    if ingestUrl ~= '' then
        PerformHttpRequest(ingestUrl, function() end, 'POST', json.encode(event), {
            ['Content-Type'] = 'application/json',
            ['x-api-key'] = GetConvar('seed_apiKey', ''),
        })
    end

    return event
end

m.Track = m.Log
m.EmitEvent = m.Log

function m.Get(act, limit)
    local events = {}

    for _, event in pairs(DB.All(COLLECTION)) do
        if not act or event.act == act then
            events[#events + 1] = event
        end
    end

    table.sort(events, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    local count = math.min(#events, limit or 100)
    local sliced = {}

    for i = 1, count do
        sliced[i] = events[i]
    end

    return sliced
end

function m.Count()
    return DB.Count(COLLECTION)
end

CreateThread(function()
    while true do
        Wait(6 * 60 * 60 * 1000)

        local total = DB.Count(COLLECTION)

        if total > MAX_STORED then
            local oldest = {}

            for id, event in pairs(DB.All(COLLECTION)) do
                oldest[#oldest + 1] = { id = id, at = event.at or 0 }
            end

            table.sort(oldest, function(a, b)
                return a.at < b.at
            end)

            for i = 1, math.min(#oldest, total - MAX_STORED) do
                DB.Delete(COLLECTION, oldest[i].id)
            end
        end
    end
end)

m:OnStart(function()
    IO.Debug('events: structured emitter ready')
end)

exports('Log', m.Log)
exports('Get', m.Get)
exports('Count', m.Count)
