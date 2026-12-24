local m = Modules.Get('illegal-events-gta5')

if not m or not IS_SERVER then
    return
end

local event = m.GetEventFactory(m.AutoEventType.STEAL_VEHICLE)

if not event then
    return
end

local CFG <const> = m:CFG()

local PAINTS <const> = {
    { key = 'illegal_events_steal_vehicle_paint_black', colour = 0 },
    { key = 'illegal_events_steal_vehicle_paint_white', colour = 111 },
    { key = 'illegal_events_steal_vehicle_paint_grey', colour = 4 },
    { key = 'illegal_events_steal_vehicle_paint_red', colour = 27 },
    { key = 'illegal_events_steal_vehicle_paint_blue', colour = 64 },
    { key = 'illegal_events_steal_vehicle_paint_green', colour = 53 },
    { key = 'illegal_events_steal_vehicle_paint_yellow', colour = 88 },
}

local WATCH_MS <const> = 1000
local POSITION_EVERY <const> = 3
local DROP_DISTANCE <const> = 15.0
local CONTAINER_DISTANCE <const> = 8.0
local HAND_OVER_MS <const> = 6000

local States <const> = m.StealVehicleDeliveryStates

local function buyerClientData(entry)
    local data = {}

    for key, value in pairs(entry.buyer or {}) do
        data[key] = value
    end

    data.nodeId = data.nodeId or (entry.nodeId .. ':buyer')
    data.coords = m.ToVec4(data.coords)

    return data
end

local function setZoneState(zone, state, data)
    zone.state, zone.data = state, data or {}
    zone:SendEvent('stealVehicleDeliveryState', zone.id, state, zone.data)
end

event:on('starting', function(autoEvent)
    local mission = m.PickMission(m.AutoEventType.STEAL_VEHICLE)

    if not mission or not m.ToVec4(mission.coords) then
        autoEvent.cannotStart = true
        return
    end

    local node = m.GetFreeDelivery()

    if not node then
        IO.Warn('illegal-events: no free delivery point for "steal a vehicle" (world editor: steal-vehicle-*-deliveries)')
        autoEvent.cannotStart = true
        return
    end

    autoEvent.mission = mission
    node.reserved = true
    autoEvent.delivery = { node = node, nodeType = node.nodeType }
    autoEvent.paint = PAINTS[math.random(#PAINTS)]
end)

event:GetClientData(function(autoEvent)
    local mission = autoEvent.mission

    return {
        vehicleNetId = autoEvent.vehicleNetId,
        searchRadius = math.max(10, math.floor(tonumber(mission.searchRadius) or 75)),
        coords = m.ToVec4(mission.coords),
        vehicleModel = mission.vehicleModel or 'sultan3',
        paintLabelKey = autoEvent.paint.key,
    }
end)

event:on('started', function(autoEvent)
    local mission = autoEvent.mission
    local entity, netId = m.SpawnVehicle(mission.vehicleModel or 'sultan3', m.ToVec4(mission.coords))

    if not entity then
        IO.Warn('illegal-events: the car to steal could not be made')
        return
    end

    autoEvent.vehicle, autoEvent.vehicleNetId = entity, netId

    SetVehicleColours(entity, autoEvent.paint.colour, autoEvent.paint.colour)
    SetVehicleDoorsLocked(entity, 2)

    CreateThread(function()
        local step = 0

        while autoEvent.isRunning and DoesEntityExist(entity) do
            Wait(WATCH_MS)
            step = step + 1

            local driverPed = GetPedInVehicleSeat(entity, -1)

            if not autoEvent.thief and driverPed ~= 0 then
                for _, player in ipairs(autoEvent.participants) do
                    if GetPlayerPed(player.source) == driverPed then
                        autoEvent.thief = player.source
                        Entity(entity).state:set('theftAlarm', true, true)
                        autoEvent:Notify(i18n('illegal_events_steal_vehicle_stolen'))
                    end
                end
            end

            if autoEvent.thief and step % POSITION_EVERY == 0 then
                local coords = GetEntityCoords(entity)

                for _, player in ipairs(autoEvent.participants) do
                    if player.source ~= autoEvent.thief then
                        event:EmitClient('vehiclePosition', player.source, coords)
                    end
                end
            end
        end
    end)
end)

event:OnServer('stopAlarm', function(autoEvent, player)
    local entity = autoEvent.vehicle

    if not entity or not DoesEntityExist(entity) or autoEvent.alarmStopped then
        return
    end

    if GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(player.source) then
        return
    end

    autoEvent.alarmStopped = true
    autoEvent.thief = player.source
    Entity(entity).state:set('theftAlarm', false, true)

    local node = autoEvent.delivery.node
    local data = { buyer = buyerClientData(node) }

    if autoEvent.delivery.nodeType == m.StealVehicleDeliveryNodeTypes.CONTAINER then
        local models = CFG.StealVehicleContainerDecorModels or { 'baller' }
        data.container = m.ToVec4(node.container)
        data.decorVehicleModel = models[math.random(#models)]
    end

    setZoneState(node.zone, States.WAITING, data)
    event:EmitClient('vehicleClaimed', player.source, node.zone.id, node.zone.coords)
end)

event:OnServer('vehicleDelivered', function(autoEvent, player)
    local entity = autoEvent.vehicle
    local node = autoEvent.delivery and autoEvent.delivery.node

    if not entity or not DoesEntityExist(entity) or not node or autoEvent.delivered or not autoEvent.alarmStopped then
        return
    end

    local ped = GetPlayerPed(player.source)

    if GetVehiclePedIsIn(ped, false) == entity then
        return
    end

    local isContainer = autoEvent.delivery.nodeType == m.StealVehicleDeliveryNodeTypes.CONTAINER
    local target = isContainer and m.ToVec3(node.container) or node.zone.coords
    local limit = isContainer and CONTAINER_DISTANCE or DROP_DISTANCE

    if #(GetEntityCoords(entity) - target) > limit or #(GetEntityCoords(ped) - node.zone.coords) > DROP_DISTANCE + 10.0 then
        return
    end

    autoEvent.delivered = true
    SetVehicleDoorsLocked(entity, 2)

    setZoneState(node.zone, States.HANDING_OVER, { playerServerId = player.source })

    local reward = m.GetStolenVehicleReward(autoEvent.mission.vehicleModel)
    m.PayPlayer(player, reward, 'steal_vehicle')
    m:EmitClient('notify', player.source, ('%s ~g~+%s$'):format(i18n('illegal_events_steal_vehicle_delivered'), reward))

    SetTimeout(HAND_OVER_MS, function()
        autoEvent:Stop()
    end)
end)

event:on('stopped', function(autoEvent)
    local node = autoEvent.delivery and autoEvent.delivery.node

    if node and node.zone then
        node.reserved = nil
        setZoneState(node.zone, States.IDLE, {})
    end

    local entity = autoEvent.vehicle

    if entity and DoesEntityExist(entity) then
        Entity(entity).state:set('theftAlarm', false, true)

        SetTimeout(autoEvent.delivered and 2000 or 60000, function()
            m.DeleteEntitySafe(entity)
        end)
    end
end)
