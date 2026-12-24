local m = Modules.Get('admin')

if not m then
    return
end

local PERMISSION <const> = 'manage_jobs'

local JOB_SCHEMAS <const> = {
    { name = 'basic', label = 'Entreprise simple' },
    { name = 'police', label = 'Police' },
    { name = 'ambulance', label = 'Ambulance / EMS' },
    { name = 'firefighter', label = 'Pompiers' },
    { name = 'mechanic', label = 'Mécanicien' },
    { name = 'taxi', label = 'Taxi' },
    { name = 'restaurant', label = 'Restaurant' },
    { name = 'bar', label = 'Bar' },
    { name = 'delivery', label = 'Livraison' },
    { name = 'journalist', label = 'Journaliste' },
    { name = 'government', label = 'Gouvernement' },
    { name = 'taxation', label = 'Impôts' },
    { name = 'realestate', label = 'Agence immobilière' },
    { name = 'vehicle-dealer', label = 'Concessionnaire' },
    { name = 'security', label = 'Sécurité' },
    { name = 'barber', label = 'Barbier' },
    { name = 'tattoo', label = 'Tatoueur' },
    { name = 'jewelry', label = 'Bijouterie' },
    { name = 'laboratory', label = 'Laboratoire' },
    { name = 'label', label = 'Label musical' },
}

local schemaLabels = {}

for _, schema in ipairs(JOB_SCHEMAS) do
    schemaLabels[schema.name] = schema.label
end

local function society()
    return Modules.Get('society')
end

local function allowed(playerId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, PERMISSION) then
        return nil
    end

    return caller
end

local function countMembers()
    local counts = {}

    for _, character in pairs(DB.All('characters') or {}) do
        for _, entry in ipairs(character.societies or {}) do
            if entry.id then
                counts[entry.id] = (counts[entry.id] or 0) + 1
            end
        end
    end

    return counts
end

local function toJobEntry(doc, counts)
    return {
        id = doc.id,
        name = doc.name or '?',
        type = doc.type,
        schemaName = doc.schemaName,
        schemaLabel = doc.schemaName and (schemaLabels[doc.schemaName] or doc.schemaName) or 'Aucun',
        membersCount = counts[doc.id] or 0,
        maxSlots = (doc.capacity or 0) > 0 and doc.capacity or nil,
        treasury = doc.treasury or 0,
        grades = doc.grades or {},
    }
end

local function getJob(societyId)
    local mod = society()
    local doc = mod and type(societyId) == 'string' and mod.GetSociety(societyId) or nil

    if not doc or doc.type ~= 'job' or doc.deletedAt then
        return nil
    end

    return doc
end

local function logAction(caller, message)
    local logs = Modules.Get('logs')

    if logs and logs.Write then
        pcall(logs.Write, 'staff.jobs', message, { actor = caller })
    end

    IO.Info(('[admin] %s: %s'):format(caller and caller.name or '?', message))
end

m:OnNetCb('jobs:getSchemas', function(playerId, reply)
    if not allowed(playerId) then
        return reply({})
    end

    reply(JOB_SCHEMAS)
end)

m:OnNetCb('jobs:getList', function(playerId, reply)
    local mod = society()

    if not allowed(playerId) or not mod then
        return reply({})
    end

    local counts = countMembers()
    local list = {}

    for _, doc in pairs(mod.GetAllSocieties() or {}) do
        if doc.type == 'job' and not doc.deletedAt then
            if doc.schemaName and (type(doc.extra) ~= 'table' or doc.extra.SchemaName == nil) then
                doc.extra = type(doc.extra) == 'table' and doc.extra or {}
                doc.extra.SchemaName = doc.schemaName
                mod.SaveSociety(doc)
            end

            list[#list + 1] = toJobEntry(doc, counts)
        end
    end

    table.sort(list, function(a, b)
        return tostring(a.name):lower() < tostring(b.name):lower()
    end)

    reply(list)
end)

m:OnNetCb('jobs:create', function(playerId, reply, name, schemaName)
    local caller = allowed(playerId)
    local mod = society()

    if not caller then
        return reply('Permission insuffisante.')
    end

    if not mod or not mod.CreateSociety then
        return reply('Le module société est absent.')
    end

    if type(schemaName) ~= 'string' or not schemaLabels[schemaName] then
        return reply('Type de métier invalide.')
    end

    local created, err = mod.CreateSociety(name, 'job', { schemaName = schemaName, extra = { SchemaName = schemaName } })

    if not created then
        local messages = {
            invalid_name = 'Nom invalide (2 à 48 caractères).',
            invalid_type = 'Type de société invalide.',
            already_exists = 'Ce métier existe déjà.',
        }

        return reply(messages[err] or ('Création impossible (%s).'):format(tostring(err)))
    end

    logAction(caller, ('métier créé: %s (%s, %s)'):format(created.name, schemaName, created.id))
    reply(nil, toJobEntry(created, {}))
end)

m:OnNetCb('jobs:rename', function(playerId, reply, societyId, name)
    local caller = allowed(playerId)
    local mod = society()
    local doc = getJob(societyId)

    if not caller then
        return reply('Permission insuffisante.')
    end

    if not doc then
        return reply('Métier introuvable.')
    end

    name = Utils.ValidateInputString(name, { minLength = 2, maxLength = 48 })

    if not name then
        return reply('Nom invalide (2 à 48 caractères).')
    end

    logAction(caller, ('métier renommé: %s -> %s (%s)'):format(doc.name, name, doc.id))

    doc.name = name
    mod.SaveSociety(doc)

    for _, player in pairs(SEED.GetPlayers()) do
        local character = player:GetCharacter()

        for _, entry in ipairs(character and character.societies or {}) do
            if entry.id == doc.id then
                entry.name = name
                SEED.EmitClient('gm:data', player.source, 'society:renamed', { societyId = doc.id, name = name })
            end
        end
    end

    reply(nil)
end)

m:OnNetCb('jobs:setSchema', function(playerId, reply, societyId, schemaName)
    local caller = allowed(playerId)
    local mod = society()
    local doc = getJob(societyId)

    if not caller then
        return reply('Permission insuffisante.')
    end

    if not doc then
        return reply('Métier introuvable.')
    end

    if type(schemaName) ~= 'string' or not schemaLabels[schemaName] then
        return reply('Type de métier invalide.')
    end

    logAction(caller, ('type du métier %s: %s -> %s'):format(doc.name, tostring(doc.schemaName), schemaName))

    doc.schemaName = schemaName
    doc.extra = doc.extra or {}
    doc.extra.SchemaName = schemaName
    mod.SaveSociety(doc)
    reply(nil)
end)

m:OnNetCb('jobs:setCapacity', function(playerId, reply, societyId, capacity)
    local caller = allowed(playerId)
    local mod = society()
    local doc = getJob(societyId)

    if not caller then
        return reply('Permission insuffisante.')
    end

    if not doc then
        return reply('Métier introuvable.')
    end

    capacity = math.tointeger(tonumber(capacity))

    if not capacity or capacity < 0 or capacity > 1000 then
        return reply('Nombre de places invalide (0 = illimité).')
    end

    doc.capacity = capacity
    mod.SaveSociety(doc)
    logAction(caller, ('places du métier %s: %d'):format(doc.name, capacity))
    reply(nil)
end)

m:OnNetCb('jobs:delete', function(playerId, reply, societyId)
    local caller = allowed(playerId)
    local mod = society()
    local doc = getJob(societyId)

    if not caller then
        return reply('Permission insuffisante.')
    end

    if not doc then
        return reply('Métier introuvable.')
    end

    for _, player in pairs(SEED.GetPlayers()) do
        local character = player:GetCharacter()

        for i = #(character and character.societies or {}), 1, -1 do
            if character.societies[i].id == doc.id then
                table.remove(character.societies, i)
                SEED.EmitClient('gm:data', player.source, 'society:removed', doc.id)
            end
        end
    end

    if not mod.DeleteSociety(doc.id) then
        return reply('Suppression impossible.')
    end

    logAction(caller, ('métier supprimé: %s (%s)'):format(doc.name, doc.id))
    reply(nil)
end)

local function findSociety(query)
    local mod = society()

    if not mod or query == '' then
        return nil, 'Société introuvable.'
    end

    local byId = mod.GetSociety(query)
    if byId and not byId.deletedAt then
        return byId
    end

    local lower = query:lower()
    local exact, partial = nil, {}

    for _, doc in pairs(mod.GetAllSocieties() or {}) do
        local name = tostring(doc.name or ''):lower()

        if not doc.deletedAt then
            if name == lower then
                exact = doc
                break
            elseif name:find(lower, 1, true) then
                partial[#partial + 1] = doc
            end
        end
    end

    if exact then
        return mod.GetSociety(exact.id) or exact
    end

    if #partial == 1 then
        return mod.GetSociety(partial[1].id) or partial[1]
    end

    if #partial > 1 then
        local names = {}
        for i = 1, math.min(#partial, 5) do
            names[i] = partial[i].name
        end

        return nil, ('Plusieurs sociétés correspondent : %s'):format(table.concat(names, ', '))
    end

    return nil, 'Société introuvable.'
end

SEED.AddCommand('societymoney', function(playerId, args, admin, reply)
    local mod = society()

    if not mod then
        return reply('Le module société est absent.')
    end

    local amount = tonumber(args[#args])
    local last = amount and #args - 1 or #args
    local query = table.concat(args, ' ', 1, math.max(last, 0))

    local doc, err = findSociety(query)

    if not doc then
        return reply(err)
    end

    if not amount then
        return reply(('%s : %d$ en trésorerie.'):format(doc.name, doc.treasury or 0))
    end

    amount = math.floor(amount)

    if amount == 0 or amount ~= amount or math.abs(amount) >= 1e12 then
        return reply('Montant invalide.')
    end

    local balance

    if amount > 0 then
        balance = mod.AddTreasury(doc.id, amount, 'staff')
    else
        if not mod.RemoveTreasury(doc.id, -amount, 'staff') then
            return reply(('Fonds insuffisants : %s n\'a que %d$.'):format(doc.name, doc.treasury or 0))
        end

        balance = mod.GetTreasury(doc.id)
    end

    logAction({ name = admin and (admin:GetFullName() or admin:GetName()) or 'Console' },
        ('trésorerie %s (%s) %+d$, solde %d$'):format(doc.name, doc.id, amount, balance or 0))

    reply(('%s : %+d$, nouveau solde %d$.'):format(doc.name, amount, balance or 0))
end, {
    help = 'Ajouter / retirer de l\'argent à une société',
    params = {
        { name = 'société', help = 'Nom ou id de la société' },
        { name = 'montant', help = 'Montant (négatif pour retirer, vide pour voir le solde)', optional = true },
    },
}, {
    permission = 'manage_jobs',
    console = true,
})
