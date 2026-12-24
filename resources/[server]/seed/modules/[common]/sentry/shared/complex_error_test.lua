--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if DEV then
    local m = iAm('sentry')

    function m.TEST_SENTRY_COMPLEX_ERROR_MAKE_DATA()
        local arr = {1, 2, 3}
        return arr, nil
    end

    function m.TEST_SENTRY_COMPLEX_ERROR_PARSE_DATA(data, dataLen)
        data[dataLen] = 'xyz'
        return dataLen
    end
end