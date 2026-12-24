--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gov-territories')

local polyzone = Modules.Get('polyzone')

local getGovTerritoryFromCoords = nil

if MAP == 'ninja' then
    getGovTerritoryFromCoords = function(coords)
        return m.GovTerritory.DEFAULT
    end
elseif MAP == 'london' then
    getGovTerritoryFromCoords = function(coords)
        return m.GovTerritory.DEFAULT
    end
else
    local cayoPerico = Modules.Get('cayo-perico')

    local blaineCounty = nil

    if polyzone then
        blaineCounty = polyzone.PolyZone:Create(m.BLAINE_COUNTY_POLY, {
            name = "blaine_county",
            gridDivisions = 100
        })
    end

    getGovTerritoryFromCoords = function(coords)
        if cayoPerico and cayoPerico.IsCoordsInIsland(coords) then
            return m.GovTerritory.CAYO_PERICO
        end

        if coords.y >= m.BLAINE_COUNTY_Y then
            return m.GovTerritory.BLAINE_COUNTY
        end

        if blaineCounty and blaineCounty:isPointInside(coords) then
            return m.GovTerritory.BLAINE_COUNTY
        end

        return m.GovTerritory.DEFAULT
    end
end

local playerGovTerritory = nil

local function playerGovTerritoryTick()
    local _playerGovTerritory = getGovTerritoryFromCoords(CPlayer().Coords)

    if _playerGovTerritory ~= playerGovTerritory then
        if playerGovTerritory then
            m:Emit('govterritory:exited', playerGovTerritory)
            m:Emit('govterritory:entered', _playerGovTerritory)
        else
            m:Emit('govterritory:firstEntered', _playerGovTerritory)
        end

        playerGovTerritory = _playerGovTerritory
    end
end

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then return end
    SEED.RemoveListener('playerSpawned', onPlayerSpawned)

    while true do
        playerGovTerritoryTick()
        Wait(500)
    end
end

SEED.On('playerSpawned', onPlayerSpawned)

m.GetGovTerritoryFromCoords = getGovTerritoryFromCoords

function m.GetGovTerritoryFromPlayer()
    return playerGovTerritory
end

function m.ForcePlayerGovTerritoryTick()
    playerGovTerritoryTick()
end