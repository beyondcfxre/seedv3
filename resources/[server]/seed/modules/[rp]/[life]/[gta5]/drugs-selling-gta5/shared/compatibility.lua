--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local illegalTerritories <const> = Modules.Get("illegal-territories-gta5")

local simpleCrews <const> = Modules.Get("simple-crews-gta5")

local function getActiveModule()
    if simpleCrews and simpleCrews.TOGGLED then
        return simpleCrews
    end

    return illegalTerritories
end

local function callModuleMethod(methodName, ...)
    local activeModule = getActiveModule()
    if not activeModule then
        return nil
    end

    local method = activeModule[methodName]
    if not method then
        IO.Debug(string.format("[DrugSellingModule] Method '%s' not found on illegal module", methodName))
        return nil
    end

    return method(...)
end

m.compatibility = {}

function m.compatibility.GetTerritoryAtCoords(coords)
    return callModuleMethod("GetTerritoryAtCoords", coords)
end

function m.compatibility.GetTerritoryById(territoryId)
    return callModuleMethod("GetCfgTerritoryById", territoryId)
end

function m.compatibility.AddActivityInfluence(territoryId, orgId, amount, common)
    return callModuleMethod("AddActivityInfluence", territoryId, orgId, amount, common) or 0
end

function m.compatibility.SpreadRumor(orgId, coords, rumorKey, common)
    callModuleMethod("SpreadRumor", orgId, coords, rumorKey, common)
end

function m.compatibility.GetTerritories()
    local activeModule = getActiveModule()
    if not activeModule or not activeModule.CFG then
        return {}
    end

    local cfg = activeModule:CFG()
    return cfg and cfg.Territories or {}
end
