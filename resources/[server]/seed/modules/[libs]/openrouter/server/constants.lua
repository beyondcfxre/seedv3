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

m.Constants = {
    API_URL = 'https://openrouter.ai/api/v1',
    DEFAULT_MODEL = 'openai/gpt-4o-mini',
    DEFAULT_TIMEOUT = 30000,
    DEFAULT_MAX_TOKENS = 1024,
    DEFAULT_TEMPERATURE = 0.7,
    MAX_MESSAGES = 200,
    MAX_MESSAGE_LENGTH = 32000,
    MAX_RESPONSE_BYTES = 4 * 1024 * 1024,
    RETRY_ATTEMPTS = 2,
    RETRY_DELAY = 750,
    APP_TITLE = 'SEED',
}

function m.GetApiKey()
    return GetConvar('seed_openrouterKey', '')
end

function m.IsConfigured()
    return m.GetApiKey() ~= ''
end

function m.GetDefaultModel()
    return GetConvar('seed_openrouterModel', m.Constants.DEFAULT_MODEL)
end

function m.GetTimeout()
    return GetConvarInt('seed_openrouterTimeout', m.Constants.DEFAULT_TIMEOUT)
end
