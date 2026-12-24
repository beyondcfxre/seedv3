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

local function startVomit()
    local playerPed = CPlayer().Ped

    local duration <const> = 3000

    local dict <const> = 'anim@scripted@freemode@throw_up_toilet@male@'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(playerPed, dict, 'vomit', 8.0, -8.0, duration, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HIDE_WEAPON | rageE.AF.NOT_INTERRUPTABLE)
    freeAnimDict()

    local boneIndex = GetPedBoneIndex(playerPed, rageE.PedBoneTag.FB_R_Lip_Corner_000)
    local ptfx = GAME.StartParticleFx('cut_paletoscore', 'cs_paleto_vomit', true, playerPed, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0), 1.0, boneIndex)

    SEED.SetTimeout(duration, function()
        StopParticleFxLooped(ptfx)
    end)
end

local function handleReverseGear(vehicle)
    if IsControlJustPressed(0, 63) then
        TaskVehicleTempAction(CPlayer().Ped, vehicle, 8 , 500)
    elseif IsControlJustPressed(0, 64) then
        TaskVehicleTempAction(CPlayer().Ped, vehicle, 7 , 500)
    end
end

m.RegisterDrugLackEffect('coke', {
    [1] = function()
        local dict, anim <const> = 'rcmme_tracey1', 'nervous_loop'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerPed <const> = CPlayer().Ped
        TaskPlayAnim(playerPed, dict, anim, 8.0, 2.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.LOOPING)
        freeAnimDict()

        return function()
            StopAnimTask(playerPed, dict, anim, 2.0)
        end
    end,
})
