--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("laboratories-gta5")

local target <const> = Modules.Get("target")

local inventory <const> = Modules.Get("inventory")

local entityStreamer <const> = Modules.Get("entity-streamer")

local deliveryStates = {}
local deliveryContext = {
    pedTarget = nil,
    boxes = {},
    deliveryZone = nil
}

local DF_AdjustCruiseSpeedBasedOnRoadSpeed = 16384
local DRIVINGMODE_AVOIDCARS = 786469

m:OnNet("addDeliveryZone", function(coords)
    if deliveryContext.deliveryZone then
        deliveryContext.deliveryZone:Destroy()
        deliveryContext.deliveryZone = nil
    end

    local radius = 5.0
    local zone = target.Circle({ coords = coords - vec3(0.0, 0.0, 0.8), radius = radius / 2, z = { -4.0, 4.0 } }, {
        helpText = i18n("laboratories_start_delivery_help"),
        marker = {
            scale = vec3(radius, radius, 2.0),
            colour = { r = 255, g = 0, b = 0, a = 100 },
            minDistance = 50.0
        }
    })

    deliveryContext.deliveryZone = zone

    zone:OnControl('context_primary', 'released', function()
        m:EmitServer("startDelivery")
    end)
end)

local function removeDeliveryZone()
    if deliveryContext.deliveryZone then
        deliveryContext.deliveryZone:Destroy()
        deliveryContext.deliveryZone = nil
    end
end

m:OnNet("removeDeliveryZone", removeDeliveryZone)

m:OnNet("deliveryExpired", function()
    removeDeliveryZone()
    GAME.Notification(i18n("laboratories_delivery_expired"))
end)

local function despawnDeliveryBox(inventoryId)
    local boxData = deliveryContext.boxes[inventoryId]
    if not boxData then
        return
    end

    if boxData.inventoryId then
        inventory.CloseInventory(boxData.inventoryId)
    end

    if boxData.streamableObject then
        boxData.streamableObject:Delete()
    end

    if boxData.boxTarget then
        boxData.boxTarget:Destroy()
    end

    deliveryContext.boxes[inventoryId] = nil
end

local function spawnDeliveryBox(coords, heading, inventoryId, boxModel, boxOpenedOnce, crewId)
    despawnDeliveryBox(inventoryId)

    local boxData = {
        streamableObject = nil,
        boxTarget = nil,
        inventoryId = inventoryId,
        boxOpenedOnce = boxOpenedOnce or false
    }

    local streamableObject = entityStreamer.StreamableEntity(rageE.EntityType.Object, boxModel, coords)

    streamableObject:on('streamedIn', function(boxObject)
        SetEntityHeading(boxObject, heading)
        PlaceObjectOnGroundProperly(boxObject)
        FreezeEntityPosition(boxObject, true)
    end)

    boxData.boxTarget = target.Entity(streamableObject, { distance = 3.5, mode = 'prompt' })
    boxData.boxTarget:AddOption(i18n("laboratories_view_content"), "truck"):ShowWhen(function()
        return CPlayer.IsCharacterInSociety(crewId)
    end):on('select', function()
        local playerPed = PlayerPedId()
        local duration = boxData.boxOpenedOnce and 1000 or 10000

        m.utils.PlayPedAnim(playerPed, "missexile3", "ex03_dingy_search_case_base_michael", duration)

        local progressBar = SEED.Classes.ProgressBar(i18n("laboratories_opening_cargo"), duration, { cancelable = true })
        if not progressBar then
            ClearPedTasks(playerPed)
            return
        end

        progressBar:on("cancel", function()
            ClearPedTasks(playerPed)
        end)

        progressBar:on("done", function()
            ClearPedTasks(playerPed)

            m:EmitServer("openInventory")
            inventory.OpenInventory({
                target = {
                    id = inventoryId,
                    name = i18n("laboratories_delivery_cargo")
                },
                hooks = {
                    ["removeTargetItem"] = function(data, cb)
                        m:EmitServer("getInventoryItem", data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                        cb()
                    end,
                    ["closed"] = function()
                        m:EmitServer("closeInventory")
                    end
                }
            })
        end)
    end)

    boxData.streamableObject = streamableObject
    deliveryContext.boxes[inventoryId] = boxData
end

m:OnNet("spawnDeliveryBox", function(coords, heading, inventoryId, boxModel, boxOpenedOnce, crewId)
    spawnDeliveryBox(coords, heading, inventoryId, boxModel, boxOpenedOnce, crewId)
end)

m:OnNet("updateBoxOpenedState", function(inventoryId)
    local boxData = deliveryContext.boxes[inventoryId]
    if boxData then
        boxData.boxOpenedOnce = true
    end
end)

m:OnNet("removeDeliveryBox", function(inventoryId)
    despawnDeliveryBox(inventoryId)
end)

local function nextDeliveryState(ped, state, userData)
    m:EmitServer("nextDeliveryState", NetworkGetNetworkIdFromEntity(ped), state, userData)
end

AddStateBagChangeHandler("delivery", nil, function(bagName, _, value)
    if not value then
        return
    end

    Wait(0)

    local ped = GetEntityFromStateBagName(bagName)
    if ped == 0 then
        local timeout = GetGameTimer() + 2000
        while ped == 0 and GetGameTimer() < timeout do
            Wait(0)
            ped = GetEntityFromStateBagName(bagName)
        end

        if ped == 0 then
            return
        end
    end

    if value.state > 3 and deliveryContext.pedTarget then
        deliveryContext.pedTarget:Destroy()
        deliveryContext.pedTarget = nil
    end

    local stateFunction = deliveryStates[value.state]
    if stateFunction then
        stateFunction(PlayerId(), ped, value)
    end
end)

deliveryStates[0] = function(player, ped, value)
    while true do
        Wait(0)

        local pedDelivery = Entity(ped).state.delivery
        if not pedDelivery or pedDelivery.state ~= 0 then
            break
        end

        if m.utils.CanInteractWithEntity(player, ped) and NetworkDoesNetworkIdExist(value.vehicleNetId) then
            local vehicle = NetworkGetEntityFromNetworkId(value.vehicleNetId)
            local destination = value.deliveryPath.to
            SetPedIntoVehicle(ped, vehicle, -1)

            Wait(0)

            TaskVehicleDriveToCoord(ped, vehicle, destination.x, destination.y, destination.z, 10.0, 0, GetEntityModel(vehicle), DRIVINGMODE_AVOIDCARS | DF_AdjustCruiseSpeedBasedOnRoadSpeed, 1.0, 1)
            nextDeliveryState(ped, value.state)
            break
        end
    end
end

deliveryStates[2] = function(player, ped, value)
    while true do
        Wait(0)

        local pedDelivery = Entity(ped).state.delivery
        if not pedDelivery or pedDelivery.state ~= 2 then
            break
        end

        local vehicle = GetVehiclePedIsIn(ped, false)
        if m.utils.CanInteractWithEntity(player, ped) and DoesEntityExist(vehicle) then
            TaskLeaveVehicle(ped, vehicle, 0)
            nextDeliveryState(ped, value.state)
            break
        end
    end
end

deliveryStates[3] = function(player, ped, value)
    local pedState = Entity(ped).state.delivery
    if not pedState then
        return
    end

    if deliveryContext.pedTarget then
        deliveryContext.pedTarget:Destroy()
        deliveryContext.pedTarget = nil
    end

    if pedState.remainingAmount and pedState.remainingAmount > 0 then
        deliveryContext.pedTarget = target.Entity(ped, { mode = 'prompt' })
        deliveryContext.pedTarget:AddOption(i18n("laboratories_pay", Utils.Math.GroupDigits(pedState.remainingAmount)), 'dices')
            :SetDistance(2.5)
            :on('select', function()
                m:EmitServer("payDelivery")
            end)
    end
end

deliveryStates[4] = function(player, ped, value)
    local vehicle = GAME.GetEntityFromNetworkId(value.vehicle)
    if vehicle == 0 then
        return
    end

    local burritoHeading = GetEntityHeading(vehicle)
    local rearOffset = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -3.65, 0.0)

    if m.utils.CanInteractWithEntity(player, ped) then
        TaskGoStraightToCoord(ped, rearOffset.x, rearOffset.y, rearOffset.z, 1.0, -1, burritoHeading, 0.0)
    end

    local timeout = GetGameTimer() + 20000
    while DoesEntityExist(ped) and DoesEntityExist(vehicle) and #(GetEntityCoords(ped) - rearOffset) > 0.3 do
        local pedDelivery = Entity(ped).state.delivery
        if not pedDelivery or pedDelivery.state ~= 4 or GetGameTimer() >= timeout then
            return
        end

        Wait(100)
    end

    if not DoesEntityExist(ped) or not DoesEntityExist(vehicle) or Entity(ped).state.delivery?.state ~= 4 then
        return
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        m.utils.EnsurePedHeading(ped, burritoHeading)
    else
        m.utils.WaitPedHeading(ped, burritoHeading)
    end

    if m.utils.CanInteractWithEntity(player, vehicle) then
        SetVehicleDoorOpen(vehicle, 2, false, false)
        SetVehicleDoorOpen(vehicle, 3, false, false)
    end

    Wait(350)

    if Entity(ped).state.delivery?.state ~= 4 then
        return
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        m.utils.PlayPedAnim(ped, "missexile3", "ex03_dingy_search_case_base_michael", 2000)
    end

    Wait(2000)

    if Entity(ped).state.delivery?.state ~= 4 then
        return
    end

    local pedHeading = burritoHeading + 180.0

    if m.utils.CanInteractWithEntity(player, ped) then
        ClearPedTasks(ped)
        m.utils.EnsurePedHeading(ped, pedHeading)
    else
        m.utils.WaitPedHeading(ped, pedHeading)
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        m.utils.PlayPedAnim(ped, "anim@heists@money_grab@briefcase", "put_down_case", 2000)
    end

    Wait(1000)

    if Entity(ped).state.delivery?.state == 4 and m.utils.CanInteractWithEntity(player, ped) then
        nextDeliveryState(ped, value.state, { offset = GetOffsetFromEntityInWorldCoords(ped, 0.0, 3.0, -1.0) })
    end
end

deliveryStates[6] = function(player, ped, value)
    local vehicle = GAME.GetEntityFromNetworkId(value.vehicle)
    if vehicle == 0 then
        return
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        m.utils.EnsurePedHeading(ped, GetEntityHeading(vehicle))
        m.utils.PlayPedAnim(ped, "anim@heists@fleeca_bank@scope_out@return_case", "trevor_action", 1000)
    else
        m.utils.WaitPedHeading(ped, GetEntityHeading(vehicle))
    end

    Wait(1000)

    if m.utils.CanInteractWithEntity(player, vehicle) then
        SetVehicleDoorShut(vehicle, 2, false)
        SetVehicleDoorShut(vehicle, 3, false)
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        nextDeliveryState(ped, value.state)
    end
end

deliveryStates[7] = function(player, ped, value)
    local vehicle = GAME.GetEntityFromNetworkId(value.vehicle)
    if vehicle == 0 then
        return
    end

    if m.utils.CanInteractWithEntity(player, ped) then
        TaskVehicleDriveWander(ped, vehicle, 20.0, DRIVINGMODE_AVOIDCARS | DF_AdjustCruiseSpeedBasedOnRoadSpeed)
    end
end
