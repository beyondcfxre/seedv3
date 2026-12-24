--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('openrouter')

if not m then
    return
end

local Generation = {}
Generation.__type = 'OpenRouterGeneration'

function Generation.Get(id)
    local client = m.GetClient and m.GetClient() or nil

    if type(id) ~= 'string' or id == '' then
        return nil, m.RequestError.new(m.Enums.ErrorCode.INVALID_REQUEST, 'A generation id is required')
    end

    if not client then
        return nil, m.RequestError.new(m.Enums.ErrorCode.UNKNOWN, 'OpenRouter client is not ready')
    end

    local response, err = client:RequestSync('GET', '/generation?id=' .. id)

    if err then
        return nil, err
    end

    return type(response) == 'table' and (response.data or response) or nil
end

function Generation.GetAsync(id, cb)
    local client = m.GetClient and m.GetClient() or nil

    if type(id) ~= 'string' or id == '' then
        return cb(nil, m.RequestError.new(m.Enums.ErrorCode.INVALID_REQUEST, 'A generation id is required'))
    end

    if not client then
        return cb(nil, m.RequestError.new(m.Enums.ErrorCode.UNKNOWN, 'OpenRouter client is not ready'))
    end

    client:Request('GET', '/generation?id=' .. id, nil, function(response, requestErr)
        if requestErr then
            return cb(nil, requestErr)
        end

        cb(type(response) == 'table' and (response.data or response) or nil, nil)
    end)
end

m.Generation = Generation

return Generation
