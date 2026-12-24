local m = Modules.Get("properties-gta5")

if not m then
    return
end

local CFG = m:CFG()

local PT <const> = m.PropertyType
local PS <const> = m.PropertyState
local PZ <const> = m.PropertyZone
local PPP <const> = m.PropertyPlayerPermission
local PIS <const> = m.PropertyInvitationState
local PRR <const> = m.PropertyRelevantReasons

local COLLECTION <const> = 'properties'
local RECONNECT_COLLECTION <const> = 'properties_reconnect'
local FIRST_BUCKET <const> = 70000
local DAY <const> = 24 * 60 * 60
local INVITATION_DURATION <const> = 5 * 60

local function societyMod() return Modules.Get('society') end
local function inventoryMod() return Modules.Get('inventory') end
local function worldEditor() return Modules.Get('world-editor') end
local function vehicleMod() return Modules.Get('vehicle') end
local function jobsbuilder() return Modules.Get('jobsbuilder') end
local function paymentMod() return Modules.Get('payment-gateway-gta5') end

m.Properties = m.Properties or {}

local properties = m.Properties
local loaded = false

local inside = {}
local initialized = {}
local invitations = {}
local buckets = {}
local nextBucket = FIRST_BUCKET
local pinTries = {}
local rings = {}

local function now()
    return os.time()
end

local function plainCoords(v)
    if v == nil then
        return nil
    end

    local t = type(v)

    if t == 'vector4' then
        return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = v.w + 0.0 }
    end

    if t == 'vector3' then
        return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = 0.0 }
    end

    if t == 'table' and tonumber(v.x) and tonumber(v.y) and tonumber(v.z) then
        return { x = tonumber(v.x) + 0.0, y = tonumber(v.y) + 0.0, z = tonumber(v.z) + 0.0, w = (tonumber(v.w) or 0.0) + 0.0 }
    end

    return nil
end

local function toVec4(t)
    t = plainCoords(t)
    return t and vector4(t.x, t.y, t.z, t.w) or nil
end

local function toVec3(t)
    t = plainCoords(t)
    return t and vector3(t.x, t.y, t.z) or nil
end

local function plainVec3(v)
    local t = plainCoords(v)
    return t and { x = t.x, y = t.y, z = t.z } or nil
end

local function getPlayer(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and player:GetCharacter() then
        return player
    end

    return nil
end

local function isStaff(player)
    return player ~= nil and (player:IsOwner() or player:HasPermission('manage_properties'))
end

local function characterName(player)
    local ok, name = pcall(function() return player:GetFullName() end)

    if ok and type(name) == 'string' and name ~= '' then
        return name
    end

    return ('#' .. tostring(player.source))
end

m.CharacterName = characterName

local function bucketOf(propertyId)
    local bucket = buckets[propertyId]

    if not bucket then
        bucket = nextBucket
        nextBucket = nextBucket + 1
        buckets[propertyId] = bucket
    end

    return bucket
end

local function setBucket(playerId, bucket)
    if SetPlayerRoutingBucket then
        SetPlayerRoutingBucket(playerId, bucket)
    end

    local player = SEED.GetPlayer(playerId)
    if player and player.SetSession then
        pcall(player.SetSession, player, 'routingBucket', bucket)
    end
end

local function save(property)
    property.updatedAt = now()
    DB.Set(COLLECTION, property.id, property)
end

local interiorsCache, interiorsCacheAt = nil, 0

local function buildInterior(node)
    local zones = {}

    if node.doorCoords then zones[PZ.DOOR] = toVec4(node.doorCoords) end
    if node.stashCoords then zones[PZ.STASH] = toVec3(node.stashCoords) end
    if node.clothesCoords then zones[PZ.CLOTHES] = toVec3(node.clothesCoords) end
    if node.manageCoords then zones[PZ.MANAGE] = toVec3(node.manageCoords) end

    return {
        nodeId = node.nodeId,
        interiorId = node.interiorId,
        label = node.label,
        price = tonumber(node.price) or 0,
        rentPrice = tonumber(node.rentPrice),
        linkedToInterior = node.linkedToInterior,
        eligibleTypes = node.eligibleTypes or {},
        maxPlants = tonumber(node.maxPlants) or 0,
        canBeAttacked = node.canBeAttacked == true,
        zones = zones,
        extra = {
            stashCapacity = tonumber(node.stashCapacity),
            stashSlots = tonumber(node.stashSlots),
            privateStashSlots = tonumber(node.privateStashSlots),
            illegalSlots = tonumber(node.illegalSlots),
            maxVehicles = tonumber(node.maxVehicles) or 0,
            floors = node.floors,
            searchSpots = node.searchSpots,
            loader = node.loader,
            ipls = node.ipls,
        },
    }
end

local function getInteriors()
    if interiorsCache and (GetGameTimer() - interiorsCacheAt) < 5000 then
        return interiorsCache
    end

    local list = {}
    local editor = worldEditor()

    if editor and editor.GetNodesOfType then
        for _, node in ipairs(editor.GetNodesOfType('property-interiors') or {}) do
            if not node.nodeDisabled and node.interiorId then
                list[node.interiorId] = buildInterior(node)
            end
        end
    end

    interiorsCache, interiorsCacheAt = list, GetGameTimer()
    return list
end

function m.GetInteriorCfg(interiorId)
    if not interiorId then
        return nil
    end

    return getInteriors()[interiorId]
end

local function isEligible(interior, propertyType)
    for _, t in ipairs(interior.eligibleTypes or {}) do
        if tonumber(t) == propertyType then
            return true
        end
    end

    return false
end

local function getHost(property)
    if property.extra.hostId then
        return properties[property.extra.hostId]
    end

    return nil
end

local function getHolderSource(property)
    return getHost(property) or property
end

local function getChildren(propertyId)
    local list = {}

    for _, property in pairs(properties) do
        if property.extra.parentId == propertyId then
            list[#list + 1] = property
        end
    end

    return list
end

local function getPermission(player, property)
    if not player or not property then
        return PPP.GUEST
    end

    local characterId = player:GetCharacterId()
    local character = player:GetCharacter()

    if property.extra.buildingId then
        local best = PPP.GUEST

        for _, apartment in ipairs(getChildren(property.extra.buildingId)) do
            local perm = getPermission(player, apartment)
            if perm >= PPP.ROOMMATE and perm > best then
                best = PPP.MEMBER
            end
        end

        return best, best >= PPP.MEMBER and PRR.OWNER or nil
    end

    local source = getHolderSource(property)
    local holder = source.holder

    if holder then
        if holder.type == 'character' and holder.id == characterId then
            return PPP.OWNER, PRR.OWNER
        end

        if holder.type == 'society' then
            local society = societyMod()
            local grade = society and character and society.GetMemberGrade(character, holder.id)

            if grade then
                if grade.type == 'boss' then
                    return PPP.OWNER, PRR.SOCIETY_MEMBER
                end

                return PPP.MEMBER, PRR.SOCIETY_MEMBER
            end
        end
    end

    if characterId and source.roomMates and source.roomMates[characterId] then
        return PPP.ROOMMATE, PRR.ROOMMATE
    end

    return PPP.GUEST, nil
end

m.GetPlayerPermission = getPermission

local function rentalInfo(property)
    local source = getHolderSource(property)
    local rental = source.rental

    if not rental or not rental.expiresAt then
        return nil, nil, nil
    end

    local diff = rental.expiresAt - now()
    local days = diff >= 0 and math.ceil(diff / DAY) or math.floor(diff / DAY)

    return os.date('%d/%m/%Y %H:%M', rental.expiresAt), days, diff < 0
end

local function getEntranceCoords(property)
    if property.extra.coords then
        return property.extra.coords
    end

    local parent = property.extra.parentId and properties[property.extra.parentId]
    return parent and parent.extra.coords or nil
end

local function buildPublic(property)
    return {
        id = property.id,
        type = property.type,
        coords = toVec4(getEntranceCoords(property)) or vector4(0.0, 0.0, 0.0, 0.0),
        rpId = property.extra.rpId,
        vehicleOutCoords = toVec4(property.extra.vehicleOutCoords),
        parentId = property.extra.parentId,
        linked = property.extra.hostId ~= nil,
        shared = property.extra.buildingId ~= nil,
        hasSearchSpots = false,
    }
end

local function buildPublicMap()
    local map = {}

    for id, property in pairs(properties) do
        map[id] = buildPublic(property)
    end

    return map
end

local function buildRelevantQueue(player)
    local queue = {}

    for id, property in pairs(properties) do
        local perm, reason = getPermission(player, property)

        if perm >= PPP.ROOMMATE and reason and property.type ~= PT.APARTMENT then
            queue[#queue + 1] = { id = id, state = reason }
        elseif perm >= PPP.ROOMMATE and reason and property.extra.parentId then
            queue[#queue + 1] = { id = property.extra.parentId, state = reason }
        end
    end

    return queue
end

local function forEachReadyPlayer(fn)
    for playerId in pairs(initialized) do
        local player = SEED.GetPlayer(playerId)

        if player and player:GetCharacter() then
            fn(player)
        else
            initialized[playerId] = nil
        end
    end
end

local function refreshRelevant(player)
    if player and initialized[player.source] then
        m:EmitClient('syncRelevantProperties', player.source, buildRelevantQueue(player))
    end
end

local function refreshRelevantForAll()
    forEachReadyPlayer(refreshRelevant)
end

local function stashIds(property, characterId)
    return 'property_stash_' .. property.id, ('property_private_%s_%s'):format(property.id, tostring(characterId))
end

local function vehicleSlot(property, index)
    local interior = m.GetInteriorCfg(property.extra.interiorId)
    local floor = interior and interior.extra.floors and interior.extra.floors[1]
    local base = floor and (plainCoords(floor.fromOutCoords) or plainCoords(floor.coords))

    if not base then
        return vector3(0.0, 0.0, 0.0), 0.0
    end

    local heading = math.rad(base.w or 0.0)
    local right = vector3(math.cos(heading), math.sin(heading), 0.0)
    local forward = vector3(-math.sin(heading), math.cos(heading), 0.0)

    local column = math.ceil(index / 2)
    local side = (index % 2 == 1) and 1 or -1
    local row = math.floor((column - 1) / 4)
    local offset = right * (side * 3.5 * (((column - 1) % 4) + 1)) + forward * (row * 7.0)

    return vector3(base.x, base.y, base.z) + offset, base.w or 0.0
end

local function buildVehicles(property)
    local list = {}

    for i, parked in ipairs(property.vehicles or {}) do
        local coords, heading = vehicleSlot(property, i)

        list[#list + 1] = {
            id = parked.id,
            model = parked.model,
            props = parked.props or {},
            coords = coords,
            heading = heading,
        }
    end

    return list
end

local function buildFurnitures(property)
    local list = {}

    for _, f in ipairs(property.furnitures or {}) do
        list[#list + 1] = {
            id = f.id,
            object = f.object,
            position = toVec3(f.position) or vector3(0.0, 0.0, 0.0),
            rotation = toVec3(f.rotation) or vector3(0.0, 0.0, 0.0),
            scale = toVec3(f.scale) or vector3(1.0, 1.0, 1.0),
        }
    end

    return list
end

local function buildRoomMates(property)
    local source = getHolderSource(property)
    local list = {}

    for characterId, name in pairs(source.roomMates or {}) do
        list[#list + 1] = { id = characterId, characterId = characterId, name = type(name) == 'string' and name or tostring(characterId) }
    end

    return list
end

local function hasPassages(property)
    if property.extra.garageId or property.extra.hostId or property.extra.buildingId then
        return true
    end

    local parent = property.extra.parentId and properties[property.extra.parentId]
    return parent ~= nil and parent.extra.sharedGarageId ~= nil
end

m.ClientDataProviders = m.ClientDataProviders or {}

function m.AddClientDataProvider(name, fn)
    m.ClientDataProviders[name] = fn
end

local buildBaseClientData

local function buildClientData(property, player)
    local data = buildBaseClientData(property, player)

    data.seedPlants = { plants = {}, furnitures = {} }
    data.cokeSpots = {}
    data.largeTank = {}
    data.fridge = { trays = {}, temperature = 0 }
    data.tables = {}
    data.isSimmeringActive = false
    data.simmeringDuration = 0

    for name, provider in pairs(m.ClientDataProviders) do
        local ok, err = pcall(provider, property, data, player)
        if not ok then
            IO.Warn(('[properties] client data provider %s: %s'):format(name, tostring(err)))
        end
    end

    return data
end

buildBaseClientData = function(property, player)
    local readable, days, expired = rentalInfo(property)
    local publicId, privateId = stashIds(property, player and player:GetCharacterId())

    return {
        id = property.id,
        type = property.type,
        state = property.state,
        parentId = property.extra.parentId,
        extra = {
            rpId = property.extra.rpId,
            coords = toVec3(getEntranceCoords(property)),
            interiorId = property.extra.interiorId,
            vehicleOutCoords = toVec4(property.extra.vehicleOutCoords),
        },
        inventoryId = publicId,
        privateInventoryId = privateId,
        furnitures = buildFurnitures(property),
        vehicles = buildVehicles(property),
        roomMates = buildRoomMates(property),
        readableExpirationDate = readable,
        expirationDaysRemaining = days,
        expired = expired,
        hasPassages = hasPassages(property),
    }
end

local function buildAgencyData(property)
    local readable, days, expired = rentalInfo(property)
    local source = getHolderSource(property)
    local garage = property.extra.garageId and properties[property.extra.garageId]
    local sharedGarage = property.extra.sharedGarageId and properties[property.extra.sharedGarageId]

    return {
        id = property.id,
        type = property.type,
        ownerId = property.ownerId,
        state = property.state,
        hasHolder = source.holder ~= nil,
        holderName = source.holder and source.holder.name or nil,
        readableExpirationDate = readable,
        expirationDaysRemaining = days,
        expired = expired,
        extra = {
            rpId = property.extra.rpId,
            coords = toVec3(getEntranceCoords(property)),
            interiorId = property.extra.interiorId,
            parentId = property.extra.parentId,
            capacity = property.extra.capacity,
            garageId = property.extra.garageId,
            sharedGarageId = property.extra.sharedGarageId,
            buildingId = property.extra.buildingId,
            hostId = property.extra.hostId,
            garageInteriorId = (garage or sharedGarage) and (garage or sharedGarage).extra.interiorId or nil,
            canBeAttacked = property.extra.canBeAttacked,
        },
    }
end

m.BuildAgencyData = buildAgencyData

local function agencyMembers(societyId)
    local society = societyMod()
    return (society and societyId and society.GetOnlineMembers(societyId)) or {}
end

local function pushAgency(property)
    local jb = jobsbuilder()
    if not jb or not property.ownerId then
        return
    end

    local data = buildAgencyData(property)

    for _, member in ipairs(agencyMembers(property.ownerId)) do
        jb:EmitClient('realestate:cacheProperty', member.source, data)
    end
end

local function removeFromAgency(property)
    local jb = jobsbuilder()
    if not jb or not property.ownerId then
        return
    end

    for _, member in ipairs(agencyMembers(property.ownerId)) do
        jb:EmitClient('realestate:uncacheProperty', member.source, property.id)
    end
end

function m.SendAgencyCache(player)
    local jb = jobsbuilder()
    local character = player and player:GetCharacter()
    if not jb or not character then
        return
    end

    local societyIds = {}
    for _, entry in ipairs(character.societies or {}) do
        societyIds[entry.id] = true
    end

    local list = {}
    for _, property in pairs(properties) do
        if property.ownerId and societyIds[property.ownerId] then
            list[#list + 1] = buildAgencyData(property)
        end
    end

    jb:EmitClient('realestate:refreshPropertiesCache', player.source, list)
end

local function buildValidation(property)
    local society = societyMod()
    local owner = society and property.ownerId and society.GetSociety(property.ownerId)

    return {
        id = property.id,
        type = property.type,
        ownerPropertyName = owner and (owner.label or owner.name) or nil,
        extra = {
            rpId = property.extra.rpId,
            coords = toVec3(getEntranceCoords(property)),
            interiorId = property.extra.interiorId,
        },
    }
end

local function forEachValidator(fn)
    forEachReadyPlayer(function(player)
        if player:IsOwner() or player:HasPermission('manage_properties') then
            fn(player)
        end
    end)
end

local function sendValidations(player)
    local jb = jobsbuilder()
    if not jb then
        return
    end

    local list = {}
    for _, property in pairs(properties) do
        if property.state == PS.UNDER_CONSTRUCTION then
            list[#list + 1] = buildValidation(property)
        end
    end

    jb:EmitClient('realestate:refreshPropertiesToValidate', player.source, list)
end

function m.NotifyValidators(property)
    local jb = jobsbuilder()
    if not jb then
        return
    end

    local data = buildValidation(property)

    forEachValidator(function(player)
        jb:EmitClient('realestate:cachePropertyToValidate', player.source, data)
    end)
end

function m.UnnotifyValidators(propertyId)
    local jb = jobsbuilder()
    if not jb then
        return
    end

    forEachValidator(function(player)
        jb:EmitClient('realestate:uncachePropertyToValidate', player.source, propertyId)
    end)
end

m.GetChildren = getChildren
m.PlainCoords = plainCoords
m.IsInteriorEligible = isEligible
m.RefreshRelevantForAll = refreshRelevantForAll

local function broadcastAdded(property)
    local data = buildPublic(property)

    forEachReadyPlayer(function(player)
        m:EmitClient('propertyAdded', player.source, property.id, data)
    end)
end

local function broadcastMoved(property)
    local data = buildPublic(property)

    forEachReadyPlayer(function(player)
        m:EmitClient('propertyMoved', player.source, property.id, data)
    end)
end

local function playersInside(propertyId)
    local list = {}

    for playerId, state in pairs(inside) do
        if state.propertyId == propertyId then
            list[#list + 1] = playerId
        end
    end

    return list
end

m.GetPlayersInside = playersInside

function m.GetPlayerInside(playerId)
    return inside[playerId]
end

local function setOutside(playerId)
    inside[playerId] = nil
    setBucket(playerId, 0)
end

local function kickPlayer(playerId)
    setOutside(playerId)
    m:EmitClient('leaveProperty', playerId)
end

local function kickAll(propertyId, keepStaff)
    for _, playerId in ipairs(playersInside(propertyId)) do
        if not keepStaff or inside[playerId].permission ~= PPP.STAFF then
            kickPlayer(playerId)
        end
    end
end

function m.CreateProperty(data)
    local property = {
        id = data.id or DB.GenerateId(),
        type = data.type,
        state = data.state or PS.FOR_SALE,
        ownerId = data.ownerId,
        holder = data.holder,
        roomMates = {},
        furnitures = {},
        vehicles = {},
        extra = data.extra or {},
        createdAt = now(),
        createdBy = data.createdBy,
        paid = data.paid,
    }

    properties[property.id] = property
    save(property)

    broadcastAdded(property)
    pushAgency(property)

    return property
end

function m.GetProperty(propertyId)
    return properties[propertyId]
end

function m.GetAllProperties()
    return properties
end

function m.SaveProperty(property)
    save(property)
    pushAgency(property)
end

function m.DeleteProperty(propertyId)
    local property = properties[propertyId]
    if not property then
        return false
    end

    for _, child in ipairs(getChildren(propertyId)) do
        m.DeleteProperty(child.id)
    end

    for _, key in ipairs({ 'garageId', 'sharedGarageId' }) do
        local linkedId = property.extra[key]
        if linkedId and properties[linkedId] then
            m.DeleteProperty(linkedId)
        end
    end

    local host = getHost(property)
    if host then
        host.extra.garageId = nil
        save(host)
        pushAgency(host)
    end

    local building = property.extra.buildingId and properties[property.extra.buildingId]
    if building then
        building.extra.sharedGarageId = nil
        save(building)
        pushAgency(building)
    end

    kickAll(propertyId)

    properties[propertyId] = nil
    DB.Delete(COLLECTION, propertyId)

    forEachReadyPlayer(function(player)
        m:EmitClient('propertyRemoved', player.source, propertyId)
    end)

    removeFromAgency(property)

    local jb = jobsbuilder()
    if jb and property.state == PS.UNDER_CONSTRUCTION then
        forEachValidator(function(player)
            jb:EmitClient('realestate:uncachePropertyToValidate', player.source, propertyId)
        end)
    end

    refreshRelevantForAll()

    return true
end

function m.SetHolder(property, holder)
    property.holder = holder
    property.state = holder and PS.OCCUPIED or PS.FOR_SALE

    if not holder then
        property.roomMates = {}
        property.pin = nil
        invitations[property.id] = nil

        if property.rental then
            property.rental = { pricePerDay = property.rental.pricePerDay }
        end
    elseif property.rental then
        property.rental.startedAt = now()
        property.rental.expiresAt = now() + (CFG.PropertyDefaultLocationDuration or DAY)
    end

    property.holderSince = holder and now() or nil

    save(property)
    pushAgency(property)

    if property.extra.garageId and properties[property.extra.garageId] then
        pushAgency(properties[property.extra.garageId])
    end

    if not holder then
        kickAll(property.id, true)

        if property.extra.garageId then
            kickAll(property.extra.garageId, true)
        end
    end

    refreshRelevantForAll()
end

function m.MoveProperty(property, coords, streetName)
    property.extra.coords = plainCoords(coords)

    if streetName and streetName ~= '' then
        property.extra.streetPrefix = streetName
    end

    save(property)
    broadcastMoved(property)
    pushAgency(property)

    for _, child in ipairs(getChildren(property.id)) do
        broadcastMoved(child)
        pushAgency(child)
    end
end

function m.SetRental(property, enabled)
    if enabled then
        property.rental = { startedAt = now(), expiresAt = now() + (CFG.PropertyDefaultLocationDuration or DAY) }
    else
        property.rental = nil
    end

    save(property)
    pushAgency(property)
    m.RefreshRentalInside(property)
end

function m.AddRentalDays(property, days)
    local rental = property.rental
    if not rental then
        return false
    end

    rental.expiresAt = (rental.expiresAt or now()) + days * DAY
    save(property)
    pushAgency(property)
    m.RefreshRentalInside(property)

    return true
end

function m.RefreshRentalInside(property)
    local readable, days = rentalInfo(property)

    for _, playerId in ipairs(playersInside(property.id)) do
        m:EmitClient('refreshRenewedDate', playerId, readable, days)
    end
end

function m.GetRentalPricePerDay(property)
    local jb = jobsbuilder()

    if jb and jb.GetPropertyRentalPricePerDays then
        local ok, price = pcall(jb.GetPropertyRentalPricePerDays, buildAgencyData(property))
        if ok and tonumber(price) then
            return math.floor(price)
        end
    end

    local interior = m.GetInteriorCfg(property.extra.interiorId)
    return math.floor((interior and (interior.rentPrice or (interior.price / 120))) or 500)
end

local function ensureInventory(id, name, maxWeight, slots)
    local inventory = inventoryMod()
    if not inventory then
        return nil
    end

    local inv = inventory.GetInventory(id)
    if inv then
        return inv
    end

    return inventory.RegisterInventory(id, { name = name, maxWeight = maxWeight, slots = slots })
end

local function stashLimits(property, isPrivate)
    local interior = m.GetInteriorCfg(property.extra.interiorId)
    local extra = interior and interior.extra or {}

    if isPrivate then
        return CFG.PropertyPrivateStashMaxWeight or 100, extra.privateStashSlots or CFG.PropertyPrivateStashSlots or 30
    end

    return extra.stashCapacity or CFG.PropertyDefaultStashMaxWeight or 200, extra.stashSlots or CFG.PropertyDefaultStashSlots or 50
end

local function charge(player, amount, method, reason)
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return true
    end

    local payment = paymentMod()
    if payment and payment.Charge then
        return payment.Charge(player, amount, tonumber(method) or 1, { reason = reason })
    end

    if player:GetCurrency('cash') < amount then
        return false, 'billing_error_not_enough_money'
    end

    return player:RemoveCurrency('cash', amount, reason), nil
end

m.Charge = charge

local function loadAll()
    for id, document in pairs(DB.All(COLLECTION) or {}) do
        document.id = document.id or id
        document.extra = document.extra or {}
        document.roomMates = document.roomMates or {}
        document.furnitures = document.furnitures or {}
        document.vehicles = document.vehicles or {}
        properties[document.id] = document
    end

    for id, scripted in pairs(m.GetScriptedProperties() or {}) do
        if not properties[id] then
            properties[id] = {
                id = id,
                type = scripted.type or PT.BUILDING,
                state = scripted.state or PS.FOR_SALE,
                roomMates = {},
                furnitures = {},
                vehicles = {},
                extra = {
                    rpId = scripted.extra.rpId,
                    streetPrefix = scripted.extra.streetPrefix,
                    capacity = scripted.extra.capacity,
                    coords = plainCoords(scripted.extra.coords),
                    scriptedProperty = true,
                    showOwnedOnly = scripted.extra.showOwnedOnly,
                },
                createdAt = now(),
            }

            save(properties[id])
        end
    end

    loaded = true

    local count = 0
    for _ in pairs(properties) do count = count + 1 end
    IO.Info(('properties-gta5: %d propriété(s) chargée(s)'):format(count))
end

local function sendCache(player)
    while not loaded do
        Wait(100)
    end

    local src = player.source
    local reconnect = nil
    local characterId = player:GetCharacterId()
    local saved = characterId and DB.Get(RECONNECT_COLLECTION, tostring(characterId))

    if saved then
        DB.Delete(RECONNECT_COLLECTION, tostring(characterId))

        local property = properties[saved.propertyId]
        local perm = property and getPermission(player, property)

        if property and (perm >= PPP.MEMBER or (saved.permission == PPP.STAFF and isStaff(player))) then
            local permission = saved.permission == PPP.STAFF and PPP.STAFF or perm

            inside[src] = { propertyId = property.id, permission = permission, floorId = saved.floorId or 1 }
            setBucket(src, bucketOf(property.id))

            reconnect = {
                property = buildClientData(property, player),
                permission = permission,
                floorId = saved.floorId or 1,
            }
        else
            local coords = toVec4(saved.outCoords) or (property and toVec4(getEntranceCoords(property)))
            reconnect = coords and { outCoords = coords } or nil
        end
    end

    initialized[src] = true
    m:EmitClient('initializePropertiesCache', src, buildPublicMap(), buildRelevantQueue(player), reconnect)
end

SEED.On('player:characterSelected', function(player)
    if not loaded then
        m:EmitClient('initializePropertiesCache', player.source, {}, nil, nil)

        CreateThread(function()
            sendCache(player)
        end)

        return
    end

    local ok, err = pcall(sendCache, player)
    if not ok then
        IO.Warn(('properties-gta5: cache of %s failed: %s'):format(tostring(player.source), tostring(err)))
        m:EmitClient('initializePropertiesCache', player.source, {}, nil, nil)
    end

    CreateThread(function()
        Wait(2000)

        if player:GetCharacter() then
            m.SendAgencyCache(player)

            if isStaff(player) then
                sendValidations(player)
            end
        end
    end)
end)

SEED.On('player:dropped', function(player)
    local src = player and player.source
    if not src then
        return
    end

    local state = inside[src]
    local characterId = player.GetCharacterId and player:GetCharacterId()

    if state and characterId then
        local property = properties[state.propertyId]

        DB.Set(RECONNECT_COLLECTION, tostring(characterId), {
            propertyId = state.propertyId,
            permission = state.permission,
            floorId = state.floorId,
            outCoords = property and getEntranceCoords(property) or nil,
        })
    end

    inside[src] = nil
    initialized[src] = nil
    pinTries[src] = nil

    for _, ringers in pairs(rings) do
        ringers[src] = nil
    end
end)

local function getInvitationState(property, characterId)
    local list = invitations[property.id]
    local invitation = list and characterId and list[characterId]

    if not invitation then
        return nil
    end

    if invitation.expiresAt and invitation.expiresAt < now() then
        list[characterId] = nil
        return nil
    end

    return invitation.state
end

local function isEmergencyService(player)
    local jb = jobsbuilder()
    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        local schema = entry.schemaName or entry.schema

        if schema == 'police' or schema == 'firefighter' then
            return true
        end
    end

    return false
end

m:OnNetCb('openPropertyPublicMenu', function(playerId, reply, propertyId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]

    if not player or not property then
        return reply(0x1)
    end

    local permission = getPermission(player, property)
    local invitation = getInvitationState(getHolderSource(property), player:GetCharacterId())
    local emergency = property.emergencyUntil ~= nil and property.emergencyUntil > now() and isEmergencyService(player)

    reply(nil, invitation, permission, emergency)
end)

m:OnNetCb('requestChildProperties', function(playerId, reply, propertyId)
    local player = getPlayer(playerId)
    local building = properties[propertyId]

    if not player or not building then
        return reply(0x1)
    end

    local freeRoom = CFG.PropertyFreeRoom
    if freeRoom and freeRoom.buildingId == propertyId then
        local characterId = player:GetCharacterId()
        local hasRoom = false

        for _, apartment in ipairs(getChildren(propertyId)) do
            if apartment.holder and apartment.holder.type == 'character' and apartment.holder.id == characterId then
                hasRoom = true
                break
            end
        end

        if not hasRoom and characterId then
            local interiorId = freeRoom.interior

            if not m.GetInteriorCfg(interiorId) then
                interiorId = 'apt_low'
            end

            if m.GetInteriorCfg(interiorId) then
                local number = #getChildren(propertyId) + 1

                m.CreateProperty({
                    type = PT.APARTMENT,
                    state = PS.OCCUPIED,
                    holder = { type = 'character', id = characterId, name = characterName(player) },
                    extra = {
                        rpId = ('%d - %s'):format(number, building.extra.rpId or 'Appartement'),
                        parentId = propertyId,
                        interiorId = interiorId,
                        freeRoom = true,
                    },
                })

                refreshRelevant(player)
            end
        end
    end

    local list = {}

    for _, apartment in ipairs(getChildren(propertyId)) do
        local perm = getPermission(player, apartment)

        list[#list + 1] = {
            id = apartment.id,
            rpId = apartment.extra.rpId or apartment.id,
            type = apartment.type,
            interiorId = apartment.extra.interiorId,
            permission = perm,
            parentId = propertyId,
            coords = toVec4(getEntranceCoords(apartment)),
            linked = false,
            shared = false,
        }
    end

    reply(nil, list)
end)

local function enterInside(player, property, permission, floorId)
    inside[player.source] = { propertyId = property.id, permission = permission, floorId = floorId or 1 }
    setBucket(player.source, bucketOf(property.id))
end

local function storeVehicleOnEntry(player, property, netId)
    local vehicles = vehicleMod()
    if not vehicles then
        return 0xD
    end

    local vehicle, entity = vehicles.GetOwnedFromNetId(netId)
    if not vehicle or not entity or not vehicles.CanAccessVehicle(player, vehicle) then
        return 0xD
    end

    local interior = m.GetInteriorCfg(property.extra.interiorId)
    local maxVehicles = interior and interior.extra.maxVehicles or 0

    if #(property.vehicles or {}) >= maxVehicles then
        return 0xC
    end

    property.vehicles = property.vehicles or {}
    property.vehicles[#property.vehicles + 1] = {
        id = vehicle.id,
        model = vehicle.model,
        props = vehicle.props,
    }
    save(property)

    if SetEntityRoutingBucket then
        SetEntityRoutingBucket(entity, bucketOf(property.id))
    end

    CreateThread(function()
        Wait(3000)

        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end

        vehicles.UnregisterVehicleEntity(netId)
        vehicle.stored = true
        vehicle.extra = vehicle.extra or {}
        vehicle.extra.propertyId = property.id
        vehicles.Repository.Save(vehicle)

        local coords, heading = vehicleSlot(property, #property.vehicles)
        local parked = { id = vehicle.id, model = vehicle.model, props = vehicle.props or {}, coords = coords, heading = heading }

        for _, insideId in ipairs(playersInside(property.id)) do
            m:EmitClient('storeVehicle', insideId, parked)
        end
    end)

    return nil
end

m:OnNetCb('enterProperty', function(playerId, reply, propertyId, entryInfos)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    entryInfos = type(entryInfos) == 'table' and entryInfos or {}

    if not player or not property then
        return reply(0x1)
    end

    if entryInfos.burglary then
        return reply(0xF)
    end

    if not m.GetInteriorCfg(property.extra.interiorId) then
        return reply(0x5)
    end

    local permission = getPermission(player, property)

    if not entryInfos.asStaff then
        local entrance = toVec4(getEntranceCoords(property))
        local ped = GetPlayerPed(playerId)

        if entrance and ped and ped ~= 0 and #(GetEntityCoords(ped) - entrance.xyz) > 60.0 then
            return reply(0x1)
        end
    end

    if entryInfos.asStaff then
        if not isStaff(player) and not player:HasPermission('bypass_staff_mode') then
            return reply(0xB)
        end

        permission = PPP.STAFF
    elseif property.state == PS.UNDER_CONSTRUCTION then
        return reply(0xA)
    elseif property.state == PS.BEING_DESTROYED and permission < PPP.OWNER then
        return reply(0x3)
    elseif property.emergencyUntil and property.emergencyUntil > now() and isEmergencyService(player) and permission < PPP.MEMBER then
        permission = PPP.EMERGENCY_SERVICE
    elseif permission < PPP.MEMBER then
        local source = getHolderSource(property)

        if entryInfos.invited then
            if getInvitationState(source, player:GetCharacterId()) ~= PIS.GRANTED then
                return reply(0x6)
            end

            permission = PPP.GUEST
        elseif entryInfos.pinCode then
            local last = pinTries[playerId]
            if last and (GetGameTimer() - last) < (CFG.PropertyPinTryCooldown or 10000) then
                return reply(0x9)
            end

            if not source.pin or tostring(entryInfos.pinCode) ~= tostring(source.pin) then
                pinTries[playerId] = GetGameTimer()
                return reply(0x4)
            end

            permission = PPP.GUEST
        else
            return reply(0x8)
        end
    end

    if entryInfos.withVehicle then
        if property.type ~= PT.GARAGE then
            return reply(0xD)
        end

        local err = storeVehicleOnEntry(player, property, entryInfos.withVehicle)
        if err then
            return reply(err)
        end
    end

    enterInside(player, property, permission, 1)

    reply(nil, buildClientData(property, player), permission)
end)

m:OnNetCb('leaveProperty', function(playerId, reply, propertyId, withVehicle, passengers)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = inside[playerId]

    if not player then
        return reply(0x1)
    end

    if not property or not state or state.propertyId ~= propertyId then
        setOutside(playerId)
        local coords = property and toVec4(getEntranceCoords(property))
        return reply(nil, coords and coords.xyz or GetEntityCoords(GetPlayerPed(playerId)), coords and coords.w or 0.0)
    end

    local out = toVec4(getEntranceCoords(property)) or vector4(0.0, 0.0, 0.0, 0.0)

    if withVehicle and property.type == PT.GARAGE then
        local vehicles = vehicleMod()
        local entity = vehicles and vehicles.GetEntityFromNetId(withVehicle)

        out = toVec4(property.extra.vehicleOutCoords) or out

        if entity and SetEntityRoutingBucket then
            SetEntityRoutingBucket(entity, 0)
        end

        for _, passengerId in ipairs(type(passengers) == 'table' and passengers or {}) do
            passengerId = tonumber(passengerId)

            if passengerId and inside[passengerId] and inside[passengerId].propertyId == propertyId then
                setOutside(passengerId)
                m:EmitClient('leaveWithVehicle', passengerId)
            end
        end
    end

    setOutside(playerId)
    reply(nil, out.xyz, out.w)
end)

local function getPassages(player, property)
    local list = {}

    local function add(target, shared)
        if target and getPermission(player, target) >= PPP.MEMBER then
            list[#list + 1] = {
                id = target.id,
                label = target.extra.rpId or target.id,
                type = target.type,
                shared = shared or nil,
            }
        end
    end

    if property.extra.garageId then
        add(properties[property.extra.garageId])
    end

    if property.extra.hostId then
        add(properties[property.extra.hostId])
    end

    local parent = property.extra.parentId and properties[property.extra.parentId]
    if parent and parent.extra.sharedGarageId then
        add(properties[parent.extra.sharedGarageId], true)
    end

    if property.extra.buildingId then
        for _, apartment in ipairs(getChildren(property.extra.buildingId)) do
            add(apartment)
        end
    end

    return list
end

m:OnNetCb('getPropertyPassages', function(playerId, reply, propertyId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]

    if not player or not property then
        return reply({})
    end

    reply(getPassages(player, property))
end)

m:OnNetCb('useLinkedPassage', function(playerId, reply, propertyId, passageId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = inside[playerId]

    if not player or not property or not state or state.propertyId ~= propertyId then
        return reply(0x1)
    end

    for _, passage in ipairs(getPassages(player, property)) do
        if passage.id == passageId then
            local target = properties[passageId]

            if not m.GetInteriorCfg(target.extra.interiorId) then
                return reply(0x5)
            end

            local permission = getPermission(player, target)
            enterInside(player, target, permission, 1)

            return reply(nil, buildClientData(target, player), permission)
        end
    end

    reply(0x8)
end)

m:OnNetCb('playerRang', function(playerId, reply, propertyId, headshot)
    local player = getPlayer(playerId)
    local property = properties[propertyId]

    if not player or not property then
        return reply(0x1)
    end

    rings[propertyId] = rings[propertyId] or {}
    local last = rings[propertyId][playerId]

    if last and (GetGameTimer() - last) < 15000 then
        return reply(0x2)
    end

    rings[propertyId][playerId] = GetGameTimer()

    local characterId = player:GetCharacterId()

    for _, insideId in ipairs(playersInside(propertyId)) do
        local state = inside[insideId]
        local canOpen = state.permission >= PPP.MEMBER

        m:EmitClient('someoneRang', insideId, canOpen and characterId or nil, canOpen and headshot or nil)
    end

    reply(nil)
end)

m:OnNetCb('inviteCharacter', function(playerId, reply, propertyId, targetCharacterId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = inside[playerId]

    if not player or not property or not state or state.propertyId ~= propertyId then
        return reply(0x1)
    end

    if state.permission < PPP.MEMBER then
        return reply(0x8)
    end

    if type(targetCharacterId) ~= 'string' and type(targetCharacterId) ~= 'number' then
        return reply(0x1)
    end

    local source = getHolderSource(property)
    invitations[source.id] = invitations[source.id] or {}
    invitations[source.id][targetCharacterId] = { state = PIS.GRANTED, expiresAt = now() + INVITATION_DURATION }

    local target = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(targetCharacterId)
    if target then
        target:Notify('Vous avez été invité à entrer.')
    end

    reply(nil)
end)

local function insideWith(playerId, propertyId, minPermission)
    local state = inside[playerId]

    if not state or state.propertyId ~= propertyId then
        return nil
    end

    if minPermission and state.permission < minPermission then
        return nil
    end

    return state
end

local function stashIdFor(player, property, isPrivate)
    local publicId, privateId = stashIds(property, player:GetCharacterId())
    local weight, slots = stashLimits(property, isPrivate)
    local name = isPrivate and 'Coffre privé' or ('Coffre - ' .. (property.extra.rpId or 'Propriété'))
    local id = isPrivate and privateId or publicId

    ensureInventory(id, name, weight, slots)

    return id
end

m:OnNetCb('togglePropertyStashSubscriber', function(playerId, reply, propertyId, open, isPrivate)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local inventory = inventoryMod()

    if not player or not property or not inventory then
        return reply('generic_error')
    end

    local state = insideWith(playerId, propertyId)
    if not state then
        return reply('generic_error')
    end

    if isPrivate and state.permission < PPP.MEMBER and state.permission ~= PPP.STAFF then
        return reply('not_enough_perms')
    end

    if not m.CanAccessZone(PZ.STASH, state.permission) then
        return reply('not_enough_perms')
    end

    local id = stashIdFor(player, property, isPrivate)

    if open then
        inventory.OpenInventoryFor(playerId, id)
    else
        inventory.CloseInventoryFor(playerId, id)
    end

    reply(nil)
end)

local function canUseStash(playerId, propertyId, isPrivate)
    local state = insideWith(playerId, propertyId)

    if not state or not m.CanAccessZone(PZ.STASH, state.permission) then
        return false
    end

    return not isPrivate or state.permission >= PPP.MEMBER
end

m:OnNet('getPropertyStashItem', function(playerId, propertyId, name, amount, uniqueId, isPrivate, toSlot, fromSlot)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local inventory = inventoryMod()

    if not player or not property or not inventory or not canUseStash(playerId, propertyId, isPrivate) then
        return
    end

    local ok, reason = inventory.TransferToCharacter(player, stashIdFor(player, property, isPrivate), name, tonumber(amount), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('putPropertyStashItem', function(playerId, propertyId, name, amount, uniqueId, isPrivate, toSlot, fromSlot)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local inventory = inventoryMod()

    if not player or not property or not inventory or not canUseStash(playerId, propertyId, isPrivate) then
        return
    end

    local ok, reason = inventory.TransferFromCharacter(player, stashIdFor(player, property, isPrivate), name, tonumber(amount), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('dropPropertyStashItem', function(playerId)
    local player = getPlayer(playerId)
    if player then
        player:Notify(i18n('generic_error'))
    end
end)

m:OnNet('putPropertyStashLoot', function(playerId)
    local player = getPlayer(playerId)
    if player then
        player:Notify(i18n('generic_error'))
    end
end)

local function belongingsId(player)
    local id = 'property_belongings_' .. tostring(player:GetCharacterId())
    ensureInventory(id, 'Affaires personnelles', CFG.PropertyPrivateStashMaxWeight or 100, CFG.PropertyPrivateStashSlots or 30)
    return id
end

m:OnNetCb('toggleBelongingsSubscriber', function(playerId, reply, propertyId, open)
    local player = getPlayer(playerId)
    local inventory = inventoryMod()
    local state = insideWith(playerId, propertyId)

    if not player or not inventory or not state or state.permission == PPP.BURGLAR then
        return reply('generic_error')
    end

    local id = belongingsId(player)

    if open then
        inventory.OpenInventoryFor(playerId, id)
    else
        inventory.CloseInventoryFor(playerId, id)
    end

    reply(nil, id)
end)

m:OnNet('getBelongingsItem', function(playerId, propertyId, name, amount, uniqueId, toSlot, fromSlot)
    local player = getPlayer(playerId)
    local inventory = inventoryMod()

    if not player or not inventory or not insideWith(playerId, propertyId) then
        return
    end

    local ok, reason = inventory.TransferToCharacter(player, belongingsId(player), name, tonumber(amount), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('putBelongingsItem', function(playerId, propertyId, name, amount, uniqueId, toSlot, fromSlot)
    local player = getPlayer(playerId)
    local inventory = inventoryMod()

    if not player or not inventory or not insideWith(playerId, propertyId) then
        return
    end

    local ok, reason = inventory.TransferFromCharacter(player, belongingsId(player), name, tonumber(amount), uniqueId, toSlot, fromSlot)
    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNetCb('getPropertyPin', function(playerId, reply, propertyId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)

    if not property or not state then
        return reply(0x8)
    end

    reply(nil, getHolderSource(property).pin)
end)

local pinChanges = {}

m:OnNetCb('editPropertyPin', function(playerId, reply, propertyId, pin)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)

    if not property or not state then
        return reply(0x8)
    end

    if type(pin) ~= 'string' or #pin < 4 or #pin > 6 or not pin:match('^%d+$') then
        return reply(0x4)
    end

    local last = pinChanges[propertyId]
    if last and (GetGameTimer() - last) < (CFG.PropertyPinChangeCooldown or 30000) then
        return reply(0x9)
    end

    pinChanges[propertyId] = GetGameTimer()

    local source = getHolderSource(property)
    source.pin = pin
    save(source)

    for _, insideId in ipairs(playersInside(propertyId)) do
        if inside[insideId].permission >= PPP.ROOMMATE then
            m:EmitClient('refreshPin', insideId, pin)
        end
    end

    reply(nil)
end)

local function refreshRoomMatesInside(property)
    local list = buildRoomMates(property)

    for _, insideId in ipairs(playersInside(property.id)) do
        m:EmitClient('refreshRoomMates', insideId, list)

        local player = getPlayer(insideId)
        local state = inside[insideId]

        if player and state and state.permission ~= PPP.STAFF and state.permission ~= PPP.EMERGENCY_SERVICE then
            local perm = getPermission(player, property)

            if perm ~= state.permission and perm >= PPP.GUEST then
                state.permission = math.max(perm, PPP.GUEST)
                m:EmitClient('refreshPermission', insideId, state.permission)
            end
        end
    end
end

m:OnNetCb('addRoomMate', function(playerId, reply, propertyId, targetServerId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.OWNER)
    local target = getPlayer(tonumber(targetServerId))

    if not player or not property or not state or not target then
        return reply(not state and 0x8 or 0x1)
    end

    local source = getHolderSource(property)
    source.roomMates = source.roomMates or {}

    local count = 0
    for _ in pairs(source.roomMates) do count = count + 1 end

    if count >= (CFG.PropertyRoomMatesLimit or 5) then
        return reply(0x16)
    end

    local characterId = target:GetCharacterId()
    if source.holder and source.holder.type == 'character' and source.holder.id == characterId then
        return reply(0x1)
    end

    source.roomMates[characterId] = characterName(target)
    save(source)

    refreshRoomMatesInside(property)
    refreshRelevant(target)

    reply(nil)
end)

m:OnNetCb('removeRoomMate', function(playerId, reply, propertyId, characterId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.OWNER)

    if not property or not state then
        return reply(0x8)
    end

    local source = getHolderSource(property)
    if source.roomMates then
        source.roomMates[characterId] = nil
        save(source)
    end

    refreshRoomMatesInside(property)

    local target = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(characterId)
    if target then
        refreshRelevant(target)
    end

    reply(nil)
end)

m:OnNet('renewPropertyRental', function(playerId, propertyId, days)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)
    days = math.floor(tonumber(days) or 0)

    if not player or not property or not state then
        return
    end

    local source = getHolderSource(property)
    if not source.rental or days < (CFG.RentalMinDays or 1) then
        return
    end

    local _, remaining = rentalInfo(source)
    if days > (CFG.RentalMaxDays or 30) - (remaining or 0) then
        player:Notify(i18n('rental_cannot_add_more_than_days', (CFG.RentalMaxDays or 30) - (remaining or 0)))
        return
    end

    local price = m.GetRentalPricePerDay(source) * days
    local paid, err = charge(player, price, 1, 'property_rental')

    if not paid then
        player:Notify(i18n(err or 'billing_error_not_enough_money'))
        return
    end

    if source.ownerId then
        local society = societyMod()
        if society then
            society.AddTreasury(source.ownerId, price, 'property_rental')
        end
    end

    m.AddRentalDays(source, days)
    player:Notify(i18n('property_rental_next_due_date', (rentalInfo(source))))
end)

local function furnitureCatalog()
    local catalog = {}
    local editor = worldEditor()

    for _, node in ipairs(editor and editor.GetNodesOfType('property-furnitures') or {}) do
        for _, item in ipairs(node.items or {}) do
            local hash = type(item.object) == 'number' and item.object or GetHashKey(tostring(item.object))
            catalog[hash] = { price = tonumber(item.price) or 0, label = item.label }
        end
    end

    return catalog
end

local function furnitureLimit(player)
    if isStaff(player) then
        return 500
    end

    local rank = player.GetRank and player:GetRank() or nil
    return (rank and CFG.PropertyFurnituresLimitPerRank and CFG.PropertyFurnituresLimitPerRank[rank]) or CFG.PropertyDefaultFurnitureLimit or 5
end

m:OnNetCb('buyFurniture', function(playerId, reply, propertyId, items, paymentMethod)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)

    if not player or not property or not state or type(items) ~= 'table' or #items == 0 then
        return reply(false)
    end

    property.furnitures = property.furnitures or {}

    if #property.furnitures + #items > furnitureLimit(player) then
        player:Notify('Limite de meubles atteinte.')
        return reply(false)
    end

    local catalog = furnitureCatalog()
    local total = 0

    for _, item in ipairs(items) do
        local entry = type(item) == 'table' and catalog[tonumber(item.object) or GetHashKey(tostring(item.object))]

        if not entry then
            return reply(false)
        end

        total = total + entry.price
    end

    local paid, err = charge(player, total, paymentMethod, 'property_furniture')
    if not paid then
        player:Notify(i18n(err or 'billing_error_not_enough_money'))
        return reply(false)
    end

    local added = {}

    for _, item in ipairs(items) do
        local furniture = {
            id = DB.GenerateId(),
            object = item.object,
            position = plainVec3(item.position) or { x = 0.0, y = 0.0, z = 0.0 },
            rotation = plainVec3(item.rotation) or { x = 0.0, y = 0.0, z = 0.0 },
            scale = plainVec3(item.scale) or { x = 1.0, y = 1.0, z = 1.0 },
        }

        property.furnitures[#property.furnitures + 1] = furniture
        added[#added + 1] = {
            id = furniture.id,
            object = furniture.object,
            position = toVec3(furniture.position),
            rotation = toVec3(furniture.rotation),
            scale = toVec3(furniture.scale),
        }
    end

    save(property)

    for _, insideId in ipairs(playersInside(propertyId)) do
        m:EmitClient('addFurnitures', insideId, added)
    end

    reply(true)
end)

m:OnNet('updateFurniture', function(playerId, propertyId, data)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)

    if not property or not state or type(data) ~= 'table' then
        return
    end

    for _, furniture in ipairs(property.furnitures or {}) do
        if furniture.id == data.id then
            furniture.position = plainVec3(data.position) or furniture.position
            furniture.rotation = plainVec3(data.rotation) or furniture.rotation
            furniture.scale = plainVec3(data.scale) or furniture.scale
            save(property)

            local update = {
                id = furniture.id,
                object = furniture.object,
                position = toVec3(furniture.position),
                rotation = toVec3(furniture.rotation),
                scale = toVec3(furniture.scale),
            }

            for _, insideId in ipairs(playersInside(propertyId)) do
                if insideId ~= playerId then
                    m:EmitClient('updateFurnitures', insideId, { update })
                end
            end

            return
        end
    end
end)

m:OnNet('removeFurniture', function(playerId, propertyId, furnitureId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId, PPP.ROOMMATE)

    if not property or not state then
        return
    end

    for i, furniture in ipairs(property.furnitures or {}) do
        if furniture.id == furnitureId then
            table.remove(property.furnitures, i)
            save(property)

            for _, insideId in ipairs(playersInside(propertyId)) do
                m:EmitClient('removeFurnitures', insideId, { { id = furnitureId } })
            end

            return
        end
    end
end)

m:OnNet('unparkVehicle', function(playerId, propertyId, vehicleId)
    local player = getPlayer(playerId)
    local property = properties[propertyId]
    local state = insideWith(playerId, propertyId)
    local vehicles = vehicleMod()

    local function fail()
        m:EmitClient('unparkingVehicle', playerId, vehicleId, nil)
    end

    if not player or not property or not state or not vehicles then
        return fail()
    end

    local index, parked
    for i, entry in ipairs(property.vehicles or {}) do
        if entry.id == vehicleId then
            index, parked = i, entry
            break
        end
    end

    local vehicle = parked and vehicles.Repository.Get(vehicleId)
    if not vehicle or not vehicles.CanAccessVehicle(player, vehicle) then
        player:Notify(i18n('not_enough_perms'))
        return fail()
    end

    local coords, heading = vehicleSlot(property, index)
    local hash = type(vehicle.model) == 'number' and vehicle.model or GetHashKey(tostring(vehicle.model))
    local entity = CreateVehicle(hash, coords.x, coords.y, coords.z, heading + 0.0, true, true)
    local deadline = GetGameTimer() + 5000

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return fail()
    end

    if property.vehicles[index] ~= parked then
        DeleteEntity(entity)
        return fail()
    end

    SetEntityRoutingBucket(entity, bucketOf(propertyId))

    if vehicle.props then
        Entity(entity).state:set('props', vehicle.props, true)
    end

    local netId = NetworkGetNetworkIdFromEntity(entity)
    vehicles.RegisterVehicleEntity(netId, vehicle.id)

    table.remove(property.vehicles, index)
    save(property)

    if vehicle.extra then
        vehicle.extra.propertyId = nil
        vehicles.Repository.Save(vehicle)
    end

    for _, insideId in ipairs(playersInside(propertyId)) do
        m:EmitClient('unparkingVehicle', insideId, vehicleId, netId)
    end
end)

local function staffGuard(playerId)
    local player = getPlayer(playerId)

    if not player then
        return nil, 0x1
    end

    if not isStaff(player) and not player:HasPermission('bypass_staff_mode') then
        return nil, 0x8
    end

    return player
end

m:OnNetCb('staffDeleteProperty', function(playerId, reply, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply(err) end

    if not properties[propertyId] then
        return reply(0x1)
    end

    m.DeleteProperty(propertyId)
    IO.Info(('properties-gta5: %s a supprimé la propriété %s'):format(characterName(player), propertyId))
    reply(nil)
end)

m:OnNetCb('staffGetPropertyInfos', function(playerId, reply, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply({ err = err }) end

    local property = properties[propertyId]
    if not property then
        return reply({ err = 0x1 })
    end

    local source = getHolderSource(property)

    reply({
        propertyInfos = {
            id = property.id,
            owner = source.holder and source.holder.name or 'Aucun',
            type = property.type,
            rpId = property.extra.rpId,
            readableExpirationDate = (rentalInfo(property)),
        }
    })
end)

m:OnNetCb('staffAssignPropertyToPlayer', function(playerId, reply, targetServerId, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply(err) end

    local target = getPlayer(tonumber(targetServerId))
    local property = properties[propertyId]

    if not target or not property or property.type == PT.BUILDING then
        return reply(0x1)
    end

    m.SetHolder(getHolderSource(property), { type = 'character', id = target:GetCharacterId(), name = characterName(target) })
    reply(nil)
end)

m:OnNetCb('staffAssignPropertyToSociety', function(playerId, reply, chosenSociety, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply(err) end

    local society = societyMod()
    local societyId = type(chosenSociety) == 'table' and chosenSociety.id or chosenSociety
    local target = society and societyId and society.GetSociety(societyId)
    local property = properties[propertyId]

    if not target or not property or property.type == PT.BUILDING then
        return reply(0x1)
    end

    m.SetHolder(getHolderSource(property), { type = 'society', id = target.id, name = target.label or target.name })
    reply(nil)
end)

m:OnNetCb('staffKickAllProperty', function(playerId, reply, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply(err) end

    kickAll(propertyId)
    reply(nil)
end)

m:OnNetCb('staffKickHolder', function(playerId, reply, propertyId)
    local player, err = staffGuard(playerId)
    if not player then return reply(err) end

    local property = properties[propertyId]
    if not property then
        return reply(0x1)
    end

    m.SetHolder(getHolderSource(property), nil)
    reply(nil)
end)

m:OnNetCb('canBurgleProperty', function(_, reply) reply(0xF) end)
m:OnNetCb('searchBurglarySpot', function(_, reply) reply(false) end)
m:OnNetCb('getBurglarySpotsProps', function(_, reply) reply({}) end)
m:OnNetCb('installPropertyAlarm', function(_, reply) reply(0x12) end)
m:OnNetCb('stopPropertyAlarm', function(_, reply) reply(0x19) end)
m:OnNetCb('removePropertyAlarm', function(_, reply) reply(0x19) end)
m:OnNet('failedBurglaryLockpick', function() end)
m:OnNet('cancelAlarmPlacement', function() end)

function m.GrantEmergencyEntry(propertyId)
    local property = properties[propertyId]

    if property then
        property.emergencyUntil = now() + math.floor((CFG.EmergencyEntryDuration or 1800000) / 1000)
    end
end

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    loadAll()

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() then
            CreateThread(function()
                sendCache(player)
            end)
        end
    end

    m:Thread(function()
        while true do
            Wait(10 * 60 * 1000)

            local grace = (CFG.PropertyRentalGracePeriodDays or 7) * DAY

            for _, property in pairs(properties) do
                local rental = property.rental

                if property.holder and rental and rental.expiresAt and rental.expiresAt + grace < now() then
                    IO.Info(('properties-gta5: location expirée, %s libérée'):format(property.id))
                    m.SetHolder(property, nil)
                end

                if property.state == PS.BEING_DESTROYED and property.destroyAt and property.destroyAt < now() then
                    m.DeleteProperty(property.id)
                end
            end
        end
    end)

    IO.Info('properties-gta5: server ready')
end)
