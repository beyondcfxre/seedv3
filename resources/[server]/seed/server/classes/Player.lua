--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Player = {}
local __instance = {
    __index = Player,
    __type = 'Player',
}

SEED.Players = SEED.Players or {}

SEED.PlayersByCharacterId = SEED.PlayersByCharacterId or {}

SEED.PlayersByAccountId = SEED.PlayersByAccountId or {}

local sessions = {}

function Player.New(source)
    local self = setmetatable({}, __instance)

    self.source = source
    self.serverId = source
    self.ped = GetPlayerPed(source)
    self.joinedAt = os.time()
    self.session = sessions[source] or {}

    sessions[source] = self.session

    self.permissions = {}
    self.roles = {}
    self.isOwner = false
    self.isStaff = false
    self.vehicles = {}

    SEED.Players[source] = self

    return self
end

setmetatable(Player, {
    __call = function(_, ...)
        return Player.New(...)
    end,
})

function Player:GetSource()
    return self.source
end

function Player:GetName()
    local name = GetPlayerName(self.source)
    return name or 'Unknown'
end

function Player:GetIdentifier(identifierType)
    for _, identifier in ipairs(GetPlayerIdentifiers(self.source) or {}) do
        local kind = identifier:match('^([^:]+):')

        if kind == identifierType then
            return identifier
        end

        if identifierType == 'license' and kind == 'license' then
            return identifier
        end
    end

    return nil
end

function Player:GetLicense()
    return self:GetIdentifier('license')
end

function Player:GetDiscord()
    local discord = self:GetIdentifier('discord')
    return discord and discord:gsub('^discord:', '') or nil
end

function Player:GetIdentifiers()
    return GetPlayerIdentifiers(self.source) or {}
end

function Player:GetEndpoint()
    return GetPlayerEndpoint(self.source)
end

function Player:GetPing()
    return GetPlayerPing(self.source)
end

function Player:GetAccount()
    return self.account
end

function Player:GetAccountId()
    return self.account and self.account.id or nil
end

function Player:GetUsername()
    return self.account and self.account.username or nil
end

function Player:IsTemporaryAccount()
    return self.account ~= nil and self.account.isTemporary == true
end

function Player:SetAccount(account)
    if self.account then
        SEED.PlayersByAccountId[self.account.id] = nil
    end

    self.account = account

    if account then
        SEED.PlayersByAccountId[account.id] = self
        self:ApplyRoles()
    else
        self.roles = {}
        self.permissions = {}
        self.isStaff = false
        self.isOwner = false
    end
end

function Player:SetAccountExtra(key, value)
    if not self.account then
        return
    end

    self.account.extra = self.account.extra or {}
    self.account.extra[key] = value

    SEED.EmitClient('gm:data', self.source, 'accountExtra:updated', { key = key, value = value })
    SEED.Emit('player:accountExtraUpdated', self, key, value)
end

function Player:SetShopTokens(amount)
    if not self.account then
        return
    end

    self.account.shopTokens = math.max(0, math.floor(amount))

    SEED.EmitClient('gm:data', self.source, 'account:shopTokens:updated', self.account.shopTokens)
    SEED.Emit('player:shopTokensUpdated', self, self.account.shopTokens)
end

function Player:ApplyRoles()
    self.permissions = {}

    local roles = self.roles or {}
    for i = 1, #roles do
        local role = roles[i]
        local permissions = role.permissions or {}

        for j = 1, #permissions do
            self.permissions[permissions[j]] = true
        end
    end

    if self.isOwner then
        self.permissions['*'] = true
    end

    self.isStaff = self.isOwner or next(self.permissions) ~= nil
end

function Player:SetRoles(roles)
    self.roles = roles or {}
    self:ApplyRoles()
end

function Player:GetRoles()
    return self.roles
end

function Player:HasPermission(permission)
    if type(permission) ~= 'string' then
        return false
    end

    if self.permissions[permission] or self.permissions['*'] then
        return true
    end

    local parent = permission:match('^(.+)%.[^.]+$')
    while parent do
        if self.permissions[parent] then
            return true
        end
        parent = parent:match('^(.+)%.[^.]+$')
    end

    return false
end

function Player:HasPermissions(permissions)
    for i = 1, #(permissions or {}) do
        if not self:HasPermission(permissions[i]) then
            return false, permissions[i]
        end
    end

    return true
end

function Player:IsOwner()
    return self.isOwner == true
end

function Player:IsStaff()
    return self.isStaff == true
end

function Player:GetCharacter()
    return self.character
end

function Player:GetCharacterId()
    return self.character and self.character.id or nil
end

function Player:GetFullName()
    if not self.character then
        return nil
    end

    local fullName = ('%s %s'):format(self.character.firstname or '', self.character.lastname or '')
    fullName = fullName:gsub('^%s+', ''):gsub('%s+$', '')

    return fullName
end

function Player:SetCharacter(character)
    if self.character then
        SEED.PlayersByCharacterId[self.character.id] = nil
    end

    self.character = character

    if character then
        SEED.PlayersByCharacterId[character.id] = self
        self.vehicles = {}

        for i = 1, #(character.vehicles or {}) do
            local vehicle = character.vehicles[i]
            self.vehicles[vehicle.id] = vehicle
        end
    else
        self.vehicles = {}
    end

    SEED.Emit('player:characterChanged', self, character)
end

function Player:SaveCharacter()
    if self.character then
        DB.Set('characters', self.character.id, self.character)
    end
end

function Player:SetCharacterExtra(key, value)
    if not self.character then
        return
    end

    self.character.extra = self.character.extra or {}
    self.character.extra[key] = value

    SEED.Emit('player:characterExtraUpdated', self, key, value)
end

function Player:GetSession(key)
    return self.session[key]
end

function Player:SetSession(key, value)
    self.session[key] = value
end

function Player:ClearSession(key)
    self.session[key] = nil
end

function Player:GetCurrency(currencyName)
    currencyName = currencyName or 'cash'

    local currency = self.character and self.character.currencies and self.character.currencies[currencyName]
    return currency and math.floor(currency.amount or 0) or 0
end

function Player:HasEnoughCurrency(currencyName, amount)
    return self:GetCurrency(currencyName) >= math.floor(amount or 0)
end

function Player:SetCurrency(currencyName, amount, reason)
    if not self.character then
        return false
    end

    local definition = GlobalCFG.Currencies[currencyName]
    if not definition then
        IO.Warn(('%s tried to set an unknown currency "%s"'):format(self:GetName(), tostring(currencyName)))
        return false
    end

    amount = tonumber(amount) or 0
    if amount ~= amount or amount == math.huge or amount == -math.huge then
        return false
    end

    local value = math.floor(amount)
    value = math.max(definition.minimum or 0, math.min(definition.maximum or value, value))

    self.character.currencies = self.character.currencies or {}
    self.character.currencies[currencyName] = self.character.currencies[currencyName] or { name = currencyName }
    self.character.currencies[currencyName].amount = value

    SEED.EmitClient('gm:data', self.source, 'currency', { name = currencyName, amount = value })
    SEED.Emit('player:currencyUpdated', self, currencyName, value, reason)

    if math.abs(value) >= (GlobalCFG.MoneyLogThreshold or 10000) then
        local logs = Modules and Modules.Get('logs')
        if logs then
            logs.Write('economy.currency.set', '${actor} a défini ${currency} à ${amount}', {
                actor = self,
                currency = currencyName,
                amount = value,
                reason = reason or 'unspecified'
            })
        end
    end

    return true
end

function Player:AddCurrency(currencyName, amount, reason)
    return self:SetCurrency(currencyName, self:GetCurrency(currencyName) + math.floor(amount or 0), reason)
end

function Player:RemoveCurrency(currencyName, amount, reason)
    amount = math.floor(tonumber(amount) or 0)

    if amount < 0 or not self:HasEnoughCurrency(currencyName, amount) then
        return false
    end

    return self:SetCurrency(currencyName, self:GetCurrency(currencyName) - amount, reason)
end

function Player:GetCurrencyData(currencyName)
    local currency = self.character and self.character.currencies and self.character.currencies[currencyName]
    return currency or { name = currencyName, amount = 0 }
end

function Player:GetInventoryItems()
    if not self.inventory then
        self.inventory = { items = {}, slots = 40 }
    end

    return self.inventory.items
end

function Player:GetInventory()
    if not self.inventory then
        self.inventory = { items = {}, slots = 40 }
    end

    return self.inventory
end

function Player:GetItemsByName(name, amount)
    local found = {}

    for _, item in ipairs(self:GetInventoryItems()) do
        if item.name == name then
            found[#found + 1] = item
        end
    end

    return found
end

function Player:GetItemCount(name)
    local count = 0

    for _, item in ipairs(self:GetInventoryItems()) do
        if item.name == name then
            count = count + (item.amount or 0)
        end
    end

    return count
end

function Player:HasItem(name, amount)
    return self:GetItemCount(name) >= (amount or 1)
end

function Player:AddItem(name, amount, extra, metadata)
    if not SEED.GetItem(name) then
        IO.Warn(('%s tried to add an unknown item "%s"'):format(self:GetName(), name))
        return nil
    end

    amount = math.max(1, math.floor(amount or 1))

    local inventory = self:GetInventory()
    local target = nil

    if not (SEED.GetItem(name) and SEED.GetItem(name).isUnique) then
        for _, item in ipairs(inventory.items) do
            if item.name == name and (not metadata or json.encode(item.metadata) == json.encode(metadata)) then
                target = item
                break
            end
        end
    end

    if target then
        target.amount = target.amount + amount
    else
        if #inventory.items >= (inventory.slots or 40) then
            return nil
        end

        target = {
            id = DB.GenerateId(),
            name = name,
            amount = amount,
            slot = #inventory.items,
            extra = extra or nil,
            metadata = metadata or nil,
        }

        inventory.items[#inventory.items + 1] = target
    end

    SEED.Emit('player:itemAdded', self, target, name, amount)
    return target
end

function Player:RemoveItem(name, amount, metadataMatch)
    amount = math.max(1, math.floor(amount or 1))

    local inventory = self:GetInventory()
    local removed = 0

    for i = #inventory.items, 1, -1 do
        local item = inventory.items[i]

        if item.name == name and (not metadataMatch or metadataMatch(item)) then
            local taken = math.min(item.amount, amount - removed)
            item.amount = item.amount - taken
            removed = removed + taken

            if item.amount <= 0 then
                table.remove(inventory.items, i)
            end

            if removed >= amount then
                break
            end
        end
    end

    if removed > 0 then
        SEED.Emit('player:itemRemoved', self, name, removed)
    end

    return removed >= amount
end

function Player:Notify(message, type, ...)
    self:RPC('Notification', message, type, ...)
end

function Player:RPC(funcName, ...)
    SEED.RawNet.EmitClient('seed:rpc', self.source, funcName, Utils.PackArgs(...))
end

function Player:GetPed()
    self.ped = GetPlayerPed(self.source)
    return self.ped
end

function Player:GetVehicle()
    local ped = self:GetPed()

    if ped == 0 or not GetVehiclePedIsIn then
        return nil
    end

    local vehicle = GetVehiclePedIsIn(ped, false)
    return vehicle ~= 0 and vehicle or nil
end

function Player:GetCoords()
    local ped = self:GetPed()
    if ped == 0 then
        return vector3(0.0, 0.0, 0.0)
    end

    return GetEntityCoords(ped)
end

function Player:GetHeading()
    local ped = self:GetPed()
    if ped == 0 then
        return 0.0
    end

    return GetEntityHeading(ped)
end

function Player:Kick(reason)
    DropPlayer(self.source, reason or 'Kicked')
end

function Player:GetServerId()
    return self.source
end

function Player:BuildUserData()
    local account = self.account or {}
    local character = self.character

    return {
        account = {
            id = account.id,
            username = account.username,
            mail = account.mail,
            nickname = account.nickname,
            shopTokens = account.shopTokens or 0,
            isTemporary = account.isTemporary == true,
            addonGroups = account.addonGroups or {},
            extra = account.extra or {},
        },
        character = character and self:BuildCharacterData() or nil,
        roles = self.roles,
        isOwner = self.isOwner,
        serverAddonGroups = {},
        ticketsClans = {},
    }
end

function Player:BuildCharacterData()
    local character = Utils.Table.DeepClone(self.character)

    character.currencies = character.currencies or {}
    character.statuses = character.statuses or {}
    character.skills = character.skills or {}
    character.societies = character.societies or {}
    character.vehicles = character.vehicles or {}

    SEED.NormalizeStatuses(character)

    return character
end

function Player:SendInitUser(errorMessage)
    if errorMessage then
        SEED.EmitClient('auth:play:error', self.source, errorMessage)
        return
    end

    SEED.EmitClient('initUser', self.source, self:BuildUserData())
end

function Player:Save()
    self:SaveCharacter()

    if self.account then
        DB.Set('accounts', self.account.id, self.account)
    end
end

function Player:Destroy()
    if self.character then
        SEED.PlayersByCharacterId[self.character.id] = nil
    end

    if self.account then
        SEED.PlayersByAccountId[self.account.id] = nil
    end

    SEED.Players[self.source] = nil
    sessions[self.source] = nil
end

function SEED.GetPlayer(source)
    return SEED.Players[source]
end

function SEED.GetPlayers()
    return SEED.Players
end

function SEED.GetPlayersArray()
    local players = {}

    for _, player in pairs(SEED.Players) do
        players[#players + 1] = player
    end

    return players
end

function SEED.GetPlayerByCharacterId(characterId)
    return characterId and SEED.PlayersByCharacterId[characterId] or nil
end

function SEED.GetPlayerByAccountId(accountId)
    return accountId and SEED.PlayersByAccountId[accountId] or nil
end

function SEED.FindPlayerByIdentifier(identifier)
    if type(identifier) ~= 'string' or identifier == '' then
        return nil
    end

    for _, player in pairs(SEED.Players) do
        for _, candidate in ipairs(player:GetIdentifiers()) do
            if candidate == identifier or candidate == ('license:%s'):format(identifier) then
                return player
            end
        end
    end

    return nil
end

SEED.CreatePlayer = function(source)
    return Player.New(source)
end

SEED.Classes = SEED.Classes or {}
SEED.Classes.Player = Player
