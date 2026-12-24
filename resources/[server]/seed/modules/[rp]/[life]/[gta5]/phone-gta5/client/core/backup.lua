--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function applyBackup(number, cb)
    if number == m.phoneState.number then
        return cb(false)
    end

    local ok = m.AwaitCallback('backup:applyBackup', number)
    cb(ok)

    if not ok then
        return
    end

    Wait(5000)
    m.impl.OnDeath()
    Wait(500)
    m.impl.FetchPhone()
    Wait(500)
    m.impl.ToggleOpen(true)
end

m.UI.On('Backup', function(data, cb)
    local action = type(data) == 'table' and data.action

    if action == 'create' then
        m.TriggerCallback('backup:createBackup', cb)
    elseif action == 'delete' then
        m.TriggerCallback('backup:deleteBackup', cb, data.number)
    elseif action == 'apply' then
        applyBackup(data.number, cb)
    elseif action == 'get' then
        m.TriggerCallback('backup:getBackups', cb)
    end
end)
