--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')
local CFG = m:CFG()
local ERR = m.MANAGE_ERRORS
local TYPE = m.FireEventType

local SCHEMA <const> = 'firefighter'
local HOSE_SLOT <const> = 'netAttachedEntity:8'
local HOSE_ID_BASE <const> = 0x46490000
local SCBA_SLOT <const> = 'netAttachedEntity:9'
local SCBA_ID_BASE <const> = 0x53430000
local SCBA_ITEM <const> = 'scba'
local SCBA_REFILL_PER_SEC <const> = 100 / 300
local MAX_DAMAGE_PER_BATCH <const> = 60.0
local DAMAGE_REACH <const> = 30.0

local nextEventId = 0
local events = {}
local reservoirs = {}
local hoses = {}
local refilling = {}
local scbaTanks = {}
local scbaWorn = {}

local function jobs()
    return Modules.Get('jobsbuilder')
end

local function isFirefighter(player, inService)
    local jb = jobs()
    return jb and jb.GetPlayerJobOfSchema and jb.GetPlayerJobOfSchema(player, SCHEMA, inService ~= false) ~= nil
end

local function firefighters()
    local jb = jobs()
    return jb and jb.GetSchemaMembers and jb.GetSchemaMembers(SCHEMA, true) or {}
end

local function settingsOf(fireType)
    return m.GetEventSettings and m.GetEventSettings(fireType) or (CFG.Events or {})[fireType]
end

local function toVec3(c)
    if type(c) ~= 'table' and type(c) ~= 'vector3' and type(c) ~= 'vector4' then
        return nil
    end

    local x, y, z = tonumber(c.x), tonumber(c.y), tonumber(c.z)
    return x and y and z and vector3(x, y, z) or nil
end

local function vec(c)
    return { x = c.x, y = c.y, z = c.z }
end

local function runningOfType(fireType)
    local count = 0

    for _, event in pairs(events) do
        if event.type == fireType then
            count = count + 1
        end
    end

    return count
end

local function eventNear(coords, distance)
    for _, event in pairs(events) do
        if #(event.coords - coords) < distance then
            return event
        end
    end

    return nil
end

local function spotsOf(fireType)
    local list = {}
    local editor = Modules.Get('world-editor')

    if editor and editor.GetNodesOfType then
        for _, node in pairs(editor.GetNodesOfType('fire-spots') or {}) do
            local coords = not node.nodeDisabled and tonumber(node.fireType) == fireType and toVec3(node.coords)

            if coords then
                list[#list + 1] = { coords = coords, radius = tonumber(node.radius) or 6.0 }
            end
        end
    end

    if #list == 0 then
        for _, entry in ipairs((settingsOf(fireType) or {}).positions or {}) do
            local coords = toVec3(entry.coords or entry)

            if coords then
                list[#list + 1] = { coords = coords, radius = tonumber(entry.radius) or 6.0 }
            end
        end
    end

    return list
end

local function firePoints(center, count, radius, health)
    local fires = {}

    for i = 1, count do
        local angle = math.random() * math.pi * 2
        local dist = i == 1 and 0.0 or (0.35 + math.random() * 0.65) * radius

        fires[i] = {
            id = i,
            coords = vector3(center.x + math.cos(angle) * dist, center.y + math.sin(angle) * dist, center.z),
            health = health
        }
    end

    return fires
end

local function subscribersOf(event)
    return event.netEvent and event.netEvent:getSubscribersServerIds() or {}
end

local function endEvent(event, extinguished)
    if not events[event.id] then
        return
    end

    events[event.id] = nil

    if event.netEvent and event.netEvent.Destroy then
        event.netEvent:Destroy()
    end

    if not extinguished then
        return
    end

    local settings = settingsOf(event.type) or {}
    local total = math.floor((tonumber(settings.rewardPerFire) or 0) * #event.fires)
    local damageTotal = 0

    for _, d in pairs(event.contributors) do
        damageTotal = damageTotal + d
    end

    local society = Modules.Get('society')
    local paid = {}

    for charId, damage in pairs(event.contributors) do
        local player = SEED.GetPlayerByCharacterId(charId)
        local jb = jobs()
        local entry = player and jb and jb.GetPlayerJobOfSchema(player, SCHEMA, false)

        if entry and total > 0 and damageTotal > 0 then
            paid[entry.id] = (paid[entry.id] or 0) + total * damage / damageTotal
        end

        if player then
            player:Notify('~g~Le feu a \195\169t\195\169 \195\169teint.')
        end
    end

    for societyId, amount in pairs(paid) do
        if society and society.AddTreasury and amount >= 1 then
            society.AddTreasury(societyId, math.floor(amount), 'Intervention incendie')
        end
    end
end

function m.StartFireEvent(fireType, spot, force)
    local settings = settingsOf(fireType)

    if not settings or fireType == TYPE.PROPERTY then
        return nil, ERR.UNKNOWN
    end

    if not force then
        if #firefighters() < (tonumber(settings.minFirefighters) or 0) then
            return nil, ERR.NOT_ENOUGH_FIREFIGHTERS
        end

        if runningOfType(fireType) >= (tonumber(settings.maxSameTime) or 1) then
            return nil, ERR.EVENT_TYPE_ALREADY_RUNNING
        end
    end

    if not spot then
        local spots = spotsOf(fireType)
        local free = {}

        for _, s in ipairs(spots) do
            if not eventNear(s.coords, 50.0) then
                free[#free + 1] = s
            end
        end

        if #free == 0 then
            return nil, #spots == 0 and ERR.NO_FIRE_POSITIONS or ERR.EVENT_ALREADY_AT_LOCATION
        end

        spot = free[math.random(#free)]
    elseif eventNear(spot.coords, 10.0) then
        return nil, ERR.EVENT_ALREADY_AT_LOCATION
    end

    local durability = math.random(1, tonumber(CFG.MaxDurability) or 3)
    local health = (CFG.DurabilityHealth or {})[durability] or 100
    local extra = {}
    local fires

    if fireType == TYPE.CAR then
        local models = settings.propModels or {}
        extra.model = models[math.random(math.max(1, #models))] or 'prop_rub_carwreck_3'
        fires = firePoints(spot.coords, math.random(2, math.max(2, tonumber(settings.maxFires) or 3)), (tonumber(settings.fireSpreadRadius) or 1.0) + 1.5, health)
    else
        fires = firePoints(spot.coords, math.random(math.max(2, math.ceil((tonumber(settings.maxFires) or 4) / 2)), math.max(2, tonumber(settings.maxFires) or 4)), spot.radius or 6.0, health)
    end

    local ne = Modules.Get('net-event')

    if not ne or not ne.NetEvent then
        return nil, ERR.UNKNOWN
    end

    nextEventId = nextEventId + 1

    local event = {
        id = nextEventId,
        type = fireType,
        coords = spot.coords,
        fires = fires,
        extra = extra,
        contributors = {},
        expiresAt = os.time() + (tonumber(CFG.EventExpiration) or 900)
    }

    event.netEvent = ne.NetEvent(m.GetPublicNetEventId(event.id), spot.coords, 0, { type = fireType, fires = fires, extra = extra }, tonumber(CFG.ViewerDistance) or 250)
    events[event.id] = event

    for _, player in ipairs(firefighters()) do
        player:Notify(('~r~Incendie~s~ signal\195\169 : %s.'):format(fireType == TYPE.CAR and 'un v\195\169hicule en feu' or 'un feu ext\195\169rieur'))
    end

    return event
end

function m.StopFireEvent(eventId)
    local event = events[eventId]

    if event then
        endEvent(event, false)
    end
end

function m.GetFireEvents()
    return events
end

m:OnNet('setDamageFirePoints', function(playerId, eventId, batch)
    local event = events[tonumber(eventId) or -1]
    local player = SEED.GetPlayer(playerId)

    if not event or not player or type(batch) ~= 'table' then
        return
    end

    local ped = GetPlayerPed(playerId)
    local coords = ped ~= 0 and GetEntityCoords(ped)

    if not coords or #(coords - event.coords) > DAMAGE_REACH + 15.0 then
        return
    end

    local updates = {}
    local dealt = 0

    for i = 1, math.min(#batch, #event.fires) do
        local entry = batch[i]
        local fire = type(entry) == 'table' and event.fires[tonumber(entry.id) or -1]
        local damage = fire and tonumber(entry.damage)

        if damage and damage == damage and damage > 0 and fire.health > 0 and #(coords - fire.coords) <= DAMAGE_REACH then
            damage = math.min(damage, MAX_DAMAGE_PER_BATCH)
            local before = fire.health
            fire.health = math.max(0, math.floor((fire.health - damage) * 100 + 0.5) / 100)
            dealt = dealt + (before - fire.health)
            updates[#updates + 1] = { id = fire.id, health = fire.health }
        end
    end

    if #updates == 0 then
        return
    end

    local charId = player:GetCharacterId()

    if charId and isFirefighter(player, true) then
        event.contributors[charId] = (event.contributors[charId] or 0) + dealt
    end

    for _, subscriber in ipairs(subscribersOf(event)) do
        m:EmitClient('fireHealthUpdated', subscriber, event.id, updates)
    end

    for _, fire in ipairs(event.fires) do
        if fire.health > 0 then
            return
        end
    end

    endEvent(event, true)
end)

local function connectionsOf(netId)
    local count = 0

    for _, hose in pairs(hoses) do
        if hose.netId == netId then
            count = count + 1
        end
    end

    return count
end

local function playersOnTruck(netId)
    local list = {}

    for playerId, hose in pairs(hoses) do
        if hose.netId == netId then
            list[#list + 1] = playerId
        end
    end

    return list
end

local function reservoirOf(netId)
    if not reservoirs[netId] then
        reservoirs[netId] = tonumber(CFG.WaterCannon.tankCapacity) or 2000
    end

    return reservoirs[netId]
end

local function unplug(playerId, notifyClient)
    local hose = hoses[playerId]

    if not hose then
        return
    end

    hoses[playerId] = nil

    if GetPlayerName(playerId) then
        local state = Player(playerId).state
        state:set(HOSE_SLOT, nil, true)
        state:set(m.WATER_ROPE_STATE, nil, true)
        state:set(m.WATER_SPRAY_STATE, nil, true)

        if notifyClient then
            m:EmitClient('forceDisconnectWaterCannon', playerId, hose.netId)
        end
    end
end

local function truckOf(netId)
    netId = tonumber(netId)
    local vehicle = netId and NetworkGetEntityFromNetworkId(netId) or 0

    if vehicle == 0 or not DoesEntityExist(vehicle) or not m.IsWaterCannonTruckModel(GetEntityModel(vehicle)) then
        return nil
    end

    return vehicle, netId
end

m:OnNetCb('connectWaterCannon', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not isFirefighter(player, true) then
        return reply(false, ERR.WATER_CANNON_NOT_FIREFIGHTER)
    end

    if (player:GetItemCount(m.WATER_CANNON_ITEM) or 0) < 1 then
        return reply(false, ERR.NO_WATER_CANNON_ITEM)
    end

    if hoses[playerId] then
        return reply(false, ERR.WATER_CANNON_ALREADY_CONNECTED)
    end

    local vehicle
    vehicle, netId = truckOf(netId)

    if not vehicle or #(GetEntityCoords(GetPlayerPed(playerId)) - GetEntityCoords(vehicle)) > 8.0 then
        return reply(false, ERR.WATER_CANNON_INVALID_VEHICLE)
    end

    if connectionsOf(netId) >= (tonumber(CFG.WaterCannon.maxConnectionsPerTruck) or 2) then
        return reply(false, ERR.WATER_CANNON_TRUCK_FULL)
    end

    local side = 1

    for _, hose in pairs(hoses) do
        if hose.netId == netId and hose.side == side then
            side = -1
        end
    end

    hoses[playerId] = { netId = netId, side = side }

    local wc = CFG.WaterCannon
    local state = Player(playerId).state

    state:set(HOSE_SLOT, SEED.PackNetAttachedEntity({
        id = HOSE_ID_BASE + playerId,
        type = 3,
        group = GetHashKey('water_cannon_item'),
        model = wc.propModel,
        state = 0,
        attach = {
            boneTag = wc.handBone,
            offset = wc.handOffset,
            rotation = wc.handRotation,
            rotOrder = 0,
            detachWhenDead = true
        }
    }), true)
    state:set(m.WATER_ROPE_STATE, { veh = netId, side = side }, true)

    reply(true, reservoirOf(netId))
end)

m:OnNet('disconnectWaterCannon', function(playerId)
    unplug(playerId, false)
end)

m:OnNet('setWaterSpray', function(playerId, active)
    local hose = hoses[playerId]

    if hose then
        Player(playerId).state:set(m.WATER_SPRAY_STATE, active == true and reservoirOf(hose.netId) > 0 or nil, true)
    end
end)

m:OnNet('consumeWater', function(playerId, netId, amount)
    local hose = hoses[playerId]
    amount = tonumber(amount)

    if not hose or hose.netId ~= tonumber(netId) or not amount or amount ~= amount or amount <= 0 then
        return
    end

    amount = math.min(amount, (tonumber(CFG.WaterCannon.drainPerTick) or 5) * 4 * 6)

    local left = math.max(0, reservoirOf(hose.netId) - amount)
    reservoirs[hose.netId] = left

    for _, other in ipairs(playersOnTruck(hose.netId)) do
        if left <= 0 then
            Player(other).state:set(m.WATER_SPRAY_STATE, nil, true)
            m:EmitClient('waterTankEmpty', other, hose.netId)
        elseif other ~= playerId then
            m:EmitClient('syncWaterReservoir', other, hose.netId, left)
        end
    end
end)

m:OnNetCb('requestWaterRefill', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not isFirefighter(player, true) then
        return reply(false, ERR.WATER_REFILL_NOT_FIREFIGHTER)
    end

    local vehicle
    vehicle, netId = truckOf(netId)
    local refill = CFG.WaterCannon.refill or {}

    if not vehicle or #(GetEntityCoords(GetPlayerPed(playerId)) - GetEntityCoords(vehicle)) > (tonumber(refill.truckRadius) or 8.0) + 4.0 then
        return reply(false, ERR.WATER_REFILL_TRUCK_TOO_FAR)
    end

    local capacity = tonumber(CFG.WaterCannon.tankCapacity) or 2000

    if reservoirOf(netId) >= capacity then
        return reply(false, ERR.WATER_REFILL_TANK_FULL)
    end

    if refilling[netId] then
        return reply(false, ERR.WATER_REFILL_ALREADY_IN_PROGRESS)
    end

    refilling[netId] = true
    reply(true)

    SetTimeout(tonumber(refill.duration) or 15000, function()
        refilling[netId] = nil
        reservoirs[netId] = capacity

        local targets = playersOnTruck(netId)
        targets[#targets + 1] = playerId

        for _, target in ipairs(targets) do
            if GetPlayerName(target) then
                m:EmitClient('waterRefillDone', target, netId, capacity)
            end
        end
    end)
end)

local function takeOffScba(playerId, remaining)
    local charId = scbaWorn[playerId]

    if not charId then
        return
    end

    scbaWorn[playerId] = nil
    remaining = tonumber(remaining)

    if remaining and remaining == remaining then
        scbaTanks[charId] = math.max(0, math.min(scbaTanks[charId] or 100, remaining))
    end

    if GetPlayerName(playerId) then
        Player(playerId).state:set(SCBA_SLOT, nil, true)
    end
end

local function putOnScba(player)
    local playerId = player.source
    local charId = player:GetCharacterId()

    if not charId then
        return
    end

    if scbaWorn[playerId] then
        return m:EmitClient('takeOffSCBA', playerId)
    end

    local tank = scbaTanks[charId] or 100

    if tank < 5 then
        return player:Notify('~r~La bouteille de votre ARI est vide, attendez qu\'elle se recharge.')
    end

    scbaWorn[playerId] = charId

    Player(playerId).state:set(SCBA_SLOT, SEED.PackNetAttachedEntity({
        id = SCBA_ID_BASE + playerId,
        type = 3,
        group = GetHashKey('scba_item'),
        model = SCBA_ITEM,
        state = 0,
        attach = {
            boneTag = 24818,
            offset = vector3(-0.28, -0.22, 0.0),
            rotation = vector3(0.0, 90.0, 180.0),
            rotOrder = 0,
            detachWhenDead = true
        }
    }), true)

    m:EmitClient('putSCBA', playerId, tank)
end

m:OnNet('takeOffSCBA', function(playerId, remaining)
    takeOffScba(playerId, remaining)
end)

local function canManage(player)
    return player and (player:IsOwner() or player:HasPermission('access_admin_menu'))
end

local function registerCommand()
    RegisterCommand('feu', function(playerId, args)
        local player = SEED.GetPlayer(playerId)

        if playerId ~= 0 and not canManage(player) then
            return
        end

        local function say(text)
            if player then
                player:Notify(text)
            else
                print(text)
            end
        end

        local what = (args[1] or ''):lower()

        if what == 'stop' then
            local count = 0

            for id in pairs(events) do
                m.StopFireEvent(id)
                count = count + 1
            end

            return say(('%d feu(x) arr\195\170t\195\169(s).'):format(count))
        end

        local fireType = (what == 'voiture' or what == 'car') and TYPE.CAR or TYPE.EXTERIOR
        local spot = nil

        if args[2] == 'ici' and player then
            spot = { coords = GetEntityCoords(GetPlayerPed(playerId)) + vector3(0.0, 0.0, -0.9), radius = 6.0 }
        end

        local event, err = m.StartFireEvent(fireType, spot, true)

        if event then
            say(('Feu #%d d\195\169marr\195\169 (%d foyers).'):format(event.id, #event.fires))
        else
            say(m.Errors[err] or m.Errors[ERR.UNKNOWN])
        end
    end, false)
end

local function registerItems()
    for name, def in pairs({
        [m.WATER_CANNON_ITEM] = { label = 'Lance \195\160 eau', icon = 'water_cannon', weight = 3.0 },
        [SCBA_ITEM] = { label = 'ARI (appareil respiratoire)', icon = 'scba', weight = 8.0 },
    }) do
        local item = SEED.GetItem(name)

        if not item and SEED.RegisterItem then
            item = SEED.RegisterItem(name, def.label, { category = 'tool', icon = def.icon, weight = def.weight })
        end

        if name == SCBA_ITEM and item and item.Action then
            item:Action('use', i18n('use'), nil, function(player)
                if player and player.source then
                    putOnScba(player)
                end
            end)
        end
    end
end

m:OnStart(function()
    registerItems()
    registerCommand()

    m:Thread(function()
        local nextSpawn = {}

        while true do
            Wait(1000)

            local now = os.time()

            for _, event in pairs(events) do
                if now >= event.expiresAt then
                    endEvent(event, false)
                end
            end

            for playerId, hose in pairs(hoses) do
                local vehicle = truckOf(hose.netId)
                local ped = GetPlayerName(playerId) and GetPlayerPed(playerId) or 0

                if not vehicle or ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(vehicle)) > (tonumber(CFG.WaterCannon.maxDistance) or 25.0) + 10.0 then
                    unplug(playerId, true)
                end
            end

            for charId, tank in pairs(scbaTanks) do
                local worn = false

                for _, c in pairs(scbaWorn) do
                    if c == charId then
                        worn = true
                        break
                    end
                end

                if not worn then
                    tank = tank + SCBA_REFILL_PER_SEC
                    scbaTanks[charId] = tank < 100 and tank or nil
                end
            end

            for fireType, settings in pairs(m.GetAllEventSettings and m.GetAllEventSettings() or {}) do
                local auto = settings.autoSpawn

                if auto and auto.enabled and fireType ~= TYPE.PROPERTY then
                    if not nextSpawn[fireType] then
                        nextSpawn[fireType] = now + math.random(tonumber(auto.intervalMin) or 900, math.max(tonumber(auto.intervalMin) or 900, tonumber(auto.intervalMax) or 1800))
                    elseif now >= nextSpawn[fireType] then
                        nextSpawn[fireType] = nil
                        m.StartFireEvent(fireType)
                    end
                end
            end
        end
    end)
end)

m:OnStop(function()
    for id in pairs(events) do
        m.StopFireEvent(id)
    end

    for playerId in pairs(hoses) do
        unplug(playerId, true)
    end

    for playerId in pairs(scbaWorn) do
        takeOffScba(playerId)
    end
end)

SEED.On('player:itemRemoved', function(player, name)
    if not player then
        return
    end

    if name == m.WATER_CANNON_ITEM and hoses[player.source] and (player:GetItemCount(name) or 0) < 1 then
        unplug(player.source, true)
    elseif name == SCBA_ITEM and scbaWorn[player.source] and (player:GetItemCount(name) or 0) < 1 then
        m:EmitClient('takeOffSCBA', player.source)
        takeOffScba(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    hoses[playerId] = nil
    takeOffScba(playerId)
end)
