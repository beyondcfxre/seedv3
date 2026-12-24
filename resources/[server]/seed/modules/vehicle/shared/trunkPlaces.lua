--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')
local CFG = m:CFG()

m.TRUNK_PLACES_FILE = 'data/trunkPlaces.json'
m.TRUNK_HIDE_DOOR_RATIO = 0.9

local trunkPlacesByModel = {}
local trunkPlacesLoaded = false
local pendingTrunkEdits = nil

local function ensureTrunkPlacesLoaded()
    if trunkPlacesLoaded then
        return
    end

    trunkPlacesLoaded = true
    local edits = pendingTrunkEdits
    pendingTrunkEdits = nil

    local trunkPlacesFile = LoadResourceFile(CURRENT_RESOURCE, ('%s/%s'):format(m:GetPath(), m.TRUNK_PLACES_FILE))
    m.SetAllTrunkPlaces(trunkPlacesFile and json.decode(trunkPlacesFile) or nil)

    if edits then
        for key, rawPlaces in pairs(edits) do
            trunkPlacesByModel[key] = rawPlaces and m.NormalizeTrunkPlaces(rawPlaces) or nil
        end
    end
end

local function toVec3(value)
    if type(value) ~= 'table' then
        return nil
    end

    local x, y, z = tonumber(value.x), tonumber(value.y), tonumber(value.z)
    if not x or not y or not z then
        return nil
    end

    return vec3(x, y, z)
end

function m.NormalizeTrunkPlace(rawPlace)
    if type(rawPlace) ~= 'table' then
        return nil
    end

    local offset = toVec3(rawPlace.offset)
    local rotation = toVec3(rawPlace.rotation)
    if not offset or not rotation then
        return nil
    end

    local anim = tonumber(rawPlace.anim)
    if not anim or not CFG.TrunkAnimations[anim] then
        anim = CFG.DefaultTrunkPlace.anim
    end

    local hideWhenClosed = rawPlace.hideWhenClosed
    if type(hideWhenClosed) ~= 'boolean' then
        hideWhenClosed = CFG.DefaultTrunkPlace.hideWhenClosed
    end

    local keepTrunkOpen = rawPlace.keepTrunkOpen
    if type(keepTrunkOpen) ~= 'boolean' then
        keepTrunkOpen = CFG.DefaultTrunkPlace.keepTrunkOpen == true
    end

    return {
        anim = math.floor(anim),
        offset = offset,
        rotation = rotation,
        hideWhenClosed = hideWhenClosed,
        keepTrunkOpen = keepTrunkOpen
    }
end

function m.NormalizeTrunkPlaces(rawPlaces)
    if type(rawPlaces) ~= 'table' then
        return nil
    end

    local places = {}

    for i = 1, math.min(#rawPlaces, CFG.MaxTrunkPlaces) do
        local place = m.NormalizeTrunkPlace(rawPlaces[i])
        if not place then
            return nil
        end

        places[#places + 1] = place
    end

    if #places == 0 then
        return nil
    end

    return places
end

function m.SerializeTrunkPlaces(places)
    local serialized = {}

    for i = 1, #places do
        local place = places[i]

        serialized[i] = {
            anim = place.anim,
            offset = { x = place.offset.x, y = place.offset.y, z = place.offset.z },
            rotation = { x = place.rotation.x, y = place.rotation.y, z = place.rotation.z },
            hideWhenClosed = place.hideWhenClosed,
            keepTrunkOpen = place.keepTrunkOpen
        }
    end

    return serialized
end

local function modelKey(model)
    local hash = type(model) == 'string' and ujoaat(model) or tonumber(model) or 0

    if hash < 0 then
        hash = hash + 0x100000000
    end

    return tostring(math.floor(hash))
end

m.GetTrunkPlacesModelKey = modelKey

function m.SetAllTrunkPlaces(rawTrunkPlaces)
    trunkPlacesByModel = {}
    trunkPlacesLoaded = true
    pendingTrunkEdits = nil

    if type(rawTrunkPlaces) ~= 'table' then
        return
    end

    for model, rawPlaces in pairs(rawTrunkPlaces) do
        local places = m.NormalizeTrunkPlaces(rawPlaces)
        if places then
            trunkPlacesByModel[modelKey(tonumber(model) or model)] = places
        else
            IO.Warn(('[vehicle] Placement de coffre invalide pour le modele %s, ignore.'):format(tostring(model)))
        end
    end
end

function m.SetTrunkPlaces(model, places)
    ensureTrunkPlacesLoaded()
    trunkPlacesByModel[modelKey(model)] = places
end

function m.GetAllTrunkPlaces()
    ensureTrunkPlacesLoaded()
    return trunkPlacesByModel
end

function m.IsTrunkPlacesConfigured(model)
    ensureTrunkPlacesLoaded()
    return trunkPlacesByModel[modelKey(model)] ~= nil
end

function m.GetTrunkPlaces(model)
    ensureTrunkPlacesLoaded()
    return trunkPlacesByModel[modelKey(model)] or { CFG.LegacyTrunkPlace }
end

function m.IsTrunkUsable(model)
    return m.IsTrunkPlacesConfigured(model) or CFG.UnconfiguredTrunkBehavior ~= 'disabled'
end

function m.GetTrunkPlacesCount(model)
    return #m.GetTrunkPlaces(model)
end

function m.GetTrunkPlace(model, placeIndex)
    local places = m.GetTrunkPlaces(model)
    return places[placeIndex] or places[1]
end

function m.GetTrunkPlaceAnim(place, kind)
    local anim = place.anim

    if type(anim) == 'table' then
        return anim
    end

    local variant = CFG.TrunkAnimations[anim] or CFG.TrunkAnimations[CFG.DefaultTrunkPlace.anim]

    return variant and variant[kind or 'entry']
end

if IS_SERVER then
    ensureTrunkPlacesLoaded()
else
    local function applyOrQueueEdit(model, rawPlaces)
        if trunkPlacesLoaded then
            trunkPlacesByModel[modelKey(model)] = rawPlaces and m.NormalizeTrunkPlaces(rawPlaces) or nil
            return
        end

        if not pendingTrunkEdits then
            pendingTrunkEdits = {}
        end

        pendingTrunkEdits[modelKey(model)] = rawPlaces or false
    end

    m:OnNet('trunkPlacesUpdated', function(model, rawPlaces)
        applyOrQueueEdit(model, rawPlaces)
    end)

    m:OnStart(function()
        m:EmitServerCb('getEditedTrunkPlaces', function(editedPlaces)
            if not editedPlaces then
                return
            end

            for model, rawPlaces in pairs(editedPlaces) do
                applyOrQueueEdit(tonumber(model) or model, rawPlaces)
            end
        end)
    end)
end
