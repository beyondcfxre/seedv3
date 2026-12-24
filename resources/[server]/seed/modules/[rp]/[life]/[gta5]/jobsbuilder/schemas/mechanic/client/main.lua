--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')
local CFG = s:Get('cfg')

local vehicleMod = Modules.Get('vehicle')
local target = Modules.Get('target')
local worldEditorMod = Modules.Get('world-editor')
local eco = Modules.Get('economy')

local inventory = Modules.Get('inventory')

local TITLE_LABEL <const> = i18n('interact_menu_mechanic')
local CLEAN_LABEL <const> = i18n('mechanic_clean')

local function repairEngineLabel()
    return i18n('mechanic_repair_engine', eco.SLA(CFG.RepairEnginePrice, eco.AT.MIXED, 'cash', true))
end

local function repairAppearanceLabel()
    return i18n('mechanic_repair_appearance', eco.SLA(CFG.RepairAppearancePrice, eco.AT.MIXED, 'cash', true))
end

local function repairTiresLabel()
    return i18n('mechanic_repair_tires', eco.SLA(CFG.RepairTiresPrice, eco.AT.MIXED, 'cash', true))
end

local function serviceLabel()
    return i18n('mechanic_service', eco.SLA(CFG.ServicePrice, eco.AT.MIXED, 'cash', true))
end
local TOW_LABEL <const> = i18n('mechanic_tow')
local POUND_LABEL <const> = i18n('mechanic_pound')
local LOCK_PICKING_LABEL <const> = i18n('mechanic_lockpick')

local isDoingMechanicTask = false

local function waitMechanicProgress(label, duration)
    local progressBar = SEED.Classes.ProgressBar(label, duration)
    local interrupted = false

    local function onHandTaken()
        interrupted = true
    end

    SEED.On('inventory:handTaken', onHandTaken)

    local finishAt = GetGameTimer() + duration

    while not interrupted and GetGameTimer() < finishAt do
        Wait(100)
    end

    SEED.RemoveListener('inventory:handTaken', onHandTaken)

    if interrupted and progressBar then
        progressBar:Cancel()
    end

    return not interrupted
end

local function cleanVehicle(vehicle)
    if isDoingMechanicTask then
        return
    end

    isDoingMechanicTask = true

    if not vehicleMod.PlayVehicleCleaningAnimation(vehicle, CFG.CleaningDuration) then
        isDoingMechanicTask = false
        return
    end

    m:EmitServer('mechanic:cleanVehicle', NetworkGetNetworkIdFromEntity(vehicle))
    GAME.Notification(i18n('veh_cleaned'))
    isDoingMechanicTask = false
end

local function repairEngine(vehicle)
    if isDoingMechanicTask then
        return
    end

    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_repair_burned_veh'))
        return
    end

    local engineHealth = GetVehicleEngineHealth(vehicle)
    if engineHealth == 1000.0 then
        GAME.Notification(i18n('veh_engine_perfect'))
        return
    end

    m.PickJob(function(job)
        if not job then
            return
        end

        m:TriggerServerCallback('mechanic:startEngineRepair', function(error)
            if error then
                if type(error) == 'string' then
                    GAME.Notification(i18n(error))
                end

                return
            end

            isDoingMechanicTask = true

            local playerPed = CPlayer().Ped
            local playerCoords = CPlayer().Coords

            local boneIndex = GetEntityBoneIndexByName(vehicle, 'engine')

            local animPlayerPedCoords = nil
            local animPlayerPedHeading = nil

            if boneIndex == -1 then
                local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))

                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, maxDim.y + 0.3, 0.0)

                animPlayerPedCoords = vec3(vehicleOffsetCoords.xy, playerCoords.z)
                animPlayerPedHeading = (GetEntityHeading(vehicle) + 180.0) % 360
            else
                local vehicleCoords = GetEntityCoords(vehicle)
                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -1.0, 0.0)
                local boneCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)

                animPlayerPedCoords = vec3((boneCoords + (vehicleCoords - vehicleOffsetCoords)).xy, playerCoords.z)
                animPlayerPedHeading = (GetEntityHeading(vehicle) + 180.0) % 360
            end

            if #(animPlayerPedCoords - playerCoords) > CFG.RepairMinDistance then
                GAME.Notification(i18n('too_far_to_repair_engine'))
                isDoingMechanicTask = false
                return
            end

            local dict <const> = 'mini@repair'
            local freeAnimDict = GAME.RequestAnimDict(dict)

            GAME.StartPedSequenceTask(playerPed, function(sequenceId)
                TaskGoStraightToCoord(sequenceId, animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 1.0, 3000, animPlayerPedHeading, 0.0)
                TaskPlayAnimAdvanced(sequenceId, dict, 'fixing_a_ped', animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading, 1000.0, -1.5, -1, 1, 0.0, 2, 0)
            end, 1)

            freeAnimDict()

            local completed = waitMechanicProgress(i18n('repairing_engine'), CFG.RepairEngineDuration)

            ClearPedTasks(CPlayer().Ped)

            if not completed or IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
                isDoingMechanicTask = false
                return
            end

            GAME.Notification(i18n('repaired_veh_engine', eco.SLA(CFG.RepairEnginePrice, eco.AT.MIXED, 'cash', true)))
            m:EmitServer('mechanic:endEngineRepair', NetworkGetNetworkIdFromEntity(vehicle))
            isDoingMechanicTask = false
        end, NetworkGetNetworkIdFromEntity(vehicle), job.id)
    end, s)
end

local function repairAppearance(vehicle)
    if isDoingMechanicTask then
        return
    end

    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_repair_burned_veh'))
        return
    end

    m.PickJob(function(job)
        if not job then
            return
        end

        m:TriggerServerCallback('mechanic:startAppearanceRepair', function(error)
            if error then
                if type(error) == 'string' then
                    GAME.Notification(i18n(error))
                end

                return
            end

            isDoingMechanicTask = true

            local playerPed = CPlayer().Ped
            local playerCoords = CPlayer().Coords

            local doorBones = { 'door_dside_r', 'door_pside_r', 'door_dside_f', 'door_pside_f' }
            local closestDoorBoneIndex = -1
            local minDistanceToDoor = 0.0
            local isLeftSide = false

            for i = 1, #doorBones do
                local door = doorBones[i]
                local boneIndex = GetEntityBoneIndexByName(vehicle, door)
                if boneIndex ~= -1 then
                    local boneCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)
                    local boneDistance = #(boneCoords - playerCoords)
                    if boneDistance < minDistanceToDoor or closestDoorBoneIndex == -1 then
                        minDistanceToDoor = boneDistance
                        isLeftSide = (door == 'door_dside_f' or door == 'door_dside_r')
                        closestDoorBoneIndex = boneIndex
                    end
                end
            end

            local animPlayerPedCoords = nil
            local animPlayerPedHeading = nil

            local vehicleCoords = GetEntityCoords(vehicle)

            if closestDoorBoneIndex == -1 then
                local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))

                local leftCoords = GetOffsetFromEntityInWorldCoords(vehicle, -(maxDim.x + 0.3), 0.0, 0.0)
                local rightCoords = GetOffsetFromEntityInWorldCoords(vehicle, maxDim.x + 0.3, 0.0, 0.0)

                local leftDistance = #(leftCoords - playerCoords)
                local rightDistance = #(rightCoords - playerCoords)
                isLeftSide = leftDistance < rightDistance

                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, isLeftSide and -(maxDim.x + 0.3) or (maxDim.x + 0.3), 0.0, 0.0)

                animPlayerPedCoords = vec3(vehicleOffsetCoords.xy, playerCoords.z)
                animPlayerPedHeading = (GetEntityHeading(vehicle) + (isLeftSide and -100 or 100)) % 360
            else
                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, isLeftSide and 0.7 or -0.7, 0.7, 0.0)
                local boneCoords = GetWorldPositionOfEntityBone(vehicle, closestDoorBoneIndex)
                local boneRotation = GetEntityBoneRotation(vehicle, closestDoorBoneIndex)

                animPlayerPedCoords = vec3((boneCoords + (vehicleCoords - vehicleOffsetCoords)).xy, playerCoords.z)
                animPlayerPedHeading = (boneRotation.z + (isLeftSide and -100 or 100)) % 360
            end

            if #(animPlayerPedCoords - playerCoords) > CFG.RepairMinDistance then
                GAME.Notification(i18n('too_far_to_repair_veh_appearance'))
                isDoingMechanicTask = false
                return
            end

            local dict <const> = 'amb@prop_human_bum_bin@base'
            local freeAnimDict = GAME.RequestAnimDict(dict)

            GAME.StartPedSequenceTask(playerPed, function(sequenceId)
                TaskGoStraightToCoord(sequenceId, animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 1.0, 3000, animPlayerPedHeading, 0.0)
                TaskPlayAnim(sequenceId, dict, 'base', 8.0, -8.0, -1, 1)
            end, 1)

            freeAnimDict()

            local completed = waitMechanicProgress(i18n('repairing_veh_appearance'), CFG.RepairAppearanceDuration)

            ClearPedTasks(CPlayer().Ped)

            if not completed or IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
                isDoingMechanicTask = false
                return
            end

            GAME.Notification(i18n('repaired_veh_appearance', eco.SLA(CFG.RepairAppearancePrice, eco.AT.MIXED, 'cash', true)))
            m:EmitServer('mechanic:endAppearanceRepair', NetworkGetNetworkIdFromEntity(vehicle))
            isDoingMechanicTask = false
        end, NetworkGetNetworkIdFromEntity(vehicle), job.id)
    end, s)
end

local function repairTires(vehicle)
    if isDoingMechanicTask then
        return
    end

    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_repair_burned_veh'))
        return
    end

    m.PickJob(function(job)
        if not job then
            return
        end

        m:TriggerServerCallback('mechanic:startTiresRepair', function(error)
            if error then
                if type(error) == 'string' then
                    GAME.Notification(i18n(error))
                end
                return
            end

            isDoingMechanicTask = true

            local playerCoords = CPlayer().Coords
            local wheelBones = { 'wheel_lf', 'wheel_lr', 'wheel_rf', 'wheel_rr' }
            local closestWheelBoneIndex = -1
            local minDistanceToWheel = 0.0
            local isLeftSide = false

            for i = 1, #wheelBones do
                local wheel = wheelBones[i]
                local boneIndex = GetEntityBoneIndexByName(vehicle, wheel)
                if boneIndex ~= -1 then
                    local boneCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)
                    local boneDistance = #(boneCoords - playerCoords)
                    if boneDistance < minDistanceToWheel or closestWheelBoneIndex == -1 then
                        minDistanceToWheel = boneDistance
                        isLeftSide = (wheel == 'wheel_lf' or wheel == 'wheel_lr')
                        closestWheelBoneIndex = boneIndex
                    end
                end
            end

            local animPlayerPedCoords = nil
            local animPlayerPedHeading = nil

            local vehicleCoords = GetEntityCoords(vehicle)

            if closestWheelBoneIndex == -1 then
                local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))

                local leftCoords = GetOffsetFromEntityInWorldCoords(vehicle, -(maxDim.x + 0.3), 0.0, 0.0)
                local rightCoords = GetOffsetFromEntityInWorldCoords(vehicle, maxDim.x + 0.3, 0.0, 0.0)

                local leftDistance = #(leftCoords - playerCoords)
                local rightDistance = #(rightCoords - playerCoords)
                isLeftSide = leftDistance < rightDistance

                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, isLeftSide and -(maxDim.x + 0.3) or (maxDim.x + 0.3), 0.0, 0.0)

                animPlayerPedCoords = vec3(vehicleOffsetCoords.xy, playerCoords.z)
                animPlayerPedHeading = (GetEntityHeading(vehicle) + (isLeftSide and -90 or 90)) % 360
            else
                local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, isLeftSide and 0.7 or -0.7, 0.0, 0.0)
                local boneCoords = GetWorldPositionOfEntityBone(vehicle, closestWheelBoneIndex)
                local boneRotation = GetEntityBoneRotation(vehicle, closestWheelBoneIndex)

                animPlayerPedCoords = vec3((boneCoords + (vehicleCoords - vehicleOffsetCoords)).xy, playerCoords.z)
                animPlayerPedHeading = (boneRotation.z + (isLeftSide and -90 or 90)) % 360
            end

            if #(animPlayerPedCoords - playerCoords) > CFG.RepairMinDistance then
                GAME.Notification(i18n('too_far_from_tire_to_repair'))
                isDoingMechanicTask = false
                return
            end

            local playerPed = CPlayer().Ped
            local dict <const> = 'amb@prop_human_bum_bin@base'
            local freeAnimDict = GAME.RequestAnimDict(dict)

            GAME.StartPedSequenceTask(playerPed, function(sequenceId)
                TaskGoStraightToCoord(sequenceId, animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 1.0, 3000, animPlayerPedHeading, 0.0)
                TaskPlayAnim(sequenceId, dict, 'base', 8.0, -8.0, -1, 1)
            end, 1)

            freeAnimDict()

            local completed = waitMechanicProgress(i18n('repairing_tires'), CFG.RepairTiresDuration)

            ClearPedTasks(CPlayer().Ped)

            if not completed or IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
                isDoingMechanicTask = false
                return
            end

            GAME.Notification(i18n('repaired_veh_tires', eco.SLA(CFG.RepairTiresPrice, eco.AT.MIXED, 'cash', true)))
            m:EmitServer('mechanic:endTiresRepair', NetworkGetNetworkIdFromEntity(vehicle))
            isDoingMechanicTask = false
        end, NetworkGetNetworkIdFromEntity(vehicle), job.id)
    end, s)
end

local SERVICE_STOP_COUNT <const> = 4
local SERVICE_KNEEL_DICT <const> = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@'
local SERVICE_ANIM_DICTS <const> = { 'mini@repair', SERVICE_KNEEL_DICT, 'amb@prop_human_bum_bin@base' }

local function getServiceTour(vehicle, z)
    local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))
    local heading = GetEntityHeading(vehicle)

    local tour = {
        { x = 0.0, y = maxDim.y + 0.4, heading = heading + 180.0, dict = 'mini@repair', anim = 'fixing_a_ped', label = 'servicing_veh_engine' },
        { x = maxDim.x + 0.4, y = maxDim.y + 0.4 },
        { x = maxDim.x + 0.4, y = maxDim.y * 0.6, heading = heading + 90.0, dict = SERVICE_KNEEL_DICT, anim = 'machinic_loop_mechandplayer', label = 'servicing_veh_tires' },
        { x = maxDim.x + 0.4, y = minDim.y - 0.4 },
        { x = 0.0, y = minDim.y - 0.4, heading = heading, dict = 'amb@prop_human_bum_bin@base', anim = 'base', label = 'servicing_veh_exhaust' },
        { x = minDim.x - 0.4, y = minDim.y - 0.4 },
        { x = minDim.x - 0.4, y = minDim.y * 0.6, heading = heading - 90.0, dict = SERVICE_KNEEL_DICT, anim = 'machinic_loop_mechandplayer', label = 'servicing_veh_brakes' },
        { x = minDim.x - 0.4, y = maxDim.y + 0.4 },
    }

    for i = 1, #tour do
        local point = tour[i]
        point.coords = vec3(GetOffsetFromEntityInWorldCoords(vehicle, point.x, point.y, 0.0).xy, z)

        if point.heading then
            point.heading = point.heading % 360
        end
    end

    return tour
end

local function serviceVehicle(vehicle)
    if isDoingMechanicTask then
        return
    end

    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_repair_burned_veh'))
        return
    end

    m.PickJob(function(job)
        if not job then
            return
        end

        m:TriggerServerCallback('mechanic:startService', function(error)
            if error then
                if type(error) == 'string' then
                    GAME.Notification(i18n(error))
                end

                return
            end

            isDoingMechanicTask = true

            local playerCoords = CPlayer().Coords
            local tour = getServiceTour(vehicle, playerCoords.z)

            local firstStop = 1
            local minDistance = nil

            for i = 1, #tour do
                local distance = #(tour[i].coords - playerCoords)
                if tour[i].anim and (not minDistance or distance < minDistance) then
                    minDistance = distance
                    firstStop = i
                end
            end

            local freeAnimDicts = {}
            for i = 1, #SERVICE_ANIM_DICTS do
                freeAnimDicts[i] = GAME.RequestAnimDict(SERVICE_ANIM_DICTS[i])
            end

            local stopDuration = math.floor(CFG.ServiceDuration / SERVICE_STOP_COUNT)
            local completed = true

            for k = 0, #tour - 2, 2 do
                local corner = k > 0 and tour[(firstStop - 2 + k) % #tour + 1] or nil
                local stop = tour[(firstStop - 1 + k) % #tour + 1]
                local coords = stop.coords

                GAME.StartPedSequenceTask(CPlayer().Ped, function(sequenceId)
                    if corner then
                        TaskGoStraightToCoord(sequenceId, corner.coords.x, corner.coords.y, corner.coords.z, 1.0, 5000, 40000.0, 0.0)
                    end

                    TaskGoStraightToCoord(sequenceId, coords.x, coords.y, coords.z, 1.0, 5000, stop.heading, 0.2)
                    TaskPlayAnim(sequenceId, stop.dict, stop.anim, 4.0, -4.0, -1, 1, 0.0, false, false, false)
                end, corner and 2 or 1)

                completed = waitMechanicProgress(i18n(stop.label), stopDuration)

                if not completed then
                    break
                end
            end

            ClearPedTasks(CPlayer().Ped)

            for i = 1, #freeAnimDicts do
                freeAnimDicts[i]()
            end

            if not completed or IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
                isDoingMechanicTask = false
                return
            end

            GAME.Notification(i18n('serviced_veh', eco.SLA(CFG.ServicePrice, eco.AT.MIXED, 'cash', true)))
            m:EmitServer('mechanic:endService', NetworkGetNetworkIdFromEntity(vehicle))
            isDoingMechanicTask = false
        end, NetworkGetNetworkIdFromEntity(vehicle), job.id)
    end, s)
end

local function getNearestFlatbedFromVehicle(targetVehicle)
    local vehicleCoords = GetEntityCoords(targetVehicle)
    local vehicles = GAME.GetVehicles()

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        if vehicle == targetVehicle then
            goto continue
        end

        local model = GetEntityModel(vehicle)
        local flatbedCfg = s.GetFlatbedConfig(model)
        if not flatbedCfg then
            goto continue
        end

        local isCloseEnough = #(GetEntityCoords(vehicle) - vehicleCoords) <= flatbedCfg.allowedDistance
        if isCloseEnough then
            return vehicle
        end
        
        ::continue::
    end

    return -1
end

local function towVehicle(vehicle)
    local nearestFlatbed = getNearestFlatbedFromVehicle(vehicle)
    if nearestFlatbed == -1 or Entity(nearestFlatbed).state.attachedVehicleNet then
        GAME.Notification(i18n('no_close_flatbed'))
        return
    end

    m:EmitServer('mechanic:towVehicle', NetworkGetNetworkIdFromEntity(vehicle), NetworkGetNetworkIdFromEntity(nearestFlatbed))
end

local function poundVehicle(vehicle)
    m:TriggerServerCallback('mechanic:impoundVehicle', function(err)
        if err then
            local errorLabel = s.Errors[err]

            if errorLabel then
                GAME.Notification(i18nU(errorLabel))
            end

            return
        end

        TaskStartScenarioInPlace(CPlayer().Ped, 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', -1, true)
        Wait(4000)

        ClearPedTasks(CPlayer().Ped)

        GAME.Notification(i18nU('impound_successful'))
    end, NetworkGetNetworkIdFromEntity(vehicle))
end

local function removeTowedVehicle(flatbedEntity)
    if not Entity(flatbedEntity).state.attachedVehicleNet then
        GAME.Notification(i18n('no_veh_on_this_flatbed'))
        return
    end

    m:EmitServer('mechanic:removeVehicleFromFlatbed', NetworkGetNetworkIdFromEntity(flatbedEntity))
end

local vehicleTarget = nil

local function releaseVehicleTargets()
    if not vehicleTarget then
        return
    end

    vehicleTarget:Destroy()
    vehicleTarget = nil
end

m:Thread(function()
    local function isNotFlatbed(ctx)
        return CPlayer().OnFoot and not s.GetFlatbedConfig(GetEntityModel(ctx.entity))
    end

    local function addAction(menu, label, icon, action)
        local option = menu:AddOption(label, icon)

        option:on('select', function(ctx)
            action(ctx.entity)
        end)

        return option
    end

    while true do
        Wait(1000)

        if s:IsActive() then
            if not vehicleTarget then
                vehicleTarget = target.Vehicle({ distance = 2.5 })

                local menu = vehicleTarget:AddOption(TITLE_LABEL, 'wrench')

                menu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                addAction(menu, CLEAN_LABEL, 'brush-cleaning', cleanVehicle)

                if not CHECK_SERVER_ID("hurricane") then
                    addAction(menu, repairEngineLabel(), 'cog', repairEngine)
                    addAction(menu, repairAppearanceLabel(), 'car', repairAppearance)
                    addAction(menu, repairTiresLabel(), 'life-buoy', repairTires)
                    addAction(menu, serviceLabel(), 'droplet', serviceVehicle)
                end

                addAction(menu, TOW_LABEL, 'truck', towVehicle):ShowWhen(isNotFlatbed)
                addAction(menu, POUND_LABEL, 'truck', poundVehicle)
            end
        else
            releaseVehicleTargets()
        end
    end
end)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'RepairEnginePrice', 'RepairAppearancePrice', 'RepairTiresPrice', 'ServicePrice') then
        releaseVehicleTargets()
    end
end)

local REPAIR_KIT_DISTANCE <const> = 2.5

local function repairWithKit(vehicle)
    if IsEntityOnFire(vehicle) or IsEntityDead(vehicle) then
        GAME.Notification(i18n('cannot_repair_burned_veh'))
        return false
    end

    local consumed = promise.new()

    m:EmitServerCb('mechanic:consumeRepairKit', function(ok)
        consumed:resolve(ok)
    end)

    if not Citizen.Await(consumed) then
        return false
    end

    local ped = CPlayer().Ped
    FreezeEntityPosition(ped, true)
    TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', -1, true)

    local completed = waitMechanicProgress(i18n('repairing_veh'), CFG.RepairDuration)

    ped = CPlayer().Ped
    ClearPedTasks(ped)
    FreezeEntityPosition(ped, false)

    if completed and not IsEntityOnFire(vehicle) and not IsEntityDead(vehicle) then
        m:EmitServer('mechanic:usedRepairKit', NetworkGetNetworkIdFromEntity(vehicle))
        GAME.Notification(i18n('repaired_veh'))
    end

    return true
end

m:OnStart(function()
    inventory.RegisterHandContext('repairkit', function()
        return {
            label = i18n('repair'),
            targets = 'vehicle',
            distance = REPAIR_KIT_DISTANCE,
            canTarget = function(vehicle)
                return NetworkGetEntityIsNetworked(vehicle)
            end,
            onInteract = repairWithKit
        }
    end)
end)

local flatbedTarget = nil

local function refreshFlatbedTargets()
    if flatbedTarget then
        flatbedTarget:Destroy()
        flatbedTarget = nil
    end

    local flatbedModels = s.GetFlatbedModels()

    if #flatbedModels == 0 then
        return
    end

    flatbedTarget = target.Model(flatbedModels, { distance = 2.0 })

    local removeTowed = flatbedTarget:AddOption(i18n('removed_towed_veh'), 'truck')

    removeTowed:on('select', function(ctx)
        removeTowedVehicle(ctx.entity)
    end)
end

m:OnStart(refreshFlatbedTargets)

s:on('settingsInit', refreshFlatbedTargets)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'FlatbedModels') then
        refreshFlatbedTargets()
    end
end)

local towedVehicles = {}

local function applyTow(netId, towedBy)
    if not NetworkDoesNetworkIdExist(netId) then
        return
    end

    local vehicle = NetworkGetEntityFromNetworkId(netId)

    if vehicle == 0 or not DoesEntityExist(vehicle) or not NetworkHasControlOfEntity(vehicle) then
        return
    end

    if towedBy then
        if not NetworkDoesNetworkIdExist(towedBy.flatbed) then
            return
        end

        local flatbed = NetworkGetEntityFromNetworkId(towedBy.flatbed)

        if flatbed ~= 0 and DoesEntityExist(flatbed) and not IsEntityAttachedToEntity(vehicle, flatbed) then
            AttachEntityToEntity(vehicle, flatbed, towedBy.bone or 0, towedBy.x + 0.0, towedBy.y + 0.0, towedBy.z + 0.0,
                0.0, 0.0, 0.0, false, false, true, false, 20, true)
        end
    elseif IsEntityAttached(vehicle) then
        local carrier = GetEntityAttachedTo(vehicle)

        DetachEntity(vehicle, true, true)

        if carrier ~= 0 and DoesEntityExist(carrier) then
            local behind = GetOffsetFromEntityInWorldCoords(carrier, 0.0, -9.0, 0.0)
            SetEntityCoords(vehicle, behind.x, behind.y, behind.z, false, false, false, false)
            SetEntityHeading(vehicle, GetEntityHeading(carrier))
            SetVehicleOnGroundProperly(vehicle)
        end
    end
end

AddStateBagChangeHandler('towedBy', nil, function(bagName, _, value)
    local entity = GetEntityFromStateBagName(bagName)

    if entity == 0 then
        return
    end

    local netId = NetworkGetNetworkIdFromEntity(entity)

    towedVehicles[netId] = value or false

    SetTimeout(0, function()
        applyTow(netId, value or nil)
    end)
end)

m:Thread(function()
    while true do
        Wait(2000)

        for netId, towedBy in pairs(towedVehicles) do
            applyTow(netId, towedBy or nil)

            if not towedBy then
                local vehicle = NetworkDoesNetworkIdExist(netId) and NetworkGetEntityFromNetworkId(netId) or 0

                if vehicle == 0 or not IsEntityAttached(vehicle) then
                    towedVehicles[netId] = nil
                end
            end
        end
    end
end)