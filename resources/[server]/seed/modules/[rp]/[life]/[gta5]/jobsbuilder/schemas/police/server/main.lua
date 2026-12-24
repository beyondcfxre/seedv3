--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local SCHEMA <const> = 'police'

local function cfg()
    return s:Get('cfg') or {}
end

local function peds()
    return Modules.Get('peds')
end

local function SGPG()
    return E.SGPG and E.SGPG.POLICE or {}
end

local function policeOf(playerId, jobId, inService)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return nil
    end

    local entry, society = m.CheckJob(player, jobId, SCHEMA, inService ~= false)

    if not entry then
        return nil
    end

    return player, entry, society
end

local function targetNear(playerId, targetId, maxDistance)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not target or not target:GetCharacter() or target.source == playerId then
        return nil
    end

    if m.Distance(playerId, target.source) > (maxDistance or 5.0) then
        return nil
    end

    return target
end

local function isCuffed(playerId)
    local state = Player(playerId).state.cuffs
    return state ~= nil and state ~= false
end

local function vehicleOf(netId)
    local vehicle = tonumber(netId) and NetworkGetEntityFromNetworkId(tonumber(netId)) or 0

    if vehicle == 0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then
        return nil
    end

    return vehicle
end

m:OnNetCb('police:drag', function(playerId, reply, jobId, targetId, isEscorting)
    local player = policeOf(playerId, jobId)
    if not player then
        return reply(0xF)
    end

    local target = SEED.GetPlayer(tonumber(targetId))
    if not target then
        return reply(0x4)
    end

    local pedsMod = peds()

    if isEscorting then
        if m.Distance(playerId, target.source) > 3.0 then
            return reply(0x9)
        end

        if not isCuffed(target.source) then
            return reply(0x2)
        end

        if pedsMod then
            pedsMod.Interactions.dragged[target.source] = playerId
            pedsMod:EmitClient('getDragged', target.source, playerId)
        end
    elseif pedsMod then
        pedsMod.Interactions.dragged[target.source] = nil
        pedsMod:EmitClient('getDragged', target.source, nil)
    end

    reply(nil)
end)

m:OnNetCb('police:putInVehicle', function(playerId, reply, jobId, targetId, vehicleNetId, seatIndex)
    local player = policeOf(playerId, jobId)
    if not player then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 6.0)
    if not target then
        return reply(0x4)
    end

    if not isCuffed(target.source) then
        return reply(0x2)
    end

    if not vehicleOf(vehicleNetId) then
        return reply(0x1)
    end

    local pedsMod = peds()
    if pedsMod then
        pedsMod.Interactions.dragged[target.source] = nil
        pedsMod:EmitClient('getPutInVehicle', target.source, playerId, vehicleNetId, false, tonumber(seatIndex) or 0)
    end

    reply(nil)
end)

m:OnNetCb('police:takeOutVehicle', function(playerId, reply, jobId, occupantIds)
    local player = policeOf(playerId, jobId)
    if not player then
        return reply(0xF)
    end

    local pedsMod = peds()
    local count = 0

    for _, id in ipairs(type(occupantIds) == 'table' and occupantIds or { occupantIds }) do
        local target = targetNear(playerId, id, 8.0)

        if target and isCuffed(target.source) and pedsMod then
            pedsMod:EmitClient('getTakenOutVehicle', target.source)
            count = count + 1
        end
    end

    reply(count > 0 and nil or 0x2)
end)

m:OnNetCb('police:attachToProp', function(playerId, reply, jobId, targetId, prop, seat)
    if not policeOf(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    if not target then
        return reply(0x4)
    end

    if not isCuffed(target.source) then
        return reply(0x2)
    end

    local sitprops = Modules.Get('sitprops')
    if not sitprops or not sitprops.SeatEscorted or type(prop) ~= 'table' or type(prop.key) ~= 'string' then
        return reply(0x1)
    end

    local benchX, seatIndex = nil, nil

    if not prop.stand and sitprops.ReserveSeatFor then
        local ok
        ok, benchX, seatIndex = sitprops.ReserveSeatFor(target.source, prop.key, seat)

        if not ok then
            return reply(0x7)
        end
    end

    if type(seat) == 'table' and type(seat.benchX) == 'number' then
        benchX = seat.benchX
    end

    if not sitprops.SeatEscorted(target, prop, benchX, seatIndex) then
        return reply(0x1)
    end

    local pedsMod = peds()
    if pedsMod then
        pedsMod.Interactions.dragged[target.source] = nil
    end

    reply(nil)
end)

m:OnNetCb('police:detachFromProp', function(playerId, reply, jobId, targetId)
    if not policeOf(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    if not target then
        return reply(0x4)
    end

    local sitprops = Modules.Get('sitprops')
    if not sitprops or not sitprops.ReleaseEscorted or not sitprops.ReleaseEscorted(target) then
        return reply(0x1)
    end

    if sitprops.ReleaseSeat then
        sitprops.ReleaseSeat(target.source)
    end

    reply(nil)
end)

local forcedExits = {}

m:OnNetCb('police:forceOutVehicle', function(playerId, reply, jobId, targetId, vehicleNetId, seatIndex, sceneId)
    if not policeOf(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 6.0)
    if not target then
        return reply(0x4)
    end

    local vehicle = vehicleOf(vehicleNetId)
    if not vehicle then
        return reply(0x1)
    end

    local pedsMod = peds()
    if not pedsMod or not pedsMod.ForcedExitStages then
        return reply(0x1)
    end

    forcedExits[playerId] = { target = target.source, vehicleNetId = vehicleNetId, seatIndex = seatIndex, sceneId = sceneId }

    pedsMod:EmitClient('getForcedOutVehicle', target.source, pedsMod.ForcedExitStages.BEGIN, playerId, vehicleNetId, seatIndex, sceneId)

    reply(nil, GetVehicleDoorLockStatus(vehicle) > 1)
end)

SEED.On('peds:forceOut', function(eventName, playerId, ...)
    local exit = forcedExits[playerId]
    local pedsMod = peds()

    if not exit or not pedsMod then
        return
    end

    local stages = pedsMod.ForcedExitStages

    if eventName == 'forceOut:smash' then
        local vehicle = vehicleOf(exit.vehicleNetId)
        if vehicle then
            SetVehicleDoorsLocked(vehicle, 1)
        end
    elseif eventName == 'forceOut:reach' then
        pedsMod:EmitClient('startForcedExitReach', playerId)
    elseif eventName == 'forceOut:pull' then
        local sceneId = ... or exit.sceneId
        local scene = pedsMod.ForcedExitScenes and pedsMod.ForcedExitScenes[sceneId]

        if scene and scene.door then
            pedsMod:EmitClient('startForcedExitDoor', playerId)
        end

        pedsMod:EmitClient('getForcedOutVehicle', exit.target, stages.PULL, playerId, exit.vehicleNetId, exit.seatIndex, sceneId)
        pedsMod:EmitClient('startForcedExitScene', playerId, sceneId)
    elseif eventName == 'forceOut:end' then
        local status = ...
        local ends = pedsMod.ForcedExitEnds or {}

        pedsMod:EmitClient('getForcedOutVehicle', exit.target, status == ends.DONE and stages.DONE or stages.CANCEL, playerId, exit.vehicleNetId, exit.seatIndex, exit.sceneId)
        forcedExits[playerId] = nil
    end
end)

m:OnNetCb('police:getVehicleInfos', function(playerId, reply, jobId, plate)
    if not policeOf(playerId, jobId, false) or type(plate) ~= 'string' then
        return reply({ err = 0xF })
    end

    plate = plate:upper():gsub('%s+', '')

    local vehicleMod = Modules.Get('vehicle')

    for _, vehicle in pairs(vehicleMod and vehicleMod.Vehicles or {}) do
        if vehicle.plate and tostring(vehicle.plate):upper():gsub('%s+', '') == plate then
            local fullName

            if vehicle.ownerCharacterId then
                local character = SEED.GetCharacter(vehicle.ownerCharacterId)
                fullName = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or nil
            elseif vehicle.ownerSocietyId then
                local society = Modules.Get('society') and Modules.Get('society').GetSociety(vehicle.ownerSocietyId)
                fullName = society and society.name or nil
            end

            return reply({ fullName = fullName or '?', isStolen = vehicle.stolen == true or vehicle.reportedStolen == true })
        end
    end

    reply({ err = 0x1 })
end)

m:OnNetCb('police:getTargetBills', function(playerId, reply, jobId, targetId)
    if not policeOf(playerId, jobId, false) then
        return reply(nil)
    end

    local target = SEED.GetPlayer(tonumber(targetId))
    local character = target and target:GetCharacter()

    if not character then
        return reply(nil)
    end

    local bills = {}

    for _, bill in pairs(character.permanentBills or character.bills or {}) do
        if not bill.paid then
            bills[#bills + 1] = { societyName = bill.societyName, invoiceNumber = bill.invoiceNumber or bill.id, amount = bill.amount or 0 }
        end
    end

    reply(bills)
end)

local function licensesOf(character)
    character.extra = character.extra or {}
    character.extra.licenses = character.extra.licenses or {}
    return character.extra.licenses
end

m:OnNetCb('police:removeLicense', function(playerId, reply, jobId, targetId, licenseType)
    if not policeOf(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    local character = target and target:GetCharacter()

    if not character then
        return reply(0x4)
    end

    local licenses = licensesOf(character)
    local key = licenseType == 2 and 'weapon' or 'driving'

    if not licenses[key] then
        return reply(0x1)
    end

    licenses[key] = nil

    if character.extra.drivingLicense and key == 'driving' then
        character.extra.drivingLicense = nil
    end

    SEED.SaveCharacter(character)
    target:Notify(key == 'weapon' and 'Votre permis de port d\'arme a été retiré.' or 'Votre permis de conduire a été retiré.')

    reply(nil)
end)

local function canGiveWeaponLicense(playerId, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return nil
    end

    local entry = m.CheckJob(player, jobId, nil, true)
    local schema = entry and m.GetSocietySchema(jobId)

    if schema ~= 'police' and schema ~= 'ambulance' and schema ~= 'government' then
        return nil
    end

    return player
end

m:OnNetCb('giveWeaponLicense', function(playerId, reply, jobId, targetId)
    if not canGiveWeaponLicense(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    local character = target and target:GetCharacter()

    if not character then
        return reply(0x4)
    end

    local licenses = licensesOf(character)

    if licenses.weapon then
        return reply(0x5)
    end

    local cooldown = tonumber(cfg().WeaponLicenseCooldownDuration) or 0
    local lastRemoved = tonumber(character.extra.weaponLicenseRemovedAt) or 0

    if cooldown > 0 and os.time() - lastRemoved < cooldown then
        return reply(0x10)
    end

    licenses.weapon = { firstName = character.firstname, lastName = character.lastname, issuedAt = os.time() }
    SEED.SaveCharacter(character)
    target:Notify('Vous avez reçu un permis de port d\'arme.')

    reply(nil)
end)

m:OnNetCb('modifyWeaponLicense', function(playerId, reply, jobId, targetId, firstName, lastName)
    if not canGiveWeaponLicense(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    local character = target and target:GetCharacter()

    if not character then
        return reply(0x4)
    end

    if type(firstName) ~= 'string' or type(lastName) ~= 'string' or #firstName < 1 or #lastName < 1 or #firstName > 20 or #lastName > 20 then
        return reply(0x3)
    end

    local licenses = licensesOf(character)
    licenses.weapon = licenses.weapon or { issuedAt = os.time() }
    licenses.weapon.firstName = firstName
    licenses.weapon.lastName = lastName
    SEED.SaveCharacter(character)

    reply(nil)
end)

m:OnNetCb('weaponLicense:requestInformations', function(playerId, reply, jobId, targetId)
    if not canGiveWeaponLicense(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 5.0)
    local character = target and target:GetCharacter()

    if not character then
        return reply(0x4)
    end

    local license = licensesOf(character).weapon

    reply(nil, license ~= nil, license and license.firstName or character.firstname, license and license.lastName or character.lastname)
end)

local lastShots = {}

AddEventHandler('weaponDamageEvent', function(sender)
    lastShots[tonumber(sender)] = os.time()
end)

m:OnNetCb('usePowderTest', function(playerId, reply, targetId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 3.0)
    if not target then
        return reply(0x4)
    end

    local window = tonumber(cfg().PowderTestDuration) or (30 * 60)
    local shotAt = lastShots[target.source]

    reply(nil, shotAt ~= nil and os.time() - shotAt <= window)
end)

local spawnedObjects = {}
local objectSpawnAt = {}

m:OnNet('police:spawnObject', function(playerId, jobId, index, coords, heading)
    local player = SEED.GetPlayer(playerId)
    if not player then
        return
    end

    local objects = cfg().SpawnableObjects or {}
    local def = objects[tonumber(index)]

    if not def or type(coords) ~= 'vector3' or #(coords - m.PlayerCoords(playerId)) > 5.0 then
        return
    end

    if (objectSpawnAt[playerId] or 0) > GetGameTimer() then
        return
    end

    objectSpawnAt[playerId] = GetGameTimer() + 1000

    local isPolice = m.CheckJob(player, jobId, SCHEMA, true) ~= nil

    if def.itemName then
        if not player:HasItem(def.itemName, 1) then
            return
        end

        local inventory = Modules.Get('inventory')
        if inventory and inventory.RemoveItemFromCharacter then
            inventory.RemoveItemFromCharacter(player, def.itemName, 1)
        end
    elseif not isPolice then
        return
    end

    if def.realPolice and not isPolice then
        return
    end

    local model = type(def.model) == 'string' and GetHashKey(def.model) or def.model
    local object = CreateObjectNoOffset(model, coords.x, coords.y, coords.z - 1.0, true, true, false)

    local timeout = GetGameTimer() + 3000
    while not DoesEntityExist(object) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(object) then
        return
    end

    SetEntityHeading(object, (tonumber(heading) or 0.0) + 0.0)
    FreezeEntityPosition(object, true)

    local netId = NetworkGetNetworkIdFromEntity(object)
    spawnedObjects[netId] = { owner = playerId, societyId = jobId, everyoneCanDelete = def.everyoneCanDelete == true, stinger = def.stinger == true }

    if def.stinger then
        Entity(object).state:set('policeStinger', true, true)
    end
end)

m:OnNet('police:deleteObject', function(playerId, netId)
    local data = spawnedObjects[tonumber(netId)]
    local player = SEED.GetPlayer(playerId)

    if not data or not player then
        return
    end

    if not data.everyoneCanDelete and not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return
    end

    local object = NetworkGetEntityFromNetworkId(tonumber(netId))

    if object ~= 0 and DoesEntityExist(object) then
        if #(GetEntityCoords(object) - m.PlayerCoords(playerId)) > 5.0 then
            return
        end

        DeleteEntity(object)
    end

    spawnedObjects[tonumber(netId)] = nil
end)

m:OnNet('police:spawnHelicopter', function(playerId, jobId)
    local player = policeOf(playerId, jobId)
    if player then
        m.SpawnJobHelicopter(player, jobId, `polmav`, 'POLICE')
    end
end)

local function forEachPolice(fn, exceptId)
    for _, member in ipairs(m.GetSchemaMembers(SCHEMA, true)) do
        if member.source ~= exceptId then
            fn(member)
        end
    end
end

local gunShotAt = {}

m:OnNet('police:gunShotAlert', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if not player or m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return
    end

    local now = os.time()
    if (gunShotAt[playerId] or 0) > now then
        return
    end

    gunShotAt[playerId] = now + 30

    local chance = tonumber(cfg().GunShotAlertChance) or 4
    if math.random(1, 10) > chance then
        return
    end

    local coords = m.PlayerCoords(playerId)

    forEachPolice(function(member)
        m:EmitClient('police:sendGunShotAlert', member.source, coords)
    end)
end)

local function jobNameOf(society)
    return society and (society.name or society.id) or 'Police'
end

local alertAt = {}

m:OnNet('police:groupingAlert', function(playerId, jobId)
    local player, _, society = policeOf(playerId, jobId)
    if not player or (alertAt[playerId] or 0) > os.time() then
        return
    end

    alertAt[playerId] = os.time() + 10
    local name = m.FullName(player)

    forEachPolice(function(member)
        m:EmitClient('police:groupingAlertPlayers', member.source, name, jobNameOf(society))
    end)
end)

m:OnNet('police:reinforcementAlert', function(playerId, jobId, level)
    local player, _, society = policeOf(playerId, jobId)
    level = tonumber(level)

    if not player or not level or level < 1 or level > 3 or (alertAt[playerId] or 0) > os.time() then
        return
    end

    alertAt[playerId] = os.time() + 10

    local coords = m.PlayerCoords(playerId)
    local name = m.FullName(player)

    forEachPolice(function(member)
        m:EmitClient('police:reinforcementAlertPlayers', member.source, level, coords, name, jobNameOf(society))
    end)
end)

local maximalAlertAt = {}

m:OnNetCb('police:trySendMaximalAlert', function(playerId, reply, jobId, title, firstText, secondText, photo)
    local player, _, society = policeOf(playerId, jobId)
    if not player then
        return reply(0xF)
    end

    if not m.HasJobPermission(player, jobId, SGPG().SEND_ALERT or 0, 'POLICE') then
        return reply(0xF)
    end

    local c = cfg()

    if type(title) ~= 'string' or type(firstText) ~= 'string' or type(secondText) ~= 'string'
        or #title < 1 or #title > (c.EmergencyAlertTitleMaxChars or 80)
        or #firstText > (c.EmergencyAlertTextMaxChars or 200) or #secondText > (c.EmergencyAlertTextMaxChars or 200) then
        return reply(0x3)
    end

    if photo ~= nil and (type(photo) ~= 'string' or not photo:match('^https://')) then
        return reply(0x13)
    end

    local now = os.time()
    local cooldown = tonumber(c.EmergencyAlertCooldown) or 300
    local last = maximalAlertAt[jobId] or 0

    if now - last < cooldown then
        return reply(0x14, cooldown - (now - last))
    end

    maximalAlertAt[jobId] = now

    m:EmitClient('police:receiveMaximalAlert', -1, title, firstText, secondText, society and society.logoUrl or nil, 'police', photo, c.EmergencyAlertDuration)
    m.RecordAlert(player, 'police', jobId, title, firstText, secondText, photo)

    reply(nil)
end)

local bracelets = {}
local braceletSubscribers = {}

local function braceletData(targetId)
    local b = bracelets[targetId]
    return b and { id = b.id, name = b.name, lastPosition = b.lastPosition } or nil
end

local function notifySubscribers(event, ...)
    for id in pairs(braceletSubscribers) do
        m:EmitClient(event, id, ...)
    end
end

m:OnNetCb('police:getAndSubscribeToBracelets', function(playerId, reply, jobId)
    if not policeOf(playerId, jobId) then
        return reply(nil)
    end

    braceletSubscribers[playerId] = true

    local list = {}
    for targetId in pairs(bracelets) do
        list[targetId] = braceletData(targetId)
    end

    reply(list)
end)

m:OnNetCb('police:unsubscribeFromBracelets', function(playerId, reply)
    braceletSubscribers[playerId] = nil
    reply(nil)
end)

m:OnNetCb('police:toggleBracelet', function(playerId, reply, jobId, targetId, name)
    local player = policeOf(playerId, jobId)
    if not player then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, 3.0)
    if not target then
        return reply(0x4)
    end

    local character = target:GetCharacter()
    local existing = bracelets[target.source]

    if existing then
        if not m.HasJobPermission(player, jobId, SGPG().REMOVE_BRACELET or 0, 'POLICE') then
            return reply(0xF)
        end

        bracelets[target.source] = nil
        character.extra = character.extra or {}
        character.extra.bracelet = nil
        SEED.SaveCharacter(character)
        notifySubscribers('police:braceletRemoved', target.source)

        return reply(nil)
    end

    if not m.HasJobPermission(player, jobId, SGPG().PLACE_BRACELET or 0, 'POLICE') then
        return reply(0xF)
    end

    if type(name) ~= 'string' or #name < 4 or #name > 30 then
        return reply(0x3)
    end

    bracelets[target.source] = { id = character.id, name = name, lastPosition = m.PlayerCoords(target.source) }
    character.extra = character.extra or {}
    character.extra.bracelet = { name = name }
    SEED.SaveCharacter(character)

    notifySubscribers('police:braceletAdded', target.source, braceletData(target.source))
    reply(nil)
end)

SEED.On('player:characterSelected', function(player, character)
    local bracelet = character and character.extra and character.extra.bracelet

    if bracelet then
        bracelets[player.source] = { id = character.id, name = bracelet.name, lastPosition = m.PlayerCoords(player.source) }
        notifySubscribers('police:braceletAdded', player.source, braceletData(player.source))
    end
end)

CreateThread(function()
    while true do
        Wait(5000)

        if next(braceletSubscribers) and next(bracelets) then
            local positions = {}

            for targetId, b in pairs(bracelets) do
                b.lastPosition = m.PlayerCoords(targetId)
                positions[targetId] = b.lastPosition
            end

            notifySubscribers('police:updateBraceletPosition', positions)
        end
    end
end)

local radars = {}
local radarFineAt = {}
local RADAR_MAX_SPEED <const> = 33

local function publishRadars()
    local list = {}

    for netId, radar in pairs(radars) do
        list[#list + 1] = { netId = netId, coords = radar.coords }
    end

    GlobalState.policeRadars = list
end

m:OnNet('radar:spawn', function(playerId, jobId, coords, heading)
    local player = policeOf(playerId, jobId)
    local model = cfg().RadarModel

    if not player or not model or type(coords) ~= 'vector3' or #(coords - m.PlayerCoords(playerId)) > 5.0 then
        return
    end

    if cfg().RadarItemName and not player:HasItem(cfg().RadarItemName, 1) then
        return
    end

    local inventory = Modules.Get('inventory')
    if cfg().RadarItemName and inventory and inventory.RemoveItemFromCharacter then
        inventory.RemoveItemFromCharacter(player, cfg().RadarItemName, 1)
    end

    model = type(model) == 'string' and GetHashKey(model) or model
    local object = CreateObjectNoOffset(model, coords.x, coords.y, coords.z - 1.0, true, true, false)

    local timeout = GetGameTimer() + 3000
    while not DoesEntityExist(object) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(object) then
        return
    end

    SetEntityHeading(object, (tonumber(heading) or 0.0) + 0.0)
    FreezeEntityPosition(object, true)

    local netId = NetworkGetNetworkIdFromEntity(object)
    radars[netId] = { owner = playerId, ownerCharacterId = player:GetCharacterId(), societyId = jobId, coords = GetEntityCoords(object), history = {} }
    publishRadars()
end)

m:OnNet('radar:fine', function(playerId, netId, displayName)
    local radar = radars[tonumber(netId)]
    local player = SEED.GetPlayer(playerId)

    if not radar or not player then
        return
    end

    local ped = GetPlayerPed(playerId)
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped or #(GetEntityCoords(vehicle) - radar.coords) > (cfg().RadarMaxDistance or 50.0) + 10.0 then
        return
    end

    local speed = GetEntitySpeed(vehicle)
    if speed < RADAR_MAX_SPEED - 3 then
        return
    end

    if (radarFineAt[playerId] or 0) > os.time() then
        return
    end

    radarFineAt[playerId] = os.time() + 10

    local kmh = math.floor(speed * 3.6 + 0.5)
    local plate = GetVehicleNumberPlateText(vehicle)

    table.insert(radar.history, 1, { plate = plate, displayName = tostring(displayName or '?'):sub(1, 40), speed = kmh, createdAt = os.date('%d/%m %H:%M') })
    if #radar.history > 50 then
        radar.history[#radar.history] = nil
    end

    Entity(NetworkGetEntityFromNetworkId(tonumber(netId))).state:set('radarEffect', GetGameTimer(), true)

    local amount = tonumber(cfg().RadarFineAmount) or 250
    local billing = Modules.Get('billing-gta5')
    local society = Modules.Get('society') and Modules.Get('society').GetSociety(radar.societyId)

    if billing and billing.SendPermanentBill and society then
        pcall(billing.SendPermanentBill, player, {
            societyId = society.id,
            societyName = society.name,
            societyLogoUrl = society.logoUrl,
            schemaName = SCHEMA,
            items = { { label = ('Excès de vitesse (%d km/h)'):format(kmh), quantity = 1, unitPrice = amount } },
            location = 'Radar mobile',
            authorName = society.name,
        })
    end
end)

m:OnNetCb('radar:canUse', function(playerId, reply, netId)
    local radar = radars[tonumber(netId)]
    local player = SEED.GetPlayer(playerId)

    reply(radar ~= nil and player ~= nil and (radar.ownerCharacterId == player:GetCharacterId() or m.GetMembership(player, radar.societyId) ~= nil))
end)

m:OnNetCb('radar:retrieve', function(playerId, reply, netId)
    netId = tonumber(netId)
    local radar = radars[netId]
    local player = SEED.GetPlayer(playerId)

    if not radar or not player then
        return reply(0x1)
    end

    if radar.ownerCharacterId ~= player:GetCharacterId() and not m.HasJobPermission(player, radar.societyId, SGPG().MANAGE_LOCKERS or 0, 'POLICE') then
        return reply(0xC)
    end

    local object = NetworkGetEntityFromNetworkId(netId)
    if object ~= 0 and DoesEntityExist(object) then
        DeleteEntity(object)
    end

    radars[netId] = nil
    publishRadars()

    local item = cfg().RadarItemName
    local inventory = Modules.Get('inventory')
    if item and inventory and inventory.AddItemToCharacter then
        inventory.AddItemToCharacter(player, item, 1)
    end

    reply(nil)
end)

m:OnNetCb('radar:history', function(playerId, reply, netId)
    local radar = radars[tonumber(netId)]
    local player = SEED.GetPlayer(playerId)

    if not radar or not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return reply(0xF)
    end

    reply(nil, radar.history)
end)

local surrenderOrders = {}

m:OnNetCb('police:surrenderOrder', function(playerId, reply, jobId, targetId)
    if not policeOf(playerId, jobId) then
        return reply(0xF)
    end

    local target = targetNear(playerId, targetId, tonumber(m.SURRENDER_ORDER_DISTANCE) or 15.0)
    if not target then
        return reply(0x9)
    end

    if isCuffed(target.source) or Player(target.source).state.surrender then
        return reply(0x1)
    end

    surrenderOrders[target.source] = playerId
    m:EmitClient('police:surrenderOrdered', target.source)

    reply(nil)
end)

m:OnNetCb('police:surrenderAnswer', function(playerId, reply, accepted)
    local copId = surrenderOrders[playerId]
    surrenderOrders[playerId] = nil

    if not copId or accepted ~= true then
        return reply(false)
    end

    Player(playerId).state:set('surrender', true, true)
    reply(true)
end)

m:OnNet('police:surrenderEnd', function(playerId)
    Player(playerId).state:set('surrender', nil, true)
end)

m:OnNet('police:surrenderThrowWeapon', function(playerId, start, velocity)
    local coords = m.PlayerCoords(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and Player(playerId).state.surrender then
        SEED.Emit('police:weaponThrown', player, coords, start, velocity)
    end
end)

local WARRANTS <const> = 'police_weapon_warrants'

m:OnNet('issueWarrantOnWeapon', function(playerId, jobId, serialNumber, weaponLabel, reason)
    local player, _, society = policeOf(playerId, jobId)
    if not player or type(serialNumber) ~= 'string' or #serialNumber > 64 or type(reason) ~= 'string' then
        return
    end

    local existing = nil
    for _, warrant in pairs(DB.Find(WARRANTS, { serialNumber = serialNumber }) or {}) do
        existing = warrant
    end

    if existing then
        if #existing.mandateReason < 20 then
            existing.mandateReason[#existing.mandateReason + 1] = reason:sub(1, 200)
        end

        DB.Set(WARRANTS, existing.id, existing)
        return
    end

    local id = DB.GenerateId()
    DB.Set(WARRANTS, id, {
        id = id,
        serialNumber = serialNumber,
        weaponLabel = tostring(weaponLabel or '?'):sub(1, 60),
        issuerJobMember = m.FullName(player),
        issuerJob = jobNameOf(society),
        mandateReason = { reason:sub(1, 200) },
        createdAt = os.time(),
    })
end)

m:OnNetCb('getWeaponsWarrants', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, false) then
        return reply({})
    end

    reply(DB.All(WARRANTS) or {})
end)

m:OnNet('resolveWeaponWarrant', function(playerId, warrantId)
    local player = SEED.GetPlayer(playerId)
    if player and m.GetPlayerJobOfSchema(player, SCHEMA, true) and type(warrantId) == 'string' then
        DB.Delete(WARRANTS, warrantId)
    end
end)

m:OnNet('putCasing', function() end)
m:OnNetCb('pickupCasing', function(_, reply)
    reply(0x1)
end)

local glassStates = {}

m:OnNet('privacyGlass:set', function(playerId, zoneIdx, roomIdx, glassIdx, state)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) or type(zoneIdx) ~= 'number' or type(roomIdx) ~= 'number' or type(glassIdx) ~= 'number' then
        return
    end

    local key = ('%s:%s:%s'):format(tostring(zoneIdx), tostring(roomIdx), tostring(glassIdx))
    glassStates[key] = state == true

    m:EmitClient('privacyGlass:stateChanged', -1, zoneIdx, roomIdx, glassIdx, state == true)
end)

m:OnNetCb('police:openBodycamTerminal', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetMembership(player, societyId) then
        return reply(0x15)
    end

    reply(nil, { canView = true, canDelete = m.HasJobPermission(player, societyId, SGPG().MANAGE_BODYCAMS or 0, 'POLICE') })
end)

m:OnNetCb('police:listBodycamRecordings', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetMembership(player, societyId) then
        return reply(0x15)
    end

    reply(nil, {}, false)
end)

m:OnNetCb('police:deleteBodycamRecording', function(_, reply)
    reply(0x16)
end)

SEED.On('player:dropped', function(player)
    local id = player and player.source
    if not id then
        return
    end

    braceletSubscribers[id] = nil
    surrenderOrders[id] = nil
    forcedExits[id] = nil
    lastShots[id] = nil
    gunShotAt[id] = nil
    alertAt[id] = nil
    radarFineAt[id] = nil
    objectSpawnAt[id] = nil

    if bracelets[id] then
        bracelets[id] = nil
        notifySubscribers('police:braceletRemoved', id)
    end
end)

IO.Info('jobsbuilder: police server ready')
