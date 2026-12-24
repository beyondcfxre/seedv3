local m = Modules.Get("jobsbuilder")

if not m then
    return
end

local SCHEMA_NAME <const> = 'realestate'
local PERM_GROUP_ID <const> = 'REALESTATE'
local PERMS <const> = E.SGPermissionsGroups.REALESTATE
local DOCUMENT_ITEM <const> = 'document-realestate'
local DAY <const> = 24 * 60 * 60
local DEMOLITION_DELAY <const> = DAY
local SHOW_DOCUMENT_DISTANCE <const> = 5.0

local function propertiesMod() return Modules.Get('properties-gta5') end
local function societyMod() return Modules.Get('society') end
local function inventoryMod() return Modules.Get('inventory') end

local function now()
    return os.time()
end

local function getPlayer(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and player:GetCharacter() then
        return player
    end

    return nil
end

local function isPropertiesStaff(player)
    return player ~= nil and (player:IsOwner() or player:HasPermission('manage_properties'))
end

local function fullName(player)
    local props = propertiesMod()
    return props and props.CharacterName and props.CharacterName(player) or player:GetFullName() or tostring(player.source)
end

local function notify(player, key, ...)
    if player then
        player:Notify(i18n(key, ...))
    end
end

local function isAgency(society)
    if not society then
        return false
    end

    local schema = society.schemaName or (type(society.extra) == 'table' and society.extra.SchemaName)
    return schema == SCHEMA_NAME
end

local function gradeAllows(grade, permission)
    if not grade then
        return false
    end

    if grade.type == 'boss' then
        return true
    end

    local group = grade.permissionsGroups and grade.permissionsGroups[PERM_GROUP_ID]
    return group ~= nil and (tonumber(group) or 0) & permission ~= 0
end

local function agent(playerId, societyId, permission)
    local player = getPlayer(playerId)
    local society = societyMod()
    local agency = society and type(societyId) == 'string' and society.GetSociety(societyId)

    if not player or not agency or not isAgency(agency) then
        return nil, nil
    end

    if isPropertiesStaff(player) then
        return player, agency
    end

    local grade = society.GetMemberGrade(player:GetCharacter(), societyId)
    if not grade then
        return nil, nil
    end

    if permission and not gradeAllows(grade, permission) then
        notify(player, 'not_enough_perms')
        return nil, nil
    end

    return player, agency
end

local function agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    local property = props and type(propertyId) == 'string' and props.GetProperty(propertyId)

    if property and property.ownerId == societyId then
        return property
    end

    return nil
end

local function holderSource(property)
    local props = propertiesMod()
    local host = property.extra.hostId and props.GetProperty(property.extra.hostId)
    return host or property
end

local function countChildren(propertyId)
    return #propertiesMod().GetChildren(propertyId)
end

local function isDemolitionBlocked(property)
    local PT = propertiesMod().PropertyType

    if property.type == PT.APARTMENT then
        return property.holder ~= nil
    end

    if property.type == PT.BUILDING then
        for _, apartment in ipairs(propertiesMod().GetChildren(property.id)) do
            if apartment.holder then
                return true
            end
        end
    end

    return false
end

local function apartmentRpId(number, building)
    return ('%d - %s'):format(number, building.extra.rpId or 'Immeuble')
end

local function apartmentNumberTaken(buildingId, number, exceptId)
    for _, apartment in ipairs(propertiesMod().GetChildren(buildingId)) do
        if apartment.id ~= exceptId and m.GetApartmentNumber(apartment) == number then
            return true
        end
    end

    return false
end

local function nextApartmentNumber(building)
    local number = 1

    while apartmentNumberTaken(building.id, number) do
        number = number + 1
    end

    return number
end

local function streetRpId(streetName)
    streetName = (type(streetName) == 'string' and streetName ~= '') and streetName or 'Propriété'

    local used = {}
    for _, property in pairs(propertiesMod().GetAllProperties()) do
        local rpId = property.extra.rpId

        if type(rpId) == 'string' and rpId:sub(1, #streetName + 1) == streetName .. ' ' then
            local n = tonumber(rpId:sub(#streetName + 2))
            if n then
                used[n] = true
            end
        end
    end

    local n = 1
    while used[n] do
        n = n + 1
    end

    return ('%s %d'):format(streetName, n)
end

local function eligibleInterior(interiorId, propertyType)
    local props = propertiesMod()
    local interior = props.GetInteriorCfg(interiorId)

    if not interior or not props.IsInteriorEligible(interior, propertyType) then
        return nil
    end

    return interior
end

local function createGarage(host, builder, societyId, createdBy, state, paid)
    local props = propertiesMod()
    local PT = props.PropertyType
    local isShared = host.type == PT.BUILDING

    local coords = props.PlainCoords(builder.position)
    local outCoords = props.PlainCoords(builder.vehicleOutCoords) or coords

    local garage = props.CreateProperty({
        type = PT.GARAGE,
        state = state,
        ownerId = societyId,
        createdBy = createdBy,
        paid = paid,
        extra = {
            rpId = ('Garage - %s'):format(host.extra.rpId or ''),
            coords = coords,
            vehicleOutCoords = outCoords,
            interiorId = builder.interiorId,
            hostId = not isShared and host.id or nil,
            buildingId = isShared and host.id or nil,
        },
    })

    if isShared then
        host.extra.sharedGarageId = garage.id
    else
        host.extra.garageId = garage.id
    end

    props.SaveProperty(host)
    props.SaveProperty(garage)

    return garage
end

local function checkGarageBuilder(builder)
    if type(builder) ~= 'table' or next(builder) == nil then
        return false, true
    end

    if not builder.interiorId and not builder.position then
        return false, true
    end

    local props = propertiesMod()
    local valid = props.PlainCoords(builder.position) ~= nil and eligibleInterior(builder.interiorId, props.PropertyType.GARAGE) ~= nil

    return true, valid
end

local function pay(societyId, amount, reason)
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return true
    end

    return societyMod().RemoveTreasury(societyId, amount, reason)
end

local function refund(societyId, amount, reason)
    amount = math.floor(tonumber(amount) or 0)

    if societyId and amount > 0 then
        societyMod().AddTreasury(societyId, amount, reason)
    end
end

m:OnNetCb('realestate:createProperty', function(playerId, reply, builder)
    if type(builder) ~= 'table' then
        return reply('generic_error')
    end

    local societyId = builder.societyId
    local player = agent(playerId, societyId, PERMS.BUILD_PROPERTY)

    if not player then
        return reply('not_enough_perms')
    end

    local props = propertiesMod()
    local PT, PS = props.PropertyType, props.PropertyState
    local propertyType = tonumber(builder.type)

    local known = false
    for _, value in pairs(PT) do
        if value == propertyType then
            known = true
            break
        end
    end

    if not known then
        return reply('generic_error')
    end

    if propertyType == PT.LAB and not player:IsOwner() and not player:HasPermission('manage_laboratories') then
        return reply('not_enough_perms')
    end

    if propertyType ~= PT.BUILDING and not eligibleInterior(builder.interiorId, propertyType) then
        return reply('cannot_preview_interior')
    end

    local extra = {
        interiorId = propertyType ~= PT.BUILDING and builder.interiorId or nil,
        streetPrefix = builder.streetPrefix,
    }

    local building = nil

    if propertyType == PT.APARTMENT then
        building = agencyProperty(societyId, builder.parentId)

        if not building or building.type ~= PT.BUILDING then
            return reply('apartment_building_not_found')
        end

        if building.state == PS.UNDER_CONSTRUCTION then
            return reply('property_under_construction')
        end

        local capacity = tonumber(building.extra.capacity) or 0
        if capacity > 0 and countChildren(building.id) >= capacity then
            return reply('building_capacity_reached')
        end

        extra.parentId = building.id
        extra.rpId = apartmentRpId(nextApartmentNumber(building), building)
    else
        local coords = props.PlainCoords(builder.position)

        if not coords then
            return reply('no_property_pos_set')
        end

        extra.coords = coords
        extra.rpId = streetRpId(builder.streetPrefix)

        if propertyType == PT.BUILDING then
            local capacity = math.floor(tonumber(builder.capacity) or 0)
            extra.capacity = math.max(0, math.min(9999, capacity))
        end

        if propertyType == PT.GARAGE then
            extra.vehicleOutCoords = props.PlainCoords(builder.vehicleOutCoords) or coords
        end
    end

    local wantsGarage, garageValid = false, true
    if props.CanHaveGarage(propertyType) then
        wantsGarage, garageValid = checkGarageBuilder(builder.garage)
    end

    if not garageValid then
        return reply('shared_garage_incomplete')
    end

    local price = m.GetPriceFromPropertyBuilder({
        type = propertyType,
        interiorId = extra.interiorId,
        garage = wantsGarage and { interiorId = builder.garage.interiorId } or nil,
    })

    if not pay(societyId, price, 'property_construction') then
        return reply('error_no_society_money')
    end

    local needsApproval = propertyType ~= PT.APARTMENT
    local state = needsApproval and PS.UNDER_CONSTRUCTION or PS.FOR_SALE
    local characterId = player:GetCharacterId()

    local property = props.CreateProperty({
        type = propertyType,
        state = state,
        ownerId = societyId,
        createdBy = characterId,
        paid = price,
        extra = extra,
    })

    if wantsGarage then
        createGarage(property, builder.garage, societyId, characterId, state, 0)
    end

    if needsApproval then
        props.NotifyValidators(property)
    end

    IO.Info(('realestate: %s a construit %s (%s) pour %s, %d$'):format(fullName(player), property.id, tostring(extra.rpId), societyId, price))

    reply(nil)
end)

m:OnNet('realestate:addGarage', function(playerId, societyId, hostId, builder)
    local player = agent(playerId, societyId, PERMS.BUILD_PROPERTY)
    local host = player and agencyProperty(societyId, hostId)

    if not host then
        return
    end

    local props = propertiesMod()

    if not props.CanHaveGarage(host.type) or host.extra.garageId or host.extra.sharedGarageId then
        return notify(player, 'generic_error')
    end

    local wanted, valid = checkGarageBuilder(builder)
    if not wanted or not valid then
        return notify(player, 'shared_garage_incomplete')
    end

    local price = m.GetGaragePrice(builder.interiorId)

    if not pay(societyId, price, 'property_construction') then
        return notify(player, 'error_no_society_money')
    end

    local garage = createGarage(host, builder, societyId, player:GetCharacterId(), host.state == props.PropertyState.UNDER_CONSTRUCTION and host.state or props.PropertyState.FOR_SALE, price)

    if host.holder then
        garage.state = props.PropertyState.OCCUPIED
        props.SaveProperty(garage)
    end

    props.RefreshRelevantForAll()
    notify(player, 'property_building_paid', SEED.LocalizeCurrency and SEED.LocalizeCurrency(price, 'cash', true) or tostring(price))
end)

m:OnNet('realestate:moveGarage', function(playerId, societyId, hostId, coords)
    local player = agent(playerId, societyId, PERMS.BUILD_PROPERTY)
    local host = player and agencyProperty(societyId, hostId)
    local props = propertiesMod()
    local garage = host and props.GetProperty(host.extra.garageId or host.extra.sharedGarageId or '')

    if not garage or not props.PlainCoords(coords) then
        return
    end

    garage.extra.vehicleOutCoords = props.PlainCoords(coords)
    props.MoveProperty(garage, coords)
    notify(player, 'garage_moved')
end)

local function staffOnly(playerId)
    local player = getPlayer(playerId)

    if not isPropertiesStaff(player) then
        notify(player, 'not_enough_perms')
        return nil
    end

    return player
end

local function approve(property)
    local props = propertiesMod()
    local PS = props.PropertyState

    property.state = holderSource(property).holder and PS.OCCUPIED or PS.FOR_SALE
    props.SaveProperty(property)
    props.UnnotifyValidators(property.id)
end

m:OnNet('realestate:validateProperty', function(playerId, propertyId)
    local player = staffOnly(playerId)
    local props = propertiesMod()
    local property = player and props.GetProperty(propertyId)

    if not property or property.state ~= props.PropertyState.UNDER_CONSTRUCTION then
        return
    end

    approve(property)

    for _, key in ipairs({ 'garageId', 'sharedGarageId' }) do
        local garage = property.extra[key] and props.GetProperty(property.extra[key])

        if garage and garage.state == props.PropertyState.UNDER_CONSTRUCTION then
            approve(garage)
        end
    end

    props.RefreshRelevantForAll()
    notify(player, 'property_validated', property.extra.rpId or property.id)
    IO.Info(('realestate: %s a validé la propriété %s'):format(fullName(player), property.id))

    for _, member in ipairs(societyMod().GetOnlineMembers(property.ownerId)) do
        if member.source ~= player.source then
            member:Notify(('La construction de ~b~%s~s~ a été validée.'):format(property.extra.rpId or 'la propriété'))
        end
    end
end)

m:OnNet('realestate:denyProperty', function(playerId, propertyId)
    local player = staffOnly(playerId)
    local props = propertiesMod()
    local property = player and props.GetProperty(propertyId)

    if not property or property.state ~= props.PropertyState.UNDER_CONSTRUCTION then
        return
    end

    local amount = property.paid or 0
    for _, key in ipairs({ 'garageId', 'sharedGarageId' }) do
        local garage = property.extra[key] and props.GetProperty(property.extra[key])
        amount = amount + (garage and garage.paid or 0)
    end

    refund(property.ownerId, amount, 'property_construction_denied')

    for _, member in ipairs(societyMod().GetOnlineMembers(property.ownerId or '')) do
        member:Notify(('La construction de ~b~%s~s~ a été ~r~refusée~s~, la société a été remboursée.'):format(property.extra.rpId or 'la propriété'))
    end

    props.UnnotifyValidators(property.id)
    props.DeleteProperty(property.id)

    IO.Info(('realestate: %s a refusé la propriété %s'):format(fullName(player), propertyId))
    player:Notify('Construction refusée.')
end)

m:OnNetCb('realestate:staffMoveProperty', function(playerId, reply, propertyId, coords, streetName)
    local player = getPlayer(playerId)
    local props = propertiesMod()
    local property = props.GetProperty(propertyId)

    if not isPropertiesStaff(player) or not property or not props.PlainCoords(coords) then
        return reply(0x8)
    end

    if property.type == props.PropertyType.APARTMENT then
        return reply(0x1)
    end

    if property.type == props.PropertyType.GARAGE then
        property.extra.vehicleOutCoords = props.PlainCoords(coords)
    end

    props.MoveProperty(property, coords, streetName)
    IO.Info(('realestate: %s a déplacé la propriété %s'):format(fullName(player), propertyId))

    reply(nil)
end)

m:OnNetCb('realestate:getPlayerNameAndSocieties', function(playerId, reply, targetServerId)
    local target = getPlayer(tonumber(targetServerId))

    if not getPlayer(playerId) or not target then
        return reply(i18nU('unknown'), {})
    end

    local jobs = {}
    for _, entry in ipairs(target:GetCharacter().societies or {}) do
        jobs[#jobs + 1] = { id = entry.id, name = entry.name }
    end

    reply(fullName(target), jobs)
end)

m:OnNet('realestate:assignProperty', function(playerId, societyId, propertyId, targetServerId, targetSocietyId)
    local player = agent(playerId, societyId, PERMS.SELL_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local target = getPlayer(tonumber(targetServerId))
    local props = propertiesMod()

    if not property or not target then
        return notify(player, 'generic_error')
    end

    local PT, PS = props.PropertyType, props.PropertyState

    if property.type == PT.BUILDING or property.extra.hostId or property.extra.buildingId then
        return notify(player, 'generic_error')
    end

    if property.state == PS.UNDER_CONSTRUCTION then
        return notify(player, 'property_under_construction')
    end

    if property.holder then
        return notify(player, 'generic_error')
    end

    local holder

    if targetSocietyId then
        local society = societyMod()
        local targetSociety = society.GetSociety(targetSocietyId)

        if not targetSociety or not society.GetCharacterEntry(target:GetCharacter(), targetSocietyId) then
            return notify(player, 'generic_error')
        end

        holder = { type = 'society', id = targetSociety.id, name = targetSociety.label or targetSociety.name }
    else
        holder = { type = 'character', id = target:GetCharacterId(), name = fullName(target) }
    end

    props.SetHolder(property, holder)

    notify(player, 'property_assigned')
    if target.source ~= player.source then
        target:Notify(('Vous êtes désormais titulaire de ~b~%s~s~.'):format(property.extra.rpId or 'la propriété'))
    end

    IO.Info(('realestate: %s a attribué %s à %s'):format(fullName(player), property.id, holder.name))
end)

m:OnNet('realestate:fireHolder', function(playerId, societyId, propertyId)
    local player = agent(playerId, societyId, PERMS.KICK_HOLDER)
    local property = player and agencyProperty(societyId, propertyId)

    if not property or property.extra.hostId or property.extra.buildingId or not property.holder then
        return
    end

    local holder = property.holder
    propertiesMod().SetHolder(property, nil)

    player:Notify(('~b~%s~s~ n\'est plus titulaire de %s.'):format(holder.name or '?', property.extra.rpId or 'la propriété'))

    if holder.type == 'character' then
        local target = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(holder.id)
        if target then
            target:Notify(('Vous n\'êtes plus titulaire de ~b~%s~s~.'):format(property.extra.rpId or 'la propriété'))
        end
    end
end)

m:OnNetCb('realestate:getPropertyHolder', function(playerId, reply, societyId, propertyId)
    local player = agent(playerId, societyId)
    local property = player and agencyProperty(societyId, propertyId)

    if not property then
        return reply(nil)
    end

    local source = holderSource(property)
    local holder = source.holder

    if not holder then
        return reply(nil)
    end

    local isSociety = holder.type == 'society'
    local sheet = {}

    if not isSociety then
        local character = DB.Get('characters', tostring(holder.id))
        sheet.phone = character and character.phoneNumber or nil
    end

    local since = (source.rental and source.rental.startedAt) or source.holderSince
    sheet.startDate = since and os.date('%d/%m/%Y', since) or nil

    reply(holder.name, isSociety, sheet)
end)

m:OnNet('realestate:setAsRentalProperty', function(playerId, societyId, propertyId)
    local player = agent(playerId, societyId, PERMS.MANAGE_RENTAL)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()

    if not property or property.rental or property.type == props.PropertyType.BUILDING or property.extra.hostId or property.extra.buildingId then
        return
    end

    props.SetRental(property, true)
    player:Notify(('~b~%s~s~ est désormais en location.'):format(property.extra.rpId or 'La propriété'))
end)

m:OnNet('realestate:addDaysPropertyRental', function(playerId, societyId, propertyId, days)
    local player = agent(playerId, societyId, PERMS.MANAGE_RENTAL)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    local CFG = props:CFG()
    days = math.floor(tonumber(days) or 0)

    if not property or not property.rental or days ~= days then
        return
    end

    local remaining = 0
    if property.rental.expiresAt then
        remaining = math.ceil((property.rental.expiresAt - now()) / DAY)
    end

    local minDays, maxDays = CFG.RentalMinDays or 1, (CFG.RentalMaxDays or 30) - remaining

    if days < minDays then
        return notify(player, 'rental_cannot_add_less_than_days', minDays)
    end

    if days > maxDays then
        return notify(player, 'rental_cannot_add_more_than_days', math.max(0, maxDays))
    end

    props.AddRentalDays(property, days)
    notify(player, 'rental_days_added', days)
end)

m:OnNet('realestate:stopPropertyRental', function(playerId, societyId, propertyId)
    local player = agent(playerId, societyId, PERMS.MANAGE_RENTAL)
    local property = player and agencyProperty(societyId, propertyId)

    if not property or not property.rental then
        return
    end

    propertiesMod().SetRental(property, false)
    notify(player, 'property_rental_stopped')
end)

m:OnNet('realestate:setBuildingCapacity', function(playerId, societyId, propertyId, capacity)
    local player = agent(playerId, societyId, PERMS.BUILD_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    capacity = math.floor(tonumber(capacity) or -1)

    if not property or property.type ~= props.PropertyType.BUILDING or not (capacity >= 0 and capacity <= 9999) then
        return
    end

    if capacity > 0 and capacity < countChildren(property.id) then
        return notify(player, 'building_capacity_below_apartments')
    end

    property.extra.capacity = capacity
    props.SaveProperty(property)
    notify(player, 'building_capacity_set', capacity)
end)

m:OnNetCb('realestate:setApartmentNumber', function(playerId, reply, societyId, propertyId, number)
    local player = agent(playerId, societyId, PERMS.BUILD_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    number = math.floor(tonumber(number) or 0)

    if not property or property.type ~= props.PropertyType.APARTMENT or not (number >= 1 and number <= 9999) then
        return reply(false)
    end

    local building = props.GetProperty(property.extra.parentId or '')
    if not building then
        return reply(false)
    end

    if apartmentNumberTaken(building.id, number, property.id) then
        notify(player, 'apartment_number_taken')
        return reply(false)
    end

    property.extra.rpId = apartmentRpId(number, building)
    props.SaveProperty(property)
    notify(player, 'apartment_number_set', number)

    reply(true)
end)

m:OnNet('realestate:deleteProperty', function(playerId, societyId, propertyId)
    local player = agent(playerId, societyId, PERMS.DESTROY_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    local PS = props.PropertyState

    if not property or property.extra.hostId or property.extra.buildingId then
        return
    end

    if property.state == PS.UNDER_CONSTRUCTION or property.state == PS.BEING_DESTROYED then
        return
    end

    if isDemolitionBlocked(property) then
        return notify(player, 'generic_error')
    end

    property.stateBeforeDestruction = property.state
    property.state = PS.BEING_DESTROYED
    property.destroyAt = now() + DEMOLITION_DELAY
    props.SaveProperty(property)

    player:Notify(('Destruction de ~b~%s~s~ ordonnée : elle aura lieu dans 24h.'):format(property.extra.rpId or 'la propriété'))
end)

m:OnNet('realestate:restoreProperty', function(playerId, societyId, propertyId)
    local player = agent(playerId, societyId, PERMS.DESTROY_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local props = propertiesMod()
    local PS = props.PropertyState

    if not property or property.state ~= PS.BEING_DESTROYED then
        return
    end

    property.state = property.stateBeforeDestruction or (property.holder and PS.OCCUPIED or PS.FOR_SALE)
    property.stateBeforeDestruction = nil
    property.destroyAt = nil
    props.SaveProperty(property)

    player:Notify(('Destruction de ~b~%s~s~ annulée.'):format(property.extra.rpId or 'la propriété'))
end)

local function validName(value)
    return type(value) == 'string' and Utils.ValidateInputString(value, { minLength = 1, maxLength = 32 }) or nil
end

m:OnNet('realestate:createDocumentProperty', function(playerId, societyId, propertyId, buyerFirstName, buyerLastName)
    local player = agent(playerId, societyId, PERMS.SELL_PROPERTY)
    local property = player and agencyProperty(societyId, propertyId)
    local inventory = inventoryMod()

    buyerFirstName, buyerLastName = validName(buyerFirstName), validName(buyerLastName)

    if not property or not inventory or not buyerFirstName or not buyerLastName then
        return notify(player, 'generic_error')
    end

    local character = player:GetCharacter()

    local record, reason = inventory.AddItemToCharacter(player, DOCUMENT_ITEM, 1, {
        buyerFirstName = buyerFirstName,
        buyerLastName = buyerLastName,
        sellerFirstName = character.firstname,
        sellerLastName = character.lastname,
        propertyName = property.extra.rpId or property.id,
        propertyId = property.id,
        dateTime = os.date('%d/%m/%Y %H:%M'),
    })

    if not record then
        player:Notify(reason or i18n('generic_error'))
        return
    end

    player:Notify(('Justificatif de vente de ~b~%s~s~ créé.'):format(property.extra.rpId or 'la propriété'))
end)

m:OnNet('realestate:showPlayerDocument', function(playerId, targetServerId)
    local player = getPlayer(playerId)
    local target = getPlayer(tonumber(targetServerId))
    local inventory = inventoryMod()

    if not player or not target or not inventory then
        return
    end

    local held = player:GetSession('heldItem')
    if not held or held.name ~= DOCUMENT_ITEM then
        return
    end

    local record = inventory.GetItem(held.inventoryId, held.uid)
    if not record or type(record.extra) ~= 'table' then
        return
    end

    local from = GetEntityCoords(GetPlayerPed(playerId))
    local to = GetEntityCoords(GetPlayerPed(target.source))
    if #(from - to) > SHOW_DOCUMENT_DISTANCE then
        return
    end

    m:EmitClient('realestate:watchDocument', target.source, record.extra)
end)

local previewing = {}

m:OnNetCb('tryInteriorPreview', function(playerId, reply)
    local player = getPlayer(playerId)

    if not player then
        return reply(false)
    end

    local allowed = isPropertiesStaff(player)

    if not allowed then
        local society = societyMod()

        for _, entry in ipairs(player:GetCharacter().societies or {}) do
            local agency = society.GetSociety(entry.id)

            if isAgency(agency) then
                allowed = true
                break
            end
        end
    end

    previewing[playerId] = allowed or nil
    reply(allowed)
end)

m:OnNet('closeInteriorPreview', function(playerId)
    previewing[playerId] = nil
end)

SEED.On('player:dropped', function(player)
    if player and player.source then
        previewing[player.source] = nil
    end
end)

local function refreshAgencyCache(society, character)
    if not isAgency(society) or not character then
        return
    end

    local player = SEED.GetPlayerByCharacterId and SEED.GetPlayerByCharacterId(character.id)
    local props = propertiesMod()

    if player and props and props.SendAgencyCache then
        props.SendAgencyCache(player)
    end
end

SEED.On('society:memberAdded', refreshAgencyCache)
SEED.On('society:memberGradeChanged', refreshAgencyCache)

local STARTING_FUNDS <const> = 100000000
local STARTING_FUNDS_FLAG <const> = 'realestateStartingFunds'

local function grantStartingFunds(agency)
    local society = societyMod()

    if not society or not isAgency(agency) or agency.deletedAt then
        return
    end

    agency = society.GetSociety(agency.id) or agency
    agency.extra = type(agency.extra) == 'table' and agency.extra or {}

    if agency.extra[STARTING_FUNDS_FLAG] then
        return
    end

    agency.extra[STARTING_FUNDS_FLAG] = os.time()
    society.SaveSociety(agency)

    local balance = society.AddTreasury(agency.id, STARTING_FUNDS, 'realestate_starting_funds')
    IO.Info(('realestate: %s a reçu ses fonds de départ (%d$), solde %d$'):format(agency.name or agency.id, STARTING_FUNDS, balance or 0))
end

SEED.On('society:created', function(society)
    grantStartingFunds(society)
end)

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    local society = societyMod()

    for _, agency in pairs(society and society.GetAllSocieties() or {}) do
        grantStartingFunds(agency)
    end

    IO.Debug('jobsbuilder: realestate server ready')
end)
