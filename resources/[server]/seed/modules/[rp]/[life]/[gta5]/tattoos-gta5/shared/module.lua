--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("tattoos-gta5")
local CFG = m:CFG()

local eco = Modules.Get('economy')

function m.GetTattoosPriceFilePath()
    return ("%s/data/tattoos_prices.json"):format(m:GetPath())
end

function m.GetTattooPrice(pedModel, collection, preset)
    if m.EnsureTattoosPricesLoaded then
        m.EnsureTattoosPricesLoaded()
    end

    local tattoosCollectionsModelsPrices = m.TattoosPrices
    if not tattoosCollectionsModelsPrices then
        return CFG.DefaultTattooPrice
    end

    local tattoosCollectionsPrices = tattoosCollectionsModelsPrices[tostring(ujoaat(pedModel))]
    if not tattoosCollectionsPrices then
        return CFG.DefaultTattooPrice
    end

    local tattoosPrices = tattoosCollectionsPrices[tostring(ujoaat(collection))]
    if not tattoosPrices then
        return CFG.DefaultTattooPrice
    end

    return eco.SA(tattoosPrices[tostring(ujoaat(preset))] or CFG.DefaultTattooPrice, eco.AT.LIFE_COSTS)
end