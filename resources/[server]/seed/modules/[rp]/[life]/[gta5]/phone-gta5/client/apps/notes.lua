--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('Notes', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = data.action
    local note = type(data.data) == 'table' and data.data or data

    if action == 'create' then
        m.TriggerCallback('notes:createNote', cb, note.title, note.content)
    elseif action == 'save' then
        m.TriggerCallback('notes:saveNote', cb, note.id, note.title, note.content)
    elseif action == 'fetch' then
        m.TriggerCallback('notes:getNotes', cb)
    elseif action == 'remove' then
        m.TriggerCallback('notes:removeNote', cb, note.id)
    end
end)
