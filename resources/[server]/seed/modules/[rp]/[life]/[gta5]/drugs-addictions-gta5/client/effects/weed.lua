--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not Modules.Get('drugs-addictions-gta5'):CFG().Enabled then
    return
end

local m = iAm('drugs-addictions-gta5')
local CFG = m:CFG()

m.RegisterDrugLackEffect('weed', {
    [1] = function()
        local dict, anim <const> = 'amb@world_human_bum_standing@twitchy@idle_a', 'idle_c'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerPed <const> = CPlayer().Ped
        TaskPlayAnim(playerPed, dict, anim, 8.0, 2.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.LOOPING)
        freeAnimDict()

        return function()
            StopAnimTask(playerPed, dict, anim, 2.0)
        end
    end,
})
