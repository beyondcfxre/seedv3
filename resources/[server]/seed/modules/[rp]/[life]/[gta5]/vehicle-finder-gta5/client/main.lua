--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('vehicle-finder-gta5')

local CFG <const> = m:CFG()

local garagesMod <const> = Modules.Get('garages-gta5')

local vehicleMod <const> = Modules.Get('vehicle')

local phone <const> = Modules.Get('phone-gta5')

local IDENTIFIER <const> = 'vehicle-finder-gta5'
local iconUrl <const> = 'data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAxMjggMTI4Ij48ZGVmcz48bGluZWFyR3JhZGllbnQgaWQ9ImciIHgxPSIwIiB5MT0iMCIgeDI9IjAiIHkyPSIxIj48c3RvcCBvZmZzZXQ9IjAiIHN0b3AtY29sb3I9IiM1YWM4ZmEiLz48c3RvcCBvZmZzZXQ9IjEiIHN0b3AtY29sb3I9IiMwMDdhZmYiLz48L2xpbmVhckdyYWRpZW50PjwvZGVmcz48cmVjdCB3aWR0aD0iMTI4IiBoZWlnaHQ9IjEyOCIgZmlsbD0idXJsKCNnKSIvPjxnIHRyYW5zZm9ybT0idHJhbnNsYXRlKDAgLTMpIj48cGF0aCBmaWxsPSIjZmZmIiBkPSJNNDMgMzhoNDJhOCA4IDAgMCAxIDcuNiA1LjVMOTggNjBoNGE0IDQgMCAwIDEgMCA4aC0xLjVhOCA4IDAgMCAxIDIuNSA1LjhWOTJhNCA0IDAgMCAxLTQgNGgtOGE0IDQgMCAwIDEtNC00di00SDQxdjRhNCA0IDAgMCAxLTQgNGgtOGE0IDQgMCAwIDEtNC00VjczLjhhOCA4IDAgMCAxIDIuNS01LjhIMjZhNCA0IDAgMCAxIDAtOGg0bDUuNC0xNi41QTggOCAwIDAgMSA0MyAzOFoiLz48cGF0aCBmaWxsPSIjMWY4ZmZmIiBkPSJNNDQuNSA0NmgzOWEzIDMgMCAwIDEgMi44IDJMOTAgNjBIMzhsMy43LTEyYTMgMyAwIDAgMSAyLjgtMloiLz48Y2lyY2xlIGN4PSI0MSIgY3k9Ijc0IiByPSI1IiBmaWxsPSIjMWY4ZmZmIi8+PGNpcmNsZSBjeD0iODciIGN5PSI3NCIgcj0iNSIgZmlsbD0iIzFmOGZmZiIvPjxyZWN0IHg9IjU0IiB5PSI3MiIgd2lkdGg9IjIwIiBoZWlnaHQ9IjQiIHJ4PSIyIiBmaWxsPSIjMWY4ZmZmIi8+PC9nPjwvc3ZnPgo='

local function initApp()
    phone.AddCustomApp({
        identifier = IDENTIFIER,
        name = i18nU("vehicles"),
        description = i18n("vehicle_finder_app_description"),
        defaultApp = true,
        keepOpen = true,
        icon = iconUrl,
        onUse = function()
            phone.SendCustomAppMessage(IDENTIFIER, { type = 'refresh' })
        end,
    })
end

if phone then
    m:Thread(initApp)
end

local LOCATION_KEYS <const> = {
    [m.VEHICLE_STATES.OUT] = "vehicle_finder_location_out",
    [m.VEHICLE_STATES.IMPOUND] = "impound",
    [m.VEHICLE_STATES.PARKING] = "vehicle_finder_location_parking",
}

local function getLocationLabel(state, garageName)
    if state == m.VEHICLE_STATES.GARAGE then
        return i18n("vehicle_finder_location_garage", garageName or i18n("property"))
    end

    return i18n(LOCATION_KEYS[state] or "vehicle_finder_location_unknown")
end

function m.FetchVehicles(_, cb)
    m:EmitServerCb('getVehicles', function(res)
        local vehicles = res.vehicles or {}

        for i = 1, #vehicles do
            local vehicle = vehicles[i]
            local model = GetHashKey(vehicle.model)

            vehicle.displayName = vehicle.name or SEED.GetDisplayNameFromVehicleModel(model, true) or i18n("vehicle_finder_unknown_vehicle")
            vehicle.locationLabel = getLocationLabel(vehicle.state, vehicle.locationLabel)
            vehicle.category = garagesMod.GetVehicleModelTypeLabel(model)

            if garagesMod.GetVehicleModelGarageType(model) ~= garagesMod.GARAGES_TYPES.CAR then
                vehicle.canDeliver = false
            end
        end

        cb(res)
    end)
end

RegisterNuiCallback('vehicle-finder-gta5:fetchVehicles', m.FetchVehicles)

local function notify(title)
    if phone then
        phone.SendNotification({ app = IDENTIFIER, title = title })
    end
end

local locateBlip = nil
local LOCATE_BLIP_RANGE <const> = 50.0
local LOCATE_BLIP_SPRITE <const> = 326

local function removeLocateBlip()
    if locateBlip then
        locateBlip:Destroy()
        locateBlip = nil
    end
end

local function markOnMap(vehicleId, coords)
    removeLocateBlip()

    local ownedVehicle = CPlayer.GetCharacterOwnedVehicle(vehicleId)
    local vehicleName = ownedVehicle and (ownedVehicle.name or SEED.GetDisplayNameFromVehicleModel(GetHashKey(ownedVehicle.model), true)) or i18n("vehicle")
    local target = vector3(coords.x, coords.y, coords.z or 0.0)

    locateBlip = GAME.RegisterBlip(target)
    locateBlip:SetName(vehicleName)
    locateBlip:SetSprite(LOCATE_BLIP_SPRITE)
    locateBlip:SetColour(5)
    locateBlip:SetAsShortRange(false)
    locateBlip:Init()

    local blip = locateBlip

    m:Thread(function()
        while locateBlip == blip and #(CPlayer().Coords - target) > LOCATE_BLIP_RANGE do
            Wait(2000)
        end

        if locateBlip == blip then
            removeLocateBlip()
        end
    end)
end

RegisterNuiCallback('vehicle-finder-gta5:locate', function(data, cb)
    m:EmitServerCb('locate', function(res)
        if res.coords then
            res.label = getLocationLabel(res.state, res.label)
        elseif res.notice then
            res.notice = i18n("vehicle_finder_parked_notice")
        end

        cb(res)

        if res.coords then
            SetNewWaypoint(res.coords.x, res.coords.y)
            notify(i18n("vehicle_finder_gps_set", res.label))

            if res.state ~= m.VEHICLE_STATES.OUT then
                markOnMap(data.id, res.coords)
            end
        elseif res.notice then
            notify(res.notice)
        end
    end, data.id)
end)

local function sendAppMessage(messageType, eta)
    if phone then
        phone.SendCustomAppMessage(IDENTIFIER, { type = messageType, eta = eta })
    end
end

local STOP_RANGE <const> = 10.0
local PARK_RANGE <const> = 30.0
local ROAD_DETOUR_RATIO <const> = 1.6
local NO_ROUTE_DISTANCE <const> = 100000.0
local MIN_ETA_SPEED <const> = 5.0
local DRIVING_STYLE <const> = rageE.DF.StopForCars | rageE.DF.StopForPeds | rageE.DF.SteerAroundStationaryCars
    | rageE.DF.SteerAroundObjects | rageE.DF.UseWanderFallbackInsteadOfStraightLine
    | rageE.DF.AvoidRestrictedAreas | rageE.DF.UseSwitchedOffNodes | rageE.DF.ChangeLanesAroundObstructions
    | rageE.DF.ForceJoinInRoadDirection

local function startDelivery(driver, vehicle, destination)
    SetBlockingOfNonTemporaryEvents(driver, true)
    SetEntityInvincible(driver, true)
    SetPedCanBeDraggedOut(driver, false)
    SetPedCanBeKnockedOffVehicle(driver, rageE.KnockOffVehicle.NEVER)

    SetDriverAbility(driver, 1.0)
    SetDriverAggressiveness(driver, 0.0)

    TaskVehicleDriveToCoordLongrange(driver, vehicle, destination.x, destination.y, destination.z, CFG.DeliveryDriveSpeed, DRIVING_STYLE, STOP_RANGE)
end

local function leaveVehicle(driver, vehicle)
    local sequence = OpenSequenceTask()
    TaskLeaveVehicle(0, vehicle, 0)
    TaskWanderStandard(0, 10.0, 10)
    CloseSequenceTask(sequence)

    TaskPerformSequence(driver, sequence)
    ClearSequenceTask(sequence)
    SetVehicleEngineOn(vehicle, false, true, true)
end

local function ownsDriverAndVehicle(driver, vehicle)
    return NetworkHasControlOfEntity(driver) and NetworkHasControlOfEntity(vehicle)
end

local function keepDriverOnTask(driver, vehicle, destination, tasked)
    if NetworkHasControlOfEntity(driver) and not IsPedInVehicle(driver, vehicle, false) then
        SetPedIntoVehicle(driver, vehicle, -1)
    end

    if not ownsDriverAndVehicle(driver, vehicle) then
        return false
    end

    local isTaskLost = GetScriptTaskStatus(driver, `SCRIPT_TASK_VEHICLE_DRIVE_TO_COORD_LONGRANGE`) == rageE.ScriptTaskStatus.FINISHED_TASK
        and #(GetEntityCoords(vehicle) - destination) > PARK_RANGE

    if tasked and not isTaskLost then
        return true
    end

    startDelivery(driver, vehicle, destination)

    return true
end

local function getRoadDistance(from, to)
    local distance = CalculateTravelDistanceBetweenPoints(from.x, from.y, from.z, to.x, to.y, to.z)

    if distance >= NO_ROUTE_DISTANCE then
        return #(from - to) * ROAD_DETOUR_RATIO
    end

    return distance
end

local function followDelivery(bagName, delivery)
    local destination = vector3(delivery.destination.x, delivery.destination.y, delivery.destination.z)
    local tasked = false

    while true do
        local driver = GetEntityFromStateBagName(bagName)
        local current = driver ~= 0 and Entity(driver).state.vehicleFinderDelivery

        if not current or not current.destination or not NetworkDoesNetworkIdExist(delivery.vehicleNetId) then
            break
        end

        tasked = keepDriverOnTask(driver, NetToVeh(delivery.vehicleNetId), destination, tasked)

        Wait(500)
    end
end

local function endDelivery(bagName, vehicleNetId)
    while NetworkDoesNetworkIdExist(vehicleNetId) do
        local driver = GetEntityFromStateBagName(bagName)
        local vehicle = NetToVeh(vehicleNetId)

        if driver == 0 or not IsPedInVehicle(driver, vehicle, false) then
            break
        end

        if ownsDriverAndVehicle(driver, vehicle) then
            leaveVehicle(driver, vehicle)
            break
        end

        Wait(250)
    end
end

AddStateBagChangeHandler('vehicleFinderDelivery', nil, function(bagName, _, value)
    if not value then
        return
    end

    local driver = GetEntityFromStateBagName(bagName)
    local timeout = GetGameTimer() + 5000

    while (driver == 0 or not NetworkDoesNetworkIdExist(value.vehicleNetId)) and GetGameTimer() < timeout do
        Wait(0)
        driver = GetEntityFromStateBagName(bagName)
    end

    if driver == 0 or not NetworkDoesNetworkIdExist(value.vehicleNetId) then
        return
    end

    m:Thread(function()
        if value.destination then
            followDelivery(bagName, value)
        else
            endDelivery(bagName, value.vehicleNetId)
        end
    end)
end)

local DELIVERY_BLIP_SPRITE <const> = 225

local deliveryNetId = nil
local deliveryBlip = nil

local function removeDeliveryBlip()
    if deliveryBlip then
        deliveryBlip:Destroy()
        deliveryBlip = nil
    end
end

m:OnNet('deliveryEnded', function(arrived)
    deliveryNetId = nil

    notify(i18n(arrived and "vehicle_finder_delivered" or "vehicle_finder_delivery_interrupted"))
    sendAppMessage('deliveryEnded')
end)

local APPROACH_NODE_FLAGS <const> = 0
local DROP_EDGE_MARGIN <const> = 2.5

local function getApproachNode(playerCoords)
    local minDistance = CFG.DeliveryMinDistance + math.random() * (CFG.DeliveryMaxDistance - CFG.DeliveryMinDistance)
    local nth = 0
    local found, coords, heading

    repeat
        nth = nth + 1
        found, coords, heading = GetNthClosestVehicleNodeWithHeading(playerCoords.x, playerCoords.y, playerCoords.z, nth, APPROACH_NODE_FLAGS, 3.0, 0)
    until not found or #(coords - playerCoords) > minDistance

    if not found then
        return nil
    end

    return coords, heading
end

local function getDropPoint(playerCoords)
    local found, node = GetClosestVehicleNode(playerCoords.x, playerCoords.y, playerCoords.z, APPROACH_NODE_FLAGS, 3.0, 0)
    local best = nil

    if not found then
        return playerCoords
    end

    for side = 0, 1 do
        local hasSide, edge = GetPointOnRoadSide(node.x, node.y, node.z, side)

        if hasSide and (not best or #(edge - playerCoords) < #(best - playerCoords)) then
            best = edge
        end
    end

    if not best then
        return node
    end

    local toNode = node - best
    local length = #toNode.xy

    return length > DROP_EDGE_MARGIN and best + toNode * (DROP_EDGE_MARGIN / length) or node
end

function m.RequestDelivery(data, cb)
    local playerCoords = CPlayer().Coords
    local approachCoords, approachHeading = getApproachNode(playerCoords)
    local dropCoords = getDropPoint(playerCoords)

    if not approachCoords then
        cb({ error = 'no_drop_point' })
        return
    end

    m:EmitServerCb('requestDelivery', function(res)
        if res.vehicleNetId then
            notify(i18n("vehicle_finder_delivery_started"))

            m:Thread(function()
                local vehicleNetId = res.vehicleNetId

                deliveryNetId = vehicleNetId

                vehicleMod.SetOwnedVehicleBlipDisabled(data.id, true)

                while deliveryNetId == vehicleNetId do
                    if NetworkDoesNetworkIdExist(vehicleNetId) then
                        local vehicle = NetToVeh(vehicleNetId)
                        if not deliveryBlip or deliveryBlip.Entity ~= vehicle then
                            removeDeliveryBlip()

                            deliveryBlip = GAME.RegisterBlip(vehicle)
                            deliveryBlip:SetName(i18n("vehicle_finder_delivery_blip"))
                            deliveryBlip:SetSprite(DELIVERY_BLIP_SPRITE)
                            deliveryBlip:SetColour(5)
                            deliveryBlip:SetAsShortRange(false)
                            deliveryBlip:Init()
                        end

                        local remaining = getRoadDistance(GetEntityCoords(vehicle), dropCoords)

                        sendAppMessage('deliveryEta', math.ceil(remaining / math.max(GetEntitySpeed(vehicle), MIN_ETA_SPEED)))
                    end

                    Wait(500)
                end

                removeDeliveryBlip()
                vehicleMod.SetOwnedVehicleBlipDisabled(data.id, false)
            end)
        end

        cb(res)
    end, data.id, approachCoords, approachHeading, dropCoords)
end

RegisterNuiCallback('vehicle-finder-gta5:requestDelivery', m.RequestDelivery)
