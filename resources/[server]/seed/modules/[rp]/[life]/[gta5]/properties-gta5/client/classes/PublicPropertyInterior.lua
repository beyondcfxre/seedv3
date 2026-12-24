--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('properties-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPropertyInterior = m.PublicPropertyInterior

local CFG = m:CFG()

local editorIpls = {}
local editorInteriors = {}

function PublicPropertyInterior.New(
    baseNode, interiorId, label, price, linkedToInterior, useCustomBounds, dimensionsMin, dimensionsMax, eligibleTypes,
    maxPlants, canBeAttacked, shell, doorCoords, stashCoords, clothesCoords, manageCoords, previewCoords, previewRot,
    tvCoords, stashCapacity, loader, ipls, maxVehicles, allowedVehicleTypes, allowedVehicleModels, objects, floors, searchSpots, rentPrice
)
    local self = PublicPropertyInterior:Adopt(baseNode)
    self.interiorId = interiorId
    self.label = label
    self.price = price
    self.rentPrice = rentPrice
    self.linkedToInterior = linkedToInterior
    self.useCustomBounds = useCustomBounds
    self.dimensionsMinMax = (dimensionsMin and dimensionsMax) and { dimensionsMin, dimensionsMax } or nil
    self.eligibleTypes = eligibleTypes or {}
    self.maxPlants = maxPlants
    self.canBeAttacked = canBeAttacked
    self.shell = shell

    self.zones = {}

    if doorCoords then
        self.zones[m.PropertyZone.DOOR] = doorCoords
    end

    if stashCoords then
        self.zones[m.PropertyZone.STASH] = stashCoords
    end

    if clothesCoords then
        self.zones[m.PropertyZone.CLOTHES] = clothesCoords
    end

    if manageCoords then
        self.zones[m.PropertyZone.MANAGE] = manageCoords
    end

    self.extra = {
        preview = previewCoords and { coords = previewCoords, rot = previewRot }
            or (doorCoords and { coords = vector4(doorCoords.x, doorCoords.y, doorCoords.z + 1.0, doorCoords.w or 0.0) })
            or (floors and floors[1] and floors[1].coords and {
                coords = vector4(floors[1].coords.x, floors[1].coords.y, floors[1].coords.z + 1.0, floors[1].coords.w or 0.0)
            })
            or nil,
        tvCoords = tvCoords,
        stashCapacity = stashCapacity,
        loader = loader,
        ipls = ipls,
        maxVehicles = maxVehicles,
        allowedVehicles = (allowedVehicleTypes or allowedVehicleModels) and {
            types = allowedVehicleTypes,
            models = allowedVehicleModels,
        } or nil,
        objects = objects,
        floors = floors,
        searchSpots = searchSpots,
    }

    return self
end

local function objectsFrom(data)
    local objects = {}
    for i = 1, #(data or {}) do
        local o = data[i]
        objects[i] = {
            model = o.model,
            coords = o.coords and vector3(o.coords.x, o.coords.y, o.coords.z) or nil,
            rot = o.rot and vector3(o.rot.x, o.rot.y, o.rot.z) or nil,
            lodDist = o.lodDist,
            shell = o.shell,
            noOffset = o.noOffset,
        }
    end
    return objects
end

local function floorsFrom(data)
    local floors = {}
    for i = 1, #(data or {}) do
        local f = data[i]
        floors[i] = {
            name = f.name,
            coords = f.coords and vector4(f.coords.x, f.coords.y, f.coords.z, f.coords.w) or nil,
            fromOutCoords = f.fromOutCoords and vector4(f.fromOutCoords.x, f.fromOutCoords.y, f.fromOutCoords.z, f.fromOutCoords.w) or nil,
            doorCoords = f.doorCoords and vector4(f.doorCoords.x, f.doorCoords.y, f.doorCoords.z, f.doorCoords.w) or nil,
            toOutCoords = f.toOutCoords and vector4(f.toOutCoords.x, f.toOutCoords.y, f.toOutCoords.z, f.toOutCoords.w) or nil,
            subInstance = f.subInstance,
            loader = f.loader,
            exitZoneRadius = f.exitZoneRadius,
        }
    end
    return floors
end

local function searchSpotsFrom(data)
    if not data then
        return nil
    end

    local spots = {}
    for i = 1, #data do
        spots[i] = vector4(data[i].x, data[i].y, data[i].z, data[i].w or 0.0)
    end
    return spots
end

function PublicPropertyInterior.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicPropertyInterior.New(
        baseNode,
        clData.interiorId,
        clData.label,
        clData.price,
        clData.linkedToInterior,
        clData.useCustomBounds,
        clData.dimensionsMin and vector3(clData.dimensionsMin.x, clData.dimensionsMin.y, clData.dimensionsMin.z) or nil,
        clData.dimensionsMax and vector3(clData.dimensionsMax.x, clData.dimensionsMax.y, clData.dimensionsMax.z) or nil,
        clData.eligibleTypes,
        clData.maxPlants,
        clData.canBeAttacked,
        clData.shell,
        clData.doorCoords and vector4(clData.doorCoords.x, clData.doorCoords.y, clData.doorCoords.z, clData.doorCoords.w) or nil,
        clData.stashCoords and vector3(clData.stashCoords.x, clData.stashCoords.y, clData.stashCoords.z) or nil,
        clData.clothesCoords and vector3(clData.clothesCoords.x, clData.clothesCoords.y, clData.clothesCoords.z) or nil,
        clData.manageCoords and vector3(clData.manageCoords.x, clData.manageCoords.y, clData.manageCoords.z) or nil,
        clData.previewCoords and vector4(clData.previewCoords.x, clData.previewCoords.y, clData.previewCoords.z, clData.previewCoords.w) or nil,
        clData.previewRot and vector3(clData.previewRot.x, clData.previewRot.y, clData.previewRot.z) or nil,
        clData.tvCoords and vector3(clData.tvCoords.x, clData.tvCoords.y, clData.tvCoords.z) or nil,
        clData.stashCapacity,
        clData.loader,
        clData.ipls,
        clData.maxVehicles,
        clData.allowedVehicleTypes,
        clData.allowedVehicleModels,
        objectsFrom(clData.objects),
        floorsFrom(clData.floors),
        searchSpotsFrom(clData.searchSpots),
        clData.rentPrice
    )
end

function PublicPropertyInterior.OnEditorSelected(nodeId, fieldValues)
    local interiorCfg = {
        shell = fieldValues.shell,
        extra = {
            objects = objectsFrom(rawtype(fieldValues.objects) == 'table' and fieldValues.objects or nil),
            loader = fieldValues.loader,
        },
    }

    editorInteriors[nodeId] = interiorCfg

    local ipls = fieldValues.ipls
    local loadedIpls = {}

    for i = 1, rawtype(ipls) == 'table' and #ipls or 0 do
        local ipl = ipls[i]

        if not IsIplActive(ipl) then
            RequestIpl(ipl)
            loadedIpls[#loadedIpls + 1] = ipl
        end
    end

    editorIpls[nodeId] = loadedIpls

    m.LoadPropertyInterior(interiorCfg)

    if editorInteriors[nodeId] ~= interiorCfg then
        m.UnloadPropertyInterior(interiorCfg)
        return
    end

    interiorCfg.loaded = true
end

function PublicPropertyInterior.OnEditorDeselected(nodeId)
    local interiorCfg = editorInteriors[nodeId]
    editorInteriors[nodeId] = nil

    if interiorCfg and interiorCfg.loaded then
        m.UnloadPropertyInterior(interiorCfg)
    end

    local loadedIpls = editorIpls[nodeId]
    editorIpls[nodeId] = nil

    for i = 1, loadedIpls and #loadedIpls or 0 do
        RemoveIpl(loadedIpls[i])
    end
end
