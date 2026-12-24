--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('megaphone-gta5')

local CFG = m:CFG()

local ui <const> = Modules.Get('ui')

local pauseMenu <const> = Modules.Get('pausemenu')

local ANIM_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
local ANIM_CHECK_INTERVAL <const> = 100

local ESCAPE <const> = 200

local BLOCKED_CONTROLS <const> = { 24, 25, 140, 141, 142, 143, 257, 263, 264, 37 }

local megaphoneUp = false

local function startAnimThread()
    m:Thread(function()
        local hints <const> = ui.Hints.New()

        hints:Set({ { 'Ranger', { key = 'Échap' } } }):Show()

        RequestAnimDict(CFG.Anim.dict)

        local nextAnimCheck = 0

        while megaphoneUp do
            for i = 1, #BLOCKED_CONTROLS do
                DisableControlAction(0, BLOCKED_CONTROLS[i], true)
            end

            DisablePlayerFiring(CPlayer().ID, true)

            pauseMenu.CaptureEscape()

            hints:Show(not IsNuiFocused())

            if GetGameTimer() >= nextAnimCheck then
                nextAnimCheck = GetGameTimer() + ANIM_CHECK_INTERVAL

                if HasAnimDictLoaded(CFG.Anim.dict) and not IsEntityPlayingAnim(CPlayer().Ped, CFG.Anim.dict, CFG.Anim.name, 3) then
                    TaskPlayAnim(CPlayer().Ped, CFG.Anim.dict, CFG.Anim.name, 2.0, 2.0, -1, ANIM_FLAGS, 0.0, false, false, false)
                end
            end

            if CPlayer().Dead or (not IsNuiFocused() and not pauseMenu.IsEscapeTakenByMenu() and IsDisabledControlJustPressed(0, ESCAPE)) then
                megaphoneUp = false
                m:EmitServer('stop')
                pauseMenu.SwallowEscape()
                break
            end

            Wait(0)
        end

        hints:Destroy()
        StopAnimTask(CPlayer().Ped, CFG.Anim.dict, CFG.Anim.name, -4.0)
        RemoveAnimDict(CFG.Anim.dict)
    end)
end

m:OnNet('setActive', function(enabled)
    if megaphoneUp == enabled then
        return
    end

    megaphoneUp = enabled

    if enabled then
        startAnimThread()
    end
end)
