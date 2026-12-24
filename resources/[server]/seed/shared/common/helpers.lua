--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.UnsupportedHelper(name, alternative)
    return function()
        error(('%s is not supported on %s. %s'):format(
            name, GAMENAME, alternative or 'no alternative provided'
        ), 2)
    end
end

function SEED.NoopWithWarning(name)
    local warned = false
    return function()
        if not warned then
            IO.Warn(('%s is a no-op on %s'):format(name, GAMENAME))
            warned = true
        end
    end
end

function SEED.Noop() end

function SEED.PickByPlatform(impls)
    local impl = impls[GAMENAME] or impls.default
    assert(impl, ('SEED.PickByPlatform: no impl for %s and no default provided'):format(GAMENAME))
    return impl
end
