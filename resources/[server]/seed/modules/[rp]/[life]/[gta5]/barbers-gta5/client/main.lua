--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("barbers-gta5")

m.ERRORS = {
    [0x1] = 'generic_error',
    [0x2] = 'an_element_is_locked',
    [0x3] = 'not_enough_money_for_operation',
    [0x4] = 'not_enough_token'
}

local hairOverlaysFactions = {}

function m.IsTattooShopDlcItemValid(item)
    return item.updateGroup == `hairOverlay`
end

function m.GetHairOverlays(pedDecorationFaction)
    if not pedDecorationFaction then
        return {}
    end

    local hairOverlays = hairOverlaysFactions[pedDecorationFaction]
    if hairOverlays then
        return hairOverlays
    end

    hairOverlays = {}
    hairOverlaysFactions[pedDecorationFaction] = hairOverlays

    for i = 0, GetNumTattooShopDlcItems(pedDecorationFaction) - 1 do
        local _, tattooShopDlcItem = GAME.GetTattooShopDlcItemData(pedDecorationFaction, i)

        if m.IsTattooShopDlcItemValid(tattooShopDlcItem) then
            hairOverlays[#hairOverlays + 1] = tattooShopDlcItem
        end
    end

    return hairOverlays
end

local verifiedHairChains = {}

function m.VerifyHairChain(ped, model)
    if MATCH_PROJECT('rp:ninja') or verifiedHairChains[model] then
        return
    end

    verifiedHairChains[model] = true

    local chain <const> = m.HairChain[tostring(model & 0xFFFFFFFF)]
    local hair <const> = rageE.PedComponent.Hair
    local matches = chain ~= nil and GetNumberOfPedDrawableVariations(ped, hair) == chain.n

    for i = 1, matches and #chain.runs or 0 do
        local firstId <const> = chain.runs[i][2]
        if GetPedCollectionNameFromDrawable(ped, hair, firstId) ~= chain.runs[i][1]
            or (firstId > 0 and GetPedCollectionNameFromDrawable(ped, hair, firstId - 1) == chain.runs[i][1]) then
            matches = false
            break
        end
    end

    if not matches then
        IO.Warn(("barbers: the hair chain of this client differs from data/hair_chain.json (%s): haircut prices will be wrong, run /dumphairprices"):format(m.GetHairChainProfile()))
    end
end
