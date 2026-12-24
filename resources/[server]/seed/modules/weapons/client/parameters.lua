--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

local applyDamageModifier = m.ApplyWeaponDamageModifier or function() end

m:OnNet('parameters:init', function(weaponsParametersOverrides)
    m.WeaponsParametersOverrides = weaponsParametersOverrides or {}

    for _, weapon in pairs(m.Weapons) do
        m.ApplyWeaponParameters(weapon)
        applyDamageModifier(weapon)
    end
end)

m:OnNet('parameters:update', function(batch)
    for weaponHashKey, overrides in pairs(batch) do
        local weapon = m.SetWeaponParametersOverrides(weaponHashKey, overrides or nil)

        if weapon then
            applyDamageModifier(weapon)
        end
    end
end)
