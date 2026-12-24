--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

m.ItemPresets = {
    NONE = 0,
    CONSUMABLE = 1
}

m.ItemPresetsLabels = {
    [m.ItemPresets.NONE] = i18nU('none'),
    [m.ItemPresets.CONSUMABLE] = i18n('consumable')
}

if IS_GTA5 then
    m.ItemPresets.WEAPON_REPAIR = 2
    m.ItemPresetsLabels[m.ItemPresets.WEAPON_REPAIR] = i18n('items_preset_weapon_repair')
end
