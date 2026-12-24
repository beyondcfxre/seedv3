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

m.Enums = m.Enums or {}

m.Enums.Role = {
    SYSTEM = 'system',
    USER = 'user',
    ASSISTANT = 'assistant',
    TOOL = 'tool',
}

m.Enums.FinishReason = {
    STOP = 'stop',
    LENGTH = 'length',
    TOOL_CALLS = 'tool_calls',
    CONTENT_FILTER = 'content_filter',
    ERROR = 'error',
}

m.Enums.ErrorCode = {
    UNKNOWN = 0,
    NOT_CONFIGURED = 1,
    NETWORK = 2,
    API = 3,
    INVALID_REQUEST = 4,
    TIMEOUT = 5,
    RATE_LIMITED = 6,
    UNAUTHORIZED = 7,
}
