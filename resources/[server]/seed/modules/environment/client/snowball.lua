--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local ui = Modules.Get('ui')

local inventory = Modules.Get('inventory')

local wasXmas = false
local grabbing = false

local function canGrabSnowball()
    if not wasXmas or grabbing or not HasAnimDictLoaded('anim@mp_snowball') then
        return false
    end

    local Player = CPlayer()
    local pedParachuteState = GetPedParachuteState(Player.Ped)

    return
        Player.Exist and not Player.Dead and Player.OnFoot and not IsPedRagdoll(Player.Ped) and pedParachuteState ~= 1 and pedParachuteState ~= 2 and
        not IsPedRunning(Player.Ped) and not IsPedSprinting(Player.Ped) and not IsPedUsingAnyScenario(Player.Ped) and not IsPedInCover(Player.Ped, false) and
        (Player.Weapon == `weapon_unarmed` or Player.Weapon == `weapon_snowball`) and not IsAimCamActive() and not IsPedShooting(Player.Ped) and
        IsCollisionMarkedOutside(Player.Coords) and not IsHelpMessageBeingDisplayed() and GetEntityHeightAboveGround(Player.Ped) < 1.5 and IsEntityVisibleToScript(Player.Ped) and
        not inventory.IsHandBusy()
end

GAME.GetControl('context_secondary'):on('pressed', function()
    if not canGrabSnowball() then
        return
    end

    local Player = CPlayer()
    grabbing = true

    TaskPlayAnim(Player.Ped, 'anim@mp_snowball', 'pickup_snowball', 8.0, 8.0, -1, 0, 0.0, false, false, false)
    Wait(1950)
    GiveWeaponToPed(Player.Ped, `weapon_snowball`, 2, false, true)

    grabbing = false
end)

local hints <const> = ui.Hints.New():Set({ { i18n('snowball_grab'), 'context_secondary' } })

m:Thread(function()
    while true do
        hints:Show(canGrabSnowball() and CPlayer().Weapon ~= `weapon_snowball` and not IsNuiFocused())

        Wait(wasXmas and 100 or 1000)
    end
end)

local xmasWeatherName = nil

AddEventHandler('graphics-pack:naturalVisionChanged', function()
    xmasWeatherName = m.ResolveWeatherName('XMAS')
end)

m:Thread(function()
    xmasWeatherName = m.ResolveWeatherName('XMAS')

    while true do
        if IsNextWeatherType(xmasWeatherName) then
            if not wasXmas then
                wasXmas = true

                SetForceVehicleTrails(true)
                SetForcePedFootstepsTracks(true)

                WaterOverrideSetStrength(3.0)

                RequestScriptAudioBank('ICE_FOOTSTEPS', false)
                RequestScriptAudioBank('SNOW_FOOTSTEPS', false)

                RequestNamedPtfxAsset('core_snow')

                while not HasNamedPtfxAssetLoaded('core_snow') do
                    Wait(0)
                end

                UseParticleFxAsset('core_snow')

                RequestAnimDict('anim@mp_snowball')
            end
        else
            if wasXmas then
                RemoveAnimDict('anim@mp_snowball')

                RemoveNamedPtfxAsset('core_snow')

                ReleaseNamedScriptAudioBank('ICE_FOOTSTEPS')
                ReleaseNamedScriptAudioBank('SNOW_FOOTSTEPS')

                WaterOverrideSetStrength(0.0)

                SetForceVehicleTrails(false)
                SetForcePedFootstepsTracks(true)

                wasXmas = false
            end
        end

        Wait(1000)
    end
end)