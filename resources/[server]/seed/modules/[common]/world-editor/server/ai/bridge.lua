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

function m.Ai.Ask(player, text, context)
    local openrouter = Modules.Get('openrouter')

    if not openrouter or not openrouter.IsConfigured() then
        return false
    end

    m.Ai.Chat(player, text, context)
    return true
end
