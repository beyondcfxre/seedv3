--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'simple-crews' then
    return
end

local m = iAm('simple-crews-gta5')

m:LoadConfigs({
    InfluencePointsActions = m.InfluencePointsActions
})

local CFG = m:CFG()

m.TOGGLED = true

m.CfgTerritoriesById = {}
m.territoriesCache = {}

function m.LoadTerritories()
    local territoriesFile <const> = LoadResourceFile(CURRENT_RESOURCE, ('%s/shared/territories.json'):format(m:GetPath()))
    CFG.Territories = territoriesFile and json.decode(territoriesFile) or {}

    for i = 1, #CFG.Territories do
        local territoryCfg <const> = CFG.Territories[i]
        m.CfgTerritoriesById[territoryCfg.id] = territoryCfg
    end

    m:Emit('territoriesLoaded')
end

function m.GetCfgTerritoryById(territoryId)
    return m.CfgTerritoriesById[territoryId]
end

function m.GetTerritoryCache(id)
    return m.territoriesCache[id]
end

function m.GetTerritoryIndexFromId(territoryId)
    for i = 1, #CFG.Territories do
        if CFG.Territories[i].id == territoryId then
            return i
        end
    end

    return -1
end

function m.GetTerritoryIdAtCoords(coords)
    for i = 1, #CFG.Territories do
        local territory = CFG.Territories[i]
        if Utils.Math.IsPointInPolygon(coords, territory.polygon) then
            return territory.id
        end
    end

    return nil
end

function m.GetTerritoryIndexAtCoords(coords)
    for i = 1, #CFG.Territories do
        if Utils.Math.IsPointInPolygon(coords, CFG.Territories[i].polygon) then
            return i
        end
    end

    return -1
end

function m.GetTerritoryAtCoords(coords)
    local isPointInPolygon = Utils.Math.IsPointInPolygon
    for i = 1, #CFG.Territories do
        local territoryCfg = CFG.Territories[i]

        if isPointInPolygon(coords, territoryCfg.polygon) then
            return territoryCfg
        end
    end

    return nil
end
