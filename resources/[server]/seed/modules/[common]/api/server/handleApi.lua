--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

CreateThread(function()
    while true do
        Wait(5 * 60 * 1000)

        local now = GetGameTimer()

        for identifier, bucket in pairs(API.RateBuckets) do
            if bucket.resetAt <= now then
                API.RateBuckets[identifier] = nil
            end
        end
    end
end)

function API.Handle(req, res)
    local method = (req.method or 'GET'):upper()
    local path = API.GetPath(req)

    if method == 'OPTIONS' then
        API.SendJson(res, 200, { ok = true })
        return
    end

    local route, params = API.Match(method, path)

    if not route then
        API.SendError(res, 404, 'route not found')
        return
    end

    local isPublic = not route.auth or API.IsPublicRoute(method, path)

    if not isPublic then
        if API.GetKey() == '' then
            API.SendError(res, 503, 'api key not configured')
            return
        end

        if not API.IsAuthorized(req) then
            API.SendError(res, 401, 'unauthorized')
            return
        end
    end

    if not API.CheckRateLimit(API.GetClientAddress(req) .. ':' .. method .. ' ' .. path) then
        API.SendError(res, 429, 'rate limit exceeded')
        return
    end

    local startedAt = GetGameTimer()
    local ok, err = pcall(route.handler, req, res, params or {})

    if not ok then
        IO.Error(('api: %s %s failed: %s'):format(method, path, tostring(err)))
        API.SendError(res, 500, 'internal error')
    else
        IO.Debug(('api: %s %s (%d ms)'):format(method, path, GetGameTimer() - startedAt))
    end
end
