--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('Clock', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'getAlarms' then
        m.TriggerCallback('clock:getAlarms', cb)
    elseif action == 'createAlarm' then
        m.TriggerCallback('clock:createAlarm', cb, data.label, data.hours, data.minutes)
    elseif action == 'deleteAlarm' then
        m.TriggerCallback('clock:deleteAlarm', cb, data.id)
    elseif action == 'toggleAlarm' then
        m.TriggerCallback('clock:toggleAlarm', cb, data.id, data.enabled)
    elseif action == 'updateAlarm' then
        m.TriggerCallback('clock:updateAlarm', cb, data.id, data.label, data.hours, data.minutes)
    end
end)
