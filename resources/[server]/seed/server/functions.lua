--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SEED.Data = SEED.Data or {}

function SEED.Notify(playerId, message, type, ...)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify(message, type, ...)
    elseif SEED.RawNet then
        SEED.RawNet.EmitClient('seed:rpc', playerId, 'Notification', Utils.PackArgs(message, type, ...))
    end
end

function SEED.NotifyAll(message, type, ...)
    for _, player in pairs(SEED.GetPlayers()) do
        player:Notify(message, type, ...)
    end
end

function SEED.GetSvTime()
    return os.time()
end

function SEED.GetSvLocalTime()
    return os.time() + (GetConvarInt('seed_timezoneOffset', 0) * 60)
end

function SEED.SendEarlyInfo(playerId)
    SEED.EmitClient('earlyInfo', playerId, os.time(), GlobalCFG.TimezoneOffset or 0, SEED.ReplicatedResolvedFilePaths or {})
end

function SEED.GetAccount(accountId)
    if not accountId then
        return nil
    end

    return DB.Get('accounts', accountId)
end

function SEED.GetAccountByUsername(username)
    if type(username) ~= 'string' then
        return nil
    end

    return DB.FindFirst('accounts', { username = username:lower() })
end

function SEED.GetAccountByMail(mail)
    if type(mail) ~= 'string' then
        return nil
    end

    return DB.FindFirst('accounts', { mail = mail:lower() })
end

function SEED.GetAccountByGameIdentifier(identifier)
    if type(identifier) ~= 'string' then
        return nil
    end

    local accounts = DB.All('accounts')

    for _, account in pairs(accounts) do
        if account.gameIdentifiers then
            for _, candidate in ipairs(account.gameIdentifiers) do
                if candidate == identifier then
                    return account
                end
            end
        end
    end

    return nil
end

function SEED.SaveAccount(account)
    if account and account.id then
        DB.Set('accounts', account.id, account)
    end
end

function SEED.GetCharacter(characterId)
    if not characterId then
        return nil
    end

    return DB.Get('characters', characterId)
end

function SEED.SaveCharacter(character)
    if character and character.id then
        DB.Set('characters', character.id, character)
    end
end

function SEED.GetAccountCharacters(accountId)
    local documents = DB.Find('characters', { accountId = accountId })
    local characters = {}

    for _, character in pairs(documents) do
        if not character.deletedAt then
            characters[#characters + 1] = character
        end
    end

    table.sort(characters, function(a, b)
        return (a.slot or 0) < (b.slot or 0)
    end)

    return characters
end

function SEED.GetCharacterAtSlot(accountId, slot)
    for _, character in ipairs(SEED.GetAccountCharacters(accountId)) do
        if character.slot == slot then
            return character
        end
    end

    return nil
end

function SEED.GetFreeCharacterSlot(accountId)
    local used = {}

    for _, character in ipairs(SEED.GetAccountCharacters(accountId)) do
        used[character.slot] = true
    end

    for slot = 0, (GlobalCFG.MaxCharactersPerAccount or 4) - 1 do
        if not used[slot] then
            return slot
        end
    end

    return -1
end

function SEED.NormalizeStatuses(character)
    character.statuses = character.statuses or {}

    for statusName, definition in pairs(GlobalCFG.Statuses or {}) do
        local status = character.statuses[statusName]
        local maximum = tonumber(definition.maximum) or 100

        if type(status) == 'number' then
            status = { amount = status, maximum = maximum }
            character.statuses[statusName] = status
        elseif type(status) == 'table' then
            status.maximum = tonumber(status.maximum) or maximum
        else
            status = { amount = tonumber(definition.default) or maximum, maximum = maximum }
            character.statuses[statusName] = status
        end

        status.amount = math.max(0, math.min(status.maximum, tonumber(status.amount) or tonumber(definition.default) or maximum))
    end

    for statusName, status in pairs(character.statuses) do
        if type(status) == 'number' then
            character.statuses[statusName] = { amount = status, maximum = 100 }
        elseif type(status) == 'table' then
            status.amount = tonumber(status.amount) or 0
            status.maximum = tonumber(status.maximum) or 100
        end
    end
end

function SEED.CreateCharacterDocument(accountId, data)
    local now = os.time()
    local character = {
        id = DB.GenerateId(),
        accountId = accountId,
        slot = data.slot or 0,
        firstname = data.firstname or 'John',
        lastname = data.lastname or 'Doe',
        dob = data.dob,
        age = data.age,
        gender = data.gender or 'male',
        phoneNumber = data.phoneNumber,
        skin = data.skin or {},
        lastPosition = data.lastPosition,
        lastHeading = data.lastHeading or 0.0,
        currencies = data.currencies or {},
        statuses = data.statuses or {},
        skills = data.skills or {},
        societies = data.societies or {},
        vehicles = data.vehicles or {},
        metadata = data.metadata or {},
        createdAt = now,
        updatedAt = now,
    }

    for currencyName, definition in pairs(GlobalCFG.Currencies or {}) do
        if not character.currencies[currencyName] then
            character.currencies[currencyName] = {
                name = currencyName,
                amount = definition.start or 0,
            }
        end
    end

    SEED.NormalizeStatuses(character)

    DB.Set('characters', character.id, character)
    return character
end

function SEED.DeleteCharacter(character)
    if not character then
        return
    end

    character.deletedAt = os.time()
    DB.Set('characters', character.id, character)
end

function SEED.SyncItemsToClient(playerId)
    for name, item in pairs(SEED.Items) do
        SEED.EmitClient('data:items', playerId, item:GetClientData(), name)
    end
end

function SEED.SyncCurrenciesToClient(playerId)
    SEED.EmitClient('data:currencies', playerId, GlobalCFG.Currencies)
end

function SEED.GiveMoney(player, amount, currencyName, reason)
    return player:AddCurrency(currencyName or 'cash', math.floor(amount or 0), reason)
end

function SEED.TakeMoney(player, amount, currencyName, reason)
    return player:RemoveCurrency(currencyName or 'cash', math.floor(amount or 0), reason)
end

function SEED.RandomString(length)
    return Utils.String.GetRandom(length or 12)
end

function SEED.Chat(playerId, message)
    SEED.SendChatMessage(playerId, message)
end

function SEED.GetMaxPlayers()
    return GetConvarInt('sv_maxclients', 48)
end

function SEED.GetPlayerCount()
    local count = 0

    for _ in pairs(SEED.GetPlayers()) do
        count = count + 1
    end

    return count
end

function SEED.GetLoadedPlayers()
    local loaded = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() then
            loaded[#loaded + 1] = player
        end
    end

    return loaded
end
