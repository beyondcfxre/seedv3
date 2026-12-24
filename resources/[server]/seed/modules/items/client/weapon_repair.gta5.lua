--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CFG = m:CFG()

function m.UseWeaponRepairOn(kitInventoryId, kitUid, weaponUid)
    if m.IsUsingOnSelf() then
        return
    end

    m:EmitServer('weaponRepair:begin', kitInventoryId, kitUid, weaponUid)
end

m:OnNet('weaponRepair:start', function(duration)
    local completed = m.UseOnSelf({
        label = i18n('items_weapon_repair_applying'),
        duration = duration,
        anim = CFG.WeaponRepair.Anim,
        cancelledText = i18n('items_weapon_repair_cancelled')
    })

    if completed ~= nil then
        m:EmitServer(completed and 'weaponRepair:finish' or 'weaponRepair:cancel')
    end
end)
