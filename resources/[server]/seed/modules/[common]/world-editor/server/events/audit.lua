--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

m.Events = m.Events or {}

function m.Events.NodeTouched(record, action)
    SEED.Emit('worldEditor:nodeChanged', action, record.id, record.nodeType, record.version)
end
