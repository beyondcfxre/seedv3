--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('VoiceMemo', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'upload' then
        m.TriggerCallback('voiceMemo:saveRecording', cb, data.data)
    elseif action == 'get' then
        m.TriggerCallback('voiceMemo:getMemos', cb)
    elseif action == 'delete' then
        m.TriggerCallback('voiceMemo:deleteMemo', cb, data.id)
    elseif action == 'rename' then
        m.TriggerCallback('voiceMemo:renameMemo', cb, data.id, data.title)
    end
end)
