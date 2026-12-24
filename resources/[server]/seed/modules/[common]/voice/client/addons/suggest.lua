--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("voice")
local CFG = m:CFG()

if IS_RDR3 then
    return
end

local target = Modules.Get('target')

m:OnStart(function()
    local suggest = target.Player({ distance = 3.0 }):AddOption(i18n("voice_suggest_option"), 'mic')

    for modeIdx, mode in ipairs(CFG.VoiceModes) do
        suggest:AddOption(mode[2], 'volume-2')
            :on('select', function(ctx)
                local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity))

                m:EmitServerCb('suggest:mode', function(err)
                    GAME.Notification(err or i18n("voice_suggest_sent"))
                end, serverId, modeIdx)
            end)
    end
end)

m:OnNet('suggest:received', function(modeIdx)
    local mode = CFG.VoiceModes[modeIdx]
    if not mode then
        return
    end

    GAME.ChoiceNotification(i18n("voice"), i18n("suggestion"), i18n("voice_suggest_received", mode[2]), nil, nil, function()
        m.SetVoiceMode(modeIdx)
    end)
end)
