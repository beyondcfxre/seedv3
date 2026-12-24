--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local items = Modules.Get('items')

m:OnNet('ambulance:bandageStart', function(duration, anim)
    local completed = items.UseOnSelf({
        label = i18n('ambulance_bandage_applying'),
        duration = duration,
        anim = anim,
        prop = anim.prop,
        sound = anim.sound,
        cancelledText = i18n('ambulance_bandage_cancelled')
    })

    if completed ~= nil then
        m:EmitServer(completed and 'ambulance:bandageFinish' or 'ambulance:bandageCancel')
    end
end)
