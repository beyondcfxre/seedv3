--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('surgeon-gta5')
local CFG = m:CFG()

local characters = Modules.Get('characters')

local eco = Modules.Get('economy')

local ERRORS <const> = {
    [0x1] = "not_enough_money",
    [0x2] = "surgeon_token_unavailable"
}

local function hasFreeSurgeryToken()
    local characterInventory <const> = CPlayer.GetCharacterInventory()
    if not characterInventory then
        return false
    end

    return #characterInventory:GetItems(m.FreeSurgeryTokenItem) > 0
end

local function requestOperation(spotIdx, isFree, useToken, skinUpdates, paymentMethod, cb)
    if isFree then
        m:TriggerServerCallback("tryToApplySurgery", cb, skinUpdates)
    elseif useToken then
        m:EmitServerCb("payWithToken", cb, spotIdx, skinUpdates)
    else
        m:TriggerServerCallback("pay", cb, paymentMethod, skinUpdates)
    end
end

function m.OpenSurgeon(spotIdx, isFree)
    if isFree then
        SEED.Classes.xMenu.HideCurrentMenu()
    elseif SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local useToken <const> = not isFree and hasFreeSurgeryToken()
    local stopIdleAnim = nil

    local opened <const> = characters ~= nil and characters.OpenSurgery ~= nil and characters.OpenSurgery({
        price = not (isFree or useToken) and eco.SA(CFG.Price, eco.AT.LIFE_COSTS) or nil,
        coupon = useToken or nil,
        onConfirm = function(skinUpdates, paymentMethod, done)
            requestOperation(spotIdx, isFree, useToken, skinUpdates, paymentMethod, function(errorCode)
                if errorCode then
                    local errorMessage <const> = ERRORS[errorCode]
                    if errorMessage then
                        GAME.Notification(i18n(errorMessage))
                    end

                    done(false)
                    return
                end

                m.ApplySkinUpdates(CPlayer.Get('GM').character, skinUpdates)
                GAME.Notification(i18n("surgeon_success"))
                SEED.PlayUiSound("purchase")
                done(true)
            end)
        end,
        onClose = function(applied)
            if stopIdleAnim then
                stopIdleAnim()
            end

            if isFree and not applied then
                m:EmitServer('cancelSurgery')
            end
        end
    })

    if not opened then
        GAME.Notification(i18n("shop_surgery_unavailable"))

        if isFree then
            m:EmitServer('cancelSurgery')
        end

        return
    end

    stopIdleAnim = spotIdx and GAME.StartPedIdleShopAnim(CPlayer().Ped) or nil
end
