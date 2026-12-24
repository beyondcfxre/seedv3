--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("paintball-gta5")

local worldEditorMod = Modules.Get("world-editor")

m.FieldCenter = vec3(1885.0, 3127.0, 46.1)
m.FieldRadius = 80.0
m.DefaultExitPoint = vec4(1840.354, 3152.225, 44.818, 42.7)

m.MusicStartEvent = "MP_MC_CMH_IAA_FINALE_START"
m.MusicStopEvent = "GLOBAL_KILL_MUSIC"

m.SplatFx = { asset = "core", name = "liquid_splash_paint", scale = 1.0 }
m.SplatDecal = { type = 1030, size = 0.6 }
m.MaxSplats = 32

m.Errors = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("already_in_game"),
    [0x3] = i18n("game_full"),
    [0x4] = i18n("game_already_started"),
    [0x5] = i18n("no_paintball_game_waiting"),
    [0x6] = i18n("paintball_game_already_waiting"),
    [0x7] = i18n("need_two_players")
}

function m.GetArena()
    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager("paintball-arenas") or worldEditorMod.GetNodeManager("paintball-arenas")
    for _, arena in pairs(manager and manager:GetAllNodes() or {}) do
        return arena
    end

    return nil
end
