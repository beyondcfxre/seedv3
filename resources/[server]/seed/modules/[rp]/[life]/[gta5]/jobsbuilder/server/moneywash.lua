local m = Modules.Get('jobsbuilder')

if not m then
    return
end

local CFG <const> = m:CFG()
local SGP <const> = E.SGPermissions

local COLLECTION <const> = 'society_washes'
local CHECK_INTERVAL_MS <const> = 30 * 1000

local function societyMod()
    return Modules.Get('society')
end

local function canWash(societyId)
    local editor = Modules.Get('world-editor')
    local store = editor and editor.Store

    for _, record in pairs(store and store.nodes or {}) do
        local values = record.values

        if type(values) == 'table' and values.societyId == societyId and not record.disabled then
            return values.canWash == true
        end
    end

    return false
end

local lastWashAt = {}

m:OnNetCb('washMoney', function(playerId, reply, societyId, amount)
    local player = SEED.GetPlayer(playerId)
    local societies = societyMod()

    if not player or not player:GetCharacter() or not societies then
        return reply('Action impossible')
    end

    local society = type(societyId) == 'string' and societies.GetSociety(societyId)

    if not society or society.type ~= 'job' then
        return reply('Entreprise introuvable')
    end

    if not societies.Can(player, societyId, SGP.MANAGE_TREASURY) then
        return reply('Tu n\'as pas accès à la trésorerie')
    end

    if not canWash(societyId) then
        return reply('Cette entreprise ne peut pas blanchir d\'argent')
    end

    amount = tonumber(amount) or 0

    if amount ~= amount or amount == math.huge or amount == -math.huge then
        return reply('Montant invalide')
    end

    amount = math.floor(amount)

    local minimum = CFG.MinWashAmount or 50000

    if amount < minimum then
        return reply(('Montant minimum : %s'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(minimum, 'cash', true) or tostring(minimum)))
    end

    if lastWashAt[playerId] and GetGameTimer() - lastWashAt[playerId] < 2000 then
        return reply('Patiente un instant')
    end

    lastWashAt[playerId] = GetGameTimer()

    if player:GetCurrency('black_cash') < amount or not player:RemoveCurrency('black_cash', amount, 'society_wash') then
        return reply('Tu n\'as pas assez d\'argent sale')
    end

    local id = DB.GenerateId()

    DB.Set(COLLECTION, id, {
        id = id,
        societyId = societyId,
        amount = amount,
        characterId = player:GetCharacter().id,
        createdAt = os.time(),
        readyAt = os.time() + (CFG.TimeToWashSeconds or 86400),
    })

    IO.Info(('jobsbuilder: %s washes %d through %s'):format(player:GetName() or tostring(playerId), amount, society.name or societyId))

    reply(nil)
end)

SEED.On('player:dropped', function(player)
    if player then
        lastWashAt[player.source] = nil
    end
end)

local function settle()
    local societies = societyMod()

    if not societies or not DB or not DB.IsReady() then
        return
    end

    local now = os.time()

    for id, wash in pairs(DB.All(COLLECTION) or {}) do
        if type(wash) == 'table' and (wash.readyAt or 0) <= now then
            if societies.GetSociety(wash.societyId) then
                societies.AddTreasury(wash.societyId, wash.amount, 'money_wash')
            end

            DB.Delete(COLLECTION, wash.id or id)
        end
    end
end

CreateThread(function()
    while true do
        Wait(CHECK_INTERVAL_MS)

        local ok, err = pcall(settle)

        if not ok then
            IO.Warn(('jobsbuilder: money washes not settled: %s'):format(tostring(err)))
        end
    end
end)
