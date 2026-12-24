--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local entityStreamer = Modules.Get('entity-streamer')

local eco = Modules.Get('economy')

local vehicleMod = Modules.Get("vehicle")

local garages = Modules.Get("garages-gta5")

m.lastVehTrying = 0

local unparkingVehicle = nil

local wheelClamp = {
    defaultModel = "locker_chain",
    bones = {
        ["wheel_lf"] = {
            ["locker_chain"] = {vec3(-0.14, 0.03, -0.09), vec3(0.0, 0.0, 0.0)},
            ["locker_wheel"] = {vec3(-0.09, 0.5, -0.18), vec3(-8.0, 0.0, 0.0)}
        },
        ["wheel_rf"] = {
            ["locker_chain"] = {vec3(0.14, 0.03, -0.09), vec3(0.0, 0.0, 180.0)},
            ["locker_wheel"] = {vec3(0.0, 0.5, -0.18), vec3(-8.0, 0.0, 0.0)}
        },
        ["wheel_lr"] = {
            ["locker_chain"] = {vec3(-0.14, 0.03, -0.09), vec3(0.0, 0.0, 0.0)},
            ["locker_wheel"] = {vec3(-0.2, -0.3, 0.0), vec3(8.0, 0.0, 180.0)}
        },
        ["wheel_rr"] = {
            ["locker_chain"] = {vec3(0.14, 0.03, -0.09), vec3(0.0, 0.0, 180.0)},
            ["locker_wheel"] = {vec3(0.0, -0.3, 0.0), vec3(8.0, 0.0, 180.0)}
        },
        ["wheel_lm"] = {
            ["locker_chain"] = {vec3(-0.14, 0.03, -0.09), vec3(0.0, 0.0, 0.0)},
            ["locker_wheel"] = {vec3(-0.09, 0.5, -0.18), vec3(-8.0, 0.0, 0.0)}
        },
        ["wheel_rm"] = {
            ["locker_chain"] = {vec3(-0.14, 0.03, -0.09), vec3(0.0, 0.0, 0.0)},
            ["locker_wheel"] = {vec3(-0.09, 0.5, -0.18), vec3(-8.0, 0.0, 0.0)}
        }
    }
}

wheelClamp.bonesList = {}

for boneId in pairs(wheelClamp.bones) do
    wheelClamp.bonesList[#wheelClamp.bonesList + 1] = boneId
end

table.sort(wheelClamp.bonesList)

function m.FindPropertyVehicleByEntityId(vehicleEntityId)
    local propertyVehs = m.currentProperty.data.vehicles

    for i = 1, #propertyVehs do
        local propertyVeh = propertyVehs[i]

        if propertyVeh.streamableVehicle and propertyVeh.streamableVehicle:GetHandle() == vehicleEntityId then
            return propertyVeh
        end
    end

    return nil
end

function m.FindPropertyVehicleById(vehicleId)
    local propertyVehs = m.currentProperty.data.vehicles

    for i = 1, #propertyVehs do
        local propertyVeh = propertyVehs[i]

        if propertyVeh.id == vehicleId then
            return propertyVeh
        end
    end

    return nil
end

function m.PlayerTryToEnterVehicle(vehicle)
    m.lastVehTrying = vehicle

    if NetworkGetEntityIsNetworked(vehicle) then
        return
    end

    local propertyVeh = m.FindPropertyVehicleByEntityId(vehicle)
    if not propertyVeh or propertyVeh.entityNetId then
        return
    end

    local clamp = propertyVeh.wheelClamp
    local playerCoords = CPlayer().Coords
    local playerPed = CPlayer().Ped
    local dict <const> = 'amb@prop_human_bum_bin@base'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        if clamp and DoesEntityExist(clamp) then
            local wheelOffsetCoords = GetOffsetFromEntityInWorldCoords(clamp, -0.7, 0.0, 0.0)
            local wheelRotation = GetEntityRotation(clamp, rageE.EulerRotOrder.YXZ)

            TaskGoStraightToCoord(sequenceId, wheelOffsetCoords.x, wheelOffsetCoords.y, playerCoords.z, 1.0, 5000, (wheelRotation.z - 90) % 360, 0.0)
        else
            TaskTurnPedToFaceEntity(sequenceId, vehicle, 1000)
        end

        TaskPlayAnim(sequenceId, dict, 'base', 8.0, -8.0, -1, 1)
    end, 1)

    freeAnimDict()

    SetEntityCollision(vehicle, false, true)

    unparkingVehicle = propertyVeh

    m:EmitServer('unparkVehicle', m.currentProperty.data.id, propertyVeh.id)
end

local function spawnVehicleWheelClamp(vehicle)
    local boneName = nil
    local boneIndex = -1

    for i = 1, #wheelClamp.bonesList do
        local _boneName = wheelClamp.bonesList[i]
        boneIndex = GetEntityBoneIndexByName(vehicle, _boneName)
        if boneIndex ~= -1 then
            boneName = _boneName
            break
        end
    end

    IO.Debug('found bone index', boneIndex, boneName)
    if boneIndex == -1 then
        return
    end

    local clampModel = wheelClamp.defaultModel
    local clampPlacement = wheelClamp.bones[boneName][clampModel]
    local clampPos = clampPlacement[1]
    local clampRot = clampPlacement[2]

    ResetVehicleWheels(vehicle)

    local clampObject = GAME.SpawnObject(clampModel, GetEntityCoords(vehicle) - vec3(0, 0, 10), false, false, true, true)
    FreezeEntityPosition(clampObject, true)
    AttachEntityToEntity(clampObject, vehicle, boneIndex, clampPos.x, clampPos.y, clampPos.z, clampRot.x, clampRot.y, clampRot.z, false, false, false, false, rageE.EulerRotOrder.YXZ, true)

    return clampObject
end

vehicleMod:On('hook:useOwnedVehicleLock', function(vehicle, handle)
    if not m.currentProperty or not NetworkGetEntityIsNetworked(vehicle) then
        return
    end

    local propertyVehs = m.currentProperty.data.vehicles
end)

function m.LoadVehicle(propertyVeh)
    if propertyVeh.entityNetId then
        return
    end

    local streamableVehicle = entityStreamer.StreamableEntity(rageE.EntityType.Vehicle, propertyVeh.model, vec4(propertyVeh.coords, propertyVeh.heading))

    streamableVehicle:on('streamedIn', function(vehicle)
        SetEntityProofs(vehicle, false, true, true, false, false, false, false, false)
        SetDisableVehicleEngineFires(vehicle, true)
        SetDisableVehiclePetrolTankFires(vehicle, true)
        SetDisableVehiclePetrolTankDamage(vehicle, true)
        FreezeEntityPosition(vehicle, true)
        SetVehicleOnGroundProperly(vehicle)

        local props = Utils.Table.Clone(propertyVeh.props)
        props.engineHealth = 1000.0
        props.bodyHealth = 1000.0

        GAME.SetEntityProperties(vehicle, props)

        local clamp = spawnVehicleWheelClamp(vehicle)
        if streamableVehicle:GetHandle() ~= vehicle then
            if clamp then
                GAME.DeleteEntity(clamp)
            end

            return
        end

        propertyVeh.wheelClamp = clamp
    end)

    streamableVehicle:on('streamedOut', function()
        if propertyVeh.wheelClamp then
            GAME.DeleteEntity(propertyVeh.wheelClamp)
            propertyVeh.wheelClamp = nil
        end
    end)

    propertyVeh.streamableVehicle = streamableVehicle
end

function m.InitGarageProperty(propertyId, property)
end

m:OnNet('unparkingVehicle', function(vehId, entityNetId)
    local propertyVeh = m.FindPropertyVehicleById(vehId)
    if not propertyVeh then
        if unparkingVehicle and unparkingVehicle.id == vehId then
            ClearPedTasks(CPlayer().Ped)
            unparkingVehicle = nil
        end

        return
    end

    if not entityNetId then
        if unparkingVehicle and unparkingVehicle.id == vehId then
            ClearPedTasks(CPlayer().Ped)
            unparkingVehicle = nil
        end

        local vehEntity = propertyVeh.streamableVehicle:GetHandle()
        if vehEntity > 0 then
            SetEntityCollision(vehEntity, true, true)
        end

        return
    end

    local vehEntity = propertyVeh.streamableVehicle:GetHandle()
    if vehEntity > 0 then
        SetEntityCollision(vehEntity, false, true)
    end

    propertyVeh.entityNetId = entityNetId

    local timeout = GetGameTimer() + 10000
    while not NetworkDoesNetworkIdExist(entityNetId) do
        if GetGameTimer() > timeout then
            break
        end

        vehEntity = propertyVeh.streamableVehicle:GetHandle()
        if vehEntity > 0 then
            SetEntityCollision(vehEntity, false, true)
        end

        Wait(0)
    end

    propertyVeh.streamableVehicle:Delete()
    if unparkingVehicle and unparkingVehicle.id == vehId then
        ClearPedTasks(CPlayer().Ped)
        unparkingVehicle = nil
    end
end)

m:OnNet('storeVehicle', function(propertyVeh)
    if not m.currentProperty then
        return
    end

    local propertyVehs = m.currentProperty.data.vehicles
    for i = 1, #propertyVehs do
        local _propertyVeh = propertyVehs[i]
        if _propertyVeh.id == propertyVeh.id then
            return
        end
    end

    m.LoadVehicle(propertyVeh)
    propertyVehs[#propertyVehs + 1] = propertyVeh
end)

m:OnNet('removeVehicle', function(vehId)
    if not m.currentProperty then
        return
    end

    local propertyVehs = m.currentProperty.data.vehicles

    for i = 1, #propertyVehs do
        local propertyVeh = propertyVehs[i]

        if propertyVeh.id == vehId then
            if propertyVeh.streamableVehicle then
                propertyVeh.streamableVehicle:Delete()
            end

            table.remove(propertyVehs, i)

            break
        end
    end
end)
