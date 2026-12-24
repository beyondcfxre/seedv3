--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local splashIds <const> = IID.NewFactory()
local shownSplashId = nil

function m.ShowSplash(title, subtitle, duration)
    local id <const> = splashIds:NextId()

    shownSplashId = id

    m.SendHud({
        action = "hud_showSplash",
        splash = {
            title = SEED.TryTranslateFromServer(title),
            subtitle = SEED.TryTranslateFromServer(subtitle),
            duration = duration
        }
    })

    StartAudioScene("GTAO_FM_Events_Blade_Scene")
    PlaySoundFrontend(-1, "Shard_Appear", "GTAO_FM_Events_Soundset", false)

    SetTimeout(duration, function()
        if id ~= shownSplashId then
            return
        end

        PlaySoundFrontend(-1, "Shard_Disappear", "GTAO_FM_Events_Soundset", false)
        StopAudioScene("GTAO_FM_Events_Blade_Scene")
    end)
end

SEED.ShowSplash = m.ShowSplash
