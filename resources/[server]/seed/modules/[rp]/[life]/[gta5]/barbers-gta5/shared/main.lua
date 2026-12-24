--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("barbers-gta5")

local CFG = m:CFG()

local haircutRarities = {}
local tokenPricePerRarity = {}

m.HairPrices = {}

m.HairChain = {}

if not MATCH_PROJECT('rp:ninja') then
    m:OnStart(function()
        local hairPrices <const> = Utils.LoadJsonFile(CURRENT_RESOURCE, m.GetHairPriceFilePath())
        if not hairPrices then
            if IS_SERVER then
                IO.Warn(("%s require a hair prices json file to works properly !"):format(m.name))
            end

            return
        end

        m.HairPrices = hairPrices

        local hairChains <const> = Utils.LoadJsonFile(CURRENT_RESOURCE, m.GetHairChainFilePath())
        local profile <const> = m.GetHairChainProfile()
        m.HairChain = hairChains and hairChains[profile] or {}

        if not next(m.HairChain) and IS_SERVER then
            IO.Warn(("%s: no hair chain '%s' in data/hair_chain.json, every haircut costs the default price (run /dumphairprices)"):format(m.name, profile))
        end
    end)
end

local function indexSettings()
    table.wipe(haircutRarities)
    for _, entry in ipairs(CFG.LockedHaircutsRarity or {}) do
        haircutRarities[entry.drawableId] = entry.rarity
    end

    table.wipe(tokenPricePerRarity)
    for _, entry in ipairs(CFG.HaircutTokenPricePerRarity or {}) do
        tokenPricePerRarity[entry.rarity] = entry.price
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetLockedHaircutTokenPrice(drawableId)
    local rarity <const> = haircutRarities[drawableId]
    if rarity == nil then
        return nil
    end

    return tokenPricePerRarity[rarity]
end