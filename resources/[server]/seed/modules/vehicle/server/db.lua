--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local COLLECTION <const> = 'vehicles'
local SETTINGS_COLLECTION <const> = 'vehicle_settings'
local TRUNK_PLACES_COLLECTION <const> = 'vehicle_trunk_places'
local HANDLINGS_COLLECTION <const> = 'vehicle_handlings'

local Repository = {}

m.Vehicles = m.Vehicles or {}

m.Settings = m.Settings or { models = {}, trunkPlaces = {}, handlings = {} }

local loaded = false

local function isReady()
    return DB and DB.IsReady and DB.IsReady()
end

function Repository.Wrap(document)
    if type(document) ~= 'table' or not m.ServerOwnedVehicle.IsDocumentValid(document) then
        return nil
    end

    local vehicle = m.ServerOwnedVehicle.New(document)
    m.Vehicles[vehicle.id] = vehicle

    return vehicle
end

function Repository.LoadAll()
    if loaded or not isReady() then
        return
    end

    loaded = true

    for _, document in pairs(DB.All(COLLECTION)) do
        Repository.Wrap(document)
    end

    for model, settings in pairs(DB.All(SETTINGS_COLLECTION)) do
        m.Settings.models[model] = settings
    end

    for model, places in pairs(DB.All(TRUNK_PLACES_COLLECTION)) do
        m.Settings.trunkPlaces[model] = places

        if type(places) == 'table' and m.SetTrunkPlaces then
            m.SetTrunkPlaces(tonumber(model) or model, places)
        end
    end

    for model, handling in pairs(DB.All(HANDLINGS_COLLECTION)) do
        m.Settings.handlings[model] = handling
    end

    IO.Debug(('vehicle: %d owned vehicles loaded'):format(Repository.Count()))
end

function Repository.Count()
    local count = 0

    for _ in pairs(m.Vehicles) do
        count = count + 1
    end

    return count
end

function Repository.Get(id)
    if type(id) ~= 'string' then
        return nil
    end

    local vehicle = m.Vehicles[id]

    if vehicle then
        return vehicle
    end

    if not isReady() then
        return nil
    end

    return Repository.Wrap(DB.Get(COLLECTION, id))
end

function Repository.Save(vehicle)
    if not vehicle or not isReady() then
        return false
    end

    vehicle.updatedAt = os.time()
    m.Vehicles[vehicle.id] = vehicle

    return DB.Set(COLLECTION, vehicle.id, vehicle:ToDocument())
end

function Repository.Create(data)
    if not isReady() then
        return nil
    end

    data.id = data.id or DB.GenerateId()
    data.createdAt = data.createdAt or os.time()
    data.updatedAt = data.updatedAt or os.time()

    local vehicle = Repository.Wrap(data)

    if vehicle then
        Repository.Save(vehicle)
    end

    return vehicle
end

function Repository.Delete(id)
    local vehicle = m.Vehicles[id]

    if vehicle then
        m.Vehicles[id] = nil
    end

    if isReady() then
        DB.Delete(COLLECTION, id)
    end
end

function Repository.ListByCharacter(characterId)
    local vehicles = {}

    for _, vehicle in pairs(m.Vehicles) do
        if vehicle.ownerCharacterId == characterId then
            vehicles[#vehicles + 1] = vehicle
        end
    end

    return vehicles
end

function Repository.ListBySociety(societyId)
    local vehicles = {}

    for _, vehicle in pairs(m.Vehicles) do
        if vehicle.ownerSocietyId == societyId then
            vehicles[#vehicles + 1] = vehicle
        end
    end

    return vehicles
end

function Repository.GetModelSettings(model)
    m.Settings.models[model] = m.Settings.models[model] or {}
    return m.Settings.models[model]
end

function Repository.SetModelSettings(model, values)
    local settings = Repository.GetModelSettings(model)

    if values.price ~= nil then
        settings.price = values.price
    end

    if values.category ~= nil then
        settings.category = values.category
    end

    if isReady() then
        DB.Set(SETTINGS_COLLECTION, model, settings)
    end
end

function Repository.GetFactoryPrice(model)
    local settings = m.Settings.models[model]
    return settings and tonumber(settings.price) or 0
end

function Repository.GetCategory(model)
    local settings = m.Settings.models[model]
    return settings and settings.category or nil
end

function Repository.GetTrunkPlaces()
    return m.Settings.trunkPlaces
end

function Repository.SetTrunkPlaces(model, serialized)
    m.Settings.trunkPlaces[model] = serialized

    if m.SetTrunkPlaces then
        m.SetTrunkPlaces(tonumber(model) or model, serialized)
    end

    if isReady() then
        if serialized then
            DB.Set(TRUNK_PLACES_COLLECTION, tostring(model), serialized)
        else
            DB.Delete(TRUNK_PLACES_COLLECTION, tostring(model))
        end
    end
end

function Repository.GetHandling(model)
    return m.Settings.handlings[model]
end

function Repository.SetHandling(model, values)
    m.Settings.handlings[model] = values

    if isReady() then
        DB.Set(HANDLINGS_COLLECTION, model, values)
    end
end

function Repository.ResetHandlings()
    m.Settings.handlings = {}

    if isReady() then
        for model in pairs(DB.All(HANDLINGS_COLLECTION)) do
            DB.Delete(HANDLINGS_COLLECTION, model)
        end
    end
end

function Repository.EnsureReady()
    if not isReady() then
        Wait(100)
    end

    Repository.LoadAll()
end

m.Repository = Repository
