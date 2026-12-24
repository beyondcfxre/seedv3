--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local LibraryPreview = m.LibraryPreview

local LIBRARY_PREVIEW_TYPES <const> = {
    pedModel = rageE.EntityType.Ped,
    objectModel = rageE.EntityType.Object,
    vehicleModel = rageE.EntityType.Vehicle,
}

local HEADING_OFFSETS <const> = {
    [rageE.EntityType.Ped] = 180.0,
    [rageE.EntityType.Object] = 180.0,
    [rageE.EntityType.Vehicle] = 270.0,
}

local isPreviewing = false
local previewInfo = nil

local function deletePreviewEntity(info)
    if not info then
        return
    end

    if info.entity then
        if DoesEntityExist(info.entity) then
            GAME.DeleteEntity(info.entity)
        end
        info.entity = nil
    else
        SetModelAsNoLongerNeeded(info.hash)
    end
end

local function calculatePreviewCoords(hash)
    local minDim, maxDim = GetModelDimensions(hash)
    local dim = maxDim - minDim
    local maxDimAxis = math.max(dim.x, dim.y, dim.z)

    return m.EditorFreeCam:GetCoords() + m.EditorFreeCam:GetForwardVector() * (2.5 + (maxDimAxis / 2))
end

local function previewHeading(entityType)
    return (m.EditorFreeCam:GetYaw() + HEADING_OFFSETS[entityType]) % 360
end

local function spawnPreviewEntity(entityType, hash, coords, heading)
    if entityType == rageE.EntityType.Ped then
        local entity = GAME.SpawnPed(hash, coords, heading, false, true)
        SetPedDefaultComponentVariation(entity)
        SetBlockingOfNonTemporaryEvents(entity, true)
        return entity
    elseif entityType == rageE.EntityType.Vehicle then
        return GAME.SpawnVehicle(hash, coords, heading, false, true)
    elseif entityType == rageE.EntityType.Object then
        local entity = GAME.SpawnObject(hash, coords, false, false, true, true)
        SetEntityHeading(entity, heading)
        return entity
    end
end

local function startPreviewLoop()
    if isPreviewing then
        return
    end

    isPreviewing = true

    m:ThreadNow(function()
        local activeInfo = nil

        while isPreviewing do
            if activeInfo ~= previewInfo then
                deletePreviewEntity(activeInfo)
                activeInfo = previewInfo
            end

            if activeInfo then
                if not activeInfo.entity then
                    if not HasModelLoaded(activeInfo.hash) then
                        RequestModel(activeInfo.hash)
                        goto continue
                    end

                    local coords = calculatePreviewCoords(activeInfo.hash)
                    local entity = spawnPreviewEntity(activeInfo.entityType, activeInfo.hash, coords, previewHeading(activeInfo.entityType))

                    if entity and DoesEntityExist(entity) then
                        activeInfo.entity = entity
                        SetEntityAlpha(entity, 220, false)
                        SetEntityCollision(entity, false, false)
                        SetEntityInvincible(entity, true)
                        FreezeEntityPosition(entity, true)
                    end
                else
                    local coords = calculatePreviewCoords(activeInfo.hash)
                    SetEntityCoordsNoOffset(activeInfo.entity, coords.x, coords.y, coords.z, false, false, true)
                    SetEntityHeading(activeInfo.entity, previewHeading(activeInfo.entityType))
                end
            end

            ::continue::
            Wait(0)
        end

        deletePreviewEntity(activeInfo)
    end)
end

function LibraryPreview.Set(libraryType, model)
    local entityType = LIBRARY_PREVIEW_TYPES[libraryType]
    if not entityType or type(model) ~= 'string' or model == '' then
        return false
    end

    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) then
        return false
    end

    previewInfo = { entityType = entityType, hash = hash, entity = nil }
    startPreviewLoop()

    return true
end

function LibraryPreview.Clear()
    previewInfo = nil
    isPreviewing = false
end

function LibraryPreview.GetEntity()
    return previewInfo and previewInfo.entity or nil
end
