--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("farming")

local ANIMS = {}
m.ANIMS = ANIMS

function ANIMS.PlayAnim(plyPed, animDict, animName, duration)
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(plyPed, animDict, animName, 1.0, -1.0, duration, 49, 0.0, false, false, false)
    freeAnimDict()
end

function ANIMS.PlayFarmAnim(delay)
    m:Thread(function()
        TaskStartScenarioInPlace(CPlayer().Ped, 'CODE_HUMAN_MEDIC_KNEEL', 0, false)
        Wait(delay or 1000)
        ClearPedTasks(CPlayer().Ped)
    end)
end