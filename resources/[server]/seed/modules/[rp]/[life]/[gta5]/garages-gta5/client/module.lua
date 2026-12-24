--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

local worldEditorMod = Modules.Get('world-editor')

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Blip', 'BoatBlip', 'AircraftBlip', 'HelicopterBlip') then
        worldEditorMod.RebuildNodes('garages')
    end

    if worldEditorMod.HasSettingChanged(changed, 'ImpoundBlip', 'BoatImpoundBlip', 'AircraftImpoundBlip') then
        worldEditorMod.RebuildNodes('impounds')
    end
end)

local previewVehicles = {}
m.previewVehicles = previewVehicles

local previewCamera = nil
local currentPreviewVehicle = nil

local function deletePreviewVehicles()
    for i = 1, #previewVehicles do
        GAME.DeleteEntity(previewVehicles[i])
    end

    table.wipe(previewVehicles)
end

local function createPreviewCam(vehicle)
    local newCam = false

    if not previewCamera then
        local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

        DisplayRadar(false)
        previewCamera = cam
        newCam = true
    end

    local camCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, 5.0, 1.5)

    SetCamCoord(previewCamera, camCoords.x, camCoords.y, camCoords.z)
    SetCamFov(previewCamera, 60.0)
    PointCamAtEntity(previewCamera, vehicle, 0.0, 0.0, 0.0)

    if newCam then
        SetCamActive(previewCamera, true)
        RenderScriptCams(true, false, 0, true, false, 0)
    end
end

local PreviewVehiclesIID = IID.NewFactory()
local currentPreviewId = nil

function m.PreviewVehicle(vehicleModel, coords, props)
    local previewId = PreviewVehiclesIID:NextId()
    currentPreviewId = previewId

    local model = type(vehicleModel) == "number" and vehicleModel or GetHashKey(vehicleModel)
    local freeModel = GAME.RequestModel(model)

    if previewId ~= currentPreviewId then
        freeModel()
        return
    end

    local vehicle = GAME.SpawnVehicle(vehicleModel, coords.xyz, coords.w)
    if vehicle == 0 then
        IO.Warn('Vehicle has not spawned', vehicleModel, coords.xyz, coords.w)
        return
    end

    FreezeEntityPosition(vehicle, true)
    SetEntityCollision(vehicle, false, false)
    SetVehicleUndriveable(vehicle, true)
    SetEntityInvincible(vehicle, true)

    GAME.SetEntityProperties(vehicle, props)

    createPreviewCam(vehicle)
    deletePreviewVehicles()

    previewVehicles[#previewVehicles + 1] = vehicle
    currentPreviewVehicle = vehicle

    return vehicle
end

function m.HideVehiclePreview()
    currentPreviewId = nil
    deletePreviewVehicles()

    if previewCamera then
        SetCamActive(previewCamera, false)
        RenderScriptCams(false, false, 0, false, false)
        DestroyCam(previewCamera)
        previewCamera = nil
    end

    currentPreviewVehicle = nil
end

function m.ExitGarage()
    m.HideVehiclePreview()
    DisplayRadar(true)
end

function m.GetUnavailableVehicles(vehiclesIds, isSociety)
    local p = promise.new()

    m:TriggerServerCallback('getUnavailableOwnedVehicles', function(ownedVehicles)
        p:resolve(ownedVehicles)
    end, vehiclesIds, isSociety)

    return Citizen.Await(p)
end

function m.GetVehicleModelGarageType(vehicleModel)
    if IsThisModelACar(vehicleModel) or IsThisModelABike(vehicleModel) or IsThisModelABicycle(vehicleModel) then
        return m.GARAGES_TYPES.CAR
    elseif IsThisModelABoat(vehicleModel) or IsThisModelAJetski(vehicleModel) then
        return m.GARAGES_TYPES.BOAT
    elseif IsThisModelAPlane(vehicleModel) or IsThisModelAHeli(vehicleModel) then
        return m.GARAGES_TYPES.AIRCRAFT
    end

    return m.GARAGES_TYPES.CAR
end

function m.GetVehicleModelType(vehicleModel)
    if m.VEHICLE_MODELS_TYPES[vehicleModel] then
        return m.VEHICLE_MODELS_TYPES[vehicleModel]
    end

    if IsThisModelACar(vehicleModel) then
        local vehClass = GetVehicleClassFromName(vehicleModel)
        return m.VEHICLE_TRUCK_CLASSES[vehClass] and m.VEHICLE_TYPES.TRUCK or m.VEHICLE_TYPES.CAR
    elseif IsThisModelABike(vehicleModel) then
        return m.VEHICLE_TYPES.BIKE
    elseif IsThisModelABoat(vehicleModel) or IsThisModelAJetski(vehicleModel) then
        return m.VEHICLE_TYPES.BOAT
    elseif IsThisModelAPlane(vehicleModel) then
        return m.VEHICLE_TYPES.PLANE
    elseif IsThisModelAHeli(vehicleModel) then
        return m.VEHICLE_TYPES.HELICOPTER
    end

    return m.VEHICLE_TYPES.CAR
end

function m.GetVehicleModelTypeLabel(vehicleModel)
    local extraString = ""
    local modelType = m.GetVehicleModelType(vehicleModel)
    if modelType == m.VEHICLE_TYPES.CAR then
        local vehicleClass = GetVehicleClassFromName(vehicleModel)
        local classLabel = m.VEHICLE_CLASS_OVERRIDE[vehicleClass] or GetLabelText(('VEH_CLASS_%d'):format(vehicleClass))
        extraString = " - " .. classLabel
    end

    return m.VEHICLE_TYPES_LABELS[modelType] .. extraString
end