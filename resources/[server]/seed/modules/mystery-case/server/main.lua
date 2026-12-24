--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('mystery-case')
if not m then
    return
end

local CFG = m:CFG() or {}
local CASES <const> = CFG.MysteryCases or {}

local CASE_ITEM <const> = 'mystery_case'
local KEY_ITEM <const> = 'mystery_case_key'

local pendingPrizes = {}

local function getCase(caseTypeOrIndex)
    if type(caseTypeOrIndex) == 'number' then
        return CASES[caseTypeOrIndex], caseTypeOrIndex
    end

    for index, caseCfg in ipairs(CASES) do
        if caseCfg.type == caseTypeOrIndex then
            return caseCfg, index
        end
    end

    return nil
end

local function serializePrize(prize)
    local model = prize.model

    if not model then
        if prize.type == 'vehicle' then
            model = prize.name
        elseif prize.type == 'weapon' then
            model = prize.name
        elseif prize.type == 'item' then
            local item = SEED.GetItem(prize.name)
            model = item and item.objectModel or 'prop_paper_bag_01'
        end
    end

    return {
        id = prize.id,
        type = prize.type,
        modelHash = model and GetHashKey(model) or nil,
        label = prize.label or prize.name,
        extra = prize.extra,
        info = {
            name = prize.name,
            amount = prize.amount,
        },
    }
end

local function rollPrize(prizes)
    local total = 0

    for _, prize in ipairs(prizes) do
        total = total + math.max(0, tonumber(prize.chance) or 0)
    end

    if total <= 0 then
        return nil
    end

    local roll = math.random() * total
    local current = 0

    for _, prize in ipairs(prizes) do
        current = current + math.max(0, tonumber(prize.chance) or 0)

        if roll <= current then
            return prize
        end
    end

    return prizes[#prizes]
end

local function ownsPrize(player, prize)
    if not prize.unique then
        return false
    end

    if prize.type == 'item' then
        local inventory = Modules.Get('inventory')
        local character = player:GetCharacter()
        local inventoryId = character and character.inventoryId

        if inventory and inventory.HasItem and inventoryId then
            return inventory.HasItem(inventoryId, prize.name, 1)
        end

        return player:HasItem(prize.name, 1)
    end

    return false
end

local function removeFromCharacter(player, name, amount)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.RemoveItemFromCharacter then
        return inventory.RemoveItemFromCharacter(player, name, amount)
    end

    return player:RemoveItem(name, amount)
end

local function hasOnCharacter(player, name, amount)
    local inventory = Modules.Get('inventory')
    local character = player:GetCharacter()
    local inventoryId = character and character.inventoryId

    if inventory and inventory.HasItem and inventoryId then
        return inventory.HasItem(inventoryId, name, amount)
    end

    return player:HasItem(name, amount)
end

local function addCaseItem(player, caseCfg, amount)
    local inventory = Modules.Get('inventory')
    local name = caseCfg.item or CASE_ITEM

    if inventory and inventory.AddItemToCharacter then
        inventory.AddItemToCharacter(player, name, amount)
    else
        player:AddItem(name, amount)
    end

    player:SaveCharacter()
end

local function grantPrize(player, prize)
    if prize.type == 'currency' then
        return player:AddCurrency(prize.name or 'cash', math.floor(prize.amount or 0), 'mystery_case')
    end

    if prize.type == 'token' then
        player:SetShopTokens((player:GetAccount() and player:GetAccount().shopTokens or 0) + math.floor(prize.amount or 0))

        if player:GetAccount() then
            SEED.SaveAccount(player:GetAccount())
        end

        return true
    end

    if prize.type == 'item' then
        if not SEED.GetItem(prize.name) then
            return false
        end

        local inventory = Modules.Get('inventory')

        if inventory and inventory.AddItemToCharacter then
            inventory.AddItemToCharacter(player, prize.name, prize.amount or 1)
        else
            player:AddItem(prize.name, prize.amount or 1)
        end

        player:SaveCharacter()
        return true
    end

    if prize.type == 'vehicle' and Modules.Get('vehicle') then
        SEED.Emit('mysteryCase:vehiclePrize', player, prize)
        return true
    end

    if prize.type == 'weapon' and Modules.Get('weapons') then
        SEED.Emit('mysteryCase:weaponPrize', player, prize)
        return true
    end

    return false
end

m:OnNetCb('getServerCasesPrize', function(playerId, reply, caseType)
    local caseCfg = getCase(caseType)

    if not caseCfg then
        return reply({})
    end

    local previews = {}

    for index, prize in ipairs(caseCfg.prizes or {}) do
        prize.id = index
        previews[#previews + 1] = serializePrize(prize)
    end

    reply(previews)
end)

m:OnNetCb('buyMysteryCase', function(playerId, reply, caseIndex, caseAmount)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply(0x1)
    end

    local caseCfg = getCase(tonumber(caseIndex) or -1)

    if not caseCfg then
        return reply('generic_error')
    end

    local amount = math.floor(tonumber(caseAmount) or 0)

    if not (amount >= 1 and amount <= 99) then
        return reply('layouts.words.invalid_amount')
    end

    local price = math.floor((tonumber(caseCfg.price) or 0) * amount)

    if not player:HasEnoughCurrency('cash', price) then
        return reply('not_enough_money')
    end

    if not player:RemoveCurrency('cash', price, 'mystery_case_buy') then
        return reply('generic_error')
    end

    addCaseItem(player, caseCfg, amount)

    reply(nil)
end)

m:OnNetCb('scanCase', function(playerId, reply, caseType)
    local player = SEED.GetPlayer(playerId)
    local caseCfg = getCase(caseType)

    if not player or not player:GetCharacter() or not caseCfg then
        return reply(0x1)
    end

    local prize = rollPrize(caseCfg.prizes or {})

    if not prize then
        return reply(0x1)
    end

    pendingPrizes[playerId] = {
        caseType = caseCfg.type,
        prize = prize,
    }

    reply(nil, serializePrize(prize))
end)

m:OnNetCb('openCaseWithKey', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local pending = pendingPrizes[playerId]
    local caseCfg = pending and getCase(pending.caseType)

    if not player or not player:GetCharacter() or not caseCfg then
        return reply(0x1)
    end

    local keyItem = caseCfg.keyItem or KEY_ITEM

    if not hasOnCharacter(player, keyItem, 1) then
        return reply(0x2)
    end

    local prize = pending.prize

    if ownsPrize(player, prize) then
        pending.duplicate = true
        return reply(0x3, prize.label or prize.name)
    end

    if not removeFromCharacter(player, keyItem, 1) then
        return reply(0x2)
    end

    if not grantPrize(player, prize) then
        return reply(0x4)
    end

    pendingPrizes[playerId] = nil

    reply(nil, {
        prizeLabel = prize.label or prize.name,
        isOtherType = prize.type ~= 'item' and prize.type ~= 'currency',
    })
end)

m:OnNet('duplicataPrize:response', function(playerId, accept)
    local pending = pendingPrizes[playerId]

    if not pending or not pending.duplicate then
        return
    end

    local player = SEED.GetPlayer(playerId)

    pendingPrizes[playerId] = nil

    if not player then
        return
    end

    local caseCfg = getCase(pending.caseType)

    if not caseCfg or not removeFromCharacter(player, caseCfg.keyItem or KEY_ITEM, 1) then
        return
    end

    if accept then
        grantPrize(player, pending.prize)
    else
        local consolation = (CFG.ConsolationPrize or {}).amount or 0

        if consolation > 0 and player:GetAccount() then
            player:SetShopTokens((player:GetAccount().shopTokens or 0) + consolation)
            SEED.SaveAccount(player:GetAccount())
        end
    end
end)

m:OnNet('leaveCasePreviewCamera', function(playerId)
    pendingPrizes[playerId] = nil
end)

AddEventHandler('playerDropped', function()
    pendingPrizes[source] = nil
end)
