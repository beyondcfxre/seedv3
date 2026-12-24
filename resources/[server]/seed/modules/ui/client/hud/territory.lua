--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local territories = Modules.Get("illegal-territories-gta5")

local shownId = nil
local currentTerritory = nil

if territories then
    territories:On("territoryChanged", function(territory)
        currentTerritory = territory
    end)
end

m.territoryBanner = nil

local function showTerritory(territory)
    m.SendHud({ action = "hud_showTerritory", territory = territory })
end

local function hideTerritory()
    m.SendHud({ action = "hud_hideTerritory" })
end

function m.UpdateTerritory()
    local banner <const> = m.territoryBanner

    if banner then
        if banner ~= shownId then
            shownId = banner
            showTerritory(banner)
        end

        return
    end

    if not territories then
        if shownId then
            shownId = nil
            hideTerritory()
        end

        return
    end

    local id <const> = currentTerritory and currentTerritory.id

    if id == shownId then
        return
    end

    shownId = id

    if not id then
        hideTerritory()
        return
    end

    local ownerLabel <const> = territories.GetTerritoryOwnerLabel(id)

    if not ownerLabel then
        showTerritory({
            name = currentTerritory.label,
            status = i18n("hud_territory_neutral"),
            neutral = true
        })
        return
    end

    showTerritory({
        name = currentTerritory.label,
        status = i18n("hud_territory_claimed"),
        detail = i18n("hud_territory_controlled_by", ownerLabel)
    })
end
