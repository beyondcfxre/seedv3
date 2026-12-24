local m = Modules.Get('jobsbuilder')

if not m then
    return
end

local CFG <const> = m:CFG()
local SGP <const> = E.SGPermissions

local DECLARATIONS <const> = 'society_turnover_declarations'
local OPENINGS <const> = 'society_openings'
local MAX_NOTE_LENGTH <const> = 120
local MAX_HISTORY <const> = 50

local function societyMod()
    return Modules.Get('society')
end

local function memberOf(playerId, societyId, permission)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()

    if not player or not player:GetCharacter() or not societies or type(societyId) ~= 'string' then
        return nil
    end

    local society = societies.GetSociety(societyId)

    if not society then
        return nil
    end

    if permission then
        if not societies.Can(player, societyId, permission) then
            return nil
        end
    elseif not societies.GetCharacterEntry(player:GetCharacter(), societyId) and not player:IsOwner() then
        return nil
    end

    return player, society
end

local function pushToMembers(societyId, target, data)
    for _, member in ipairs(societyMod().GetOnlineMembers(societyId)) do
        SEED.EmitClient('gm:data', member.source, target, data)
    end
end

m:OnNetCb('getTurnoverDeclarations', function(playerId, reply, societyId)
    if not memberOf(playerId, societyId, SGP.MANAGE_TREASURY) then
        return reply({})
    end

    local list = {}

    for _, declaration in pairs(DB.All(DECLARATIONS) or {}) do
        if declaration.societyId == societyId then
            list[#list + 1] = { amount = declaration.amount, note = declaration.note, timestamp = declaration.timestamp }
        end
    end

    reply(list)
end)

m:OnNetCb('declareTurnover', function(playerId, reply, societyId, amount, note)
    local player = memberOf(playerId, societyId, SGP.MANAGE_TREASURY)

    if not player then
        return reply(true, 'Tu n\'as pas accès à la trésorerie')
    end

    amount = tonumber(amount) or 0

    if not (amount > 0 and amount <= 1000000000) then
        return reply(true, 'Montant invalide')
    end

    amount = math.floor(amount)
    note = type(note) == 'string' and note:sub(1, MAX_NOTE_LENGTH) or ''

    local declaration = {
        id = DB.GenerateId(),
        societyId = societyId,
        amount = amount,
        note = note,
        timestamp = os.time(),
        characterId = player:GetCharacter().id,
    }

    DB.Set(DECLARATIONS, declaration.id, declaration)
    pushToMembers(societyId, 'society:turnoverDeclared', { societyId = societyId, declaration = declaration })

    reply(nil, 'Chiffre d\'affaires déclaré')
end)

local lastSettingsAt = {}
local SETTINGS_DELAY_MS <const> = 5000

local function cleanPresets(presets)
    local list = {}
    local maxCount = CFG.MaxBillPresets or 20
    local maxPrice = CFG.MaxBillPresetPrice or 999999999
    local maxLabel = CFG.MaxBillPresetLabelLength or 64

    for _, preset in ipairs(type(presets) == 'table' and presets or {}) do
        if #list >= maxCount then
            break
        end

        local label = type(preset) == 'table' and type(preset.label) == 'string' and preset.label:sub(1, maxLabel)
        local price = type(preset) == 'table' and math.floor(tonumber(preset.price) or 0)

        if label and label ~= '' and price and price > 0 and price <= maxPrice then
            list[#list + 1] = { label = label, price = price }
        end
    end

    return list
end

m:OnNetCb('saveSettings', function(playerId, reply, societyId, settings)
    local player, society = memberOf(playerId, societyId, nil)
    local societies = societyMod()

    if not player then
        return reply('Accès refusé')
    end

    if not societies.Can(player, societyId, SGP.MANAGE_MEMBERS) and not societies.Can(player, societyId, SGP.MANAGE_BILL_PRESETS or SGP.MANAGE_MEMBERS) then
        return reply('Accès refusé')
    end

    if type(settings) ~= 'table' then
        return reply('Réglages invalides')
    end

    local elapsed = lastSettingsAt[societyId] and (GetGameTimer() - lastSettingsAt[societyId])

    if elapsed and elapsed < SETTINGS_DELAY_MS then
        return reply(0x1, SETTINGS_DELAY_MS - elapsed)
    end

    lastSettingsAt[societyId] = GetGameTimer()

    local current = society.settings or {}
    local logoUrl = type(settings.logoUrl) == 'string' and settings.logoUrl:sub(1, 300) or current.logoUrl or ''

    if logoUrl ~= '' and not logoUrl:match('^https://') then
        return reply('Le logo doit être une adresse https://')
    end

    local merged = {}

    for key, value in pairs(current) do
        merged[key] = value
    end

    for key, value in pairs(settings) do
        if type(key) == 'string' and (type(value) == 'string' or type(value) == 'number' or type(value) == 'boolean') then
            merged[key] = type(value) == 'string' and value:sub(1, 300) or value
        end
    end

    merged.logoUrl = logoUrl
    merged.billPresets = cleanPresets(settings.billPresets or current.billPresets)

    society.settings = merged
    societies.SaveSociety(society)

    pushToMembers(societyId, 'society:settings', { societyId = societyId, settings = merged })

    reply(nil)
end)

local lastToggleAt = {}

m:OnNetCb('toggleOpenSociety', function(playerId, reply, societyId)
    local player, society = memberOf(playerId, societyId, nil)

    if not player or society.type ~= 'job' then
        return reply(true, society and society.isOpened == true or false)
    end

    local delay = CFG.OpenSocietyRetryDelay or 10000
    local elapsed = lastToggleAt[societyId] and (GetGameTimer() - lastToggleAt[societyId])

    if elapsed and elapsed < delay then
        return reply(0x1, society.isOpened == true, delay - elapsed)
    end

    lastToggleAt[societyId] = GetGameTimer()

    society.isOpened = not (society.isOpened == true)
    societyMod().SaveSociety(society)

    local entry = {
        id = DB.GenerateId(),
        societyId = societyId,
        isOpened = society.isOpened,
        timestamp = os.time(),
        name = player:GetFullName() or player:GetName(),
    }

    DB.Set(OPENINGS, entry.id, entry)
    pushToMembers(societyId, 'society:isOpened', { societyId = societyId, isOpened = society.isOpened })

    reply(nil, society.isOpened)
end)

local function history(collection, societyId)
    local list = {}

    for _, entry in pairs(DB.All(collection) or {}) do
        if entry.societyId == societyId then
            list[#list + 1] = entry
        end
    end

    table.sort(list, function(a, b)
        return (a.timestamp or 0) > (b.timestamp or 0)
    end)

    while #list > MAX_HISTORY do
        table.remove(list)
    end

    return list
end

m:OnNetCb('getOpeningHoursHistory', function(playerId, reply, societyId)
    if not memberOf(playerId, societyId, nil) then
        return reply({})
    end

    reply(history(OPENINGS, societyId))
end)

m:OnNetCb('getAnnouncementsHistory', function(playerId, reply, societyId)
    if not memberOf(playerId, societyId, nil) then
        return reply({})
    end

    reply(history('society_announcements', societyId))
end)

m:OnNetCb('vehicle-dealer:getHistorySell', function(playerId, reply, societyId, page)
    if not memberOf(playerId, societyId, nil) then
        return reply({ sales = {}, total = 0, perPage = 10 })
    end

    local sales = history('vehicle_dealer_sales', societyId)
    local perPage = 10
    page = math.max(1, math.floor(tonumber(page) or 1))

    local slice = {}

    for i = (page - 1) * perPage + 1, math.min(#sales, page * perPage) do
        slice[#slice + 1] = sales[i]
    end

    reply({ sales = slice, total = #sales, perPage = perPage })
end)
