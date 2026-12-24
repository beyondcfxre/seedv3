--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')
local CFG = m:CFG()

local QUEUES <const> = 'crafting_queues'
local TABLE_REACH <const> = 6.0
local MAX_QUEUE <const> = 20

local virtualTables = {}

local openTables = {}

local queues = {}

local seq = 0

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function toVec3(v)
    if type(v) == 'vector3' or type(v) == 'vector4' then
        return vector3(v.x, v.y, v.z)
    end

    if type(v) == 'table' and v.x then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

local function editorRecords(nodeType)
    local editor = Modules.Get('world-editor')
    local list = {}

    for id, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == nodeType and not record.disabled and type(record.values) == 'table' then
            list[#list + 1] = { id = tostring(record.id or id), values = record.values }
        end
    end

    return list
end

local function makeRecipe(id, v)
    local result = type(v.result) == 'table' and v.result or nil
    local item = result and (result.item or result.name)

    if not item then
        return nil
    end

    local ingredients = {}

    for _, ingredient in ipairs(type(v.ingredients) == 'table' and v.ingredients or {}) do
        local name = ingredient.item or ingredient.name
        local amount = math.tointeger(tonumber(ingredient.amount)) or 1

        if name and amount > 0 then
            ingredients[#ingredients + 1] = { item = name, amount = amount }
        end
    end

    return {
        _id = id,
        name = v.name or item,
        description = v.description,
        timeSecs = math.max(0, tonumber(v.timeSecs) or 0),
        failRate = math.max(0, math.min(100, tonumber(v.failRate) or 0)),
        cost = math.max(0, math.floor(tonumber(v.cost) or 0)),
        category = v.category,
        repair = v.repair == true,
        result = { item = item, amount = math.max(1, math.tointeger(tonumber(result.amount)) or 1) },
        ingredients = ingredients
    }
end

function m.GetRecipeNodes()
    local recipes = {}

    for _, record in ipairs(editorRecords('crafting-recipes')) do
        recipes[record.id] = makeRecipe(record.id, record.values)
    end

    return recipes
end

function m.ResolveRecipes(ids)
    local all = m.GetRecipeNodes()
    local recipes, order = {}, {}

    for _, id in ipairs(type(ids) == 'table' and ids or {}) do
        local key = type(id) == 'table' and (id.id or id.nodeId) or id
        local recipe = key and all[tostring(key)]

        if recipe and not recipes[recipe._id] then
            recipes[recipe._id] = recipe
            order[#order + 1] = recipe._id
        end
    end

    return recipes, order
end

local function getTable(tableId)
    if type(tableId) ~= 'string' then
        return nil
    end

    if virtualTables[tableId] then
        return virtualTables[tableId]
    end

    local labIndex = tonumber(tableId:match('^lab:(%d+)$'))

    if labIndex then
        local lab = CFG.LabCraftTables and CFG.LabCraftTables[labIndex]

        if not lab then
            return nil
        end

        local recipes, order = {}, {}

        for i, v in ipairs(lab.recipes or {}) do
            local recipe = makeRecipe(('%s:%s'):format(tableId, v.id or i), v)

            if recipe then
                recipes[recipe._id] = recipe
                order[#order + 1] = recipe._id
            end
        end

        return { id = tableId, name = lab.name, coords = toVec3(lab.coords), societies = {}, quick = lab.quick == true, recipes = recipes, order = order }
    end

    for _, record in ipairs(editorRecords('crafting-tables')) do
        if record.id == tableId then
            local v = record.values
            local recipes, order = m.ResolveRecipes(v.recipes)

            return {
                id = tableId,
                name = v.name or 'Table de craft',
                coords = toVec3(v.coords),
                societies = type(v.societies) == 'table' and v.societies or {},
                quick = v.quick == true,
                recipes = recipes,
                order = order
            }
        end
    end

    return nil
end

local function characterIdOf(player)
    local character = player and player:GetCharacter()
    return character and character.id and tostring(character.id) or nil
end

local function saveQueue(characterId)
    local queue = queues[characterId]

    if queue and #queue > 0 then
        local stored = {}

        for i, entry in ipairs(queue) do
            stored[i] = { _id = entry._id, recipeId = entry.recipeId, tableId = entry.tableId, endsAt = entry.endsAt, recipe = entry.recipe }
        end

        DB.Set(QUEUES, characterId, { list = stored })
    else
        queues[characterId] = nil
        DB.Delete(QUEUES, characterId)
    end
end

local function queueOf(characterId)
    if not queues[characterId] then
        local stored = DB.Get(QUEUES, characterId)
        queues[characterId] = stored and type(stored.list) == 'table' and stored.list or {}
    end

    return queues[characterId]
end

local function retime(queue, from)
    local now = os.time()
    local previous = from > 1 and queue[from - 1] and math.max(now, queue[from - 1].endsAt) or now

    for i = from, #queue do
        local entry = queue[i]

        if entry.endsAt > now then
            entry.endsAt = previous + entry.recipe.timeSecs
        end

        previous = math.max(previous, entry.endsAt)
    end
end

local function sendUpdate(playerId, tableId)
    local player = SEED.GetPlayer(playerId)
    local characterId = characterIdOf(player)

    if not characterId then
        return
    end

    local now = os.time()
    local awaitings = {}

    for _, entry in ipairs(queueOf(characterId)) do
        if entry.tableId == tableId then
            awaitings[#awaitings + 1] = { _id = entry._id, recipeId = entry.recipeId, timeLeftSecs = math.max(0, entry.endsAt - now) }
        end
    end

    m:EmitClient('update', playerId, { awaitings = awaitings })
end

local function itemView(name, amount)
    local item = SEED.GetItem(name)

    return {
        name = name,
        label = item and item.label or name,
        icon = item and item.icon or name,
        amount = amount
    }
end

local function recipeView(recipe)
    local ingredients = {}

    for i, ingredient in ipairs(recipe.ingredients) do
        ingredients[i] = itemView(ingredient.item, ingredient.amount)
    end

    local result = itemView(recipe.result.item, recipe.result.amount)

    return {
        _id = recipe._id,
        timeSecs = recipe.timeSecs,
        category = recipe.category or 'Recettes',
        description = recipe.description or '',
        cost = recipe.cost > 0 and recipe.cost or nil,
        result = { name = result.name, label = recipe.name or result.label, icon = result.icon, amount = result.amount },
        ingredients = ingredients,
        awaitings = {}
    }
end

local function hasAccess(player, craftTable)
    if not craftTable.societies or #craftTable.societies == 0 or player:IsOwner() then
        return true
    end

    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        for i = 1, #craftTable.societies do
            if tostring(entry.id) == tostring(craftTable.societies[i]) then
                return true
            end
        end
    end

    return false
end

local function isNear(player, craftTable)
    if not craftTable.coords then
        return true
    end

    local at = player:GetCoords()
    return at ~= nil and #(at - craftTable.coords) <= (craftTable.reach or TABLE_REACH)
end

local function usersOf(tableId)
    local count = 0

    for _, id in pairs(openTables) do
        if id == tableId then
            count = count + 1
        end
    end

    return count
end

local function open(playerId, craftTable)
    local player = SEED.GetPlayer(playerId)

    if not player or not craftTable then
        return false
    end

    if not hasAccess(player, craftTable) then
        player:Notify('Vous n\'avez pas la permission d\'ouvrir cette table de craft')
        return false
    end

    if not isNear(player, craftTable) then
        return false
    end

    if CFG.MaxPlayersPerTable and openTables[playerId] ~= craftTable.id and usersOf(craftTable.id) >= CFG.MaxPlayersPerTable then
        player:Notify('Quelqu\'un utilise déjà cette table de craft.')
        return false
    end

    local recipes = {}

    for _, id in ipairs(craftTable.order) do
        recipes[#recipes + 1] = recipeView(craftTable.recipes[id])
    end

    if #recipes == 0 then
        player:Notify('Aucune recette n\'est disponible ici.')
        return false
    end

    openTables[playerId] = craftTable.id

    local inventoryItems = {}
    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    for i, record in ipairs(inv and inv.items or {}) do
        inventoryItems[i] = { name = record.name, amount = record.amount }
    end

    m:EmitClient('openCraftingUi', playerId, {
        quick = craftTable.quick,
        station = { name = craftTable.name, label = craftTable.name, icon = 'construction' },
        recipes = recipes,
        inventoryItems = inventoryItems
    })

    sendUpdate(playerId, craftTable.id)

    return true
end

function m.OpenVirtualTable(playerId, craftTable)
    virtualTables[craftTable.id] = craftTable
    return open(playerId, craftTable)
end

m.MakeRecipe = makeRecipe

m:OnNetCb('openTable', function(playerId, reply, tableId)
    reply(open(playerId, getTable(tableId)))
end)

m:OnNet('closeTable', function(playerId)
    openTables[playerId] = nil
end)

local function countOf(inv, name)
    local total = 0

    for _, record in ipairs(inv.items) do
        if record.name == name then
            total = total + (record.amount or 0)
        end
    end

    return total
end

local function removeFrom(S, inv, name, amount)
    for i = #inv.items, 1, -1 do
        if amount <= 0 then
            break
        end

        local record = inv.items[i]

        if record and record.name == name then
            local take = math.min(amount, record.amount or 0)

            S.removeAmount(inv, record, take)
            amount = amount - take
        end
    end

    return amount <= 0
end

local function pay(player, amount)
    if amount <= 0 then
        return true
    end

    if player:HasEnoughCurrency('cash', amount) then
        return player:RemoveCurrency('cash', amount, 'crafting') ~= false
    end

    local banking = Modules.Get('banking-gta5')

    return banking and banking.ChargeCard and banking.ChargeCard(player, amount, 'Atelier', 'crafting') or false
end

local consuming = {}

local function consume(player, recipe)
    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    if not inv or consuming[player.source] then
        return false, 'generic_error'
    end

    for _, ingredient in ipairs(recipe.ingredients) do
        if countOf(inv, ingredient.item) < ingredient.amount then
            return false, 'Il vous manque des ingrédients.'
        end
    end

    consuming[player.source] = true

    if recipe.cost > 0 and not pay(player, recipe.cost) then
        consuming[player.source] = nil
        return false, 'Vous n\'avez pas assez d\'argent.'
    end

    for _, ingredient in ipairs(recipe.ingredients) do
        removeFrom(S, inv, ingredient.item, ingredient.amount)
    end

    consuming[player.source] = nil

    return true
end

local function refund(player, recipe)
    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    for _, ingredient in ipairs(recipe.ingredients) do
        if inv and S.canHold(inv, ingredient.item, ingredient.amount, nil, nil, nil) then
            S.addItem(inv, ingredient.item, ingredient.amount, nil, nil, nil, nil)
        else
            player:AddItem(ingredient.item, ingredient.amount)
        end
    end

    if recipe.cost > 0 then
        player:AddCurrency('cash', recipe.cost, 'crafting_refund')
    end
end

local function give(player, recipe)
    if not SEED.GetItem(recipe.result.item) then
        return false
    end

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)
    local amount = recipe.result.amount
    local unique = SEED.GetItem(recipe.result.item).isUnique

    if not inv or not S.canHold(inv, recipe.result.item, amount, nil, nil, nil) then
        return false
    end

    if unique then
        for _ = 1, amount do
            S.addItem(inv, recipe.result.item, 1, nil, nil, nil, nil)
        end
    else
        S.addItem(inv, recipe.result.item, amount, nil, nil, nil, nil)
    end

    return true
end

local function failed(recipe)
    return recipe.failRate > 0 and math.random(1, 100) <= recipe.failRate
end

local function recipeAt(playerId, recipeId)
    local tableId = openTables[playerId]
    local craftTable = tableId and getTable(tableId)
    local player = SEED.GetPlayer(playerId)

    if not craftTable or not player or not isNear(player, craftTable) then
        return nil
    end

    return craftTable.recipes[recipeId], craftTable, player
end

m:OnNetCb('addAwaitingCraft', function(playerId, reply, recipeId)
    local recipe, craftTable, player = recipeAt(playerId, recipeId)
    local characterId = characterIdOf(player)

    if not recipe or not characterId then
        return reply(false)
    end

    local queue = queueOf(characterId)

    if #queue >= MAX_QUEUE then
        player:Notify('Trop de fabrications en attente.')
        return reply(false)
    end

    local ok, err = consume(player, recipe)

    if not ok then
        player:Notify(err or i18n('generic_error'))
        return reply(false)
    end

    seq = seq + 1

    local last = 0

    for _, entry in ipairs(queue) do
        last = math.max(last, entry.endsAt)
    end

    local entry = {
        _id = ('%s-%d-%d'):format(characterId, os.time(), seq),
        recipeId = recipe._id,
        tableId = craftTable.id,
        endsAt = math.max(os.time(), last) + recipe.timeSecs,
        recipe = recipe
    }

    queue[#queue + 1] = entry
    saveQueue(characterId)

    sendUpdate(playerId, craftTable.id)

    reply(true, entry._id, entry.endsAt - os.time())
end)

m:OnNetCb('removeAwaitingCraft', function(playerId, reply, entryId, reason)
    local player = SEED.GetPlayer(playerId)
    local characterId = characterIdOf(player)
    local tableId = openTables[playerId]

    if not characterId or not tableId then
        return reply(false)
    end

    local queue = queueOf(characterId)
    local index

    for i, entry in ipairs(queue) do
        if entry._id == entryId and entry.tableId == tableId then
            index = i
            break
        end
    end

    if not index then
        return reply(false)
    end

    local entry = queue[index]
    local ready = entry.endsAt <= os.time()

    if not ready then
        table.remove(queue, index)
        refund(player, entry.recipe)
        retime(queue, index)
        saveQueue(characterId)
        sendUpdate(playerId, tableId)

        return reply(true, 'cancelled')
    end

    if failed(entry.recipe) then
        table.remove(queue, index)
        saveQueue(characterId)
        sendUpdate(playerId, tableId)

        player:Notify('Vous avez raté votre fabrication.')

        return reply(false, 'failed')
    end

    if not give(player, entry.recipe) then
        player:Notify(i18n('inventory_full'))
        sendUpdate(playerId, tableId)

        return reply(false, 'full')
    end

    table.remove(queue, index)
    saveQueue(characterId)
    sendUpdate(playerId, tableId)

    reply(true, 'collected')
end)

m:OnNetCb('tryInstantCraft', function(playerId, reply, recipeId)
    local recipe, _, player = recipeAt(playerId, recipeId)

    if not recipe then
        return reply(false, 0x1)
    end

    local ok, err = consume(player, recipe)

    if not ok then
        player:Notify(err or i18n('generic_error'))
        return reply(false, 0x1)
    end

    if failed(recipe) then
        return reply(false, 0x0)
    end

    if not give(player, recipe) then
        refund(player, recipe)
        player:Notify(i18n('inventory_full'))
        return reply(false, 0x1)
    end

    reply(true, 0x2, 0)
end)

AddEventHandler('playerDropped', function()
    openTables[source] = nil
    consuming[source] = nil
end)

SEED.On('player:characterSelected', function(player)
    openTables[player.source] = nil
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        Wait(3000)

        local tables, recipes = #editorRecords('crafting-tables'), #editorRecords('crafting-recipes')

        IO.Debug(('crafting-gta5: %d table(s), %d recipe(s), %d lab table(s)'):format(tables, recipes, #(CFG.LabCraftTables or {})))
    end)
end)
