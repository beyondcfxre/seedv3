--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('api')

if not m then
    return
end

API.LoadConfig()

local function requirePlayer(identifier)
    if type(identifier) == 'number' or (type(identifier) == 'string' and identifier:match('^%d+$')) then
        return SEED.GetPlayer(tonumber(identifier))
    end

    if type(identifier) == 'string' then
        return SEED.GetPlayerByCharacterId(identifier) or SEED.GetPlayerByAccountId(identifier)
    end

    return nil
end

API.Register('GET', '/api/health', function(req, res)
    API.SendJson(res, 200, {
        ok = true,
        resource = API.ResourceName,
        version = API.Version,
        uptime = os.time() - (SEED.BootAt or os.time()),
        players = SEED.GetPlayerCount(),
        db = DB.GetDriver(),
    })
end, { auth = false })

API.Register('GET', '/api/players', function(_req, res)
    local players = {}

    for _, player in pairs(SEED.GetPlayers()) do
        players[#players + 1] = API.PublicPlayer(player)
    end

    API.SendJson(res, 200, { players = players, count = #players })
end)

API.Register('GET', '/api/players/:id', function(_req, res, params)
    local player = requirePlayer(params.id)

    if not player then
        return API.SendError(res, 404, 'player not found')
    end

    API.SendJson(res, 200, API.PublicPlayer(player))
end)

API.Register('GET', '/api/bans', function(_req, res)
    local bans = Modules.Get('bans')

    API.SendJson(res, 200, { bans = bans and bans.GetBans() or {} })
end)

API.Register('POST', '/api/ban', function(req, res)
    local bans = Modules.Get('bans')

    if not bans then
        return API.SendError(res, 503, 'bans module unavailable')
    end

    local body = API.GetBody(req)
    if not body then
        return API.SendError(res, 400, 'invalid json body')
    end

    local identifiers = body.identifiers

    if not identifiers and body.license then
        identifiers = { license = body.license }
    end

    if type(identifiers) ~= 'table' then
        return API.SendError(res, 400, 'license or identifiers required')
    end

    local duration = tonumber(body.duration) or 0

    local ban = bans.BanIdentifiers(identifiers, body.name or identifiers.license, body.reason or 'Banned by API', duration, nil)

    API.SendJson(res, 200, { ok = true, ban = BAN.Public(ban) })
end)

API.Register('POST', '/api/unban', function(req, res)
    local bans = Modules.Get('bans')

    if not bans then
        return API.SendError(res, 503, 'bans module unavailable')
    end

    local body = API.GetBody(req)

    if not body or (not body.id and not body.license) then
        return API.SendError(res, 400, 'id or license required')
    end

    local removed = bans.Unban(body.id or body.license)

    if not removed then
        return API.SendError(res, 404, 'ban not found')
    end

    API.SendJson(res, 200, { ok = true })
end)

API.Register('GET', '/api/logs', function(req, res)
    local logs = Modules.Get('logs')
    local query = API.GetQuery(req)

    if not logs then
        return API.SendError(res, 503, 'logs module unavailable')
    end

    local limit = math.min(tonumber(query.limit) or 100, 1000)

    API.SendJson(res, 200, { logs = logs.Get(query.category, limit) })
end)

API.Register('GET', '/api/events', function(req, res)
    local query = API.GetQuery(req)
    local limit = math.min(tonumber(query.limit) or 100, 1000)
    local events = {}
    local act = query.act

    for _, event in pairs(DB.All('events')) do
        if not act or event.act == act then
            events[#events + 1] = event
        end
    end

    table.sort(events, function(a, b)
        return (a.at or 0) > (b.at or 0)
    end)

    local sliced = {}

    for i = 1, math.min(#events, limit) do
        sliced[i] = events[i]
    end

    API.SendJson(res, 200, { events = sliced })
end)

API.Register('POST', '/api/broadcast', function(req, res)
    local body = API.GetBody(req)

    if not body or type(body.message) ~= 'string' or body.message == '' then
        return API.SendError(res, 400, 'message required')
    end

    local message = body.message:sub(1, 500)

    for _, player in pairs(SEED.GetPlayers()) do
        player:Notify(message, body.type)
    end

    API.SendJson(res, 200, { ok = true, sent = SEED.GetPlayerCount() })
end)

API.Register('POST', '/api/command', function(req, res)
    local body = API.GetBody(req)

    if not body or type(body.command) ~= 'string' or body.command == '' then
        return API.SendError(res, 400, 'command required')
    end

    local command = body.command:sub(1, 500)

    ExecuteCommand(command)
    IO.Info(('api: console command "%s"'):format(command))

    API.SendJson(res, 200, { ok = true })
end)

API.Register('POST', '/api/restart', function(req, res)
    local body = API.GetBody(req) or {}
    local scheduled = API.ScheduleRestart(tonumber(body.seconds) or 60, body.reason, body.resource)

    if not scheduled then
        return API.SendError(res, 409, 'a restart is already scheduled')
    end

    API.SendJson(res, 200, API.GetRestartState())
end)

API.Register('GET', '/api/restart', function(_req, res)
    API.SendJson(res, 200, API.GetRestartState())
end)

SetHttpHandler(function(req, res)
    API.Handle(req, res)
end)

m:OnStart(function()
    IO.Debug(('api: %d routes on the HTTP handler'):format(#API.Routes))
end)

exports('getApi', function()
    return API
end)

exports('RegisterRoute', function(method, path, handler, options)
    return API.Register(method, path, handler, options)
end)
