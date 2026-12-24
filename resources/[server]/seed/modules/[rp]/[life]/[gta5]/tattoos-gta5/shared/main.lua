--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("tattoos-gta5")

m.TattoosPrices = {}
local tattoosPricesLoaded = false

function m.EnsureTattoosPricesLoaded()
    if tattoosPricesLoaded then
        return
    end

    tattoosPricesLoaded = true

    local tattoosPrices <const> = Utils.LoadJsonFile(CURRENT_RESOURCE, m.GetTattoosPriceFilePath())
    if not tattoosPrices then
        if IS_SERVER then
            IO.Warn(("%s require a tattoos prices json file to works properly !"):format(m.name))
        end

        return
    end

    m.TattoosPrices = tattoosPrices
end

if IS_SERVER then
    m:OnStart(m.EnsureTattoosPricesLoaded)
end