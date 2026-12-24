--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')
local CFG = m:CFG()

local WEAPON_FIREEXTINGUISHER <const> = `weapon_fireextinguisher`

SEED.On('weaponEquipped', function(_, weaponHash)
    if weaponHash ~= WEAPON_FIREEXTINGUISHER then
        return
    end

    m:Thread(function()
        local Player = CPlayer()
        while Player.Weapon == WEAPON_FIREEXTINGUISHER do
            if IsPedShooting(Player.Ped) then
                m.ApplyJetToFires(CFG.Extinguisher.range, CFG.Extinguisher.hitRadius, CFG.Extinguisher.damagePerTick)
            end

            Wait(100)
        end
    end)
end)
