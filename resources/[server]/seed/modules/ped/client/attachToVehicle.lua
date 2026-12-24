--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ped')

local target = Modules.Get('target')

local refModel = nil
local refOffsets = {}

local function translatePointsRelToWorld(entity, polygonCfg)
    local translatedPoints = {}
    local maxZ = 0.0

    local polygonPoints = polygonCfg.points

    for i = 1, #polygonPoints do
        local point = polygonPoints[i]
        local worldCoords = GetOffsetFromEntityInWorldCoords(entity, point.x, point.y, polygonCfg.maxZ)
        translatedPoints[i] = worldCoords.xy
        maxZ = worldCoords.z
    end

    return translatedPoints, maxZ
end

local function canPlayerAttach(allowedVehicleCfg, entityHandle)
    local playerCoords = CPlayer().Coords
    if allowedVehicleCfg.polygon then
        local translatedPoints, maxZ = translatePointsRelToWorld(entityHandle, allowedVehicleCfg.polygon)
        return playerCoords.z <= maxZ and Utils.Math.IsPointInPolygon(playerCoords, translatedPoints)
    end

    local p = promise.new()
    local timeout = GetGameTimer() + 550

    m:Thread(function()
        local _, _, upVector = GetEntityMatrix(entityHandle)
        local downVector = (-upVector * 10) + playerCoords

        local shapeTestHandle = StartShapeTestLosProbe(playerCoords.x, playerCoords.y, playerCoords.z, downVector.x, downVector.y, downVector.z, 123, CPlayer().Ped, 3)
        while GetGameTimer() < timeout do
            local retval, _, _, _, entityHit = GetShapeTestResult(shapeTestHandle)
            if retval == 2 and IsEntityAVehicle(entityHit) then
                p:resolve(entityHit == entityHandle)
                break
            end
            Wait(0)
        end

        p:resolve(false)
    end)

    return Citizen.Await(p)
end

m.currentAttachedEntity = nil

m:OnStarted(function()
    local allowedVehicles = m.AllowedAttachingVehicles

    for i = 1, #allowedVehicles do
        local allowedVehicle = allowedVehicles[i]

        local vehicleTarget = target.Model(allowedVehicle.model, { distance = allowedVehicle.interactionDist or 5.0 })

        vehicleTarget:AddOption("S'attacher au véhicule", 'link')
            :ShowWhen(function()
                return not m.currentAttachedEntity
            end)
            :on('select', function(ctx)
                local entityHandle = ctx.entity

                if not canPlayerAttach(allowedVehicle, entityHandle) then
                    GAME.Notification("~r~Impossible de s'attacher au véhicule")
                    return
                end

                local entityNetId = NetworkGetNetworkIdFromEntity(entityHandle)
                m:TriggerServerCallback('tryAttachVehicle', function(playerCanAttach)
                    if not playerCanAttach then
                        GAME.Notification("~r~Trop de joueurs sont déjà attachés à ce véhicule")
                        return
                    end

                    GAME.AttachEntityToEntityWithoutMoving(CPlayer().Ped, entityHandle)
                    m.currentAttachedEntity = entityHandle
                end, entityNetId)
            end)

        vehicleTarget:AddOption("Se détacher du véhicule", 'link')
            :ShowWhen(function(ctx)
                return m.currentAttachedEntity == ctx.entity
            end)
            :on('select', function(ctx)
                local netId = NetworkGetNetworkIdFromEntity(ctx.entity)
                DetachEntity(CPlayer().Ped, true, false)
                m.currentAttachedEntity = nil
                m:EmitServer('detachVehicle', netId)
            end)

        if DEV then
            vehicleTarget:AddOption("Utiliser comme référence", 'link')
                :on('select', function(ctx)
                    refModel = ctx.entity
                end)

            RegisterCommand('addRefOffset', function()
                if not refModel then
                    GAME.Notification("~r~Aucun modèle de référence défini")
                    return
                end
                local playerCoords = CPlayer().Coords
                local offsets = GetOffsetFromEntityGivenWorldCoords(refModel, playerCoords.x, playerCoords.y, playerCoords.z)
                refOffsets[#refOffsets + 1] = vec2(offsets.x, offsets.y)
                GAME.Notification("Offset n°" .. #refOffsets .. " ~g~ajouté~s~ à la liste")
            end, false)

            RegisterCommand('exportRefOffsets', function()
                SEED.CopyToClipboard(json.encode(refOffsets))
                GAME.Notification("~g~Offsets copiés dans le presse-papier")
                refOffsets = {}
            end, false)

            RegisterCommand('resetRefOffsets', function()
                GAME.Notification("~g~Offsets réinitialisés")
                refOffsets = {}
            end, false)
        end
    end
end)