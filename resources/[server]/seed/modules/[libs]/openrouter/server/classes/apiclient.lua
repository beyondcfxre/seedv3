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
local Codes = m.Enums.ErrorCode
local RequestError = m.RequestError

local ApiClient = {}
ApiClient.__index = ApiClient
ApiClient.__type = 'OpenRouterApiClient'

function ApiClient.new(options)
    options = options or {}

    return setmetatable({
        apiKey = options.apiKey or m.GetApiKey(),
        baseUrl = options.baseUrl or Constants.API_URL,
        timeout = options.timeout or m.GetTimeout(),
        siteUrl = options.siteUrl or GetConvar('seed_openrouterSiteUrl', ''),
        appName = options.appName or GetConvar('seed_openrouterAppName', Constants.APP_TITLE),
        pending = 0,
    }, ApiClient)
end

function ApiClient:GetHeaders()
    local headers = {
        ['Content-Type'] = 'application/json',
        ['Accept'] = 'application/json',
        ['User-Agent'] = ('SEED/%s'):format(VERSION or '1.0.0'),
        ['X-Title'] = self.appName,
    }

    if self.apiKey ~= '' then
        headers['Authorization'] = 'Bearer ' .. self.apiKey
    end

    if self.siteUrl ~= '' then
        headers['HTTP-Referer'] = self.siteUrl
    end

    return headers
end

local function decodeBody(body, status)
    if type(body) ~= 'string' or body == '' then
        return nil
    end

    if #body > Constants.MAX_RESPONSE_BYTES then
        return { error = { message = 'Response too large' } }
    end

    local ok, decoded = pcall(json.decode, body)

    if ok then
        return decoded
    end

    if status >= 400 then
        return body:sub(1, 500)
    end

    return nil
end

function ApiClient:Request(method, path, body, cb)
    if self.apiKey == '' then
        return cb(nil, RequestError.new(Codes.NOT_CONFIGURED, 'OpenRouter is not configured (seed_openrouterKey)'))
    end

    local url = self.baseUrl .. path
    local payload = body and json.encode(body) or ''

    self.pending = self.pending + 1

    local finished = false
    local deadline = GetGameTimer() + self.timeout

    local function finish(response, err)
        if finished then
            return
        end

        finished = true
        self.pending = math.max(0, self.pending - 1)
        cb(response, err)
    end

    local ok, requestErr = pcall(function()
        PerformHttpRequest(url, function(status, responseBody, headers)
            if finished then
                return
            end

            if type(status) ~= 'number' or status == 0 then
                return finish(nil, RequestError.new(Codes.NETWORK, 'OpenRouter is unreachable'))
            end

            local decoded = decodeBody(responseBody, status)

            if status < 200 or status >= 300 then
                return finish(nil, RequestError.fromApi(decoded, status))
            end

            finish(decoded, nil)
        end, method, payload, self:GetHeaders())
    end)

    if not ok then
        return finish(nil, RequestError.new(Codes.UNKNOWN, tostring(requestErr)))
    end

    CreateThread(function()
        while not finished and GetGameTimer() < deadline do
            Wait(50)
        end

        if not finished then
            finish(nil, RequestError.new(Codes.TIMEOUT, 'OpenRouter request timed out'))
        end
    end)
end

function ApiClient:RequestSync(method, path, body)
    local done = false
    local response, requestErr = nil, nil

    self:Request(method, path, body, function(result, err)
        response, requestErr = result, err
        done = true
    end)

    if not done then
        if coroutine.isyieldable and coroutine.isyieldable() then
            local deadline = GetGameTimer() + self.timeout + 1000

            while not done and GetGameTimer() < deadline do
                Wait(10)
            end
        end
    end

    if not done then
        return nil, RequestError.new(Codes.TIMEOUT, 'OpenRouter request timed out')
    end

    return response, requestErr
end

function ApiClient:ChatCompletion(messages, options, cb)
    options = options or {}

    local body = {
        model = options.model or m.GetDefaultModel(),
        messages = messages,
        max_tokens = options.maxTokens or Constants.DEFAULT_MAX_TOKENS,
        temperature = options.temperature or Constants.DEFAULT_TEMPERATURE,
    }

    if options.tools then
        body.tools = options.tools
    end

    if options.toolChoice then
        body.tool_choice = options.toolChoice
    end

    if options.responseFormat then
        body.response_format = options.responseFormat
    end

    self:Request('POST', '/chat/completions', body, function(response, err)
        if err then
            return cb(nil, err)
        end

        cb(m.ChatCompletion.new(response), nil)
    end)
end

function ApiClient:ChatCompletionSync(messages, options)
    options = options or {}

    local body = {
        model = options.model or m.GetDefaultModel(),
        messages = messages,
        max_tokens = options.maxTokens or Constants.DEFAULT_MAX_TOKENS,
        temperature = options.temperature or Constants.DEFAULT_TEMPERATURE,
    }

    if options.tools then
        body.tools = options.tools
    end

    if options.toolChoice then
        body.tool_choice = options.toolChoice
    end

    if options.responseFormat then
        body.response_format = options.responseFormat
    end

    local response, err = self:RequestSync('POST', '/chat/completions', body)

    if err then
        return nil, err
    end

    return m.ChatCompletion.new(response), nil
end

m.ApiClient = ApiClient

return ApiClient
