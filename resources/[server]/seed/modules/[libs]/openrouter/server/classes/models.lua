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

local Constants = m.Constants
local CACHE_TTL <const> = 10 * 60 * 1000

local Models = {}
Models.__type = 'OpenRouterModels'
Models.cache = nil
Models.fetchedAt = 0
Models.byId = {}

local function index(list)
    local byId = {}

    for i = 1, #list do
        local model = list[i]

        if type(model) == 'table' and type(model.id) == 'string' then
            byId[model.id] = model
        end
    end

    Models.byId = byId
end

function Models.Set(models)
    Models.cache = models
    Models.fetchedAt = GetGameTimer()
    index(models)
end

function Models.GetCache()
    if Models.cache and GetGameTimer() - Models.fetchedAt < CACHE_TTL then
        return Models.cache
    end

    return Models.cache
end

function Models.Get(id)
    Models.GetCache()

    if Models.byId[id] then
        return Models.byId[id]
    end

    if Models.cache then
        for i = 1, #Models.cache do
            if Models.cache[i].id == id then
                return Models.cache[i]
            end
        end
    end

    return nil
end

function Models.Default()
    return m.GetDefaultModel()
end

function Models.Fetch()
    local client = m.GetClient and m.GetClient() or nil

    if not client then
        return nil, m.RequestError.new(m.Enums.ErrorCode.UNKNOWN, 'OpenRouter client is not ready')
    end

    local response, err = client:RequestSync('GET', '/models')

    if err then
        return nil, err
    end

    local data = type(response) == 'table' and (response.data or response) or nil

    if type(data) ~= 'table' then
        return nil, m.RequestError.new(m.Enums.ErrorCode.API, 'OpenRouter returned no model list')
    end

    Models.Set(data)
    return data
end

function Models.FetchAsync(cb)
    local client = m.GetClient and m.GetClient() or nil

    if not client then
        return cb(nil, m.RequestError.new(m.Enums.ErrorCode.UNKNOWN, 'OpenRouter client is not ready'))
    end

    client:Request('GET', '/models', nil, function(response, err)
        if err then
            return cb(nil, err)
        end

        local data = type(response) == 'table' and (response.data or response) or nil

        if type(data) ~= 'table' then
            return cb(nil, m.RequestError.new(m.Enums.ErrorCode.API, 'OpenRouter returned no model list'))
        end

        Models.Set(data)
        cb(data, nil)
    end)
end

m.Models = Models

return Models
