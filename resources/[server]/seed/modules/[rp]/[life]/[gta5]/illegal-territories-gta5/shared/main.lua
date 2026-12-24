--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-territories-gta5")
local CFG = m:CFG()

m.AttackState = {
    ACTIVE = 0,
    ENDED = 1,
}

m.CfgTerritoriesById = {}

m.AdjacencyById = {}

m.Owners = {}
m.Influences = {}
m.Captures = {}
m.Attacks = {}

local BORDER_TOUCH_DISTANCE <const> = 5.0

local function distanceToSegment(point, segmentStart, segmentEnd)
    local dx <const> = segmentEnd.x - segmentStart.x
    local dy <const> = segmentEnd.y - segmentStart.y
    local lengthSquared <const> = dx * dx + dy * dy
    local ratio = 0.0

    if lengthSquared > 0 then
        ratio = ((point.x - segmentStart.x) * dx + (point.y - segmentStart.y) * dy) / lengthSquared
        ratio = math.max(0.0, math.min(1.0, ratio))
    end

    local offsetX <const> = segmentStart.x + ratio * dx - point.x
    local offsetY <const> = segmentStart.y + ratio * dy - point.y

    return math.sqrt(offsetX * offsetX + offsetY * offsetY)
end

local function isOnBorder(point, polygon)
    for i = 1, #polygon do
        if distanceToSegment(point, polygon[i], polygon[i % #polygon + 1]) <= BORDER_TOUCH_DISTANCE then
            return true
        end
    end

    return false
end

local function addTouchingPoints(polygon, otherPolygon, touching)
    for i = 1, #polygon do
        local point <const> = polygon[i]

        if isOnBorder(point, otherPolygon) then
            local known = false

            for j = 1, #touching do
                if distanceToSegment(point, touching[j], touching[j]) <= BORDER_TOUCH_DISTANCE then
                    known = true
                end
            end

            if not known then
                touching[#touching + 1] = point
            end
        end
    end
end

local function shareBorder(polygonA, polygonB)
    local touching = {}

    addTouchingPoints(polygonA, polygonB, touching)
    addTouchingPoints(polygonB, polygonA, touching)

    return #touching >= 2
end

local function indexTerritories()
    local previousById <const> = m.CfgTerritoriesById
    local territories = {}
    local byId = {}
    local adjacency = {}

    for i = 1, #CFG.Territories do
        local territoryCfg <const> = table.clone(CFG.Territories[i])
        local previous <const> = previousById[territoryCfg.id]

        territoryCfg.passiveIncome = math.floor(CFG.TerritoryBasePassiveIncome * territoryCfg.popularity)

        if previous then
            territoryCfg.organization = previous.organization
            territoryCfg.newIncomeWillBeReceivedAt = previous.newIncomeWillBeReceivedAt
        end

        territories[i] = territoryCfg
        byId[territoryCfg.id] = territoryCfg
        adjacency[territoryCfg.id] = {}
    end

    for i = 1, #territories do
        for j = i + 1, #territories do
            local territoryA <const> = territories[i]
            local territoryB <const> = territories[j]

            if shareBorder(territoryA.polygon, territoryB.polygon) then
                adjacency[territoryA.id][territoryB.id] = true
                adjacency[territoryB.id][territoryA.id] = true
            end
        end
    end

    CFG.Territories = territories
    m.CfgTerritoriesById = byId
    m.AdjacencyById = adjacency
end

indexTerritories()

m:On("settingsInit", indexTerritories)
m:On("settingsChanged", indexTerritories)

function m.GetCfgTerritoryById(territoryId)
    return m.CfgTerritoriesById[territoryId]
end

function m.GetTerritoryOwnerLabel(territoryId)
    return GlobalState["IllegalTerritoryOwner:" .. territoryId]
end

function m.GetPauseMapTerritories()
    local zones = {}

    for i = 1, #CFG.Territories do
        local territoryCfg <const> = CFG.Territories[i]
        local polygon = {}

        for j = 1, #territoryCfg.polygon do
            local point <const> = territoryCfg.polygon[j]

            polygon[j] = { x = point.x, y = point.y }
        end

        zones[i] = {
            id = territoryCfg.id,
            label = territoryCfg.label,
            polygon = polygon,
            passiveIncome = territoryCfg.passiveIncome
        }
    end

    return zones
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