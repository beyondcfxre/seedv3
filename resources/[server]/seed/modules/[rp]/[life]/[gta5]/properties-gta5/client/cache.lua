--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")

local inventory = Modules.Get("inventory")

local properties = nil

local relevantProperties = {}

function m.GetLocalProperty(propertyId)
    return properties[propertyId]
end

function m.GetPropertyEntrancesNear(coords, reach, _, lift, burglableOnly)
    local found = {}

    for propertyId, property in pairs(properties or {}) do
        local skipped <const> = burglableOnly and not property.hasSearchSpots

        if property.zone and not skipped and #(property.coords.xyz - coords) <= reach then
            found[propertyId] = { coords = property.coords.xyz + vec3(0.0, 0.0, lift or 0.5), data = propertyId }
        end
    end

    return found
end

m.PROPERTY_PROMPT_HEIGHT = 1.0

function m.HasPropertiesCache()
    return properties ~= nil
end

function m.EnsurePropertyBlip(property)
    if property.parentId then
        local parentProperty = properties[property.parentId]
        if parentProperty then
            m.EnsurePropertyBlip(parentProperty)
            return
        end
    end

    local blip = property.blip
    if not blip then
        blip = GAME.RegisterBlip(property.coords)
        property.blip = blip
    end

    blip:SetSprite(m.PropertyTypeBlips[property.type])
    blip:SetName(i18n('property_blip', m.PropertyTypeLabels[property.type]))
    blip:SetScale(CFG.PropertiesBlipScale)
    blip:SetColour(m.PropertyRRColours[property.state])
    blip:Init()

    property.blip = blip
end

local function setPropertyAsHolded(propertyId, buildingId)
    if not buildingId then
        local property = properties[propertyId]
        if not property then
            return
        end

        property.state = m.PropertyState.OCCUPIED

        createOwnedPropertyBlip(property)
        return
    end

    local building = properties[buildingId]
    building.state = building.state or m.PropertyState.FOR_SALE
    createOwnedPropertyBlip(building)
end

local function setPropertyAsNotHoldedAnymore(propertyId)
    local property = properties[propertyId]
    if not property then
        return
    end

    property.state = nil

    if property.blip then
        property.blip:Remove()
        property.blip = nil
    end
end

local GARAGE_TARGET_RADIUS <const> = 3.0

local function initProperty(propertyId, property)
    if property.type ~= m.PropertyType.APARTMENT then
        local typeLabel = property.type == m.PropertyType.LAB and i18nU('facility') or m.PropertyTypeLabels[property.type]
        local isGarage = property.type == m.PropertyType.GARAGE
        local radius = isGarage and GARAGE_TARGET_RADIUS or 1.0
        local interactZone = target.Circle({ coords = property.coords.xyz, radius = radius }, { mode = 'prompt', promptDriverDistance = isGarage and 5.0 or nil })

        interactZone:AddOption(i18n('interact_with_property', property.extra.rpId, typeLabel)):ShowWhen(function()
            return inventory.GetHeldContextId() ~= 'advanced-lockpick' or not property.hasSearchSpots
        end):on('select', function()
            if CPlayer().InVehicle and property.type ~= m.PropertyType.GARAGE then
                GAME.Notification(i18n('property_in_vehicle'))
                return
            end

            m.OpenPropertyMenu(propertyId, property)
        end)

        property.zone = interactZone
    end

    if relevantProperties[propertyId] then
        m.EnsurePropertyBlip(property)
    end

    if property.type == m.PropertyType.GARAGE then
        m.InitGarageProperty(propertyId, property)
    end
end

local function updateProperty(propertyId, property, propertyUpdate)
    if relevantProperties[propertyId] then
        m.EnsurePropertyBlip(property)
    end
end

local function deleteProperty(property)
    local zone = property.zone
    if zone then
        zone:Destroy()
    end

    local blip = property.blip
    if blip then
        blip:Remove()
    end
end

local function applySyncRelevantQueue(queue)
    for i = 1, #queue do
        local relevantProperty = queue[i]
        local property = properties[relevantProperty.id]

        if type(relevantProperty) == 'table' then
            relevantProperties[relevantProperty.id] = true

            if property then
                Utils.Table.Merge(property, relevantProperty)
                updateProperty(relevantProperty.id, property, relevantProperty)
            else
                properties[relevantProperty.id] = relevantProperty
                initProperty(relevantProperty.id, relevantProperty)
            end
        else
            relevantProperties[relevantProperty] = nil
        end
    end
end

local function parsePublicProperty(property)
    local pExtra = property.extra
    if not pExtra then
        pExtra = {}
        property.extra = pExtra
    end

    pExtra.vehicleOutCoords = property.vehicleOutCoords
    property.vehicleOutCoords = nil

    pExtra.rpId = property.rpId
    property.rpId = nil
end

m:OnNet("initializePropertiesCache", function(publicProperties, syncRelevantQueue, reconnectInProperty)
    properties = publicProperties

    if syncRelevantQueue then
        applySyncRelevantQueue(syncRelevantQueue)
    end

    for propertyId, property in pairs(properties) do
        parsePublicProperty(property)
        initProperty(propertyId, property)
    end

    m.reconnectInProperty = reconnectInProperty
end)

m:OnNet('syncRelevantProperties', function(syncRelevantQueue)
    applySyncRelevantQueue(syncRelevantQueue)
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    m:OnNet("propertyAdded", function(propertyId, property)
        while not properties do
            Wait(0)
        end

        if properties[propertyId] then
            return
        end

        properties[propertyId] = property

        parsePublicProperty(property)
        initProperty(propertyId, property)
    end)

    m:OnNet("propertyRemoved", function(propertyId)
        while not properties do
            Wait(0)
        end

        local property = properties[propertyId]
        if not property then
            return
        end

        deleteProperty(property)
        properties[propertyId] = nil
    end)

    m:OnNet("propertyMoved", function(propertyId, publicData)
        while not properties do
            Wait(0)
        end

        local property = properties[propertyId]
        if not property then
            return
        end

        deleteProperty(property)
        property.zone = nil
        property.blip = nil

        property.coords = publicData.coords
        property.extra.vehicleOutCoords = publicData.vehicleOutCoords
        property.extra.rpId = publicData.rpId

        initProperty(propertyId, property)
    end)
end)
