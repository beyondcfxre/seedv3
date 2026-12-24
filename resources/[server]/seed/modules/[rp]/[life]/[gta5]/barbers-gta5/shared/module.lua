--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("barbers-gta5")
local CFG = m:CFG()

local eco = Modules.Get('economy')

function m.GetHairPriceFilePath()
    return ("%s/data/hair_prices.json"):format(m:GetPath())
end

function m.GetHairChainFilePath()
    return ("%s/data/hair_chain.json"):format(m:GetPath())
end

function m.GetHairChainProfile()
    return GetResourceState('ped_unity_rehost_gta5') == 'started' and 'rehost' or 'stock'
end

function m.GetHairRef(pedModelHash, drawableId)
    local chain <const> = m.HairChain and m.HairChain[tostring(pedModelHash & 0xFFFFFFFF)]
    if not chain or type(drawableId) ~= 'number' or drawableId < 0 or drawableId >= chain.n then
        return nil
    end

    local run = nil
    for i = 1, #chain.runs do
        if chain.runs[i][2] > drawableId then
            break
        end

        run = chain.runs[i]
    end

    if not run then
        return nil
    end

    return ('%s:%d'):format(run[1] == '' and 'basegame' or run[1], drawableId - run[2])
end

function m.GetHairTypePrice(pedModelHash, drawableId)
    local prices <const> = m.HairPrices and m.HairPrices[tostring(pedModelHash & 0xFFFFFFFF)]
    if not prices then
        return CFG.DefaultHairPrice
    end

    local ref <const> = m.GetHairRef(pedModelHash, drawableId)
    return ref and prices[ref] or CFG.DefaultHairPrice
end

function m.GetBasketPrice(basket, pedModelHash)
    local total = 0

    for barberComponent, componentId in pairs(basket) do
        if barberComponent == m.BarberComponent.HAIR_TYPE then
            total += m.GetHairTypePrice(pedModelHash, componentId)
        elseif barberComponent == m.BarberComponent.HAIR_OVERLAY then
            total += CFG.HairOverlayPrice
        elseif barberComponent == m.BarberComponent.BEARD_TYPE then
            total += CFG.BeardTypePrice
        elseif barberComponent == m.BarberComponent.BEARD_SIZE then
            total += CFG.BeardSizePrice
        elseif barberComponent == m.BarberComponent.EYEBROWS_TYPE then
            total += CFG.EyebrowsTypePrice
        elseif barberComponent == m.BarberComponent.EYEBROWS_SIZE then
            total += CFG.EyebrowsSizePrice
        elseif barberComponent == m.BarberComponent.BEARD_COLOUR or barberComponent == m.BarberComponent.HAIR_COLOUR or barberComponent == m.BarberComponent.HAIR_HIGHLIGHT_COLOUR or barberComponent == m.BarberComponent.EYEBROWS_COLOUR then
            total += CFG.ColourPrice
        end
    end

    return eco.SA(total, eco.AT.LIFE_COSTS)
end

function m.ApplyBasket(character, basket)
    local skin = character.skin

    for barberComponent, value in pairs(basket) do
        if barberComponent == m.BarberComponent.HAIR_TYPE then
            skin:SetComponentVariation(rageE.PedComponent.Hair, value, nil, nil)
        elseif barberComponent == m.BarberComponent.HAIR_COLOUR then
            if not MATCH_PROJECT('rp:ninja') then
                skin.extra.hairColor = value

                if IS_SERVER then
                    skin:MarkAsDbUpdated()
                end
            else
                skin:SetComponentVariation(rageE.PedComponent.Hair, nil, value, nil)
            end
        elseif barberComponent == m.BarberComponent.HAIR_HIGHLIGHT_COLOUR then
            skin.extra.hairHighlightColor = value

            if IS_SERVER then
                skin:MarkAsDbUpdated()
            end
        elseif barberComponent == m.BarberComponent.HAIR_OVERLAY then
            if value[3] then
                skin:RemoveDecoration(value[3], value[4])

                if not IS_SERVER then
                    CPlayer.RemovePedDecoration(value[3], value[4])
                end
            end

            if value[1] then
                skin:AddDecoration(value[1], value[2])

                if not IS_SERVER then
                    CPlayer.AddPedDecoration(value[1], value[2])
                end
            end
        elseif barberComponent == m.BarberComponent.BEARD_TYPE then
            local opacity = basket[m.BarberComponent.BEARD_SIZE] == nil and value ~= 255 and 1.0 or nil
            skin:SetHeadOverlay(rageE.PedOverlay.FacialHair, value, opacity)
        elseif barberComponent == m.BarberComponent.BEARD_SIZE then
            skin:SetHeadOverlay(rageE.PedOverlay.FacialHair, nil, value)
        elseif barberComponent == m.BarberComponent.BEARD_COLOUR then
            skin:SetHeadOverlayColor(rageE.PedOverlay.FacialHair, value, value)
        elseif barberComponent == m.BarberComponent.EYEBROWS_TYPE then
            if not MATCH_PROJECT('rp:ninja') then
                local opacity = basket[m.BarberComponent.EYEBROWS_SIZE] == nil and value ~= 255 and 1.0 or nil
                skin:SetHeadOverlay(rageE.PedOverlay.Eyebrows, value, opacity)
            else
                skin:SetComponentVariation(rageE.PedComponent.Undershirt, value, nil, nil)
            end
        elseif barberComponent == m.BarberComponent.EYEBROWS_SIZE then
            skin:SetHeadOverlay(rageE.PedOverlay.Eyebrows, nil, value)
        elseif barberComponent == m.BarberComponent.EYEBROWS_COLOUR then
            if not MATCH_PROJECT('rp:ninja') then
                skin:SetHeadOverlayColor(rageE.PedOverlay.Eyebrows, value, value)
            else
                skin:SetComponentVariation(rageE.PedComponent.Undershirt, nil, value, nil)
            end
        end
    end
end