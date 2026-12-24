--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local FRIDGE_WEIGHT <const> = 200
local FRIDGE_SLOTS <const> = 60

local function inventoryMod()
    return Modules.Get('inventory')
end

local function societyMod()
    return Modules.Get('society')
end

local function fridgeIdOf(societyId)
    return ('fridge:%s'):format(societyId)
end

function m.EnsureFridge(societyId, name)
    local inventory = inventoryMod()
    local id = fridgeIdOf(societyId)

    if inventory and not inventory.GetInventory(id) then
        inventory.RegisterInventory(id, { name = ('Frigo - %s'):format(name or societyId), maxWeight = FRIDGE_WEIGHT, slots = FRIDGE_SLOTS })
    end

    return id
end

CreateThread(function()
    while not societyMod() do
        Wait(500)
    end

    societyMod().AddMembershipDecorator(function(society, membership)
        if society.type == 'job' then
            membership.fridgeInventoryId = fridgeIdOf(society.id)
        end
    end)
end)

local function memberOf(playerId, societyId)
    local player = SEED.GetPlayer(playerId)
    local society = type(societyId) == 'string' and societyMod() and societyMod().GetSociety(societyId)

    if not player or not society or not m.GetMembership(player, societyId) then
        return nil
    end

    return player, society
end

local function open(playerId, societyId)
    local player, society = memberOf(playerId, societyId)

    if not player then
        return false
    end

    inventoryMod().OpenInventoryFor(playerId, m.EnsureFridge(societyId, society.name))
    return true
end

for _, prefix in ipairs({ 'bar', 'restaurant' }) do
    if prefix == 'restaurant' then
        m:OnNetCb('restaurant:openedFridge', function(playerId, reply, societyId)
            reply(not open(playerId, societyId) and 0x1 or nil)
        end)
    else
        m:OnNet('bar:openedFridge', function(playerId, societyId)
            open(playerId, societyId)
        end)
    end

    m:OnNet(prefix .. ':closedFridge', function(playerId, societyId)
        if type(societyId) == 'string' then
            inventoryMod().CloseInventoryFor(playerId, fridgeIdOf(societyId))
        end
    end)

    m:OnNet(prefix .. ':getFridgeItem', function(playerId, societyId, name, amount, uniqueId, toSlot, fromSlot)
        local player, society = memberOf(playerId, societyId)
        if not player then
            return
        end

        amount = tonumber(amount)

        if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
            return
        end

        local ok, reason = inventoryMod().TransferToCharacter(player, m.EnsureFridge(societyId, society.name), name, math.floor(amount), uniqueId, toSlot, fromSlot)

        if not ok and reason then
            player:Notify(reason)
        end
    end)

    m:OnNet(prefix .. ':putFridgeItem', function(playerId, societyId, name, amount, uniqueId, toSlot, fromSlot)
        local player, society = memberOf(playerId, societyId)
        if not player then
            return
        end

        amount = tonumber(amount)

        if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
            return
        end

        local ok, reason = inventoryMod().TransferFromCharacter(player, m.EnsureFridge(societyId, society.name), name, math.floor(amount), uniqueId, toSlot, fromSlot)

        if not ok and reason then
            player:Notify(reason)
        end
    end)

    m:OnNet(prefix .. ':dropFridgeItem', function(playerId)
        local player = SEED.GetPlayer(playerId)
        if player then
            player:Notify('Prends l\'objet du frigo d\'abord.')
        end
    end)

    m:OnNet(prefix .. ':putFridgeLoot', function(playerId)
        local player = SEED.GetPlayer(playerId)
        if player then
            player:Notify('Ramasse l\'objet d\'abord, puis range-le.')
        end
    end)
end

local BAR_COCKTAIL_SECONDS <const> = 5

local function barCocktailRecipes(crafting, categoryIds)
    local schema = m.SchemaManager and m.SchemaManager:Get('bar')
    local cfg = schema and schema:Get('cfg')
    local wanted = {}

    for _, id in ipairs(type(categoryIds) == 'table' and categoryIds or {}) do
        wanted[tostring(id)] = true
    end

    local recipes, order = {}, {}

    for _, category in ipairs(cfg and cfg.RecipesCategories or {}) do
        if not next(wanted) or wanted[tostring(category.id)] then
            for _, consumable in ipairs(category.consumables or {}) do
                local item = SEED.GetItem(consumable.name)
                local id = ('bar:%s:%s'):format(category.id, consumable.name)
                local recipe = item and crafting.MakeRecipe(id, {
                    name = item.label or consumable.name,
                    timeSecs = BAR_COCKTAIL_SECONDS,
                    category = category.label or category.id,
                    result = { item = consumable.name, amount = 1 },
                    ingredients = consumable.ingredients
                })

                if recipe and not recipes[id] then
                    recipes[id] = recipe
                    order[#order + 1] = id
                end
            end
        end
    end

    return recipes, order
end

m:OnNetCb('bar:openRecipes', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local crafting = Modules.Get('crafting-gta5')

    if not player or type(societyId) ~= 'string' or not crafting or not crafting.OpenVirtualTable then
        return reply(nil)
    end

    if not m.CheckJob(player, societyId, 'bar') and not player:IsOwner() then
        player:Notify('Vous ne travaillez pas dans ce bar.')
        return reply(nil)
    end

    local values = m.GetJobNodeValues(societyId) or {}
    local recipes, order = crafting.ResolveRecipes(values.recipes)
    local cocktails, cocktailOrder = barCocktailRecipes(crafting, values.cocktails)

    for _, id in ipairs(cocktailOrder) do
        recipes[id] = cocktails[id]
        order[#order + 1] = id
    end

    local tableId = ('bar:%s'):format(societyId)
    local coords = values.barMenu

    local opened = crafting.OpenVirtualTable(playerId, {
        id = tableId,
        name = 'Recettes du bar',
        coords = coords and vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0) or nil,
        reach = 8.0,
        societies = { societyId },
        quick = false,
        recipes = recipes,
        order = order
    })

    reply(opened and tableId or nil)
end)
