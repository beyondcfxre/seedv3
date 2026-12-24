--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

m.cb.Register('appstore:buyApp', function(source, _, _, app)
    local custom = type(app) == 'string' and (m:CFG().CustomApps or {})[app]
    local price = custom and tonumber(custom.Price) or 0

    if price <= 0 then
        return true
    end

    return m.sv.ChargeBank(source, price, app) == true
end, { default = false })
