--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5'); if not DEV then return end

m.impl.OnCallbackSending(function(name, args, deferrals)
    if name ~= 'devtest:hooked' then
        return
    end

    deferrals.defer()

    SetTimeout(500, function()
        deferrals.done({ 'replaced', args[1] })
    end)
end)

m.RegisterClientCallback('devtest:run', function()
    local results = {}

    local function check(label, ok, detail)
        results[#results + 1] = { label, ok == true, detail }
    end

    local a, b, c = m.AwaitCallback('devtest:echo', 1, nil, 'x')
    check('echo round-trip', a == 1 and b == nil and c == 'x')

    local big = m.AwaitCallback('devtest:big')
    check('70 KB reply through the latent path', type(big) == 'string' and #big == 70 * 1024, type(big) == 'string' and #big or nil)

    local first = m.AwaitCallback('devtest:limited')
    local second = m.AwaitCallback('devtest:limited')
    check('rate-limited call returns defaultReturn', first == 'ok' and second == 'limited', ('%s, %s'):format(first, second))

    local replaced, arg = m.AwaitCallback('devtest:hooked', 42)
    check('sending hook defers and replaces the reply', replaced == 'replaced' and arg == 42)

    m.TriggerCallback('devtest:silent', function(value)
        IO.Info(('phone devtest %s: client timeout fired'):format(value == nil and 'PASS' or 'FAIL'))
    end)

    return results
end)
