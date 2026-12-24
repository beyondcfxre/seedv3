--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local vehicleMod = Modules.Get('vehicle')

local SCALEFORM_HEIGHT_OFFSET <const> = 1.8
local ZONE_DISTANCE_Z <const> = 5.0

local MOD_LEVELS <const> = {
    { key = 'engine', label = 'garages.vehicle.engine' },
    { key = 'brake', label = 'garages.vehicle.brake' },
    { key = 'transmission', label = 'garages.vehicle.transmission' },
    { key = 'suspension', label = 'garages.vehicle.suspension' }
}

local scaleform = nil

local shownVehicle = nil

local shownCoords = nil

local displayZones = {}

local nearbyVehicles = {}

local drawGeneration = 0
local isDrawing = false

local function getScaleform()
    if scaleform then
        return scaleform
    end

    local handle = RequestScaleformMovie('mp_car_stats_01')

    while not HasScaleformMovieLoaded(handle) do
        Wait(100)
    end

    scaleform = handle
    return scaleform
end

local function releaseScaleform()
    shownVehicle = nil
    shownCoords = nil

    if scaleform then
        SetScaleformMovieAsNoLongerNeeded(scaleform)
        scaleform = nil
    end
end

local function getFullVehicleName(model, customName)
    local name = customName or SEED.GetDisplayNameFromVehicleModel(model, true) or i18n('vehicle')
    local make = SEED.GetMakeNameFromVehicleModel(model, true, true)

    if make and make ~= 'NULL' then
        return ('%s (%s)'):format(name, make)
    end

    return name
end

local function feedScaleform(listedVehicle, vehicle)
    local handle = getScaleform()
    local model = GetEntityModel(vehicle)

    BeginScaleformMovieMethod(handle, 'SET_VEHICLE_INFOR_AND_STATS')
    ScaleformMovieMethodAddParamPlayerNameString(SEED.LocalizeCurrency(listedVehicle.data.price, 'cash', true))
    ScaleformMovieMethodAddParamPlayerNameString(getFullVehicleName(model, listedVehicle.data.name))

    ScaleformMovieMethodAddParamPlayerNameString(SEED.GetVehicleModelBrandTextureDict(model))
    ScaleformMovieMethodAddParamPlayerNameString(SEED.GetVehicleModelBrandTextureName(model))

    local levels <const> = vehicleMod.GetVehicleModLevels(vehicle, listedVehicle.data.props)

    for i = 1, #MOD_LEVELS do
        ScaleformMovieMethodAddParamPlayerNameString(i18nU(MOD_LEVELS[i].label))
    end

    for i = 1, #MOD_LEVELS do
        local level = levels[MOD_LEVELS[i].key]

        ScaleformMovieMethodAddParamInt(level.max > 0 and math.floor(level.current / level.max * 100 + 0.5) or 0)
    end

    EndScaleformMovieMethod()
end

local function getDisplayCoords(vehicle)
    local _, maximum = GetModelDimensions(GetEntityModel(vehicle))
    local vehicleCoords = GetEntityCoords(vehicle)
    local topCoords = GetOffsetFromEntityInWorldCoords(vehicle, maximum.x, maximum.y, maximum.z)

    return vec3(vehicleCoords.x, vehicleCoords.y, topCoords.z + SCALEFORM_HEIGHT_OFFSET)
end

local function drawScaleform(coords)
    local handle = getScaleform()

    local camCoords = GetFinalRenderedCamCoord()
    local heading = 180.0 - GetHeadingFromVector_2d(camCoords.x - coords.x, camCoords.y - coords.y)

    DrawScaleformMovie_3dSolid(handle, coords.x, coords.y, coords.z, 0.0, 0.0, heading, 1.0, 1.0, 1.0, 5.6, 3.36, 0.7, rageE.EulerRotOrder.XYZ)
end

local function getClosestVehicle()
    local camCoords = GetFinalRenderedCamCoord()
    local closest, closestHandle, closestDistance = nil, nil, CFG.DisplayDistance

    for listedVehicle in pairs(nearbyVehicles) do
        local handle = listedVehicle:GetHandle()

        if handle then
            local distance = #(listedVehicle.coords.xyz - camCoords)

            if distance < closestDistance then
                closest, closestHandle, closestDistance = listedVehicle, handle, distance
            end
        end
    end

    return closest, closestHandle
end

local function startDrawing()
    if isDrawing then
        return
    end

    isDrawing = true
    drawGeneration = drawGeneration + 1
    local generation = drawGeneration

    m:Thread(function()
        while generation == drawGeneration do
            local listedVehicle, vehicle = getClosestVehicle()

            if listedVehicle then
                if shownVehicle ~= listedVehicle then
                    shownVehicle = listedVehicle
                    shownCoords = getDisplayCoords(vehicle)
                    feedScaleform(listedVehicle, vehicle)
                end

                drawScaleform(shownCoords)
            else
                shownVehicle = nil
                shownCoords = nil
            end

            Wait(0)
        end

        if not isDrawing then
            releaseScaleform()
        end
    end)
end

local function stopDrawing()
    if not isDrawing then
        return
    end

    isDrawing = false
    drawGeneration = drawGeneration + 1
end

local function setNearby(listedVehicle, isNearby)
    if isNearby then
        nearbyVehicles[listedVehicle] = true
        startDrawing()
        return
    end

    if not nearbyVehicles[listedVehicle] then
        return
    end

    nearbyVehicles[listedVehicle] = nil

    if not next(nearbyVehicles) then
        stopDrawing()
    end
end

function m.AttachDisplay(listedVehicle)
    m.DetachDisplay(listedVehicle)

    local zone = target.Circle({ coords = listedVehicle.coords.xyz, radius = CFG.DisplayDistance, z = { -ZONE_DISTANCE_Z, ZONE_DISTANCE_Z } })

    zone:on('entered', function()
        setNearby(listedVehicle, true)
    end)

    zone:on('exited', function()
        setNearby(listedVehicle, false)
    end)

    displayZones[listedVehicle] = zone
end

function m.DetachDisplay(listedVehicle)
    local zone = displayZones[listedVehicle]
    if not zone then
        return
    end

    zone:Destroy()
    displayZones[listedVehicle] = nil

    setNearby(listedVehicle, false)
end