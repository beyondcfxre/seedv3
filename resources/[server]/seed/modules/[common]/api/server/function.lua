--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function API.GetHeader(req, name)
    local headers = req.headers
    if not headers then
        return nil
    end

    local value = headers[name] or headers[name:lower()]

    if value == nil then
        for key, headerValue in pairs(headers) do
            if key:lower() == name:lower() then
                return headerValue
            end
        end
    end

    return value
end

function API.GetPath(req)
    local path = req.path or '/'
    local queryIndex = path:find('?', 1, true)

    if queryIndex then
        path = path:sub(1, queryIndex - 1)
    end

    return path
end

function API.GetQuery(req)
    local query = {}
    local path = req.path or ''
    local queryString = path:match('%?(.*)$') or ''

    for key, value in queryString:gmatch('([^&=]+)=?([^&]*)') do
        query[API.Decode(key)] = API.Decode(value)
    end

    return query
end

function API.GetBody(req)
    local raw = req.body or req.data

    if type(raw) ~= 'string' or raw == '' then
        return nil
    end

    local ok, decoded = pcall(json.decode, raw)

    if not ok or type(decoded) ~= 'table' then
        return nil
    end

    return decoded
end

function API.SendJson(res, status, body)
    local payload = type(body) == 'string' and body or json.encode(body)

    res.writeHead(status, {
        ['Content-Type'] = 'application/json; charset=utf-8',
        ['Cache-Control'] = 'no-store',
        ['Access-Control-Allow-Origin'] = '*',
        ['Access-Control-Allow-Headers'] = 'content-type, x-api-key, authorization',
        ['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS',
    })

    res.send(payload)
end

function API.SendError(res, status, message)
    API.SendJson(res, status, { error = message, status = status })
end

function API.GetClientAddress(req)
    return API.GetHeader(req, 'x-forwarded-for')
        or API.GetHeader(req, 'x-real-ip')
        or 'local'
end

function API.IsAuthorized(req)
    local key = API.GetKey()

    if key == '' then
        return false
    end

    local provided = API.GetHeader(req, 'x-api-key')

    if not provided then
        local authorization = API.GetHeader(req, 'authorization') or ''

        if authorization:sub(1, 7):lower() == 'bearer ' then
            provided = authorization:sub(8)
        end
    end

    if not provided then
        local query = API.GetQuery(req)
        provided = query.key or query.apiKey
    end

    return type(provided) == 'string' and provided == key
end

function API.CheckRateLimit(identifier)
    local now = GetGameTimer()
    local bucket = API.RateBuckets[identifier]

    if not bucket or bucket.resetAt <= now then
        API.RateBuckets[identifier] = { count = 1, resetAt = now + API.RateLimit.windowMs }
        return true
    end

    if bucket.count >= API.RateLimit.limit then
        return false
    end

    bucket.count = bucket.count + 1
    return true
end

function API.Decode(value)
    value = value:gsub('%+', ' ')

    return (value:gsub('%%(%x%x)', function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

function API.PublicPlayer(player)
    local character = player:GetCharacter()

    return {
        source = player.source,
        name = player:GetFullName() or player:GetName(),
        accountId = player:GetAccountId(),
        characterId = player:GetCharacterId(),
        license = player:GetIdentifier('license'),
        ping = player:GetPing(),
        coords = (function()
            local coords = player:GetCoords()
            return { x = coords.x, y = coords.y, z = coords.z }
        end)(),
        currencies = character and character.currencies or {},
    }
end
