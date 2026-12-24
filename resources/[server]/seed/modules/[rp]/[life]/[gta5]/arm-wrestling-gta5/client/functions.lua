--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("arm-wrestling-gta5")

function m.PlayWrestlingAnim(animDict, animName, flags)
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(CPlayer().Ped, animDict, animName, 0.3, 0.3, -1, flags, 0.5, false, false, false)
    return freeAnimDict
end