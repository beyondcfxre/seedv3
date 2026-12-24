--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

m.SURRENDER_ORDER_DISTANCE = 10.0

m.SURRENDER_ANIM = {
    dict = 'busted',
    enter = 'idle_2_hands_up',
    enterLong = 'idle_2_hands_up_2h',
    idle = 'idle_a',
    getUp = 'hands_up_2_idle',
    armedStart = 1.2,
    unarmedStart = 2.0,
    release = 0.3097,
    releaseLong = 0.617,
    throwVelocity = vec3(0.83, 1.15, -3.51),
    throwVelocityLong = vec3(0.3, 0.0, -0.5),
    enterEnd = 0.995,
    longGunGroups = { group_rifle = true, group_mg = true, group_shotgun = true, group_sniper = true, group_heavy = true, group_smg = true }
}

local SURRENDER_ORDER_GROUPS <const> = {
    group_pistol = true,
    group_smg = true,
    group_rifle = true,
    group_mg = true,
    group_shotgun = true,
    group_sniper = true,
    group_heavy = true,
    group_stungun = true
}

function m.IsSurrenderOrderWeapon(weaponHashKey)
    if not weaponHashKey then
        return false
    end

    local weapon <const> = Modules.Get('weapons').GetWeapon(weaponHashKey)

    return weapon ~= nil and SURRENDER_ORDER_GROUPS[weapon.group] == true
end
