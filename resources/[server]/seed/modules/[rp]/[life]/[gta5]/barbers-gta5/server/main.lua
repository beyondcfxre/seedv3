--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('barbers-gta5')

local HAIR_COMPONENT <const> = '2'
local UNDERSHIRT_COMPONENT <const> = '8'
local FACIAL_HAIR_OVERLAY <const> = '1'
local EYEBROWS_OVERLAY <const> = '2'

local function component(skin, key)
    skin.components = skin.components or {}
    skin.components[key] = skin.components[key] or {}
    return skin.components[key]
end

local function overlay(skin, key)
    skin.headOverlays = skin.headOverlays or {}
    skin.headOverlays[key] = skin.headOverlays[key] or {}
    return skin.headOverlays[key]
end

local function removeDecoration(skin, collection, name)
    for i = #(skin.decorations or {}), 1, -1 do
        local decoration = skin.decorations[i]
        if decoration.collectionHash == collection and decoration.nameHash == name then
            table.remove(skin.decorations, i)
        end
    end
end

function m.IsValidBasket(basket)
    if type(basket) ~= 'table' or next(basket) == nil then
        return false
    end

    local count = 0

    for key, value in pairs(basket) do
        key = tonumber(key)
        count = count + 1

        if not key or key < 1 or key > 10 or count > 10 then
            return false
        end

        if key == m.BarberComponent.HAIR_OVERLAY then
            if type(value) ~= 'table' then
                return false
            end
        elseif type(value) ~= 'number' then
            return false
        end
    end

    return true
end

function m.NormalizeBasket(basket)
    local out = {}

    for key, value in pairs(basket) do
        out[tonumber(key)] = value
    end

    return out
end

function m.ApplyBasketToCharacter(character, basket)
    local skin = character.skin
    if type(skin) ~= 'table' then
        return false
    end

    skin.extra = skin.extra or {}
    skin.decorations = skin.decorations or {}

    local BC = m.BarberComponent
    local ninja = MATCH_PROJECT('rp:ninja')

    for key, value in pairs(basket) do
        if key == BC.HAIR_TYPE then
            component(skin, HAIR_COMPONENT).drawable = value
        elseif key == BC.HAIR_COLOUR then
            if ninja then
                component(skin, HAIR_COMPONENT).texture = value
            else
                skin.extra.hairColor = value
            end
        elseif key == BC.HAIR_HIGHLIGHT_COLOUR then
            skin.extra.hairHighlightColor = value
        elseif key == BC.HAIR_OVERLAY then
            if value[3] then
                removeDecoration(skin, value[3], value[4])
            end

            if value[1] then
                skin.decorations[#skin.decorations + 1] = { collectionHash = value[1], nameHash = value[2] }
            end
        elseif key == BC.BEARD_TYPE then
            local o = overlay(skin, FACIAL_HAIR_OVERLAY)
            o.value = value

            if basket[BC.BEARD_SIZE] == nil and value ~= 255 then
                o.opacity = 1.0
            end
        elseif key == BC.BEARD_SIZE then
            overlay(skin, FACIAL_HAIR_OVERLAY).opacity = value + 0.0
        elseif key == BC.BEARD_COLOUR then
            local o = overlay(skin, FACIAL_HAIR_OVERLAY)
            o.firstColor, o.secondColor = value, value
        elseif key == BC.EYEBROWS_TYPE then
            if ninja then
                component(skin, UNDERSHIRT_COMPONENT).drawable = value
            else
                local o = overlay(skin, EYEBROWS_OVERLAY)
                o.value = value

                if basket[BC.EYEBROWS_SIZE] == nil and value ~= 255 then
                    o.opacity = 1.0
                end
            end
        elseif key == BC.EYEBROWS_SIZE then
            overlay(skin, EYEBROWS_OVERLAY).opacity = value + 0.0
        elseif key == BC.EYEBROWS_COLOUR then
            if ninja then
                component(skin, UNDERSHIRT_COMPONENT).texture = value
            else
                local o = overlay(skin, EYEBROWS_OVERLAY)
                o.firstColor, o.secondColor = value, value
            end
        end
    end

    SEED.SaveCharacter(character)
    return true
end

function m.GetCharacterBasketPrice(character, basket)
    local model = character.skin and character.skin.model or `mp_m_freemode_01`
    return m.GetBasketPrice(basket, model)
end

local paying = {}

m:OnNetCb('payBarber', function(playerId, reply, method, basket)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or paying[playerId] or not m.IsValidBasket(basket) then
        return reply(0x1)
    end

    basket = m.NormalizeBasket(basket)

    local price = m.GetCharacterBasketPrice(character, basket)
    local gateway = Modules.Get('payment-gateway-gta5')

    paying[playerId] = true

    if price > 0 then
        local ok = gateway and gateway.Charge(player, price, method, { reason = 'barber' })

        if not ok then
            paying[playerId] = nil
            return reply(0x3)
        end
    end

    m.ApplyBasketToCharacter(character, basket)
    paying[playerId] = nil

    reply(nil)
end)

SEED.On('player:dropped', function(player)
    if player then
        paying[player.source] = nil
    end
end)

IO.Debug('barbers-gta5: server ready')
