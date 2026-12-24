--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local CFG = m:CFG() or {}
local ERR = m.ErrorCodes or {}

local PAGE_SIZE <const> = 30
local BANS_COLLECTION <const> = 'admin_bans'

local function accountDisplayName(account)
    return account.nickname or account.username or 'Unknown'
end

function m.PlayerListEntry(player)
    local account = player:GetAccount()
    local character = player:GetCharacter()

    return {
        id = player.source,
        serverId = player.source,
        nickname = (character and player:GetFullName()) or (account and accountDisplayName(account)) or player:GetName(),
        name = player:GetFullName() or player:GetName(),
        identifier = account and account.id or nil,
        characterId = character and character.id or nil,
        characterName = player:GetFullName(),
        discordId = account and account.discordId or nil,
        online = true,
        isStaff = m.IsStaff(player),
    }
end

function m.OfflinePlayerEntry(accountId, character, account)
    local nickname = accountDisplayName(account)

    if character then
        nickname = ('%s %s'):format(character.firstname or '', character.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
    end

    return {
        id = nil,
        serverId = nil,
        nickname = nickname,
        name = nickname,
        identifier = accountId,
        characterId = character and character.id or nil,
        characterName = character and nickname or nil,
        discordId = account.discordId,
        online = false,
        isStaff = false,
    }
end

local function firstCharacterForAccount(accountId)
    local characters = SEED.GetAccountCharacters(accountId)

    return characters[1], characters
end

local function matches(value, fields)
    value = value:lower()

    for i = 1, #fields do
        if type(fields[i]) == 'string' and fields[i]:lower():find(value, 1, true) then
            return true
        end
    end

    return false
end

m:OnNetCb('getPlayersList', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply({})
    end

    local players = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetAccount() then
            players[#players + 1] = m.PlayerListEntry(player)
        end
    end

    table.sort(players, function(a, b)
        return (a.nickname or '') < (b.nickname or '')
    end)

    reply(players)
end)

m:OnNetCb('searchPlayers', function(playerId, reply, term, page, onlineOnly)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply(nil)
    end

    if type(term) ~= 'string' or term == '' then
        return reply({ players = {}, totalPages = 1 })
    end

    local found = {}

    for _, player in pairs(SEED.GetPlayers()) do
        local account = player:GetAccount()

        if account then
            if matches(term, {
                player:GetFullName(),
                player:GetName(),
                account.nickname,
                account.username,
                account.id,
                tostring(player.source),
                account.discordId,
            }) then
                found[#found + 1] = m.PlayerListEntry(player)
            end
        end
    end

    if onlineOnly ~= true then
        local onlineAccounts = {}

        for _, player in pairs(SEED.GetPlayers()) do
            if player:GetAccountId() then
                onlineAccounts[player:GetAccountId()] = true
            end
        end

        for accountId, account in pairs(DB.All('accounts')) do
            if not onlineAccounts[accountId] then
                local character = firstCharacterForAccount(accountId)

                if matches(term, {
                    account.nickname,
                    account.username,
                    accountId,
                    account.mail,
                    character and character.firstname,
                    character and character.lastname,
                }) then
                    found[#found + 1] = m.OfflinePlayerEntry(accountId, character, account)
                end
            end
        end
    end

    page = math.max(1, math.floor(tonumber(page) or 1))

    local totalPages = math.max(1, math.ceil(#found / PAGE_SIZE))
    local pageStart = (page - 1) * PAGE_SIZE + 1
    local pagePlayers = {}

    for i = pageStart, math.min(#found, pageStart + PAGE_SIZE - 1) do
        pagePlayers[#pagePlayers + 1] = found[i]
    end

    reply({ players = pagePlayers, totalPages = totalPages })
end)

local function resolvePanelTarget(target)
    return m.ResolveTarget(target)
end

m:OnNetCb('getPlayerMenuData', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply(nil)
    end

    local player, character, account = resolvePanelTarget(target)

    if not account and not character then
        return reply(nil)
    end

    local nickname = account and accountDisplayName(account) or 'Unknown'
    local coords = player and player:GetCoords() or nil

    local societies = {}

    if character and character.societies then
        for i = 1, #character.societies do
            local society = character.societies[i]
            societies[#societies + 1] = society
        end
    end

    reply({
        id = player and player.source or nil,
        serverId = player and player.source or nil,
        nickname = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or nickname,
        name = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or nickname,
        identifier = account and account.id or nil,
        characterId = character and character.id or nil,
        characterName = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or nil,
        discordId = account and account.discordId or nil,
        online = player ~= nil,
        isStaff = player and m.IsStaff(player) or false,
        coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil,
        societies = societies,
    })
end)

m:OnNetCb('getPlayerAdvancedIdData', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply({ '', {} })
    end

    local player, character, account = resolvePanelTarget(target)

    if not account and not character then
        return reply({ '', {} })
    end

    local societies = {}

    if character then
        for i = 1, #(character.societies or {}) do
            local society = character.societies[i]

            societies[#societies + 1] = {
                name = society.name or 'Unknown',
                gradeLabel = society.gradeLabel or society.grade or '',
            }
        end
    end

    reply({ (account and account.username) or '', societies })
end)

m:OnNetCb('getCharacterIdentity', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply(ERR.NO_PERMISSION)
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return reply(nil)
    end

    reply({
        id = character.id,
        firstname = character.firstname,
        lastname = character.lastname,
        dob = character.dob,
        age = character.age,
    })
end)

m:OnNetCb('renameCharacter', function(playerId, reply, target, firstname, lastname, updateDocuments, dob)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'rename_characters') then
        return reply(ERR.NO_PERMISSION)
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return reply(ERR.INVALID_PARAM)
    end

    local newFirst = firstname
    local newLast = lastname

    if newFirst ~= nil then
        newFirst = Utils.ValidateInputString(newFirst, { minLength = 1, maxLength = 20, allowAllCharacters = true })

        if not newFirst then
            return reply(ERR.INVALID_PARAM)
        end
    end

    if newLast ~= nil then
        newLast = Utils.ValidateInputString(newLast, { minLength = 1, maxLength = 20, allowAllCharacters = true })

        if not newLast then
            return reply(ERR.INVALID_PARAM)
        end
    end

    if firstname ~= nil then
        character.firstname = newFirst
    end

    if lastname ~= nil then
        character.lastname = newLast
    end

    if dob ~= nil then
        if type(dob) ~= 'string' or not dob:match('^%d+/%d+/%d+$') then
            return reply(ERR.INVALID_PARAM)
        end

        character.dob = dob
    end

    character.updatedAt = os.time()
    SEED.SaveCharacter(character)

    if player then
        SEED.EmitClient('gm:data', player.source, 'character:name', {
            firstname = character.firstname,
            lastname = character.lastname,
        })

        if dob ~= nil then
            SEED.EmitClient('gm:data', player.source, 'character:dob', {
                dob = character.dob,
                age = character.age,
            })
        end
    end

    reply(nil)
end)

m:OnNetCb('getPlayerCharacters', function(playerId, reply, identifier)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'see_character_ids') then
        return reply({})
    end

    local account = SEED.GetAccount(identifier)

    if not account then
        return reply({})
    end

    local characters = {}

    for _, character in ipairs(SEED.GetAccountCharacters(account.id)) do
        characters[#characters + 1] = {
            id = character.id,
            name = ('%s %s'):format(character.firstname or '', character.lastname or ''),
            firstname = character.firstname,
            lastname = character.lastname,
            slot = character.slot,
        }
    end

    reply(characters)
end)

m:OnNetCb('getCharacterFinances', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply({})
    end

    local player, character, account = resolvePanelTarget(target)

    if not character and account then
        local first = firstCharacterForAccount(account.id)
        character = first
        player = SEED.GetPlayerByCharacterId(character and character.id or '')
    end

    local currencies = {}
    local bank = {}

    if character then
        for currencyName, data in pairs(character.currencies or {}) do
            currencies[currencyName] = data.amount or 0
        end
    end

    local banking = Modules.Get('banking-gta5')

    if banking and character then
        local personal = banking.GetCharacterMainAccount(character.id)

        if personal then
            local label = ('%s %s (%s)'):format(character.firstname or '', character.lastname or '', personal.shortId or '')
            bank[label] = { balance = banking.GetBalance(personal) }
        end

        for _, entry in ipairs(character.societies or {}) do
            local corporate = entry.id and banking.GetSocietyAccount(entry.id)

            if corporate then
                local label = ('%s (%s)'):format(banking.GetAccountLabel(corporate), corporate.shortId or '')
                bank[label] = { balance = banking.GetBalance(corporate), societyId = entry.id }
            end
        end
    elseif account and account.bankAccounts then
        for holder, data in pairs(account.bankAccounts) do
            bank[holder] = data
        end
    end

    reply({ currencies, bank })
end)

m:OnNetCb('proceedCharacterCurrencyAdminOperation', function(playerId, reply, target, currencyType, operationType, amount, isAPlayer)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return reply(ERR.NO_PERMISSION)
    end

    amount = math.floor(tonumber(amount) or 0)

    if amount ~= amount or amount <= 0 or amount >= 1e12 then
        return reply(ERR.INVALID_PARAM)
    end

    if operationType ~= 1 and operationType ~= 2 then
        return reply(ERR.INVALID_PARAM)
    end

    if currencyType == 'bank' and not isAPlayer then
        local banking = Modules.Get('banking-gta5')
        local corporate = banking and banking.GetSocietyAccount(target)

        if not corporate then
            return reply(ERR.INVALID_PARAM)
        end

        local args = { amount }
        local ok = operationType == 1
            and banking.AddMoney(corporate, amount, banking.BankActionType.DEPOSIT, args, 'Administration', true)
            or (operationType == 2 and banking.RemoveMoney(corporate, amount, banking.BankActionType.WITHDRAW, args, 'Administration', true))

        if not ok then
            return reply(ERR.NOT_ENOUGH_FUNDS)
        end

        return reply(nil, banking.GetBalance(corporate))
    end

    local player, character = resolvePanelTarget(target)

    if not character and target then
        local characterDoc = SEED.GetCharacter(target)

        if characterDoc then
            character = characterDoc
            player = SEED.GetPlayerByCharacterId(characterDoc.id)
        end
    end

    if not character then
        return reply(ERR.INVALID_PARAM)
    end

    if operationType ~= 1 and operationType ~= 2 then
        return reply(ERR.INVALID_PARAM)
    end

    local isBank = currencyType == 'bank'

    if isBank then
        local banking = Modules.Get('banking-gta5')
        local personal = banking and banking.GetCharacterMainAccount(character.id)

        if not personal then
            return reply(ERR.INVALID_PARAM)
        end

        local args = { amount }
        local ok

        if operationType == 1 then
            ok = banking.AddMoney(personal, amount, banking.BankActionType.DEPOSIT, args, 'Administration', true)
        else
            ok = banking.RemoveMoney(personal, amount, banking.BankActionType.WITHDRAW, args, 'Administration', true)
        end

        if not ok then
            return reply(ERR.NOT_ENOUGH_FUNDS)
        end

        SEED.Emit('admin:currencyChanged', caller, player, 'bank', operationType == 1 and amount or -amount)

        return reply(nil, banking.GetBalance(personal))
    end

    if not GlobalCFG.Currencies[currencyType] then
        return reply(ERR.INVALID_PARAM)
    end

    if player then
        if operationType == 1 then
            player:AddCurrency(currencyType, amount, 'admin')
        else
            if not player:HasEnoughCurrency(currencyType, amount) then
                return reply(ERR.NOT_ENOUGH_FUNDS)
            end

            player:RemoveCurrency(currencyType, amount, 'admin')
        end

        SEED.Emit('admin:currencyChanged', caller, player, currencyType, operationType == 1 and amount or -amount)

        return reply(nil, player:GetCurrency(currencyType))
    end

    character.currencies = character.currencies or {}
    character.currencies[currencyType] = character.currencies[currencyType] or { name = currencyType, amount = 0 }

    if operationType == 1 then
        character.currencies[currencyType].amount = (character.currencies[currencyType].amount or 0) + amount
    else
        character.currencies[currencyType].amount = math.max(0, (character.currencies[currencyType].amount or 0) - amount)
    end

    SEED.SaveCharacter(character)

    reply(nil, character.currencies[currencyType].amount)
end)

local function ownedVehiclesOf(character)
    local list = {}

    for i = 1, #(character.vehicles or {}) do
        local vehicle = character.vehicles[i]

        list[#list + 1] = {
            id = vehicle.id,
            name = vehicle.name or vehicle.model or 'Vehicle',
            model = vehicle.model,
            plate = vehicle.plate,
            isSpawned = vehicle.isSpawned == true,
            coords = vehicle.coords,
        }
    end

    return list
end

m:OnNetCb('getCharacterOwnedVehicles', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'consult_characters_vehicles') then
        return reply({})
    end

    local _, character = resolvePanelTarget(target)

    if not character then
        character = SEED.GetCharacter(target)
    end

    if not character then
        return reply({})
    end

    reply(ownedVehiclesOf(character))
end)

local function removeOwnedVehicle(character, vehicleId)
    for i = #(character.vehicles or {}), 1, -1 do
        if tostring(character.vehicles[i].id) == tostring(vehicleId) then
            table.remove(character.vehicles, i)
            return true
        end
    end

    return false
end

m:OnNetCb('deleteOwnedVehicleEntity', function(playerId, reply, vehicleId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'delete_characters_vehicles') then
        return reply(ERR.NO_PERMISSION)
    end

    local vehicleModule = Modules.Get('vehicle')

    if vehicleModule and vehicleModule.DeleteSpawnedVehicle then
        local ok = pcall(vehicleModule.DeleteSpawnedVehicle, vehicleId)

        if ok then
            return reply(nil)
        end

        return reply(ERR.VEHICLE_NOT_SPAWNED)
    end

    reply(nil)
end)

m:OnNetCb('permanentlyRemoveCharacterOwnedVehicle', function(playerId, reply, vehicleId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'delete_characters_vehicles') then
        return reply(ERR.NO_PERMISSION)
    end

    for _, character in pairs(DB.All('characters')) do
        if removeOwnedVehicle(character, vehicleId) then
            SEED.SaveCharacter(character)

            local owner = SEED.GetPlayerByCharacterId(character.id)

            if owner then
                SEED.EmitClient('gm:data', owner.source, 'vehicleRemoved', vehicleId)
            end

            return reply(nil)
        end
    end

    reply(ERR.INVALID_PARAM)
end)

m:OnNet('tpToVehicle', function(playerId, vehicleId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'teleport_players') then
        return
    end

    local vehicleModule = Modules.Get('vehicle')
    local coords = nil

    if vehicleModule and vehicleModule.GetVehicleCoords then
        coords = vehicleModule.GetVehicleCoords(vehicleId)
    end

    if coords then
        m.TeleportPlayer(caller, coords)
    end
end)

m:OnNet('bringVehicle', function(playerId, vehicleId, coords, heading)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_characters_vehicles') then
        return
    end

    local vehicleModule = Modules.Get('vehicle')

    if vehicleModule and vehicleModule.BringVehicle then
        pcall(vehicleModule.BringVehicle, vehicleId, coords or caller:GetCoords(), heading or caller:GetHeading())
    end
end)

m:OnNetCb('getVehicleCoordsFromSearch', function(playerId, reply, search)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply(ERR.NO_PERMISSION)
    end

    local vehicleModule = Modules.Get('vehicle')

    if not vehicleModule or not vehicleModule.SearchVehicleCoords then
        return reply(ERR.INVALID_PARAM)
    end

    local ok, coords = pcall(vehicleModule.SearchVehicleCoords, search)

    if not ok or not coords then
        return reply(ERR.INVALID_PARAM)
    end

    reply(nil, coords)
end)

m:OnNetCb('getDroppedLootCoords', function(playerId, reply, lootId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'teleport_players') then
        return reply(ERR.NO_PERMISSION)
    end

    local inventory = Modules.Get('inventory')

    if inventory and inventory.GetDroppedLootCoords then
        local ok, coords = pcall(inventory.GetDroppedLootCoords, tonumber(lootId) or -1)

        if ok and coords then
            return reply(nil, coords)
        end
    end

    reply(ERR.INVALID_PARAM)
end)

m:OnNetCb('searchOwnedVehicleInventory', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_characters_vehicles') then
        return reply(ERR.NO_PERMISSION)
    end

    local vehicleModule = Modules.Get('vehicle')

    if vehicleModule and vehicleModule.OpenAdminTrunk then
        return reply(nil)
    end

    reply(ERR.VEHICLE_NOT_SPAWNED)
end)

m:OnNet('getOwnedVehicleInventoryItem', function(playerId)
end)

m:OnNet('stopOwnedVehicleInventorySearch', function(playerId)
end)

m:OnNetCb('getCharacterProperties', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply({})
    end

    reply({}, {})
end)

m:OnNetCb('getPlayerCooldowns', function(playerId, reply, targetId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_cooldowns') then
        return reply({})
    end

    local cooldown = Modules.Get('cooldown')
    local target = SEED.GetPlayer(tonumber(targetId) or 0)

    if not cooldown or not cooldown.GetAll or not target then
        return reply({})
    end

    local ok, cooldowns = pcall(cooldown.GetAll, target)
    reply(ok and cooldowns or {})
end)

m:OnNetCb('tryDeleteCooldown', function(playerId, reply, cooldownKey, targetId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_cooldowns') then
        return reply(ERR.NO_PERMISSION)
    end

    local cooldown = Modules.Get('cooldown')
    local target = SEED.GetPlayer(tonumber(targetId) or 0)

    if not cooldown or not cooldown.Clear or not target or type(cooldownKey) ~= 'string' then
        return reply(ERR.INVALID_PARAM)
    end

    local ok, cleared = pcall(cooldown.Clear, target, cooldownKey)

    if ok and cleared then
        return reply(nil)
    end

    reply(ERR.INVALID_PARAM)
end)

local function activeRanks(account)
    local ranks = {}

    for i = 1, #(account.ranks or {}) do
        local entry = account.ranks[i]

        if type(entry) == 'table' then
            if not entry.expiresAt or entry.expiresAt == 0 or entry.expiresAt > os.time() then
                ranks[#ranks + 1] = entry
            end
        end
    end

    return ranks
end

m:OnNetCb('getPlayerRanks', function(playerId, reply, identifier)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_ranks') then
        return reply({})
    end

    local account = SEED.GetAccount(identifier)

    if not account then
        return reply({})
    end

    local names = {}

    for _, rank in ipairs(activeRanks(account)) do
        names[#names + 1] = rank.rank
    end

    reply(names)
end)

m:OnNetCb('tryAddPlayerRank', function(playerId, reply, target, rank, durationDays)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_ranks') then
        return reply(ERR.NO_PERMISSION)
    end

    local player, character, account = resolvePanelTarget(target)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    if not m.OutranksAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    rank = Utils.ValidateInputString(rank, { minLength = 1, maxLength = 32 })

    if not rank then
        return reply(ERR.INVALID_PARAM)
    end

    if not m.IsRankAddable or not m.IsRankAddable(rank) then
        return reply(ERR.INVALID_PARAM)
    end

    local days = math.floor(math.min(tonumber(durationDays) or 0, 36500))

    account.ranks = account.ranks or {}
    account.ranks[#account.ranks + 1] = {
        rank = rank,
        addedAt = os.time(),
        expiresAt = days > 0 and (os.time() + days * 86400) or 0,
        author = caller:GetName(),
    }

    SEED.SaveAccount(account)

    if player then
        SEED.EmitClient('gm:data', player.source, 'extraUpdatedKey', { key = 'ranks', value = account.ranks })
    end

    reply(nil)
end)

m:OnNetCb('tryRemovePlayerRank', function(playerId, reply, target, rank)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_ranks') then
        return reply(ERR.NO_PERMISSION)
    end

    local player, character, account = resolvePanelTarget(target)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    if not m.OutranksAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    for i = #(account.ranks or {}), 1, -1 do
        if account.ranks[i].rank == rank then
            table.remove(account.ranks, i)
            SEED.SaveAccount(account)

            if player then
                SEED.EmitClient('gm:data', player.source, 'extraUpdatedKey', { key = 'ranks', value = account.ranks })
            end

            return reply(nil)
        end
    end

    reply(ERR.INVALID_PARAM)
end)

local function loadSocieties()
    local societies = {}
    local documents = DB.All('societies')
    local counts = {}

    for _, character in pairs(DB.All('characters') or {}) do
        for _, entry in ipairs(character.societies or {}) do
            if entry.id then
                counts[entry.id] = (counts[entry.id] or 0) + 1
            end
        end
    end

    for id, document in pairs(documents) do
        if not document.deletedAt then
            local societyId = document.id or id
            local capacity = tonumber(document.capacity) or 0

            societies[#societies + 1] = {
                id = societyId,
                name = document.name or 'Unknown',
                type = document.type or 'company',
                grades = document.grades or {},
                membersCount = counts[societyId] or 0,
                maxSlots = capacity > 0 and capacity or nil,
            }
        end
    end

    return societies
end

m:OnNetCb('getSocietiesWithGrades', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_societies') then
        return reply({})
    end

    reply(loadSocieties())
end)

m:OnNetCb('getSocietiesList', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_societies_list') then
        return reply({})
    end

    reply(loadSocieties())
end)

m:OnNetCb('getPlayerSocieties', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_societies') then
        return reply({})
    end

    local _, character = resolvePanelTarget(target)

    if not character then
        return reply({})
    end

    local societies = {}

    for i = 1, #(character.societies or {}) do
        local society = character.societies[i]

        societies[#societies + 1] = {
            id = society.id,
            name = society.name or 'Unknown',
            type = society.type or 'company',
            gradeId = society.gradeId,
            gradeLabel = society.gradeLabel or '',
        }
    end

    reply(societies)
end)

m:OnNet('addPlayerToSociety', function(playerId, target, societyId, gradeId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_societies') then
        return
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return
    end

    local society = nil

    for _, candidate in ipairs(loadSocieties()) do
        if candidate.id == societyId then
            society = candidate
            break
        end
    end

    if not society then
        return
    end

    local grade = nil

    for i = 1, #(society.grades or {}) do
        if tostring(society.grades[i].id) == tostring(gradeId) then
            grade = society.grades[i]
            break
        end
    end

    if not grade then
        return
    end

    character.societies = character.societies or {}

    for i = #character.societies, 1, -1 do
        if character.societies[i].id == society.id then
            table.remove(character.societies, i)
        end
    end

    local societyMod = Modules.Get('society')
    local fullSociety = societyMod and societyMod.GetSociety and societyMod.GetSociety(society.id) or society
    local entry = societyMod and societyMod.BuildMembership
        and societyMod.BuildMembership(fullSociety, grade and grade.id or gradeId, false)
        or {
            id = society.id,
            name = society.name,
            type = society.type,
            gradeId = grade and grade.id or gradeId,
            grades = society.grades or {},
            extra = society.extra or {},
            settings = society.settings or {},
            permissionsGroups = society.permissionsGroups or {},
        }

    entry.gradeLabel = grade and grade.label or ''
    entry.gradePosition = grade and grade.position or 0

    character.societies[#character.societies + 1] = entry
    SEED.SaveCharacter(character)

    if player then
        SEED.EmitClient('gm:data', player.source, 'society:added', entry)
    end
end)

m:OnNet('removePlayerFromSociety', function(playerId, target, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_societies') then
        return
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return
    end

    for i = #(character.societies or {}), 1, -1 do
        if character.societies[i].id == societyId then
            table.remove(character.societies, i)
            SEED.SaveCharacter(character)

            if player then
                SEED.EmitClient('gm:data', player.source, 'society:removed', societyId)
            end

            return
        end
    end
end)

m:OnNet('removeCharacterFromSociety', function(playerId, characterId, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players_societies') then
        return
    end

    local character = SEED.GetCharacter(characterId)

    if not character then
        return
    end

    for i = #(character.societies or {}), 1, -1 do
        if character.societies[i].id == societyId then
            table.remove(character.societies, i)
            SEED.SaveCharacter(character)

            local player = SEED.GetPlayerByCharacterId(characterId)

            if player then
                SEED.EmitClient('gm:data', player.source, 'society:removed', societyId)
            end

            return
        end
    end
end)

m:OnNetCb('getSocietyMembers', function(playerId, reply, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_societies_list') then
        return reply(ERR.NO_PERMISSION)
    end

    local society = Modules.Get('society')

    if not society or not society.GetMembers or not societyId then
        return reply(nil, {})
    end

    local gradesById = {}
    local doc = society.GetSociety and society.GetSociety(societyId) or nil

    for _, grade in pairs(doc and doc.grades or {}) do
        if grade.id then
            gradesById[grade.id] = grade
        end
    end

    local ok, members = pcall(society.GetMembers, societyId)
    local list = {}

    for _, member in ipairs(ok and members or {}) do
        local online = SEED.GetPlayerByCharacterId(member.characterId)
        local character = SEED.GetCharacter and SEED.GetCharacter(member.characterId) or nil
        local grade = gradesById[member.gradeId] or {}

        list[#list + 1] = {
            name = member.fullName,
            characterId = member.characterId,
            accountId = character and character.accountId or nil,
            isConnected = online ~= nil,
            serverId = online and online.source or nil,
            nickname = member.prefix ~= '' and member.prefix or nil,
            grade = { id = member.gradeId, label = grade.label, position = grade.position },
        }
    end

    reply(nil, list)
end)

m:OnNetCb('getSocietyGrades', function(playerId, reply, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_societies_list') then
        return reply(ERR.NO_PERMISSION)
    end

    for _, society in ipairs(loadSocieties()) do
        if society.id == societyId then
            return reply(nil, society.grades or {})
        end
    end

    reply(nil, {})
end)

local function societyVehiclesOf(societyId)
    local vehicleModule = Modules.Get('vehicle')
    local list = {}

    if not vehicleModule or not vehicleModule.Repository then
        return list
    end

    for _, vehicle in ipairs(vehicleModule.Repository.ListBySociety(societyId)) do
        list[#list + 1] = {
            id = vehicle.id,
            name = vehicle.name or vehicle.model or 'Vehicle',
            model = vehicle.model,
            plate = vehicle.plate,
            isSpawned = vehicleModule.ActiveVehiclesByDoc[vehicle.id] ~= nil,
        }
    end

    return list
end

m:OnNetCb('getSocietyOwnedVehicles', function(playerId, reply, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'consult_characters_vehicles') or not societyId then
        return reply({})
    end

    reply(societyVehiclesOf(societyId))
end)

m:OnNetCb('giveSocietyVehicle', function(playerId, reply, societyId, model, territory, amount)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'give_vehicle') then
        return reply(ERR.NO_PERMISSION)
    end

    local vehicleModule = Modules.Get('vehicle')
    amount = math.max(1, math.min(50, math.tointeger(tonumber(amount)) or 1))

    if not vehicleModule or not vehicleModule.GiveOwnedVehicle or type(societyId) ~= 'string' or type(model) ~= 'string' or model == '' then
        return reply(ERR.INVALID_PARAM)
    end

    local given = 0

    for _ = 1, amount do
        local ok, vehicle = pcall(vehicleModule.GiveOwnedVehicle, caller, model, nil, {
            societyId = societyId,
            purchaseOrigin = vehicleModule.OwnedVehiclePurchaseOrigin and vehicleModule.OwnedVehiclePurchaseOrigin.GIVE or nil,
        })

        if ok and vehicle then
            given = given + 1
        end
    end

    if given == 0 then
        return reply(ERR.INVALID_PARAM)
    end

    reply(nil, given)
end)

m:OnNetCb('deleteSubCrew', function(playerId, reply)
    reply(ERR.INVALID_PARAM)
end)

m:OnNetCb('updateCrewName', function(playerId, reply)
    reply(ERR.INVALID_PARAM)
end)

m:OnNetCb('updateCrewTag', function(playerId, reply)
    reply(ERR.INVALID_PARAM)
end)

local function removeSocietyVehicle(vehicleId, societyId)
    local vehicleModule = Modules.Get('vehicle')
    local vehicle = vehicleModule and vehicleModule.Repository and vehicleModule.Repository.Get(vehicleId)

    if not vehicle or (societyId and vehicle.ownerSocietyId ~= societyId) then
        return false
    end

    return pcall(vehicleModule.RemoveOwnedVehicle, vehicle, 'admin')
end

m:OnNetCb('permanentlyRemoveSocietyOwnedVehicle', function(playerId, reply, vehicleId, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'delete_characters_vehicles') then
        return reply(ERR.NO_PERMISSION)
    end

    if removeSocietyVehicle(vehicleId, type(societyId) == 'string' and societyId or nil) then
        return reply(nil)
    end

    reply(ERR.INVALID_PARAM)
end)

m:OnNetCb('permanentlyRemoveSocietyOwnedVehicles', function(playerId, reply, vehicleIds, societyId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'delete_characters_vehicles') then
        return reply(ERR.NO_PERMISSION, {})
    end

    if type(vehicleIds) == 'string' and type(societyId) == 'table' then
        vehicleIds, societyId = societyId, vehicleIds
    end

    local deleted = {}

    for _, vehicleId in ipairs(type(vehicleIds) == 'table' and vehicleIds or {}) do
        if removeSocietyVehicle(vehicleId, type(societyId) == 'string' and societyId or nil) then
            deleted[#deleted + 1] = vehicleId
        end
    end

    reply(nil, deleted)
end)

m:OnNetCb('copySocietyVehiclesAppearance', function(playerId, reply, vehicleIds, societyId, props)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_characters_vehicles') then
        return reply(ERR.NO_PERMISSION, 0)
    end

    local vehicleModule = Modules.Get('vehicle')

    if not vehicleModule or type(vehicleIds) ~= 'table' or type(props) ~= 'table' then
        return reply(ERR.INVALID_PARAM, 0)
    end

    local copied = 0

    for _, vehicleId in ipairs(vehicleIds) do
        local vehicle = vehicleModule.Repository.Get(vehicleId)

        if vehicle and vehicle.ownerSocietyId == societyId then
            local newProps = {}

            for key, value in pairs(props) do
                newProps[key] = value
            end

            newProps.plate = vehicle.props and vehicle.props.plate or vehicle.plate
            newProps.model = vehicle.props and vehicle.props.model or nil

            vehicle.props = newProps
            vehicleModule.Repository.Save(vehicle)
            copied = copied + 1
        end
    end

    reply(nil, copied)
end)

local function billsOf(character)
    local bills = {}

    for i = 1, #(character.billings or {}) do
        bills[#bills + 1] = character.billings[i]
    end

    return bills
end

m:OnNetCb('getTargetPermanentBills', function(playerId, reply, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_players_list') then
        return reply({})
    end

    local _, character = resolvePanelTarget(target)

    if not character then
        character = SEED.GetCharacter(target)
    end

    reply(character and billsOf(character) or {})
end)

m:OnNetCb('removePermanentBilling', function(playerId, reply, target, billId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return reply(false)
    end

    local _, character = resolvePanelTarget(target)

    if not character then
        character = SEED.GetCharacter(target)
    end

    if not character then
        return reply(false)
    end

    for i = #(character.billings or {}), 1, -1 do
        if tostring(character.billings[i].id) == tostring(billId) then
            table.remove(character.billings, i)
            SEED.SaveCharacter(character)
            return reply(true)
        end
    end

    reply(false)
end)

m:OnNet('removePermanentBillings', function(playerId, target)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return
    end

    local _, character = resolvePanelTarget(target)

    if character then
        character.billings = {}
        SEED.SaveCharacter(character)
    end
end)

m:OnNetCb('tryGetBanInfos', function(playerId, reply, search)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_bans') then
        return reply({ err = ERR.NO_PERMISSION })
    end

    local ban = m.FindBan(search)

    if not ban then
        return reply({ err = ERR.NO_BAN_FOUND })
    end

    reply({ ban = m.SerializeBan(ban) })
end)

m:OnNetCb('tryUnban', function(playerId, reply, banId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_bans') then
        return reply(ERR.NO_PERMISSION)
    end

    local ban = m.GetBan(banId)

    if not ban then
        return reply(ERR.NO_BAN_FOUND)
    end

    ban.active = false
    ban.unbannedAt = os.time()
    ban.unbannedBy = caller:GetName()

    DB.Set(BANS_COLLECTION, banId, ban)
    reply(nil)
end)

m:OnNetCb('tryChangeBanDuration', function(playerId, reply, banId, duration, timeAt)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_bans') then
        return reply({ err = ERR.NO_PERMISSION })
    end

    local ban = m.GetBan(banId)

    if not ban then
        return reply({ err = ERR.NO_BAN_FOUND })
    end

    duration = math.floor(tonumber(duration) or 0)

    if duration ~= duration or duration <= 0 or duration > 3153600000 then
        return reply({ err = ERR.INVALID_PARAM })
    end

    local bannedAt = math.tointeger(tonumber(timeAt))

    if not bannedAt or bannedAt < 0 or bannedAt > os.time() then
        bannedAt = ban.bannedAt or os.time()
    end

    ban.duration = duration
    ban.bannedAt = bannedAt
    ban.expirationAt = ban.bannedAt + duration

    DB.Set(BANS_COLLECTION, banId, ban)

    reply({
        timeLeft = math.max(0, ban.expirationAt - os.time()),
        expirationAt = os.date('%Y-%m-%d %H:%M:%S', ban.expirationAt),
    })
end)

m:OnNetCb('giveItemToPlayer', function(playerId, reply, target, itemName, amount, ...)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return reply(ERR.NO_PERMISSION)
    end

    local player = m.ResolveTarget(target)

    if not player then
        return reply(ERR.INVALID_PARAM)
    end

    itemName = type(itemName) == 'string' and itemName or nil
    amount = math.max(1, math.floor(math.min(tonumber(amount) or 1, 100000)))

    if not itemName or not SEED.GetItem(itemName) then
        return reply(ERR.INVALID_PARAM)
    end

    local inventory = Modules.Get('inventory')

    local added = nil

    if inventory and inventory.AddItem then
        local ok, result = pcall(inventory.AddItem, player, itemName, amount, nil, nil)

        if ok then
            added = result
        end
    else
        added = player:AddItem(itemName, amount)
    end

    if not added then
        return reply(ERR.GENERIC)
    end

    reply(nil)
end)

m:OnNet('updateNinjaRank', function(playerId, target, rank)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return
    end

    character.ninjaRank = math.tointeger(tonumber(rank)) or character.ninjaRank
    SEED.SaveCharacter(character)

    if player then
        SEED.EmitClient('gm:data', player.source, 'character:ninjaRank', character.ninjaRank)
    end
end)

m:OnNet('updateCelestialGate', function(playerId, target, gate)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return
    end

    character.celestialGatesLevel = math.tointeger(tonumber(gate)) or character.celestialGatesLevel
    SEED.SaveCharacter(character)

    if player then
        SEED.EmitClient('gm:data', player.source, 'character:celestialGatesLevel', character.celestialGatesLevel)
    end
end)

m:OnNet('updateSharingan', function(playerId, target, sharinganType, index)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_players') then
        return
    end

    local player, character = resolvePanelTarget(target)

    if not character then
        return
    end

    local key = 'sharinganId'

    if sharinganType == 'ms' then
        key = 'sharinganMsId'
    elseif sharinganType == 'ems' then
        key = 'sharinganEmsId'
    end

    character[key] = math.tointeger(tonumber(index)) or 0
    SEED.SaveCharacter(character)

    if player then
        SEED.EmitClient('gm:data', player.source, 'character:' .. key, character[key])
    end
end)
