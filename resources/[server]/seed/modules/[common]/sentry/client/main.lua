--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local function captureException(err)
    m:EmitServer('sendError', 2, err)
end

local origCitizenTrace = Citizen.Trace
Citizen.Trace = function(msg, ...)
    local err, stackTrace = m.HandleScriptError(msg)
    if err then
        m:EmitServer('sendError', 1, err, stackTrace:Serialize())
    end

    origCitizenTrace(msg, ...)
end

m.CaptureException = captureException