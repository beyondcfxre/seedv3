--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local names <const> = {
    'IsOpen', 'ToggleOpen', 'ToggleDisabled', 'SetServiceBars', 'SetBattery', 'SendNotification', 'FormatNumber',
    'SetContactModal', 'CreateCall', 'AddCustomApp', 'SendCustomAppMessage', 'OpenCompanyChat', 'OnCallbackSending',
}

local warned = {}

for i = 1, #names do
    local name <const> = names[i]

    m[name] = function(...)
        local impl = m.impl[name]

        if not impl then
            if not warned[name] then
                warned[name] = true
                IO.Warn(('phone-gta5 / %s has no implementation'):format(name))
            end

            return nil
        end

        return impl(...)
    end
end
