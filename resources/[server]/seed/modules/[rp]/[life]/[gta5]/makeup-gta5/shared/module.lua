--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('makeup-gta5')

m:LoadConfigs({
    BasketIds = m.BASKET_IDS
})

local pricesByBasket = {}

local function indexSettings()
    table.wipe(pricesByBasket)

    for _, entry in ipairs(m:CFG().Prices or {}) do
        pricesByBasket[entry.basket] = entry.price
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetBasketPrice(basketId)
    return pricesByBasket[basketId] or 0
end

function m.ApplyBasket(character, basket)
    local skin = character.skin
    local applyActions = {
        [m.BASKET_IDS.EYE_COLOR] = function()
            skin.extra.eyeColor = basket[m.BASKET_IDS.EYE_COLOR][m.COMPONENTS_IDS.EYE_COLOR]

            if IS_SERVER then
                skin:MarkAsDbUpdated()
            end
        end,
        [m.BASKET_IDS.EYEBROWS] = function()
            skin:SetHeadOverlay(rageE.PedOverlay.Eyebrows, basket[m.BASKET_IDS.EYEBROWS][m.COMPONENTS_IDS.EYEBROWS], basket[m.BASKET_IDS.EYEBROWS][m.COMPONENTS_IDS.EYEBROWS_OPACITY])
        end,
        [m.BASKET_IDS.EYEBROWS_COLOR] = function()
            skin:SetHeadOverlayColor(rageE.PedOverlay.Eyebrows, basket[m.BASKET_IDS.EYEBROWS_COLOR][m.COMPONENTS_IDS.EYEBROWS_COLOR], basket[m.BASKET_IDS.EYEBROWS_COLOR][m.COMPONENTS_IDS.EYEBROWS_SECOND_COLOR])
        end,
        [m.BASKET_IDS.MAKEUP] = function()
            skin:SetHeadOverlay(rageE.PedOverlay.Makeup, basket[m.BASKET_IDS.MAKEUP][m.COMPONENTS_IDS.MAKEUP], basket[m.BASKET_IDS.MAKEUP][m.COMPONENTS_IDS.MAKEUP_OPACITY])
            skin:SetHeadOverlayColor(rageE.PedOverlay.Makeup, basket[m.BASKET_IDS.MAKEUP][m.COMPONENTS_IDS.MAKEUP_COLOR], basket[m.BASKET_IDS.MAKEUP][m.COMPONENTS_IDS.MAKEUP_SECOND_COLOR])
        end,
        [m.BASKET_IDS.LIPSTICK] = function()
            skin:SetHeadOverlay(rageE.PedOverlay.Lipstick, basket[m.BASKET_IDS.LIPSTICK][m.COMPONENTS_IDS.LIPSTICK], basket[m.BASKET_IDS.LIPSTICK][m.COMPONENTS_IDS.LIPSTICK_OPACITY])
            skin:SetHeadOverlayColor(rageE.PedOverlay.Lipstick, basket[m.BASKET_IDS.LIPSTICK][m.COMPONENTS_IDS.LIPSTICK_COLOR], nil)
        end,
        [m.BASKET_IDS.BLUSH] = function()
            skin:SetHeadOverlay(rageE.PedOverlay.Blush, basket[m.BASKET_IDS.BLUSH][m.COMPONENTS_IDS.BLUSH], basket[m.BASKET_IDS.BLUSH][m.COMPONENTS_IDS.BLUSH_OPACITY])
            skin:SetHeadOverlayColor(rageE.PedOverlay.Blush, basket[m.BASKET_IDS.BLUSH][m.COMPONENTS_IDS.BLUSH_COLOR], nil)
        end,
    }

    for actionId in pairs(basket) do
        local action = applyActions[actionId]
        if action then
            action()
        end
    end
end