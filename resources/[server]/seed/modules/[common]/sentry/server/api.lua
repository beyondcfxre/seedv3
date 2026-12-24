--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SENTRY = SENTRY or {}

function SENTRY.CaptureException(err, extra)
    local m = Modules.Get('sentry')

    if not m or not m.Capture then
        return nil
    end

    return m.Capture(2, err, nil, nil, extra)
end

function SENTRY.CaptureScriptError(err, stack, source, extra)
    local m = Modules.Get('sentry')

    if not m or not m.Capture then
        return nil
    end

    return m.Capture(1, err, stack, source, extra)
end

function SENTRY.GetRecent()
    local m = Modules.Get('sentry')

    if not m or not m.GetRecent then
        return {}
    end

    return m.GetRecent()
end

function SENTRY.GetStats()
    local m = Modules.Get('sentry')

    if not m or not m.GetStats then
        return { enabled = false }
    end

    return m.GetStats()
end

exports('captureException', SENTRY.CaptureException)
exports('captureScriptError', SENTRY.CaptureScriptError)
exports('getRecent', SENTRY.GetRecent)
exports('getStats', SENTRY.GetStats)
