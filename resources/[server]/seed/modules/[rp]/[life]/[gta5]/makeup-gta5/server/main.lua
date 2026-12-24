--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('makeup-gta5')

local ERR_MONEY <const> = 0x1

local OVERLAY <const> = { EYEBROWS = '2', MAKEUP = '4', BLUSH = '5', LIPSTICK = '8' }

local busy = {}

local function basketPrice(basketId)
    local price = m.GetBasketPrice(basketId)

    if price == 0 then
        local CFG = m:CFG()
        local fallback = CFG.MakeupShopPrices or rawget(_G, 'MakeupShopPrices')

        price = fallback and fallback[basketId] or 0
    end

    return tonumber(price) or 0
end

local function overlay(skin, key)
    skin.headOverlays = skin.headOverlays or {}
    skin.headOverlays[key] = skin.headOverlays[key] or {}
    return skin.headOverlays[key]
end

local function num(v)
    return type(v) == 'number' and v == v and v or nil
end

local function setOverlay(skin, key, value, opacity, firstColor, secondColor)
    local o = overlay(skin, key)

    if num(value) then
        o.value = math.tointeger(value) or value
    end

    if num(opacity) then
        o.opacity = math.max(0.0, math.min(1.0, opacity + 0.0))
    end

    if num(firstColor) then
        o.firstColor = firstColor
    end

    if num(secondColor) then
        o.secondColor = secondColor
    end
end

function m.ApplyBasketToCharacter(character, basket)
    local skin = character.skin

    if type(skin) ~= 'table' then
        return false
    end

    local B, C = m.BASKET_IDS, m.COMPONENTS_IDS
    local entry

    entry = basket[B.EYE_COLOR]
    if entry and num(entry[C.EYE_COLOR]) then
        skin.extra = skin.extra or {}
        skin.extra.eyeColor = entry[C.EYE_COLOR]
    end

    entry = basket[B.EYEBROWS]
    if entry then
        setOverlay(skin, OVERLAY.EYEBROWS, entry[C.EYEBROWS], entry[C.EYEBROWS_OPACITY])
    end

    entry = basket[B.EYEBROWS_COLOR]
    if entry then
        setOverlay(skin, OVERLAY.EYEBROWS, nil, nil, entry[C.EYEBROWS_COLOR], entry[C.EYEBROWS_SECOND_COLOR])
    end

    entry = basket[B.MAKEUP]
    if entry then
        setOverlay(skin, OVERLAY.MAKEUP, entry[C.MAKEUP], entry[C.MAKEUP_OPACITY], entry[C.MAKEUP_COLOR], entry[C.MAKEUP_SECOND_COLOR])
    end

    entry = basket[B.LIPSTICK]
    if entry then
        setOverlay(skin, OVERLAY.LIPSTICK, entry[C.LIPSTICK], entry[C.LIPSTICK_OPACITY], entry[C.LIPSTICK_COLOR])
    end

    entry = basket[B.BLUSH]
    if entry then
        setOverlay(skin, OVERLAY.BLUSH, entry[C.BLUSH], entry[C.BLUSH_OPACITY], entry[C.BLUSH_COLOR])
    end

    SEED.SaveCharacter(character)

    return true
end

m:OnNetCb('payMakeup', function(playerId, reply, paymentMethod, basket)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or busy[playerId] or type(basket) ~= 'table' then
        return reply(ERR_MONEY)
    end

    local total = 0
    local clean = {}

    for basketId, entry in pairs(basket) do
        local id = math.tointeger(tonumber(basketId))

        if id and id >= 1 and id <= 6 and type(entry) == 'table' then
            local components = {}

            for componentId, value in pairs(entry) do
                local cid = math.tointeger(tonumber(componentId))

                if cid and num(value) then
                    components[cid] = value
                end
            end

            clean[id] = components
            total = total + basketPrice(id)
        end
    end

    if not next(clean) then
        return reply(ERR_MONEY)
    end

    local eco = Modules.Get('economy')
    local price = math.floor((eco and eco.SA and eco.SA(total, eco.AT.LIFE_COSTS) or total) + 0.5)

    busy[playerId] = true

    if price > 0 then
        local payment = Modules.Get('payment-gateway-gta5')

        if not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'makeup' })) then
            busy[playerId] = nil
            return reply(ERR_MONEY)
        end
    end

    m.ApplyBasketToCharacter(character, clean)
    busy[playerId] = nil

    reply(nil)
end)

AddEventHandler('playerDropped', function()
    busy[source] = nil
end)
