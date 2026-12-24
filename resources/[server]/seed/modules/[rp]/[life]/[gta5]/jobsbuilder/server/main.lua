local m = Modules.Get('jobsbuilder')

if not m then
    return
end

local CFG <const> = m:CFG()
local SGP <const> = E.SGPermissions

local helicopterAt = {}

local SERVICES <const> = 'society_services'
local ANNOUNCEMENTS <const> = 'society_announcements'
local RATINGS <const> = 'society_ratings'
local FINES <const> = 'penal_code_fines'
local ALERTS <const> = 'police_alerts'

m.Server = m.Server or {}

local function societyMod()
    return Modules.Get('society')
end

local function inventoryMod()
    return Modules.Get('inventory')
end

function m.GetMembership(player, societyId)
    local character = player and player:GetCharacter()
    local societies = societyMod()

    if not character or not societies or type(societyId) ~= 'string' then
        return nil
    end

    return societies.GetCharacterEntry(character, societyId)
end

function m.GetMemberGrade(player, societyId)
    local entry = m.GetMembership(player, societyId)
    local society = entry and societyMod().GetSociety(societyId)

    if not society then
        return nil
    end

    for _, grade in ipairs(society.grades or {}) do
        if grade.id == entry.gradeId then
            return grade
        end
    end

    return nil
end

function m.HasJobPermission(player, societyId, permission, groupId)
    if player:IsOwner() then
        return true
    end

    local grade = m.GetMemberGrade(player, societyId)

    if not grade then
        return false
    end

    if grade.type == 'boss' or grade.permissions == SGP.ALL then
        return true
    end

    local value = grade.permissions or 0

    if groupId then
        value = grade.permissionsGroups and grade.permissionsGroups[groupId] or 0
    end

    return (value & permission) ~= 0
end

function m.GetSocietySchema(societyId)
    local society = societyMod() and societyMod().GetSociety(societyId)

    if not society then
        return nil
    end

    return society.schemaName or (society.extra and society.extra.SchemaName) or 'basic'
end

function m.GetPlayerJobOfSchema(player, schemaName, inService)
    local character = player and player:GetCharacter()

    if not character then
        return nil
    end

    for _, entry in ipairs(character.societies or {}) do
        if entry.type == 'job' and m.GetSocietySchema(entry.id) == schemaName and (not inService or entry.inService) then
            return entry, societyMod().GetSociety(entry.id)
        end
    end

    return nil
end

function m.CheckJob(player, societyId, schemaName, inService)
    if not societyId then
        return m.GetPlayerJobOfSchema(player, schemaName, inService)
    end

    local entry = m.GetMembership(player, societyId)

    if not entry or (schemaName and m.GetSocietySchema(societyId) ~= schemaName) or (inService and not entry.inService) then
        return nil
    end

    return entry, societyMod().GetSociety(societyId)
end

function m.GetSchemaMembers(schemaName, inService)
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if m.GetPlayerJobOfSchema(player, schemaName, inService) then
            list[#list + 1] = player
        end
    end

    return list
end

function m.CountSchemaMembers(schemaName, inService)
    return #m.GetSchemaMembers(schemaName, inService)
end

function m.Distance(playerId, otherId)
    local a, b = GetPlayerPed(playerId), GetPlayerPed(otherId)

    if a == 0 or b == 0 then
        return math.huge
    end

    return #(GetEntityCoords(a) - GetEntityCoords(b))
end

function m.PlayerCoords(playerId)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
end

function m.FullName(player)
    local character = player and player:GetCharacter()

    if not character then
        return '?'
    end

    return ('%s %s'):format(character.firstname or '', character.lastname or '')
end

local function stockIdOf(societyId)
    return ('society:%s'):format(societyId)
end

function m.EnsureStock(societyId, name)
    local inventory = inventoryMod()
    local id = stockIdOf(societyId)

    if inventory and not inventory.GetInventory(id) then
        inventory.RegisterInventory(id, { name = ('Coffre - %s'):format(name or societyId), maxWeight = CFG.JobChestMaxWeight or 1000, slots = CFG.JobChestSlots or 100 })
    end

    return id
end

CreateThread(function()
    while not societyMod() do
        Wait(500)
    end

    societyMod().AddMembershipDecorator(function(society, membership)
        if society.type == 'job' then
            membership.inventoryId = stockIdOf(society.id)
        end
    end)
end)

local function canUseStock(player, societyId)
    return m.GetMembership(player, societyId) ~= nil and (m.HasJobPermission(player, societyId, SGP.ACCESS_ITEMS) or m.HasJobPermission(player, societyId, SGP.ACCESS_WEAPONS))
end

m:OnNet('openedStock', function(playerId, societyId)
    local player = SEED.GetPlayer(playerId)
    local society = societyMod().GetSociety(societyId)

    if not player or not society or not canUseStock(player, societyId) then
        return
    end

    inventoryMod().OpenInventoryFor(playerId, m.EnsureStock(societyId, society.name))
end)

m:OnNet('closedStock', function(playerId, societyId)
    if type(societyId) == 'string' then
        inventoryMod().CloseInventoryFor(playerId, stockIdOf(societyId))
    end
end)

m:OnNet('getStockItem', function(playerId, societyId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local society = societyMod().GetSociety(societyId)

    if not player or not society or not canUseStock(player, societyId) then
        return
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = inventoryMod().TransferToCharacter(player, m.EnsureStock(societyId, society.name), name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('putStockItem', function(playerId, societyId, name, amount, uniqueId, toSlot, fromSlot)
    local player = SEED.GetPlayer(playerId)
    local society = societyMod().GetSociety(societyId)

    if not player or not society or not canUseStock(player, societyId) then
        return
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = inventoryMod().TransferFromCharacter(player, m.EnsureStock(societyId, society.name), name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('dropStockItem', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify('Impossible de jeter depuis le coffre : prends l\'objet d\'abord.')
    end
end)

m:OnNet('putStockLoot', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify('Ramasse l\'objet d\'abord, puis range-le.')
    end
end)

local function openServiceOf(societyId, characterId)
    for id, service in pairs(DB.Find(SERVICES, { societyId = societyId }) or {}) do
        if service.characterId == characterId and not service.endTime then
            service.id = service.id or id
            return service
        end
    end

    return nil
end

function m.SetInService(player, societyId, inService)
    local character = player:GetCharacter()
    local entry = m.GetMembership(player, societyId)
    local societies = societyMod()

    if not entry then
        return false
    end

    entry.inService = inService == true
    SEED.SaveCharacter(character)

    local service = openServiceOf(societyId, character.id)

    if entry.inService and not service then
        local record = { id = DB.GenerateId(), societyId = societyId, characterId = character.id, startTime = os.time(), createdAt = os.time() }
        DB.Set(SERVICES, record.id, record)
    elseif not entry.inService and service then
        service.endTime = os.time()
        DB.Set(SERVICES, service.id, service)
    end

    for _, member in ipairs(societies.GetOnlineMembers(societyId)) do
        SEED.EmitClient('gm:data', member.source, 'society:member:inServiceUpdated', { societyId = societyId, characterId = character.id, inService = entry.inService })
        societies:EmitClient('servicesTimesUpdated', member.source, societyId)
    end

    SEED.Emit('jobsbuilder:serviceChanged', player, societyId, entry.inService, m.GetSocietySchema(societyId))

    return true
end

m:OnNetCb('toggleInService', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local entry = player and m.GetMembership(player, societyId)

    if not entry then
        return reply(0x1)
    end

    m.SetInService(player, societyId, not entry.inService)
    player:Notify(entry.inService and 'Vous êtes ~g~en service~s~.' or 'Vous n\'êtes ~r~plus en service~s~.')
    reply(nil, entry.inService)
end)

SEED.On('player:dropped', function(player)
    if player then
        helicopterAt[player.source] = nil
    end

    local character = player and player:GetCharacter()

    if not character then
        return
    end

    for _, entry in ipairs(character.societies or {}) do
        if entry.inService then
            entry.inService = false

            local service = openServiceOf(entry.id, character.id)
            if service then
                service.endTime = os.time()
                DB.Set(SERVICES, service.id, service)
            end
        end
    end

    SEED.SaveCharacter(character)
end)

local lastAnnouncementAt = {}

m:OnNetCb('sendAnnouncement', function(playerId, reply, societyId, message)
    local player = SEED.GetPlayer(playerId)
    local entry = player and m.GetMembership(player, societyId)
    local society = entry and societyMod().GetSociety(societyId)

    if not society or type(message) ~= 'string' then
        return reply(0x1)
    end

    if not CFG.AnnouncementsNoPermissionNeeded and not (m.HasJobPermission(player, societyId, SGP.MANAGE_MEMBERS) or m.HasJobPermission(player, societyId, SGP.MANAGE_TREASURY) or m.HasJobPermission(player, societyId, SGP.MANAGE_GRADES)) then
        return reply(0x1)
    end

    message = message:sub(1, CFG.AnnouncementsMaxChars or 80)

    if #message < 1 then
        return reply(0x1)
    end

    local delay = CFG.AnnouncementsDelayPerJob or 60000
    local elapsed = lastAnnouncementAt[societyId] and GetGameTimer() - lastAnnouncementAt[societyId]

    if elapsed and elapsed < delay then
        return reply(0x2, delay - elapsed)
    end

    lastAnnouncementAt[societyId] = GetGameTimer()

    local logo = society.settings and society.settings.logoUrl ~= '' and society.settings.logoUrl or nil
    m:EmitClient('receiveAnnouncement', -1, society.name, message, logo)

    local record = { id = DB.GenerateId(), societyId = societyId, message = message, timestamp = os.time(), name = m.FullName(player) }
    DB.Set(ANNOUNCEMENTS, record.id, record)

    reply(nil)
end)

m:OnNetCb('rateSociety', function(playerId, reply, societyId, value)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local society = societyMod().GetSociety(societyId)

    value = math.floor(tonumber(value) or 0)

    if not character or not society or not (value >= 1 and value <= 5) then
        return reply(0x1)
    end

    local id = ('%s:%s'):format(societyId, character.id)

    if DB.Get(RATINGS, id) then
        return reply(0x2)
    end

    DB.Set(RATINGS, id, { id = id, societyId = societyId, characterId = character.id, value = value, timestamp = os.time() })

    local total, count = 0, 0
    for _, rating in pairs(DB.Find(RATINGS, { societyId = societyId }) or {}) do
        total, count = total + (rating.value or 0), count + 1
    end

    society.rating = count > 0 and (total / count) or nil
    society.ratingsCount = count
    societyMod().SaveSociety(society)

    reply(nil)
end)

local DEFAULT_FINES <const> = {
    { 'Excès de vitesse', 500, 0 }, { 'Stationnement gênant', 250, 0 }, { 'Conduite sans permis', 1500, 1 },
    { 'Refus d\'obtempérer', 2500, 1 }, { 'Conduite dangereuse', 2000, 1 }, { 'Insulte à agent', 1000, 1 },
    { 'Port d\'arme illégal', 7500, 2 }, { 'Possession de stupéfiants', 5000, 2 }, { 'Vol de véhicule', 6000, 2 },
    { 'Agression', 8000, 2 }, { 'Braquage', 25000, 3 }, { 'Prise d\'otage', 35000, 3 }, { 'Tentative de meurtre', 40000, 3 },
    { 'Trafic de stupéfiants', 50000, 4 }, { 'Meurtre', 75000, 4 },
}

local function allFines()
    local list = {}

    for id, fine in pairs(DB.All(FINES) or {}) do
        fine.id = fine.id or id
        list[#list + 1] = fine
    end

    table.sort(list, function(a, b)
        if (a.categoryId or 0) ~= (b.categoryId or 0) then
            return (a.categoryId or 0) < (b.categoryId or 0)
        end

        return (a.amount or 0) < (b.amount or 0)
    end)

    return list
end

local function presetOf(fine)
    return { id = fine.id, name = fine.name, label = fine.name, amount = fine.amount, unitPrice = fine.amount, categoryId = fine.categoryId or 0, description = fine.description }
end

local function canFine(player, societyId)
    local schema = m.GetSocietySchema(societyId)
    return m.GetMembership(player, societyId) ~= nil and (schema == 'police' or schema == 'government' or schema == 'security' or schema == 'taxation')
end

m:OnNetCb('getPenalCodeFines', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not canFine(player, societyId) then
        return reply(nil)
    end

    local list = {}

    for i, fine in ipairs(allFines()) do
        list[i] = presetOf(fine)
    end

    reply(list)
end)

m:OnNetCb('getFineTargetName', function(playerId, reply, societyId, targetId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)

    if not player or not target or not canFine(player, societyId) or m.Distance(playerId, target.source) > 10.0 then
        return reply(nil)
    end

    reply(m.FullName(target))
end)

m:OnNet('sendFine', function(playerId, societyId, targetId, entries)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)
    local society = societyMod().GetSociety(societyId)
    local billing = Modules.Get('billing-gta5')

    if not player or not target or target.source == playerId or not society or not billing or not canFine(player, societyId) or type(entries) ~= 'table' then
        return
    end

    if m.Distance(playerId, target.source) > 10.0 then
        return player:Notify('La personne est trop loin.')
    end

    local items = {}

    for i = 1, math.min(#entries, 32) do
        local entry = entries[i]

        if type(entry) == 'table' then
            local label = entry.label or entry.name
            local price = tonumber(entry.unitPrice or entry.amount or entry.price)

            if type(label) == 'string' and price and price > 0 then
                items[#items + 1] = { label = label:sub(1, 64), quantity = math.max(1, math.min(100, math.floor(tonumber(entry.quantity) or 1))), unitPrice = math.floor(math.min(price, 10000000)) }
            end
        end
    end

    if #items == 0 then
        return player:Notify('Amende vide.')
    end

    local coords = m.PlayerCoords(playerId)
    local bill = billing.SendPermanentBill(target, {
        societyId = societyId,
        societyName = society.name,
        societyLogoUrl = society.settings and society.settings.logoUrl or '',
        schemaName = m.GetSocietySchema(societyId),
        authorName = m.FullName(player),
        items = items,
        location = { x = coords.x, y = coords.y, z = coords.z },
    })

    if bill then
        player:Notify(('Amende de ~g~%s $~s~ envoyée à %s.'):format(bill.amount, m.FullName(target)))
    end
end)

local function canManageFines(player)
    return player and (player:IsOwner() or player:HasPermission('manage_fines') or player:HasPermission('access_admin_menu'))
end

m:OnNetCb('getFines', function(playerId, reply)
    if not canManageFines(SEED.GetPlayer(playerId)) then
        return reply({})
    end

    local list = {}
    for i, fine in ipairs(allFines()) do
        list[i] = presetOf(fine)
    end

    reply(list)
end)

m:OnNetCb('addFine', function(playerId, reply, name, amount, category, description)
    if not canManageFines(SEED.GetPlayer(playerId)) then
        return reply(false, 0x3)
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or #name < 2 or not amount or not (amount >= 0 and amount <= 10000000) then
        return reply(false, 0x1)
    end

    local fine = { id = DB.GenerateId(), name = name:sub(1, 64), amount = math.floor(amount), categoryId = math.max(0, math.min(5, math.floor(tonumber(category) or 0))), description = type(description) == 'string' and description:sub(1, 200) or nil }
    DB.Set(FINES, fine.id, fine)
    reply(true)
end)

m:OnNetCb('editFine', function(playerId, reply, fineId, name, amount, description)
    if not canManageFines(SEED.GetPlayer(playerId)) then
        return reply(false, 0x3)
    end

    local fine = type(fineId) == 'string' and DB.Get(FINES, fineId)

    if not fine then
        return reply(false, 0x1)
    end

    if type(name) == 'string' and #name >= 2 then
        fine.name = name:sub(1, 64)
    end

    if tonumber(amount) and tonumber(amount) >= 0 and tonumber(amount) <= 10000000 then
        fine.amount = math.floor(tonumber(amount))
    end

    fine.description = type(description) == 'string' and description:sub(1, 200) or fine.description
    DB.Set(FINES, fine.id, fine)
    reply(true)
end)

m:OnNetCb('deleteFine', function(playerId, reply, fineId)
    if not canManageFines(SEED.GetPlayer(playerId)) then
        return reply(false, 0x3)
    end

    if type(fineId) ~= 'string' or not DB.Get(FINES, fineId) then
        return reply(false, 0x1)
    end

    DB.Delete(FINES, fineId)
    reply(true)
end)

function m.RecordAlert(player, alertType, societyId, title, firstText, secondText, photo)
    local society = societyMod().GetSociety(societyId)
    local record = {
        id = DB.GenerateId(),
        type = alertType,
        title = title or '',
        firstText = firstText,
        secondText = secondText,
        photo = photo,
        author = m.FullName(player),
        identifier = player and player:GetAccountId() or nil,
        society = society and society.name or societyId,
        timestamp = os.time(),
        date = os.date('%d/%m %H:%M'),
    }

    DB.Set(ALERTS, record.id, record)
end

m:OnNetCb('getPoliceAlertsHistory', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not (player:IsOwner() or player:HasPermission('view_police_alerts') or player:HasPermission('access_admin_menu')) then
        return reply({})
    end

    local list = {}
    for _, alert in pairs(DB.All(ALERTS) or {}) do
        list[#list + 1] = alert
    end

    table.sort(list, function(a, b)
        return (a.timestamp or 0) > (b.timestamp or 0)
    end)

    while #list > 50 do
        table.remove(list)
    end

    reply(list)
end)

m:OnNet('deleteSocietyVehicle', function(playerId, societyId, netId)
    if netId == nil then
        return
    end

    local player = SEED.GetPlayer(playerId)
    local entity = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)

    if not player or not entity or entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then
        return
    end

    if not m.CheckJob(player, societyId, nil, true) then
        return
    end

    if #(GetEntityCoords(entity) - m.PlayerCoords(playerId)) > 15.0 then
        return
    end

    local vehicles = Modules.Get('vehicle')
    local owned = vehicles and vehicles.GetOwnedFromNetId and vehicles.GetOwnedFromNetId(tonumber(netId))

    if owned and not owned.societyId then
        return
    end

    DeleteEntity(entity)
end)

function m.SpawnJobHelicopter(player, jobId, defaultModel, plate)
    local playerId = player.source

    if (helicopterAt[playerId] or 0) > os.time() then
        return
    end

    local values = m.GetJobNodeValues(jobId)
    local spawn = values and values.helicopterSpawn

    if not spawn or type(spawn.x) ~= 'number' then
        player:Notify('Aucun point d\'apparition d\'hélicoptère configuré pour cette entreprise.')
        return
    end

    helicopterAt[playerId] = os.time() + 10

    local model = values.helicopterModel
    model = type(model) == 'string' and GetHashKey(model) or tonumber(model) or defaultModel

    local vehicle = CreateVehicleServerSetter(model, 'heli', spawn.x + 0.0, spawn.y + 0.0, spawn.z + 0.0, (spawn.w or 0.0) + 0.0)

    local timeout = GetGameTimer() + 5000
    while not DoesEntityExist(vehicle) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(vehicle) then
        return
    end

    SetVehicleNumberPlateText(vehicle, plate or 'SOCIETY')
    Entity(vehicle).state:set('societyVehicle', jobId, true)

    if values.helicopterLivery then
        Entity(vehicle).state:set('livery', tonumber(values.helicopterLivery), true)
    end

    local ped = GetPlayerPed(playerId)
    local tries = 0

    while GetPedInVehicleSeat(vehicle, -1) ~= ped and tries < 20 do
        SetPedIntoVehicle(ped, vehicle, -1)
        Wait(100)
        tries = tries + 1
    end
end

local function isJobNodeType(nodeType)
    return m.SchemaManager:DoesExists(nodeType)
end

local function vectorOf(value)
    if type(value) == 'table' and type(value.x) == 'number' and type(value.y) == 'number' and type(value.z) == 'number' then
        if type(value.w) == 'number' then
            return vector4(value.x, value.y, value.z, value.w)
        end

        return vector3(value.x, value.y, value.z)
    end

    if type(value) == 'table' then
        local out = {}

        for key, item in pairs(value) do
            out[key] = vectorOf(item)
        end

        return out
    end

    return value
end

function m.GetJobNodeValues(societyId)
    local editor = Modules.Get('world-editor')

    for _, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if not record.disabled and record.values and record.values.societyId == societyId and isJobNodeType(record.nodeType) then
            return record.values, record
        end
    end

    return nil
end

CreateThread(function()
    local editor = Modules.Get('world-editor')

    while not editor or not editor.Store or not editor.Store.BuildClientData do
        Wait(200)
        editor = Modules.Get('world-editor')
    end

    local build = editor.Store.BuildClientData

    editor.Store.BuildClientData = function(record)
        local data = build(record)

        if record and isJobNodeType(record.nodeType) then
            local values = record.values or {}
            local society = values.societyId and societyMod() and societyMod().GetSociety(values.societyId)

            data.societyId = values.societyId
            data.jobName = society and society.name or nil
            data.stockInventoryId = values.societyId and stockIdOf(values.societyId) or nil

            local memberData = {}

            for key, value in pairs(values) do
                memberData[key] = vectorOf(value)
            end

            data.memberData = memberData
        end

        return data
    end
end)

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    if not next(DB.All(FINES) or {}) then
        for _, fine in ipairs(DEFAULT_FINES) do
            local id = DB.GenerateId()
            DB.Set(FINES, id, { id = id, name = fine[1], amount = fine[2], categoryId = fine[3] })
        end
    end

    IO.Info('jobsbuilder: server ready')
end)
