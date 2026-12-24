local m = Modules.Get('garages-gta5')

if not m then
    return
end

local CFG = m:CFG()

local GARAGE_REACH <const> = 40.0
local PARKING_REACH <const> = 60.0
local SPAWN_WAIT_MS <const> = 5000
local NAME_MAX_LENGTH <const> = 30

local function vehicleMod()
    return Modules.Get('vehicle')
end

local function paymentMod()
    return Modules.Get('payment-gateway-gta5')
end

local function societyMod()
    return Modules.Get('society')
end

local function scaled(amount)
    local eco = Modules.Get('economy')

    if eco and eco.SA and eco.AT then
        local ok, value = pcall(eco.SA, amount, eco.AT.LIFE_COSTS)

        if ok and tonumber(value) then
            return math.floor(tonumber(value))
        end
    end

    return math.floor(amount)
end

local function getNode(nodeType, nodeId)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode and editor.GetNode(nodeId)

    if node and (node.nodeType == nil or node.nodeType == nodeType) then
        return node
    end

    return nil
end

local function nodeCenter(node)
    local npc = type(node.npc) == 'table' and node.npc or nil
    local coords = npc and npc.coords

    if coords and coords.x then
        return vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    end

    local out = node.outCoords and node.outCoords[1]

    if out and out.x then
        return vector3(out.x + 0.0, out.y + 0.0, out.z + 0.0)
    end

    return nil
end

local function isNear(player, node, reach)
    local center = nodeCenter(node)

    if not center then
        return true
    end

    return #(player:GetCoords() - center) <= reach
end

local function isSocietyMember(player, societyId)
    for _, society in ipairs(player.character and player.character.societies or {}) do
        if society.id == societyId then
            return true
        end
    end

    return false
end

local function hasSocietyPermission(player, societyId, permission)
    local society = societyMod()

    if not society or not society.HasGradePermission or not player.character then
        return false
    end

    local ok, allowed = pcall(society.HasGradePermission, player.character, societyId, permission)
    return ok and allowed == true
end

local function canUseVehicle(player, vehicle)
    local characterId = player:GetCharacterId()

    if vehicle:IsOwnedByCharacter(characterId) then
        return true
    end

    if vehicle.ownerSocietyId and isSocietyMember(player, vehicle.ownerSocietyId) then
        return hasSocietyPermission(player, vehicle.ownerSocietyId, E.SGPermissions.ACCESS_GARAGE)
            or hasSocietyPermission(player, vehicle.ownerSocietyId, E.SGPermissions.MANAGE_VEHICLES)
    end

    return false
end

local function liveEntityOf(vehicle)
    local vehicles = vehicleMod()
    local netId = vehicles.ActiveVehiclesByDoc[vehicle.id]

    if not netId then
        return nil
    end

    local entity = vehicles.GetEntityFromNetId(netId)

    if not entity then
        vehicles.UnregisterVehicleEntity(netId)
        return nil
    end

    return entity
end

local function stateOf(vehicle)
    if vehicle.extra and (vehicle.extra.propertyId or vehicle.extra.marketListing) then
        return 'hidden'
    end

    if vehicle.extra and vehicle.extra.impounded then
        return 'impound'
    end

    if vehicle.stored then
        return 'available'
    end

    return liveEntityOf(vehicle) and 'used' or 'impound'
end

local function impoundFeeOf(vehicle)
    local vehicles = vehicleMod()
    local price = tonumber(vehicle.price) or 0

    if price <= 0 and vehicles.Repository.GetFactoryPrice then
        price = tonumber(vehicles.Repository.GetFactoryPrice(vehicle.model)) or 0
    end

    local fee = price * (CFG.ImpoundFeeVehiclePricePercentage or 1) / 100
    fee = math.min(fee, CFG.ImpoundFeeMaxPrice or 50000)

    return math.max(scaled(math.max(fee, 250)), 1)
end

local function repairTimeLeft(vehicle)
    local at = vehicle.extra and vehicle.extra.garageRepairAt

    if not at then
        return nil
    end

    return math.max(0, (CFG.AutoRepairTime or 3600) - (os.time() - at))
end

local function needsRepair(vehicle)
    local health = tonumber(vehicle.props and vehicle.props.engineHealth) or 1000.0
    return health < (CFG.MinVehicleEngineHealthRequireRepair or 301.0)
end

local function refreshSummary(vehicle)
    local vehicles = vehicleMod()
    local owner = vehicle.ownerCharacterId and SEED.GetPlayerByCharacterId(vehicle.ownerCharacterId)

    if not owner then
        return
    end

    vehicles.PushVehicleSummary(owner, vehicle)

    local summary = vehicle:GetSummary()
    SEED.EmitClient('gm:data', owner.source, 'vehiclePropsUpdated', { id = vehicle.id, props = summary.props })
    SEED.EmitClient('gm:data', owner.source, 'vehicleNameUpdated', { id = vehicle.id, name = summary.name })
end

local function spawnProps(vehicle)
    local props = {}

    for key, value in pairs(vehicle.props or {}) do
        props[key] = value
    end

    local damages = vehicle.damages or {}
    props.windowsIntact = damages.windowsIntact or props.windowsIntact
    props.tyresBurst = damages.tyresBurst or props.tyresBurst
    props.deformation = damages.deformation or props.deformation
    props.fuelLevel = vehicle.fuel or props.fuelLevel
    props.plate = vehicle.plate

    return props
end

local spawning = {}

local function spawnOwnedVehicle(player, vehicle, coords)
    if spawning[vehicle.id] then
        return nil
    end

    spawning[vehicle.id] = true

    local vehicles = vehicleMod()
    local hash = type(vehicle.model) == 'number' and vehicle.model or GetHashKey(tostring(vehicle.model))
    local entity = CreateVehicle(hash, coords.x + 0.0, coords.y + 0.0, coords.z + 0.0, (coords.w or 0.0) + 0.0, true, true)
    local deadline = GetGameTimer() + SPAWN_WAIT_MS

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        IO.Warn(('garages: spawn of %s (%s) failed'):format(tostring(vehicle.model), vehicle.id))
        spawning[vehicle.id] = nil
        return nil
    end

    SetEntityRoutingBucket(entity, GetPlayerRoutingBucket(player.source))

    if SetEntityOrphanMode then
        SetEntityOrphanMode(entity, 2)
    end

    Entity(entity).state:set('props', spawnProps(vehicle), true)

    local netId = NetworkGetNetworkIdFromEntity(entity)
    vehicles.RegisterVehicleEntity(netId, vehicle.id)

    if vehicle.extra then
        vehicle.extra.impounded = nil
        vehicle.extra.garageRepairAt = nil
    end

    vehicles.Repository.Save(vehicle)
    refreshSummary(vehicle)

    spawning[vehicle.id] = nil

    return netId
end

local function outCoordsAt(list, index)
    if type(list) ~= 'table' or #list == 0 then
        return nil
    end

    return list[math.tointeger(index) or 1] or list[1]
end

m:OnNetCb('enterGarage', function(playerId, reply, garageId)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('garages', garageId)

    if not player or not node then
        return reply(false)
    end

    if GetVehiclePedIsIn(player:GetPed(), false) ~= 0 then
        return reply(false, 0x1)
    end

    player:SetSession('garage', garageId)
    reply(true)
end)

m:OnNet('leaveGarage', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:SetSession('garage', nil)
    end
end)

m:OnNetCb('getUnavailableOwnedVehicles', function(playerId, reply, vehiclesIds)
    local player = SEED.GetPlayer(playerId)
    local vehicles = vehicleMod()
    local result = {}

    if not player or type(vehiclesIds) ~= 'table' then
        return reply(result)
    end

    for i = 1, math.min(#vehiclesIds, 500) do
        local vehicle = vehicles.Repository.Get(vehiclesIds[i])

        if vehicle and canUseVehicle(player, vehicle) then
            local state = stateOf(vehicle)
            local repairLeft = repairTimeLeft(vehicle)

            if state ~= 'available' or repairLeft then
                result[vehicle.id] = {
                    state = state,
                    impoundFee = state == 'impound' and impoundFeeOf(vehicle) or nil,
                    startTimeRepair = vehicle.extra and vehicle.extra.garageRepairAt or nil,
                }
            end
        end
    end

    reply(result)
end)

m:OnNetCb('getSocietyVehicles', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(societyId) ~= 'string' or not isSocietyMember(player, societyId) then
        return reply({})
    end

    local list = {}

    for _, vehicle in ipairs(vehicleMod().Repository.ListBySociety(societyId) or {}) do
        list[#list + 1] = vehicle:GetSummary()
    end

    reply(list)
end)

m:OnNetCb('canPlayerManageGarageVehicles', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(societyId) ~= 'string' then
        return reply(false)
    end

    reply(hasSocietyPermission(player, societyId, E.SGPermissions.MANAGE_VEHICLES))
end)

m:OnNetCb('getVehicle', function(playerId, reply, garageId, vehicleId, outIndex)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('garages', garageId)
    local vehicle = node and vehicleMod().Repository.Get(vehicleId)

    if not player or not node or not vehicle then
        return reply(0x1)
    end

    if not isNear(player, node, GARAGE_REACH) or not canUseVehicle(player, vehicle) then
        return reply(0x3)
    end

    local state = stateOf(vehicle)

    if state == 'used' then
        return reply(0x2)
    elseif state == 'impound' then
        return reply(0x4)
    elseif state ~= 'available' then
        return reply(0x1)
    end

    local coords = outCoordsAt(node.outCoords, outIndex)

    if not coords then
        return reply(0x1)
    end

    local netId = spawnOwnedVehicle(player, vehicle, coords)

    if not netId then
        return reply(0x1)
    end

    player:SetSession('garage', nil)
    reply(nil, netId)
end)

m:OnNetCb('canStoreVehicle', function(playerId, reply, garageId, netId)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('garages', garageId)
    local vehicle = node and vehicleMod().GetOwnedFromNetId(netId)

    if not vehicle or not canUseVehicle(player, vehicle) then
        return reply(0x1)
    end

    reply(nil)
end)

m:OnNet('putVehicle', function(playerId, garageId, netId, damages)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('garages', garageId)
    local vehicles = vehicleMod()
    local vehicle, entity = vehicles.GetOwnedFromNetId(netId)

    if not node or not vehicle or not entity or not canUseVehicle(player, vehicle) then
        return
    end

    if #(player:GetCoords() - GetEntityCoords(entity)) > 15.0 or not isNear(player, node, PARKING_REACH) then
        return
    end

    for seat = -1, 6 do
        local ped = GetPedInVehicleSeat(entity, seat)

        if ped and ped ~= 0 then
            player:Notify(i18n('vehicle_not_empty') ~= 'vehicle_not_empty' and i18n('vehicle_not_empty') or 'Le véhicule doit être vide.')
            return
        end
    end

    vehicle.props = vehicle.props or {}
    vehicle.props.engineHealth = GetVehicleEngineHealth(entity)
    vehicle.props.bodyHealth = GetVehicleBodyHealth(entity)
    vehicle.props.dirtLevel = GetVehicleDirtLevel(entity)

    local fuel = tonumber(Entity(entity).state.fuelLevel)
    if fuel then
        vehicle.fuel = fuel
        vehicle.props.fuelLevel = fuel
    end

    if type(damages) == 'table' then
        vehicle.damages = {
            windowsIntact = type(damages.windowsIntact) == 'table' and damages.windowsIntact or nil,
            tyresBurst = type(damages.tyresBurst) == 'table' and damages.tyresBurst or nil,
            deformation = type(damages.deformation) == 'table' and #damages.deformation <= 4096 and damages.deformation or nil,
        }
    end

    DeleteEntity(entity)
    vehicles.UnregisterVehicleEntity(netId)

    vehicle.stored = true
    vehicles.Repository.Save(vehicle)
    vehicles.RemoveVehicleBlipForAll(vehicle)
    refreshSummary(vehicle)

    player:Notify(i18n('vehicle_stored') ~= 'vehicle_stored' and i18n('vehicle_stored') or 'Véhicule rangé au garage.')
end)

m:OnNet('updateVehicleName', function(playerId, vehicleId, newName)
    local player = SEED.GetPlayer(playerId)
    local vehicle = player and vehicleMod().Repository.Get(vehicleId)

    if not vehicle or not vehicle:IsOwnedByCharacter(player:GetCharacterId()) or type(newName) ~= 'string' then
        return
    end

    newName = newName:gsub('[%c<>]', ''):gsub('^%s+', ''):gsub('%s+$', '')

    if #newName == 0 or utf8.len(newName) == nil or utf8.len(newName) > NAME_MAX_LENGTH then
        return
    end

    vehicle.name = newName
    vehicleMod().Repository.Save(vehicle)
    refreshSummary(vehicle)
end)

if not SEED.GetItem('key') then
    SEED.RegisterItem('key', 'Clé de véhicule', {
        category = 'misc',
        icon = 'key',
        weight = 0.05,
        isUnique = true,
        description = 'Ouvre et ferme un véhicule.',
    })
end

local function payCash(player, amount, reason)
    if amount <= 0 then
        return true
    end

    if not player:HasEnoughCurrency('cash', amount) then
        player:Notify(i18n('billing_error_not_enough_money') ~= 'billing_error_not_enough_money' and i18n('billing_error_not_enough_money') or "Vous n'avez pas assez d'argent.")
        return false
    end

    return player:RemoveCurrency('cash', amount, reason) ~= false
end

m:OnNet('createVehicleKey', function(playerId, _, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local vehicle = player and vehicleMod().Repository.Get(vehicleId)

    if not vehicle or not canUseVehicle(player, vehicle) then
        return
    end

    if not payCash(player, scaled(CFG.KeyCreationPrice or 250), 'vehicle_key') then
        return
    end

    player:AddItem('key', 1, {
        lockId = vehicle:GetLockId(),
        label = ('%s (%s)'):format(vehicle:GetDisplayName(), vehicle.plate),
        plate = vehicle.plate,
    })

    player:Notify(('Clé créée pour %s (%s).'):format(vehicle:GetDisplayName(), vehicle.plate))
end)

m:OnNet('updateVehicleLock', function(playerId, _, vehicleId)
    local player = SEED.GetPlayer(playerId)
    local vehicles = vehicleMod()
    local vehicle = player and vehicles.Repository.Get(vehicleId)

    if not vehicle or not canUseVehicle(player, vehicle) then
        return
    end

    if not payCash(player, scaled(CFG.UpdateLockPrice or 500), 'vehicle_lock') then
        return
    end

    vehicle.extra = vehicle.extra or {}
    vehicle.extra.lockId = DB.GenerateId()
    vehicles.Repository.Save(vehicle)

    local entity = liveEntityOf(vehicle)
    if entity then
        Entity(entity).state:set('lockId', vehicle:GetLockId(), true)
    end

    player:Notify(('Serrure changée pour %s : les anciennes clés ne marchent plus.'):format(vehicle.plate))
end)

m:OnNetCb('autoRepairVehicle', function(playerId, reply, vehicleId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local vehicles = vehicleMod()
    local vehicle = player and vehicles.Repository.Get(vehicleId)
    local payment = paymentMod()

    if not vehicle or not canUseVehicle(player, vehicle) or not payment then
        return reply(false)
    end

    if stateOf(vehicle) ~= 'impound' or not needsRepair(vehicle) or repairTimeLeft(vehicle) then
        return reply(false)
    end

    local paid, err = payment.Charge(player, scaled(CFG.AutoRepairPrice or 5000), tonumber(paymentMethod), { reason = 'impound_repair' })

    if not paid then
        player:Notify(i18n(err or 'generic_error'))
        return reply(false)
    end

    vehicle.extra = vehicle.extra or {}
    vehicle.extra.garageRepairAt = os.time()
    vehicle.props = vehicle.props or {}
    vehicle.props.engineHealth = 1000.0
    vehicle.props.bodyHealth = 1000.0
    vehicle.damages = {}
    vehicles.Repository.Save(vehicle)
    refreshSummary(vehicle)

    reply(true, CFG.AutoRepairTime or 3600)
end)

m:OnNet('getVehicleBack', function(playerId, paymentMethod, vehicleId, outIndex, _, _, poundId)
    local player = SEED.GetPlayer(playerId)
    local node = player and getNode('impounds', poundId)
    local vehicles = vehicleMod()
    local vehicle = node and vehicles.Repository.Get(vehicleId)
    local payment = paymentMod()

    if not vehicle or not payment or not canUseVehicle(player, vehicle) or not isNear(player, node, GARAGE_REACH) then
        return
    end

    if stateOf(vehicle) ~= 'impound' then
        return player:Notify("Ce véhicule n'est pas à la fourrière.")
    end

    local left = repairTimeLeft(vehicle)
    if left and left > 0 then
        return player:Notify(('Réparation en cours, encore %s.'):format(SEED.SecondsToLocalizedString and SEED.SecondsToLocalizedString(left) or (left .. ' s')))
    end

    if needsRepair(vehicle) then
        return player:Notify('Le moteur est hors service : faites-le réparer d\'abord.')
    end

    local coords = outCoordsAt(node.outCoords, outIndex)
    if not coords then
        return player:Notify('Aucun emplacement de sortie disponible.')
    end

    local fee = impoundFeeOf(vehicle)
    local paid, err = payment.Charge(player, fee, tonumber(paymentMethod), { reason = 'impound' })

    if not paid then
        return player:Notify(i18n(err or 'generic_error'))
    end

    local entity = liveEntityOf(vehicle)
    if entity then
        DeleteEntity(entity)
        vehicles.UnregisterVehicleEntity(vehicles.ActiveVehiclesByDoc[vehicle.id])
    end

    if not spawnOwnedVehicle(player, vehicle, coords) then
        player:AddCurrency('cash', fee, 'impound_refund')
        return player:Notify(i18n('generic_error'))
    end

    player:Notify(('Véhicule récupéré (%s).'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(fee, 'cash', true) or (fee .. ' $')))
end)

function m.ImpoundVehicle(netId)
    local vehicles = vehicleMod()
    local vehicle, entity = vehicles.GetOwnedFromNetId(netId)

    if not vehicle then
        return false
    end

    if entity then
        DeleteEntity(entity)
    end

    vehicles.UnregisterVehicleEntity(netId)
    vehicle.stored = false
    vehicle.extra = vehicle.extra or {}
    vehicle.extra.impounded = true
    vehicles.Repository.Save(vehicle)
    vehicles.RemoveVehicleBlipForAll(vehicle)
    refreshSummary(vehicle)

    return true
end

SEED.AddCommand('fourriere', function(playerId, args, player, reply)
    local vehicle = GetVehiclePedIsIn(player:GetPed(), false)

    if vehicle == 0 then
        local coords = player:GetCoords()
        local closest, best = 0, 6.0

        for _, entity in ipairs(GetAllVehicles()) do
            local distance = #(GetEntityCoords(entity) - coords)

            if distance < best then
                closest, best = entity, distance
            end
        end

        vehicle = closest
    end

    if vehicle == 0 then
        return reply('Aucun véhicule à moins de 6 m.')
    end

    if m.ImpoundVehicle(NetworkGetNetworkIdFromEntity(vehicle)) then
        reply('Véhicule envoyé à la fourrière.')
    else
        DeleteEntity(vehicle)
        reply("Véhicule sans propriétaire : supprimé.")
    end
end, { help = 'Envoie le véhicule (le vôtre ou le plus proche) à la fourrière' }, { permission = 'access_admin_menu' })

SEED.AddCommand('givecar', function(playerId, args, player, reply)
    local model = type(args[1]) == 'string' and args[1]:lower() or nil
    local targetId = tonumber(args[2]) or playerId
    local target = SEED.GetPlayer(targetId)
    local vehicles = vehicleMod()

    if not model or model == '' then
        return reply('Usage : /givecar <modèle> [id joueur] [plaque]   (ex : /givecar sultan 3)')
    end

    if not target or not target:GetCharacterId() then
        return reply(('Joueur %s introuvable (ou pas encore en jeu).'):format(tostring(targetId)))
    end

    local plate = type(args[3]) == 'string' and args[3] or nil
    local vehicle = vehicles.GiveOwnedVehicle(target, model, plate and { plate = plate } or nil, {
        plate = plate,
        purchaseOrigin = vehicles.OwnedVehiclePurchaseOrigin and vehicles.OwnedVehiclePurchaseOrigin.GIVE or nil,
    })

    if not vehicle then
        return reply(('Impossible de donner « %s ».'):format(model))
    end

    reply(('%s (%s) donné à %s : il est dans ses garages.'):format(model, vehicle.plate, target:GetName() or tostring(targetId)))

    if target ~= player then
        target:Notify(('Vous avez reçu un véhicule : %s (%s). Il vous attend au garage.'):format(model, vehicle.plate))
    end
end, { help = 'Donne un véhicule (rangé au garage) : /givecar <modèle> [id joueur] [plaque]' }, { permission = 'access_admin_menu' })

local function plain(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = v.w and (v.w + 0.0) or nil }
end

local function headingTo(from, to)
    return (math.deg(math.atan(-(to.x - from.x), to.y - from.y)) + 360.0) % 360.0
end

local function squareAround(c, half)
    return {
        { x = c.x - half, y = c.y - half, z = c.z + 0.0 },
        { x = c.x + half, y = c.y - half, z = c.z + 0.0 },
        { x = c.x + half, y = c.y + half, z = c.z + 0.0 },
        { x = c.x - half, y = c.y + half, z = c.z + 0.0 },
    }
end

local DEFAULT_GARAGES <const> = {
    { label = 'Parking central (Pillbox)', ped = vector3(215.95, -809.70, 30.73), out = vector4(234.19, -787.07, 30.19, 159.6) },
    { label = 'Parking du motel', ped = vector3(273.43, -343.99, 44.91), out = vector4(270.94, -342.96, 43.97, 161.5) },
    { label = 'Parking San Andreas', ped = vector3(-330.01, -780.33, 33.96), out = vector4(-341.57, -767.45, 33.97, 92.5) },
    { label = 'Parking Spanish Avenue', ped = vector3(-1160.86, -741.41, 19.63), out = vector4(-1163.88, -749.32, 18.42, 35.5) },
    { label = 'Parking Caesars', ped = vector3(69.84, 12.60, 68.96), out = vector4(73.21, 10.72, 68.83, 163.5) },
    { label = 'Parking Little Seoul', ped = vector3(-453.70, -786.78, 30.56), out = vector4(-472.39, -787.71, 30.14, 180.5) },
    { label = 'Parking Laguna', ped = vector3(364.37, 297.83, 103.49), out = vector4(375.09, 294.66, 102.84, 164.0) },
    { label = "Parking de l'aéroport", ped = vector3(-796.86, -2024.85, 8.88), out = vector4(-800.41, -2016.53, 9.32, 48.5) },
    { label = 'Parking de la plage', ped = vector3(-1185.32, -1500.64, 4.38), out = vector4(-1188.14, -1487.95, 4.37, 123.5) },
    { label = 'Parking du port', ped = vector3(165.75, -3227.20, 5.89), out = vector4(168.34, -3236.10, 5.43, 272.0) },
    { label = 'Parking Harmony', ped = vector3(1137.77, 2663.54, 37.90), out = vector4(1137.69, 2673.61, 37.90, 359.5) },
    { label = 'Parking Sandy Shores', ped = vector3(1726.90, 3710.38, 34.26), out = vector4(1730.31, 3711.07, 34.20, 20.5) },
    { label = 'Parking Paleto Bay', ped = vector3(107.32, 6611.77, 31.98), out = vector4(110.84, 6607.82, 31.86, 265.3) },
    { label = 'Port de plaisance (bateaux)', type = 2, ped = vector3(-794.66, -1510.83, 1.60), out = vector4(-793.58, -1501.40, 0.12, 111.5) },
}

local function garageBlip(garageType, coords, label)
    local info = garageType == 2 and CFG.BoatBlip or garageType == 3 and CFG.AircraftBlip or CFG.Blip

    return {
        coords = { x = coords.x, y = coords.y, z = coords.z },
        sprite = info and info.sprite or 50,
        label = info and info.name or label,
        scale = 0.7,
        colour = 3,
        alpha = 255,
        display = 4,
        shortRange = true,
    }
end

local function buildGarages()
    local list = {}

    for _, garage in ipairs(DEFAULT_GARAGES) do
        local garageType = garage.type or m.GARAGES_TYPES.CAR
        local out = garage.out

        list[#list + 1] = {
            label = garage.label,
            values = {
                npc = {
                    model = garageType == 2 and 's_m_y_baywatch_01' or 's_m_y_valet_01',
                    name = 'Voiturier',
                    props = {},
                    coords = { x = garage.ped.x, y = garage.ped.y, z = garage.ped.z - 1.0, w = headingTo(garage.ped, out) },
                },
                type = garageType,
                vehiclePreviewCoords = plain(out),
                parkingZone = squareAround(out, garageType == 2 and 12.0 or 8.0),
                outCoords = { plain(out) },
                blip = garageBlip(garageType, garage.ped, garage.label),
            },
        }
    end

    return list
end

local IMPOUND_LABELS <const> = { 'Fourrière', 'Fourrière (bateaux)', 'Fourrière (aérienne)' }

local function buildImpounds()
    local list = {}

    for i, pound in ipairs(CFG.Pounds or {}) do
        local poundType = pound.type or m.IMPOUNDS_TYPES.CAR
        local info = poundType == 2 and CFG.BoatImpoundBlip or poundType == 3 and CFG.AircraftImpoundBlip or CFG.ImpoundBlip
        local outs = {}

        for _, out in ipairs(pound.outCoords or {}) do
            outs[#outs + 1] = plain(out)
        end

        local c = pound.ped.coords

        list[#list + 1] = {
            label = ('%s %d'):format(IMPOUND_LABELS[poundType] or 'Fourrière', i),
            values = {
                npc = {
                    model = pound.ped.model,
                    name = 'Fourrière',
                    props = {},
                    coords = plain(c),
                },
                type = poundType,
                outCoords = outs,
                blip = {
                    coords = { x = c.x + 0.0, y = c.y + 0.0, z = c.z + 0.0 },
                    sprite = info and info.sprite or 67,
                    label = info and info.name or 'Fourrière',
                    scale = 0.7,
                    colour = 17,
                    alpha = 255,
                    display = 4,
                    shortRange = true,
                },
            },
        }
    end

    return list
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000
    local heists = Modules.Get('heists-handler-gta5')

    while (not heists or not heists.SeedEditorNodes) and GetGameTimer() < deadline do
        Wait(500)
        heists = Modules.Get('heists-handler-gta5')
    end

    if not heists or not heists.SeedEditorNodes then
        IO.Warn('garages: default garages not added (heists-handler-gta5 missing)')
        return
    end

    heists.SeedEditorNodes('garages_default_v1', 'Garages publics', 'garages', buildGarages)
    heists.SeedEditorNodes('impounds_default_v1', 'Fourrières', 'impounds', buildImpounds)

    Wait(20000)

    if not DB.Get('heists_seed', 'garages_wipe_v1') then
        local editor = Modules.Get('world-editor')
        local removed = {}

        for id, record in pairs(editor.Store.nodes) do
            if record.nodeType == 'garages' or record.nodeType == 'impounds' then
                removed[#removed + 1] = { id = id, nodeType = record.nodeType }
            end
        end

        for _, entry in ipairs(removed) do
            local ok, err = pcall(editor.Store.DeleteNodeRecord, entry.id)

            if not ok then
                IO.Warn(('garages: node %s not removed: %s'):format(entry.id, tostring(err)))
            end
        end

        editor.Init.Invalidate('garages')
        editor.Init.Invalidate('impounds')
        pcall(editor.Sync.Nodes, nil, removed, nil)

        local left = #(editor.Store.GetNodesOfType('garages') or {}) + #(editor.Store.GetNodesOfType('impounds') or {})
        IO.Info(('garages: %d garage(s)/impound(s) removed, %d left'):format(#removed, left))

        DB.Set('heists_seed', 'garages_wipe_v1', { id = 'garages_wipe_v1', at = os.time(), removed = #removed })
        DB.Set('heists_seed', 'impounds_cleanup_v2', { id = 'impounds_cleanup_v2', at = os.time(), removed = 0 })
    end
end)

m:OnStart(function()
    IO.Debug('garages-gta5: server ready')
end)

m.GetOwnedVehicleState = stateOf
m.SpawnOwnedVehicle = spawnOwnedVehicle
m.GetImpoundFee = impoundFeeOf
m.NeedsGarageRepair = needsRepair
m.GetGarageCenter = nodeCenter
m.CanUseOwnedVehicle = canUseVehicle
