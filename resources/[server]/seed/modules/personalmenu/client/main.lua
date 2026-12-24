--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('personalmenu')

m:OnStart(function()
    m.CreatePersonalMenu()

    if IS_GTA5 then
        GAME.RegisterControl('personal_menu', i18n("personal_menu"), 'f5'):on('pressed', m.OpenPersonalMenu)
    elseif IS_RDR3 then
        GAME.RegisterControlHandler(0, `INPUT_SELECT_ITEM_WHEEL`, false, m.OpenPersonalMenu)
    end
end)

local function startTemporaryAccountNotification()
    if not CPlayer.AccountIsTemporary() then return end

    local timeoutMs = 30 * 60 * 1000

    SEED.SetTimeout(timeoutMs, function()
        if not CPlayer.AccountIsTemporary() then return end

        local msg = i18n("personalmenu_temporary_account",
            SEED.LocalizeShopToken(GlobalCFG.PermanentAccountShopTokensReward),
            SEED.GetLocalizedShopTokenName()
        )

        GAME.Notification(msg)

        startTemporaryAccountNotification()
    end)
end

if not MATCH_PROJECT('squidgame') and not MATCH_PROJECT('rp:ninja') then
    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if not firstSpawn then
            return
        end

        startTemporaryAccountNotification()
    end)
end