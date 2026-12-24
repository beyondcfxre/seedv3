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

function m.SetDuel(duel)
    m.ChangeHudComponentVisibility(m.HudComponent.DUEL, true)
    m.SendHud({ action = "hud_setDuel", duel = duel })
end

function m.PatchDuel(patch)
    m.SendHud({ action = "hud_patchDuel", patch = patch })
end

function m.HideDuel()
    m.SendHud({ action = "hud_setDuel" })
    m.ChangeHudComponentVisibility(m.HudComponent.DUEL, false)
end
