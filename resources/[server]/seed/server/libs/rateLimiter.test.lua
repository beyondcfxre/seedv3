--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

SEED.ThreadNow(function()
    local passed, failed = 0, 0

    local function check(name, ok)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            IO.Error(('rateLimiter test failed: %s'):format(name))
        end
    end

    local now = 0
    local limiter = RateLimiter.New({ limit = 3, window = 1000, now = function() return now end })

    check('first call', limiter:IsAllowed('a') == true)
    check('second call', limiter:IsAllowed('a') == true)
    check('third call', limiter:IsAllowed('a') == true)
    check('fourth call refused', limiter:IsAllowed('a') == false)

    now = 500
    check('still refused inside the window', limiter:IsAllowed('a') == false)

    now = 1000
    check('refilled after the window', limiter:IsAllowed('a') == true)

    check('other keys are independent', limiter:IsAllowed('b') == true)

    local heavy = RateLimiter.New({ limit = 5, window = 1000, now = function() return now end })
    check('cost 3 allowed', heavy:IsAllowed('x', 3) == true)
    check('cost 3 refused with 2 left', heavy:IsAllowed('x', 3) == false)
    check('cost 2 allowed with 2 left', heavy:IsAllowed('x', 2) == true)
    check('remaining tokens', heavy:GetTokens('x') == 0)

    limiter:Clear('a')
    check('clear restores the burst', limiter:IsAllowed('a') == true and limiter:GetTokens('a') == 2)

    IO.Info(('rateLimiter tests: %d passed, %d failed'):format(passed, failed))
end)
