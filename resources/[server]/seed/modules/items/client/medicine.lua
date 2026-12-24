--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

m:OnNet('bandage', function()
    local PlayerPed = CPlayer().Ped

    if not IS_RDR3 then
        local maxHealth = GetEntityMaxHealth(PlayerPed, false)

        if GetEntityHealth(PlayerPed) == maxHealth then
            GAME.Notification(i18n('items_medicine_no_injury'))
            return
        end

        SetEntityHealth(PlayerPed, maxHealth, 0)
    else
        local HEALTH_CORE_INDEX <const> = 0
        local currentHealth = GetAttributeCoreValue(PlayerPed, HEALTH_CORE_INDEX)

        if currentHealth >= 100 then
            GAME.Notification(i18n('items_medicine_no_injury'))
            return
        end

        SetAttributeCoreValue(PlayerPed, HEALTH_CORE_INDEX, 100)
    end

    m:EmitServer('bandage:used')
end)