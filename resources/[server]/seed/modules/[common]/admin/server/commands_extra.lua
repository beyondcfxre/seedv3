local m = Modules.Get('admin')

if not m then
    return
end

local STAFF <const> = 'access_admin_menu'
local MANAGE <const> = 'manage_players'

local function target(value, fallback)
    if value == nil or value == '' then
        return fallback
    end

    return (m.ResolveTarget(value))
end

local function nameOf(player)
    return player and (player:GetName() or ('#' .. tostring(player.source))) or 'Console'
end

local function findAccount(text)
    if type(text) ~= 'string' or text == '' then
        return nil
    end

    local online = m.ResolveTarget(text)
    if online and online:GetAccount() then
        return online:GetAccount()
    end

    local account = SEED.GetAccount(text) or SEED.GetAccountByUsername(text)
    if account then
        return account
    end

    local character = SEED.GetCharacter(text)

    if not character then
        local first, last = text:match('^(%S+)%s+(.+)$')

        if first then
            character = DB.FindFirst('characters', { firstname = first, lastname = last })
        end
    end

    return character and SEED.GetAccount(character.accountId) or nil
end

local function playersAround(center, radius)
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() and #(player:GetCoords() - center) <= radius then
            list[#list + 1] = player
        end
    end

    return list
end

SEED.AddCommand('giveitem', function(playerId, args, admin, reply)
    local player = target(args[1])
    local name = args[2]
    local amount = math.max(1, math.min(100000, math.floor(tonumber(args[3]) or 1)))

    if not player or not name then
        return reply('Usage : /giveitem <id joueur> <objet> [quantité]')
    end

    if not SEED.GetItem(name) then
        return reply(('Objet « %s » inconnu.'):format(name))
    end

    if not player:AddItem(name, amount) then
        return reply('Impossible : inventaire plein ?')
    end

    reply(('%dx %s donné à %s.'):format(amount, name, nameOf(player)))
end, {
    help = 'Donner un objet à un joueur',
    params = { { name = 'player-id', help = 'ID du joueur' }, { name = 'item-id', help = 'Nom de l\'objet' }, { name = 'item-amount', help = 'Quantité', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('givecurrency', function(playerId, args, admin, reply)
    local player = target(args[1])
    local currency = args[2]
    local amount = math.floor(tonumber(args[3]) or 0)

    if not player or not currency or amount == 0 then
        return reply('Usage : /givecurrency <id joueur> <cash|black_cash|...> <montant> (négatif pour retirer)')
    end

    local ok

    if amount > 0 then
        ok = player:AddCurrency(currency, amount, 'admin_give')
    else
        ok = player:RemoveCurrency(currency, -amount, 'admin_remove')
    end

    if ok == false then
        return reply('Impossible (devise inconnue ou solde insuffisant).')
    end

    reply(('%+d %s pour %s.'):format(amount, currency, nameOf(player)))
end, {
    help = 'Donner de l\'argent (cash, black_cash...) à un joueur',
    params = { { name = 'player-id', help = 'ID du joueur' }, { name = 'currency-id', help = 'cash, black_cash...' }, { name = 'currency-amount', help = 'Montant' } },
}, { permission = STAFF })

SEED.AddCommand('giveshoptoken', function(playerId, args, admin, reply)
    local player = target(args[1])
    local amount = math.floor(tonumber(args[2]) or 0)
    local account = player and player:GetAccount()

    if not account or amount == 0 then
        return reply('Usage : /giveshoptoken <id joueur> <montant>')
    end

    player:SetShopTokens((account.shopTokens or 0) + amount)
    SEED.SaveAccount(account)
    reply(('%+d jetons boutique pour %s (total %d).'):format(amount, nameOf(player), account.shopTokens or 0))
end, {
    help = 'Donner un montant de devise boutique',
    params = { { name = 'player-id', help = 'ID du joueur' }, { name = 'amount', help = 'Montant' } },
}, { permission = STAFF })

local function giveVehicle(args, reply, commandName)
    local model = type(args[1]) == 'string' and args[1]:lower() or nil
    local player = target(args[2])
    local vehicles = Modules.Get('vehicle')

    if not model or not player or not player:GetCharacterId() then
        return reply(('Usage : /%s <modèle> <id joueur>'):format(commandName))
    end

    local vehicle = vehicles and vehicles.GiveOwnedVehicle and vehicles.GiveOwnedVehicle(player, model, nil, {
        purchaseOrigin = vehicles.OwnedVehiclePurchaseOrigin and vehicles.OwnedVehiclePurchaseOrigin.GIVE or nil,
    })

    if not vehicle then
        return reply(('Impossible de donner « %s ».'):format(model))
    end

    player:Notify(('Vous avez reçu un véhicule : %s (%s). Il vous attend au garage.'):format(model, vehicle.plate))
    reply(('%s (%s) donné à %s : il est dans ses garages.'):format(model, vehicle.plate, nameOf(player)))
end

SEED.AddCommand('giveveh', function(playerId, args, admin, reply)
    giveVehicle(args, reply, 'giveveh')
end, {
    help = 'Donne le véhicule (rangé au garage)',
    params = { { name = 'veh-model', help = 'Modèle' }, { name = 'user-id', help = 'ID du joueur' }, { name = 'gov-territory', help = 'Ignoré', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('giveshopveh', function(playerId, args, admin, reply)
    giveVehicle(args, reply, 'giveshopveh')
end, {
    help = 'Donne le véhicule boutique (rangé au garage)',
    params = { { name = 'veh-model', help = 'Modèle' }, { name = 'user-id', help = 'ID du joueur' }, { name = 'gov-territory', help = 'Ignoré', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('givevehbattery', function(playerId, args, admin, reply)
    local player = target(args[1], admin)

    if not player or not player:AddItem('vehicle_battery', 1, { kw = 20 }) then
        return reply('Usage : /givevehbattery <id joueur>')
    end

    reply(('Batterie donnée à %s.'):format(nameOf(player)))
end, {
    help = 'Donner une batterie de véhicule',
    params = { { name = 'player-id', help = 'ID du joueur' } },
}, { permission = STAFF })

SEED.AddCommand('givechameleon', function(playerId, args, admin, reply)
    local player = target(args[1])

    if not player then
        return reply('Usage : /givechameleon <id joueur> [id peinture]')
    end

    local name = 'chameleon_spray'
    local variant = args[2] and ('chameleon_spray_%s'):format(args[2]) or nil

    if variant and SEED.GetItem(variant) then
        name = variant
    end

    if not player:AddItem(name, 1, args[2] and { c = args[2] } or nil) then
        return reply('Impossible : inventaire plein ?')
    end

    reply(('Spray caméléon donné à %s.'):format(nameOf(player)))
end, {
    help = 'Donner un spray caméléon',
    params = { { name = 'player-id', help = 'ID du joueur' }, { name = 'chameleon-id', help = 'Peinture', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('giverussianroulette', function(playerId, args, admin, reply)
    local player = target(args[1], admin)

    if not player or not player:AddItem('revolver', 1) then
        return reply('Usage : /giverussianroulette <id joueur>')
    end

    reply(('Revolver de roulette russe donné à %s.'):format(nameOf(player)))
end, {
    help = 'Donner le revolver de roulette russe',
    params = { { name = 'player-id', help = 'ID du joueur' } },
}, { permission = STAFF })

SEED.AddCommand('give_chemist_outfit', function(playerId, args, admin, reply)
    local events = Modules.Get('illegal-events-gta5')
    local color = math.floor(tonumber(args[1]) or 1)
    local amount = math.max(1, math.min(100, math.floor(tonumber(args[2]) or 1)))
    local player = target(args[3], admin)

    if not events or not events.GetChemistOutfitExtra or not player or not player:GetCharacter() then
        return reply('Usage : /give_chemist_outfit <couleur 1-4> <quantité> [id joueur]')
    end

    local ok, extra = pcall(events.GetChemistOutfitExtra, player, color)

    if not ok or not extra then
        return reply('Couleur inconnue (1 blanc, 2 noir, 3 jaune, 4 bleu).')
    end

    for _ = 1, amount do
        player:AddItem('outfit', 1, extra)
    end

    reply(('%dx tenue de chimiste donnée à %s.'):format(amount, nameOf(player)))
end, {
    help = 'Donner une tenue de chimiste',
    params = { { name = 'color', help = '1 blanc, 2 noir, 3 jaune, 4 bleu' }, { name = 'amount', help = 'Quantité' }, { name = 'player-id', help = 'ID du joueur (vous par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('giveevent', function(playerId, args, admin, reply)
    local events = Modules.Get('illegal-events-gta5')
    local list = events and events.GetEvents and events.GetEvents() or {}
    local index = math.floor(tonumber(args[1]) or 0)
    local eventCfg = list[index] or list[math.random(math.max(#list, 1))]

    if not eventCfg or not events.StartEventOfType then
        return reply('Aucun événement illégal configuré.')
    end

    local autoEvent, err = events.StartEventOfType(eventCfg.type)

    if not autoEvent then
        return reply(('%s : impossible de lancer (%s)'):format(eventCfg.label or '?', err or '?'))
    end

    reply(('%s lancé : les invitations sont envoyées.'):format(eventCfg.label or eventCfg.type))
end, {
    help = 'Recevoir un événement illégal',
    params = { { name = 'index', help = 'Numéro (aléatoire par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('add_character_slot', function(playerId, args, admin, reply)
    local player = target(args[1])
    local account = player and player:GetAccount() or findAccount(args[1])
    local count = math.floor(tonumber(args[2]) or 1)
    local characters = Modules.Get('characters')

    if not account then
        return reply('Usage : /add_character_slot <id joueur | pseudo> [nombre]')
    end

    if characters and characters.AddExtraCharacterSlots then
        characters.AddExtraCharacterSlots(account.id, count)
    else
        account.extraCharacterSlots = math.max(0, (tonumber(account.extraCharacterSlots) or 0) + count)
        SEED.SaveAccount(account)
    end

    reply(('%+d slot(s) de personnage pour %s.'):format(count, account.username or account.id))
end, {
    help = 'Ajoute un slot de personnage',
    params = { { name = 'player-id', help = 'ID du joueur ou pseudo' }, { name = 'count', help = 'Nombre (1 par défaut)', optional = true } },
}, { permission = MANAGE })

SEED.AddCommand('addplaytime', function(playerId, args, admin, reply)
    local player = target(args[1])
    local hours = tonumber(args[2]) or 1
    local character = player and player:GetCharacter()

    if not character then
        return reply('Usage : /addplaytime <id joueur> [heures] (négatif pour retirer)')
    end

    character.playTime = math.max(0, (tonumber(character.playTime) or 0) + math.floor(hours * 3600 * 1000))
    SEED.SaveCharacter(character)
    reply(('%+.1f h de jeu pour %s (total %.1f h).'):format(hours, nameOf(player), character.playTime / 3600000))
end, {
    help = 'Ajouter du temps de jeu à un joueur (retirer avec un nombre négatif)',
    params = { { name = 'id', help = 'ID du joueur' }, { name = 'hours', help = 'Heures', optional = true } },
}, { permission = MANAGE })

SEED.AddCommand('unlockped', function(playerId, args, admin, reply)
    local player = target(args[1])
    local account = player and player:GetAccount() or findAccount(args[1])
    local model = args[2]
    local label = table.concat(args, ' ', 3)

    if not account or not model then
        return reply('Usage : /unlockped <id joueur | pseudo> <modèle> [nom]')
    end

    account.pedSlots = type(account.pedSlots) == 'table' and account.pedSlots or {}

    local slot = 2001
    while account.pedSlots[slot] or account.pedSlots[tostring(slot)] do
        slot = slot + 1
    end

    account.pedSlots[tostring(slot)] = { slot = slot, model = model, label = label ~= '' and label or model }
    SEED.SaveAccount(account)
    reply(('Emplacement ped %d (%s) créé pour %s.'):format(slot, model, account.username or account.id))
end, {
    help = 'Crée un emplacement de personnage ped',
    params = { { name = 'player-id', help = 'ID du joueur ou pseudo' }, { name = 'model', help = 'Modèle du ped' }, { name = 'label', help = 'Nom', optional = true, spaced = true } },
}, { permission = MANAGE })

SEED.AddCommand('wipe', function(playerId, args, admin, reply)
    local key = args[1]
    local characters = Modules.Get('characters')

    if not key or not characters or not characters.DeleteCharacter then
        return reply('Usage : /wipe <id personnage | license> [wipeShopObjects] [wipeShopVehicles] [wipePropertyChests]')
    end

    local options = {}
    for i = 2, #args do
        options[args[i]] = true
    end

    local targets = {}
    local single = SEED.GetCharacter(key)

    if single then
        targets[1] = single
    else
        local account = SEED.GetAccountByGameIdentifier(key) or findAccount(key)

        if account then
            for _, character in ipairs(SEED.GetAccountCharacters(account.id)) do
                targets[#targets + 1] = character
            end
        end
    end

    if #targets == 0 then
        return reply('Aucun personnage trouvé.')
    end

    local wiped = 0

    for _, character in ipairs(targets) do
        if characters.DeleteCharacter(character.id, { reason = 'wipe', by = admin }) then
            wiped = wiped + 1

            if options.wipeShopVehicles then
                for id, vehicle in pairs(DB.Find('vehicles', { ownerCharacterId = character.id }) or {}) do
                    DB.Delete('vehicles', vehicle.id or id)
                end
            end

            if options.wipePropertyChests then
                local inventory = Modules.Get('inventory')

                for propertyId, property in pairs(DB.Find('properties', { ownerId = character.id }) or {}) do
                    propertyId = tostring(property.id or propertyId)

                    for inventoryId in pairs(DB.All('inventories')) do
                        if type(inventoryId) == 'string' and inventoryId:find(propertyId, 1, true) then
                            local loaded = inventory and inventory.GetInventory and inventory.GetInventory(inventoryId)

                            if loaded then
                                loaded.items = {}
                            end

                            DB.Delete('inventories', inventoryId)
                        end
                    end
                end
            end
        end
    end

    IO.Info(('admin: %s wiped %d character(s) of %s'):format(nameOf(admin), wiped, key))
    reply(('%d personnage(s) wipé(s).'):format(wiped))
end, {
    help = 'Wipe un personnage ou tous ceux d\'une license',
    params = { { name = 'characterId / licenseId', help = 'Id d\'un personnage ou une license de compte' }, { name = 'options', help = 'wipeShopVehicles wipePropertyChests (wipeShopObjects : sans effet)', optional = true, spaced = true } },
}, { permission = 'manage_bans' })

SEED.AddCommand('account_info', function(playerId, args, admin, reply)
    local account = findAccount(table.concat(args, ' '))

    if not account then
        return reply('Usage : /account_info <pseudo | id | prénom nom>')
    end

    local online = SEED.GetPlayerByAccountId(account.id)
    local characters = SEED.GetAccountCharacters(account.id)
    local names = {}

    for _, character in ipairs(characters) do
        names[#names + 1] = ('%s %s'):format(character.firstname or '?', character.lastname or '?')
    end

    reply(('Compte %s (%s) | %s | %d perso(s) : %s | jetons %d | slots +%d | licences liées %d'):format(
        account.username or '?', account.id,
        online and ('en ligne, ID ' .. online.source) or 'hors ligne',
        #characters, table.concat(names, ', '),
        account.shopTokens or 0, tonumber(account.extraCharacterSlots) or 0, #(account.gameIdentifiers or {})))
end, {
    help = 'Voir un compte : son état, ses personnages',
    params = { { name = 'pseudo | id | prénom nom', help = 'Le compte', spaced = true } },
}, { permission = MANAGE })

SEED.AddCommand('no_account', function(playerId, args, admin, reply)
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if not player:GetAccount() then
            list[#list + 1] = ('%d (%s)'):format(player.source, GetPlayerName(player.source) or '?')
        end
    end

    reply(#list == 0 and 'Tous les joueurs connectés ont un compte.' or ('Sans compte : %s'):format(table.concat(list, ', ')))
end, { help = 'Joueurs connectés mais pas encore sur un compte' }, { permission = MANAGE })

SEED.AddCommand('link_account', function(playerId, args, admin, reply)
    local player = SEED.GetPlayer(tonumber(args[1]) or -1)
    local account = findAccount(table.concat(args, ' ', 2))
    local license = player and player:GetIdentifier('license')

    if not player or not account or not license then
        return reply('Usage : /link_account <id joueur> <pseudo | id>')
    end

    account.gameIdentifiers = account.gameIdentifiers or {}

    local known = false
    for _, identifier in ipairs(account.gameIdentifiers) do
        known = known or identifier == license
    end

    if not known then
        account.gameIdentifiers[#account.gameIdentifiers + 1] = license
    end

    SEED.SaveAccount(account)
    IO.Info(('admin: %s linked %s to the account %s'):format(nameOf(admin), license, account.username or account.id))
    reply(('Le joueur %d est rattaché au compte %s : il le retrouve sur l\'écran de connexion.'):format(player.source, account.username or account.id))
end, {
    help = 'Rattache le joueur à l\'écran de connexion à un compte',
    params = { { name = 'id joueur', help = 'ID du joueur' }, { name = 'pseudo | id', help = 'Le compte', spaced = true } },
}, { permission = MANAGE })

SEED.AddCommand('unlink_account', function(playerId, args, admin, reply)
    local account = findAccount(table.concat(args, ' '))

    if not account then
        return reply('Usage : /unlink_account <pseudo | id>')
    end

    local holder = SEED.GetPlayerByAccountId(account.id)

    account.gameIdentifiers = {}
    SEED.SaveAccount(account)

    if holder then
        holder:Kick('Votre compte a été repris par le staff.')
    end

    IO.Info(('admin: %s unlinked the account %s'):format(nameOf(admin), account.username or account.id))
    reply(('Compte %s délié%s.'):format(account.username or account.id, holder and ' (joueur expulsé)' or ''))
end, {
    help = 'Reprend un compte à celui qui le tient',
    params = { { name = 'pseudo | id', help = 'Le compte', spaced = true } },
}, { permission = MANAGE })

SEED.AddCommand('accounts_recovery', function(playerId, args, admin, reply)
    local enabled = not GetConvarBool('seed_accountsRecovery', false)

    SetConvar('seed_accountsRecovery', enabled and 'true' or 'false')
    reply(('Mode récupération des comptes : %s'):format(enabled and 'ACTIVÉ' or 'désactivé'))
end, { help = 'Active ou désactive le mode récupération des comptes' }, { permission = 'manage_bans' })

SEED.AddCommand('coords', function(playerId, args, admin, reply)
    local x, y, z = tonumber((args[1] or ''):gsub(',', '')), tonumber((args[2] or ''):gsub(',', '')), tonumber((args[3] or ''):gsub(',', ''))

    if not admin or not x or not y then
        return reply('Usage : /coords <x> <y> [z]')
    end

    m.TeleportPlayer(admin, vector3(x, y, z or 0.0))
end, {
    help = 'Se téléporter à des coordonnées',
    params = { { name = 'x', help = 'X' }, { name = 'y', help = 'Y' }, { name = 'z', help = 'Z', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('getcoords', function(playerId, args, admin, reply)
    local player = target(args[1], admin)

    if not player then
        return reply('Usage : /getcoords [id joueur]')
    end

    local ped = GetPlayerPed(player.source)
    local c = GetEntityCoords(ped)

    reply(('%s : vector4(%.2f, %.2f, %.2f, %.2f)'):format(nameOf(player), c.x, c.y, c.z, GetEntityHeading(ped)))
end, {
    help = 'Obtenir les coordonnées d\'un joueur',
    params = { { name = 'player-id', help = 'ID du joueur (vous par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('setworld', function(playerId, args, admin, reply)
    local player = target(args[1])
    local world = math.floor(tonumber(args[2]) or -1)

    if not player or world < 0 then
        return reply('Usage : /setworld <id joueur> <monde> (0 = monde normal)')
    end

    SetPlayerRoutingBucket(player.source, world)
    reply(('%s est dans le monde %d.'):format(nameOf(player), world))
end, {
    help = 'Définit le monde d\'un joueur',
    params = { { name = 'player-id', help = 'ID du joueur' }, { name = 'world', help = 'Monde (0 = normal)' } },
}, { permission = STAFF })

SEED.AddCommand('setworld_zone', function(playerId, args, admin, reply)
    local world = math.floor(tonumber(args[1]) or -1)
    local radius = tonumber(args[2]) or 20.0

    if not admin or world < 0 then
        return reply('Usage : /setworld_zone <monde> [rayon]')
    end

    local moved = 0

    for _, player in ipairs(playersAround(admin:GetCoords(), radius)) do
        SetPlayerRoutingBucket(player.source, world)
        moved = moved + 1
    end

    reply(('%d joueur(s) dans le monde %d.'):format(moved, world))
end, {
    help = 'Définit le monde des joueurs autour',
    params = { { name = 'world', help = 'Monde' }, { name = 'radius', help = 'Rayon (20 par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('veh', function(playerId, args, admin, reply)
    local model = args[1]

    if not admin or not model then
        return reply('Usage : /veh <modèle>')
    end

    local ped = GetPlayerPed(admin.source)
    local coords = GetEntityCoords(ped)
    local current = GetVehiclePedIsIn(ped, false)

    if current ~= 0 then
        DeleteEntity(current)
    end

    CreateThread(function()
        local vehicle = CreateVehicle(GetHashKey(model), coords.x, coords.y, coords.z + 0.5, GetEntityHeading(ped), true, true)
        local deadline = GetGameTimer() + 3000

        while not DoesEntityExist(vehicle) and GetGameTimer() < deadline do
            Wait(0)
        end

        if not DoesEntityExist(vehicle) then
            return admin:Notify(('~r~Modèle « %s » introuvable.'):format(model))
        end

        SetPedIntoVehicle(ped, vehicle, -1)
        admin:Notify(('%s apparu.'):format(model))
    end)
end, {
    help = 'Faire apparaître un véhicule',
    params = { { name = 'model-name', help = 'Modèle' } },
}, { permission = STAFF })

SEED.AddCommand('setwear', function(playerId, args, admin, reply)
    local level = math.floor(tonumber(args[1]) or -1)
    local vehicles = Modules.Get('vehicle')
    local ped = admin and GetPlayerPed(admin.source)
    local entity = ped and GetVehiclePedIsIn(ped, false) or 0

    if level < 0 or entity == 0 or not vehicles then
        return reply('Usage : /setwear <niveau> (dans le véhicule ; 0 = neuf)')
    end

    local netId = NetworkGetNetworkIdFromEntity(entity)
    local vehicle = vehicles.GetOwnedFromNetId and select(1, vehicles.GetOwnedFromNetId(netId))

    if not vehicle then
        return reply('Ce véhicule n\'appartient à personne.')
    end

    local tiers = vehicles:CFG().MileageWearTiers or {}
    local tier = tiers[level]

    if level > 0 and not tier then
        return reply(('Niveau entre 0 et %d.'):format(#tiers))
    end

    vehicle.mileage = level == 0 and 0.0 or (tier.km + 0.0)
    vehicles.Repository.Save(vehicle)
    vehicles.SendMileage(admin.source, netId)
    reply(('Usure du véhicule : niveau %d (%.0f km).'):format(level, vehicle.mileage))
end, {
    help = 'Définir le niveau d\'usure du véhicule',
    params = { { name = 'level', help = 'Niveau (0 = neuf)' } },
}, { permission = STAFF })

SEED.AddCommand('staffdoors', function(playerId, args, admin, reply)
    if not admin then
        return
    end

    local doors = Modules.Get('doors-gta5')
    local enabled = not admin:GetSession('staffDoors')

    admin:SetSession('staffDoors', enabled)

    if doors then
        doors:EmitClient('staffDoorsToggle', admin.source)
    end

    reply(enabled and 'Toutes les portes : ouvertes pour vous.' or 'Portes : accès normal.')
end, { help = 'Pouvoir ouvrir toutes les portes' }, { permission = STAFF })

SEED.AddCommand('mstaff', function(playerId, args, admin, reply)
    local message = table.concat(args, ' ')

    if message == '' then
        return reply('Usage : /mstaff <message>')
    end

    SEED.EmitClient('ui:staffAnnouncement', -1, message)
    IO.Info(('admin: staff message by %s: %s'):format(nameOf(admin), message))
end, {
    help = 'Message staff à tout le serveur',
    params = { { name = 'message', help = 'Le message', spaced = true } },
}, { permission = STAFF })

SEED.AddCommand('admintag', function(playerId, args, admin, reply)
    local displays = Modules.Get('head-displays')

    if not admin or not displays or not displays.SetAdminTag then
        return
    end

    if displays.AdminTags and displays.AdminTags[admin.source] then
        displays.RemoveAdminTag(admin.source)
        return reply('Tag admin retiré.')
    end

    local text = table.concat(args, ' ')
    displays.SetAdminTag(admin.source, text ~= '' and text or 'STAFF')
    reply('Tag admin affiché.')
end, {
    help = 'Activer un tag admin au dessus de sa tête',
    params = { { name = 'text', help = 'Texte (STAFF par défaut)', optional = true, spaced = true } },
}, { permission = STAFF })

SEED.AddCommand('unmute', function(playerId, args, admin, reply)
    local player = target(args[1])
    local voice = Modules.Get('voice')

    if not player or not voice or not voice.SetMuted then
        return reply('Usage : /unmute <id joueur>')
    end

    voice.SetMuted(player.source, false)
    reply(('%s peut de nouveau parler.'):format(nameOf(player)))
end, {
    help = 'Unmute un joueur',
    params = { { name = 'id', help = 'ID du joueur' } },
}, { permission = MANAGE })

SEED.AddCommand('mute', function(playerId, args, admin, reply)
    local player = target(args[1])
    local voice = Modules.Get('voice')

    if not player or not voice or not voice.SetMuted then
        return reply('Usage : /mute <id joueur>')
    end

    voice.SetMuted(player.source, true)
    reply(('%s est muet.'):format(nameOf(player)))
end, {
    help = 'Mute un joueur',
    params = { { name = 'id', help = 'ID du joueur' } },
}, { permission = MANAGE })

local blockExplosions, blockFires = false, false

AddEventHandler('explosionEvent', function()
    if blockExplosions then
        CancelEvent()
    end
end)

AddEventHandler('fireEvent', function()
    if blockFires then
        CancelEvent()
    end
end)

SEED.AddCommand('blockexplosion', function(playerId, args, admin, reply)
    blockExplosions = not blockExplosions
    reply(blockExplosions and 'Explosions bloquées sur tout le serveur.' or 'Explosions débloquées.')
end, { help = 'Bloque/débloque les explosions' }, { permission = STAFF })

SEED.AddCommand('blockfire', function(playerId, args, admin, reply)
    blockFires = not blockFires
    reply(blockFires and 'Feu bloqué sur tout le serveur.' or 'Feu débloqué.')
end, { help = 'Bloque/débloque le feu' }, { permission = STAFF })

local function achievements()
    return Modules.Get('achievements-gta5')
end

SEED.AddCommand('achievementparty', function(playerId, args, admin, reply)
    local radius = tonumber(args[1]) or 50.0
    local mod = achievements()

    if not admin or not mod then
        return reply('Usage : /achievementparty [rayon]')
    end

    local list = playersAround(admin:GetCoords(), radius)
    for _, player in ipairs(list) do
        mod.Add(player, 'soc:partyGoer', 1)
    end

    reply(('Événement serveur validé (Fêtard) pour %d joueur(s).'):format(#list))
end, {
    help = 'Valider un événement serveur (Fêtard)',
    params = { { name = 'radius', help = 'Rayon (50 par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('achievementrpend', function(playerId, args, admin, reply)
    local radius = tonumber(args[1]) or 50.0
    local mod = achievements()

    if not admin or not mod then
        return reply('Usage : /achievementrpend [rayon]')
    end

    local list = playersAround(admin:GetCoords(), radius)
    for _, player in ipairs(list) do
        mod.Unlock(player, 'soc:alwaysRp')
    end

    reply(('Fin de trame RP validée (Toujours RP) pour %d joueur(s).'):format(#list))
end, {
    help = 'Valider une fin de trame RP (Toujours RP)',
    params = { { name = 'radius', help = 'Rayon (50 par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('achievementorganizer', function(playerId, args, admin, reply)
    local organizer = target(args[1])
    local radius = tonumber(args[2]) or 50.0
    local mod = achievements()

    if not organizer or not mod then
        return reply('Usage : /achievementorganizer <id organisateur> [rayon]')
    end

    local count = #playersAround(organizer:GetCoords(), radius)
    mod.Reach(organizer, 'soc:organizer', count)
    reply(('Événement joueur validé pour %s : %d participant(s).'):format(nameOf(organizer), count))
end, {
    help = 'Valider un événement joueur (Organisateur)',
    params = { { name = 'id', help = 'ID de l\'organisateur' }, { name = 'radius', help = 'Rayon (50 par défaut)', optional = true } },
}, { permission = STAFF })

SEED.AddCommand('achievementundefeated', function(playerId, args, admin, reply)
    local winner = target(args[1])
    local mod = achievements()

    if not winner or not mod then
        return reply('Usage : /achievementundefeated <id gagnant>')
    end

    mod.Unlock(winner, 'soc:undefeated')
    reply(('Invaincu validé pour %s.'):format(nameOf(winner)))
end, {
    help = 'Valider Invaincu pour le gagnant d\'un tournoi',
    params = { { name = 'id', help = 'ID du gagnant' } },
}, { permission = STAFF })

local function crewOf(args, reply, usage)
    local illegal = Modules.Get('illegal-core-gta5')
    local player = target(args[1])
    local amount = math.floor(tonumber(args[2]) or 0)
    local crew = illegal and player and illegal.GetPlayerCrew(player)

    if not crew then
        reply(usage .. ' (le joueur doit être dans un groupe)')
        return nil
    end

    return illegal, crew, amount, player
end

SEED.AddCommand('crew_givexp', function(playerId, args, admin, reply)
    local illegal, crew, amount = crewOf(args, reply, 'Usage : /crew_givexp <id joueur> <montant>')

    if illegal then
        illegal.AddCrewXp(crew.id, amount)
        reply(('%+d XP pour le groupe %s.'):format(amount, crew.name))
    end
end, {
    help = 'Ajouter des points d\'expérience au groupe d\'un joueur',
    params = { { name = 'playerid', help = 'ID du joueur' }, { name = 'montant', help = 'XP' } },
}, { permission = STAFF })

SEED.AddCommand('crew_setxp', function(playerId, args, admin, reply)
    local illegal, crew, amount = crewOf(args, reply, 'Usage : /crew_setxp <id joueur> <montant>')

    if illegal then
        illegal.AddCrewXp(crew.id, math.max(0, amount) - (crew.xp or 0))
        reply(('XP du groupe %s : %d.'):format(crew.name, math.max(0, amount)))
    end
end, {
    help = 'Définir les points d\'expérience du groupe d\'un joueur',
    params = { { name = 'playerid', help = 'ID du joueur' }, { name = 'montant', help = 'XP' } },
}, { permission = STAFF })

SEED.AddCommand('org_giveip', function(playerId, args, admin, reply)
    local illegal, crew, amount, player = crewOf(args, reply, 'Usage : /org_giveip <id joueur> <montant>')
    local territories = Modules.Get('illegal-territories-gta5')

    if not illegal then
        return
    end

    local orgId = crew.extra and crew.extra.orgId or crew.id
    local territory = territories and territories.GetTerritoryAtCoords and territories.GetTerritoryAtCoords(player:GetCoords())

    if not territory or not territories.AddActivityInfluence then
        return reply('Le joueur doit être sur un territoire.')
    end

    territories.AddActivityInfluence(territory.id, orgId, amount)
    reply(('%+d points d\'influence pour %s sur ce territoire.'):format(amount, crew.name))
end, {
    help = 'Ajouter des points d\'influence à l\'organisation d\'un joueur (territoire où il se trouve)',
    params = { { name = 'playerid', help = 'ID du joueur' }, { name = 'montant', help = 'Points' } },
}, { permission = STAFF })
