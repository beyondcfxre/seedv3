--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('openrouter')
local Codes = m and m.Enums and m.Enums.ErrorCode or {}

local RequestError = {}
RequestError.__index = RequestError
RequestError.__type = 'OpenRouterRequestError'

function RequestError.new(code, message, status, body)
    return setmetatable({
        code = code or Codes.UNKNOWN or 0,
        message = message or 'OpenRouter request failed',
        status = status,
        body = body,
    }, RequestError)
end

function RequestError.fromApi(body, status)
    local message = 'OpenRouter request failed'

    if type(body) == 'table' then
        message = body.error and (body.error.message or tostring(body.error)) or body.message or message
    elseif type(body) == 'string' and #body <= 500 then
        message = body
    end

    local code = Codes.API or 3

    if status == 401 or status == 403 then
        code = Codes.UNAUTHORIZED or 7
    elseif status == 429 then
        code = Codes.RATE_LIMITED or 6
    elseif status == 400 or status == 404 or status == 422 then
        code = Codes.INVALID_REQUEST or 4
    end

    return RequestError.new(code, message, status, body)
end

function RequestError:GetMessage()
    return self.message
end

function RequestError:GetCode()
    return self.code
end

function RequestError:__tostring()
    return ('OpenRouter error %d: %s'):format(self.code, self.message)
end

m.RequestError = RequestError

return RequestError
