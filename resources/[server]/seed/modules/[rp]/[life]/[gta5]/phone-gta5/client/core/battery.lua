--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local charging = false

local function setBattery(level)
    local battery <const> = m:CFG().Battery

    if not battery.Enabled then
        return
    end

    assert(type(level) == 'number', 'setBattery: battery must be a number')
    assert(level >= 0 and level <= 100, 'setBattery: battery must be between 0 and 100')

    m.phoneState.battery = level

    if level == 0 then
        m.impl.OnDeath()
    end

    if battery.ServerSync then
        m:EmitServer('phone:battery:setBattery', level)
    end
end

function m.impl.SetBattery(level)
    setBattery(level)
    m.UI.Send('battery:setBattery', level)
end

function m.impl.ToggleCharging(on)
    assert(type(on) == 'boolean', 'ToggleCharging: toggle must be a boolean')

    if charging == on then
        return
    end

    charging = on
    m.UI.Send('battery:toggleCharging', on)
end

function m.impl.IsPhoneDead()
    return m:CFG().Battery.Enabled and m.phoneState.battery == 0
end

m.UI.On('setBattery', function(level, cb)
    if type(level) == 'number' and level >= 0 and level <= 100 then
        setBattery(level)
    end

    cb('ok')
end)
