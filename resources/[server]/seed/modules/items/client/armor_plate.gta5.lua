--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CFG = m:CFG()

function m.UseArmorPlateOn(plateInventoryId, kevlarUid)
    if m.IsUsingOnSelf() then
        return
    end

    m:EmitServer('armorPlate:begin', plateInventoryId, kevlarUid)
end

m:OnNet('armorPlate:start', function(duration)
    local completed = m.UseOnSelf({
        label = i18n('items_armor_plate_applying'),
        duration = duration,
        anim = CFG.ArmorPlate.Anim,
        cancelledText = i18n('items_armor_plate_cancelled')
    })

    if completed ~= nil then
        m:EmitServer(completed and 'armorPlate:finish' or 'armorPlate:cancel')
    end
end)
