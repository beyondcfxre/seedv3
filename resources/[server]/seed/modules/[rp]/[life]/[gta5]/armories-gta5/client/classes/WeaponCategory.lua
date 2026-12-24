--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local WeaponCategory = m.WeaponCategory

function WeaponCategory.New(baseNode, label, isWeaponCategory, isAmmoCategory, licenseRequired, items)
    local self = WeaponCategory:Adopt(baseNode)
    self.label = label
    self.isWeaponCategory = isWeaponCategory
    self.isAmmoCategory = isAmmoCategory
    self.licenseRequired = licenseRequired
    self.items = items or {}
    return self
end

function WeaponCategory.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return WeaponCategory.New(baseNode, clData.label, clData.isWeaponCategory, clData.isAmmoCategory, clData.licenseRequired, clData.items)
end

m.WeaponCategory = WeaponCategory