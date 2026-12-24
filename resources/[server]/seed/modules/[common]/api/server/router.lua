--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local function split(path)
    local segments = {}

    for segment in path:gmatch('[^/]+') do
        segments[#segments + 1] = segment
    end

    return segments
end

function API.Register(method, path, handler, options)
    assert(type(method) == 'string' and type(path) == 'string', 'API.Register expects a method and a path')
    assert(type(handler) == 'function', 'API.Register expects a handler')

    method = method:upper()
    path = '/' .. path:gsub('^/+', ''):gsub('/+$', '')

    local route = {
        method = method,
        path = path,
        segments = split(path),
        handler = handler,
        auth = not (options and options.auth == false),
        description = options and options.description or nil,
    }

    API.Routes[#API.Routes + 1] = route

    return route
end

function API.Match(method, path)
    method = method:upper()
    local segments = split(path)

    local bestRoute, bestParams, bestCost = nil, nil, -1

    for i = 1, #API.Routes do
        local route = API.Routes[i]

        if route.method == method and #route.segments == #segments then
            local params = {}
            local matches = true
            local cost = 0

            for j = 1, #route.segments do
                local expected = route.segments[j]
                local actual = segments[j]

                if expected:sub(1, 1) == ':' then
                    params[expected:sub(2)] = actual
                elseif expected == actual then
                    cost = cost + 1
                else
                    matches = false
                    break
                end
            end

            if matches and cost > bestCost then
                bestRoute, bestParams, bestCost = route, params, cost
            end
        end
    end

    return bestRoute, bestParams
end

function API.IsPublicRoute(method, path)
    return API.PublicRoutes[('%s %s'):format(method:upper(), path)] == true
end
