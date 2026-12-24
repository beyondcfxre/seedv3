--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local garagesMod = Modules.Get('garages-gta5')

local ipls = Modules.Get('ipls')

local worldEditorMod = Modules.Get('world-editor')

m:LoadConfigs({
    PropertyPlayerPermission = m.PropertyPlayerPermission,
    PropertyType = m.PropertyType,
    PropertyZone = m.PropertyZone,
    PropertyState = m.PropertyState,

    GarageVehicleType = garagesMod and garagesMod.VEHICLE_TYPES or {},

    Ipls = not IS_SERVER and ipls or nil
})

local CFG = m:CFG()

local zonesById = {}
local zoneHandlers = {}
local scriptedPropertiesById = {}

local linkedGarageHostTypes = {}

local function indexSettings()
    table.wipe(zonesById)
    table.wipe(scriptedPropertiesById)

    for key, zoneCfg in pairs(CFG.Zones or {}) do
        local zoneId = zoneCfg.zone or key

        if type(zoneCfg) == 'table' and zoneId ~= nil then
            local restrictedTo = nil

            for _, entry in ipairs(zoneCfg.restrictedTo or {}) do
                local permission = type(entry) == 'table' and entry.permission or entry

                if permission ~= nil then
                    restrictedTo = restrictedTo or {}
                    restrictedTo[#restrictedTo + 1] = permission
                end
            end

            local blip = type(zoneCfg.blip) == 'table' and zoneCfg.blip or {}

            zonesById[zoneId] = {
                interactText = zoneCfg.interactText,
                colour = zoneCfg.colour,
                blip = { name = zoneCfg.blipName or blip.name, sprite = zoneCfg.blipSprite or blip.sprite },
                restrictedTo = restrictedTo,
            }
        end
    end

    for key, propertyCfg in pairs(CFG.ScriptedProperties or {}) do
        local propertyId = propertyCfg.id or key

        if type(propertyCfg) == 'table' and propertyId ~= nil then
            local extra = type(propertyCfg.extra) == 'table' and propertyCfg.extra or propertyCfg

            scriptedPropertiesById[propertyId] = {
                type = propertyCfg.type,
                state = propertyCfg.state,
                extra = {
                    rpId = extra.rpId,
                    streetPrefix = extra.streetPrefix,
                    capacity = extra.capacity,
                    coords = extra.coords,
                    scriptedProperty = true,
                    showOwnedOnly = extra.showOwnedOnly,
                },
            }
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

indexSettings()

local function ensureIndexed()
    if next(zonesById) == nil then
        indexSettings()
    end
end

function m.GetZoneCfg(zoneId)
    ensureIndexed()
    return zonesById[zoneId]
end

function m.GetZoneHandler(zoneId)
    return zoneHandlers[zoneId]
end

function m.AddZoneHandler(zoneId, fn)
    zoneHandlers[zoneId] = fn
end

function m.GetScriptedProperties()
    return scriptedPropertiesById
end

function m.GetScriptedProperty(propertyId)
    return scriptedPropertiesById[propertyId]
end

if m.PropertyType.GARAGE then
    linkedGarageHostTypes[m.PropertyType.HOUSE] = true
    linkedGarageHostTypes[m.PropertyType.LAB] = true
    linkedGarageHostTypes[m.PropertyType.FACILITY] = true
end

function m.CanHaveLinkedGarage(propertyType)
    return linkedGarageHostTypes[propertyType] == true
end

function m.CanHaveGarage(propertyType)
    return m.PropertyType.GARAGE ~= nil and (propertyType == m.PropertyType.BUILDING or m.CanHaveLinkedGarage(propertyType))
end

function m.CanAccessZone(zoneId, permission)
    ensureIndexed()
    local zoneCfg = zonesById[zoneId]
    local zonePermissions = zoneCfg and zoneCfg.restrictedTo

    if not zonePermissions then
        return true
    end

    for i = 1, #zonePermissions do
        if zonePermissions[i] == permission then
            return true
        end
    end

    return false
end

function m.GetInteriorCfg(interiorId)
    if not interiorId then
        return nil
    end

    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('property-interiors') or worldEditorMod.GetNodeManager('property-interiors')
    if not manager then
        return nil
    end

    for _, node in pairs(manager:GetAllNodes()) do
        if node.interiorId == interiorId then
            return node
        end
    end

    return nil
end

function m.HasSearchSpots(interiorId)
    local interiorCfg <const> = m.GetInteriorCfg(interiorId)
    local searchSpots <const> = interiorCfg and interiorCfg.extra?.searchSpots

    return searchSpots ~= nil and #searchSpots > 0
end

function m.GetInteriorEntryCoords(interiorCfg, floorId, fromOutside)
    local floors = interiorCfg.extra?.floors
    if floors then
        local floor = floors[floorId or 1]

        if floor then
            if fromOutside then
                return floor.fromOutCoords or floor.coords
            end

            return floor.doorCoords or floor.coords
        end
    end

    return interiorCfg.zones[m.PropertyZone.DOOR]
end

function m.GetInteriorCenterCoords(interiorCfg)
    if interiorCfg.linkedToInterior then
        local manageCoords = interiorCfg.zones[m.PropertyZone.MANAGE]
        local interiorId = GetInteriorAtCoords(manageCoords.x, manageCoords.y, manageCoords.z)
        return GetInteriorLocationAndNamehash(interiorId)
    end

    local interiorObjs = interiorCfg.extra?.objects
    if interiorObjs then
        for i = 1, #interiorObjs do
            local interiorObj = interiorObjs[i]
            if interiorObj.shell then
                return interiorObj.coords
            end
        end
    end

    return interiorCfg.zones[m.PropertyZone.MANAGE]
end

local furnituresCache = nil
local furnituresByObject = nil

local function buildFurnitures()
    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('property-furnitures') or worldEditorMod.GetNodeManager('property-furnitures')

    furnituresCache = {}
    furnituresByObject = {}

    for _, node in pairs(manager and manager:GetAllNodes() or {}) do
        local items = {}

        for _, item in ipairs(node.items or {}) do
            local entry = {
                object = GetHashKey(item.object),
                model = type(item.object) == 'string' and item.object:lower() or nil,
                label = item.label,
                price = item.price,
            }

            items[#items + 1] = entry
            furnituresByObject[entry.object] = entry
        end

        if #items > 0 then
            furnituresCache[#furnituresCache + 1] = {
                category = node.label,
                items = items,
            }
        end
    end

    table.sort(furnituresCache, function(a, b)
        return a.category < b.category
    end)
end

function m.InvalidateFurnitures()
    furnituresCache = nil
    furnituresByObject = nil
end

function m.GetFurnitures()
    if not furnituresCache then
        buildFurnitures()
    end

    return furnituresCache
end

function m.GetFurnitureItem(objectHash)
    if not furnituresByObject then
        buildFurnitures()
    end

    return furnituresByObject[objectHash]
end