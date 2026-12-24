--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('AppStore', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    if data.action == 'buyApp' then
        m.TriggerCallback('appstore:buyApp', cb, data.price, data.app)
    end
end)
