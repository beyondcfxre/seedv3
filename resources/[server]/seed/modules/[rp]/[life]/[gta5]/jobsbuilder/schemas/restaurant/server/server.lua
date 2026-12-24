--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')

local netEventMod = Modules.Get('net-event')

local MT <const> = m.MaterialTypes
local SCHEMA <const> = 'restaurant'

local ERR <const> = {
    GENERIC = 0x1,
    ALREADY_CARRYING = 0x2,
    NOT_ENOUGH_PERMS = 0x3,
    DRINK_MACHINE_BUSY = 0x4,
    NOT_ENOUGH_INGREDIENTS = 0x5,
    NOT_CARRYING_THIS = 0x6,
    NOT_ENOUGH_FRIES = 0x7,
    TOO_FAR = 0x8,
    WAIT = 0x9,
    NOT_ENOUGH_SPACE = 0xA,
    ALREADY_IN_TRAY = 0xB,
    TRAY_EMPTY = 0xC,
    NOT_SALEABLE = 0xD,
    NOT_ENOUGH_MONEY = 0xE,
    NO_PRICE = 0xF,
    TOO_MANY_POSTERS = 0x10,
    INVALID_LINK = 0x11,
}

local CARRY_STATE_KEY <const> = 'netAttachedEntity:3'
local MAPPING_RANGE <const> = 80.0
local ACTION_RANGE <const> = 4.0
local FRIES_PER_BAG <const> = 5
local PRICES_COLLECTION <const> = 'restaurant_prices'
local POSTERS_COLLECTION <const> = 'restaurant_posters'

local FOOD_ITEMS <const> = {
    [MT.COOKED_FRIES] = 'cs_fries',
    [MT.BURGER] = 'cs_burger',
}

local KITCHEN_ITEMS <const> = {
    { name = 'cs_fries_bag', label = 'Sachet de frites surgelées', weight = 0.5, description = "De quoi remplir la friteuse." },
    { name = 'cs_cheese', label = 'Tranche de fromage', weight = 0.05, description = "Une tranche de fromage fondant." },
    { name = 'cs_salad', label = 'Salade', weight = 0.05, description = "Une feuille de salade croquante." },
    { name = 'cs_tomato', label = 'Tomate', weight = 0.05, description = "Une rondelle de tomate." },
    { name = 'cs_bread', label = 'Pain à burger', weight = 0.1, description = "Un pain à burger moelleux." },
}

local FALLBACK_OBJECTS <const> = {
    [MT.TRAY] = { model = `prop_food_bs_tray_01`, attachOptions = { offset = vec3(0.132, 0.002, 0.220), rotation = vec3(-3.581, -69.726, -48.441), boneTag = 36029, rotOrder = 2 } },
    [MT.EMPTY_CUP] = { model = `prop_cs_bs_cup`, attachOptions = { offset = vec3(0.006, 0.001, 0.0), rotation = vec3(0.0, 0.0, -150.0), boneTag = 28422, rotOrder = 2 } },
    [MT.FILLED_CUP] = { model = `prop_cs_bs_cup`, attachOptions = { offset = vec3(0.006, 0.001, 0.0), rotation = vec3(0.0, 0.0, -150.0), boneTag = 28422, rotOrder = 2 } },
    [MT.COOKED_STEAK] = { model = `bzzz_prop_fastfood_meat_a`, attachOptions = { offset = vec3(0.062, 0.003, 0.044), rotation = vec3(-70.215, 171.220, 36.816), boneTag = 0x8CBD, rotOrder = 2 } },
    [MT.COOKED_FRIES] = { model = `bzzz_prop_fastfood_fries_a`, attachOptions = { offset = vec3(0.0, 0.0, 0.0), rotation = vec3(-0.811, 11.381, -115.071), boneTag = 28422, rotOrder = 2 } },
    [MT.BURGER] = { model = `bzzz_prop_fastfood_cheeseburger_a`, attachOptions = { offset = vec3(-0.008, -0.007, 0.001), rotation = vec3(-74.151, -73.912, -70.393), boneTag = 28422, rotOrder = 2 } },
    [MT.TAKE_AWAY_BAG] = { model = `prop_food_bs_bag_01`, attachOptions = { offset = vec3(0.38, 0.0, -0.03), rotation = vec3(0.0017365, -79.9999997, 110.0651988), boneTag = 57005, rotOrder = 1 } },
}

local function cfg()
    return s:Get('cfg') or {}
end

local function inventoryMod()
    return Modules.Get('inventory')
end

local function societyMod()
    return Modules.Get('society')
end

local function toVec(v)
    local vt = type(v)

    if vt == 'vector3' or vt == 'vector4' then
        return v
    end

    if vt == 'table' and tonumber(v.x) and tonumber(v.y) and tonumber(v.z) then
        if tonumber(v.w) then
            return vector4(v.x + 0.0, v.y + 0.0, v.z + 0.0, v.w + 0.0)
        end

        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

local function toVec3(v)
    v = toVec(v)
    return v and vector3(v.x, v.y, v.z) or nil
end

local function distance(a, b)
    a, b = toVec3(a), toVec3(b)

    if not a or not b then
        return math.huge
    end

    return #(a - b)
end

local mappings = {}
local sequence = 0

local function nextId()
    sequence = sequence + 1
    return sequence
end

local function defaultData()
    return {
        fillingCups = {},
        cookingSteaks = {},
        buns = {},
        cookedFriesCount = 0,
        fridgeStock = {},
        placedMaterial = {},
        posters = {},
    }
end

local function editorNodes()
    local editor = Modules.Get('world-editor')
    return editor and editor.Store and editor.Store.nodes or {}
end

local function loadPosters(mapping)
    if not DB or not DB.IsReady() then
        return
    end

    for id, poster in pairs(DB.Find(POSTERS_COLLECTION, { mappingId = mapping.id }) or {}) do
        local coords = toVec3(poster.coords)

        if coords then
            mapping.netEvent.data.posters[poster.id or id] = {
                societyId = poster.societyId,
                coords = coords,
                heading = tonumber(poster.heading) or 0.0,
                imageUrl = poster.imageUrl,
            }
        end
    end
end

local function refreshMappings()
    for id, record in pairs(editorNodes()) do
        if record.nodeType == SCHEMA and not record.disabled and type(record.values) == 'table' then
            local values = record.values
            local center = toVec3(values.drinkMachineCoords) or toVec3(values.centerCoords)
            local mapping = mappings[id]

            if center and values.societyId then
                if mapping then
                    mapping.values = values
                    mapping.societyId = values.societyId
                    mapping.netEvent.coords = center
                else
                    local netEventId = ('restaurant_mapping_%s'):format(id)
                    local netEvent = netEventMod.NetEvent.List and netEventMod.NetEvent.List[netEventId]

                    if not netEvent then
                        netEvent = netEventMod.NetEvent(netEventId, center, 0, defaultData(), MAPPING_RANGE)
                    end

                    mapping = {
                        id = id,
                        societyId = values.societyId,
                        values = values,
                        netEvent = netEvent,
                        cups = {},
                        steaks = {},
                        buns = {},
                        placed = {},
                        cookedFries = 0,
                    }

                    mappings[id] = mapping
                    loadPosters(mapping)
                end
            end
        end
    end
end

local function mappingOfSociety(societyId)
    if type(societyId) ~= 'string' then
        return nil
    end

    for _, mapping in pairs(mappings) do
        if mapping.societyId == societyId then
            return mapping
        end
    end

    refreshMappings()

    for _, mapping in pairs(mappings) do
        if mapping.societyId == societyId then
            return mapping
        end
    end

    return nil
end

local function mappingById(mappingId)
    if type(mappingId) ~= 'string' then
        return nil
    end

    if not mappings[mappingId] then
        refreshMappings()
    end

    return mappings[mappingId]
end

local function centerOf(mapping)
    return toVec3(mapping.values.centerCoords) or toVec3(mapping.values.drinkMachineCoords)
end

local function send(mapping, eventName, ...)
    mapping.netEvent:SendEvent(eventName, mapping.id, ...)
end

local function playerNear(playerId, mapping)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return nil
    end

    if mapping and distance(player:GetCoords(), centerOf(mapping)) > MAPPING_RANGE then
        return nil
    end

    return player
end

local function member(playerId, societyId)
    local mapping = mappingOfSociety(societyId)

    if not mapping then
        return nil, nil, ERR.GENERIC
    end

    local player = playerNear(playerId, mapping)

    if not player then
        return nil, nil, ERR.TOO_FAR
    end

    if not player:IsOwner() and not m.GetMembership(player, societyId) then
        return nil, nil, ERR.NOT_ENOUGH_PERMS
    end

    return player, mapping
end

local function fridgeIdOf(societyId)
    return ('fridge:%s'):format(societyId)
end

local function countItem(player, name, societyId)
    local count = player:GetItemCount(name) or 0
    local inventory = inventoryMod()

    if societyId and inventory and inventory.GetItemCount then
        count = count + (inventory.GetItemCount(fridgeIdOf(societyId), name) or 0)
    end

    return count
end

local function updateFridgeStock(mapping)
    local inventory = inventoryMod()
    local inv = inventory and inventory.GetInventory(fridgeIdOf(mapping.societyId))
    local stock = {}

    for _, record in ipairs(inv and inv.items or {}) do
        stock[record.name] = (stock[record.name] or 0) + (record.amount or 0)
    end

    local encoded = json.encode(stock)

    if encoded ~= mapping.fridgeStockJson then
        mapping.fridgeStockJson = encoded
        mapping.netEvent.data.fridgeStock = stock
        send(mapping, 'restaurant:fridgeStockUpdated', stock)
    end
end

local function consumeItems(player, mapping, items)
    for _, needed in ipairs(items) do
        if countItem(player, needed.name, mapping.societyId) < (needed.amount or 1) then
            return false, needed.name
        end
    end

    local inventory = inventoryMod()

    for _, needed in ipairs(items) do
        local left = needed.amount or 1
        local own = math.min(left, player:GetItemCount(needed.name) or 0)

        if own > 0 and player:RemoveItem(needed.name, own) ~= false then
            left = left - own
        end

        local guard = 0

        while left > 0 and guard < 100 do
            guard = guard + 1

            if not inventory.RemoveItemFromInventory(fridgeIdOf(mapping.societyId), needed.name, 1) then
                break
            end

            left = left - 1
        end
    end

    updateFridgeStock(mapping)

    return true
end

local function itemLabel(name)
    local item = name and SEED.GetItem(name)
    return item and item.label or name
end

local carried = {}

local function materialObject(materialType)
    local objects = s.MaterialsObjects
    local data = type(objects) == 'table' and objects[materialType] or nil

    if data and data.model and data.attachOptions then
        return data
    end

    return FALLBACK_OBJECTS[materialType]
end

local function setCarried(playerId, mapping, materialType, extra)
    local object = materialObject(materialType)

    if not object then
        return false
    end

    extra = extra or {}

    carried[playerId] = { type = materialType, societyId = mapping.societyId, mappingId = mapping.id, extra = extra }

    local attach = object.attachOptions
    local state = 0

    if materialType == MT.TRAY then
        state = json.encode(extra.products or {})
    end

    Player(playerId).state:set(CARRY_STATE_KEY, SEED.PackNetAttachedEntity({
        id = 0x5A000000 + nextId(),
        type = 3,
        group = GetHashKey(('restaurant_material_%s'):format(materialType)),
        model = object.model,
        state = state,
        attach = {
            boneTag = attach.boneTag,
            offset = attach.offset,
            rotation = attach.rotation,
            rotOrder = attach.rotOrder,
            detachWhenDead = true,
        },
    }), true)

    return true
end

local function clearCarried(playerId)
    carried[playerId] = nil

    if GetPlayerName(playerId) then
        Player(playerId).state:set(CARRY_STATE_KEY, nil, true)
    end
end

local function bagInventoryId(bagId)
    return ('restaurant_bag_%d'):format(bagId)
end

local function createBag()
    local bagId = nextId()
    local inventory = inventoryMod()

    inventory.CreateInventory(bagInventoryId(bagId), {
        name = 'Sac à emporter',
        maxWeight = tonumber(cfg().TakeAwayBagMaxWeight) or 2.0,
        slots = 10,
        persist = false,
    })

    return bagId
end

local function destroyBag(bagId)
    local inventory = inventoryMod()

    if bagId and inventory then
        inventory.UnregisterInventory(bagInventoryId(bagId))
    end
end

local function dropCarried(playerId)
    local material = carried[playerId]

    if material and material.type == MT.TAKE_AWAY_BAG then
        destroyBag(material.extra.bagId)
    end

    clearCarried(playerId)
end

local function recipesOf(mapping)
    local presetId = mapping.values.preset
    local record = presetId and editorNodes()[presetId]
    local recipes = {}

    if record and type(record.values) == 'table' and type(record.values.recipes) == 'table' then
        for _, recipe in pairs(record.values.recipes) do
            recipes[#recipes + 1] = {
                recipeType = tonumber(recipe.recipeType or recipe.type),
                name = recipe.name,
                producedItem = recipe.producedItem,
                neededItems = recipe.neededItems or {},
            }
        end

        return recipes
    end

    local preset = cfg().Presets and cfg().Presets[presetId or 'burger']

    for producedItem, recipe in pairs(preset and preset.recipes or {}) do
        recipes[#recipes + 1] = {
            recipeType = tonumber(recipe.type or recipe.recipeType),
            name = recipe.name,
            producedItem = producedItem,
            neededItems = recipe.neededItems or {},
        }
    end

    return recipes
end

local function findRecipe(mapping, producedItem, recipeType)
    for _, recipe in ipairs(recipesOf(mapping)) do
        if recipe.producedItem == producedItem and (not recipeType or recipe.recipeType == recipeType) then
            return recipe
        end
    end

    return nil
end

local function placeMaterial(mapping, materialType, coords, heading, extra)
    local id = nextId()
    local placed = { societyId = mapping.societyId, coords = coords, heading = heading, type = materialType, extra = extra or {} }

    mapping.placed[id] = placed
    mapping.netEvent.data.placedMaterial[id] = placed

    send(mapping, 'restaurant:addPlacedMaterial', id, mapping.societyId, coords, heading, materialType, placed.extra)

    return id
end

local function removePlaced(mapping, id)
    mapping.placed[id] = nil
    mapping.netEvent.data.placedMaterial[id] = nil

    send(mapping, 'restaurant:removePlacedMaterial', id)
end

local function trayHas(tray, productType)
    for _, product in ipairs(tray.extra.products or {}) do
        if product == productType then
            return true
        end
    end

    return false
end

local function addToTray(mapping, trayId, tray, material)
    tray.extra.products = tray.extra.products or {}
    tray.extra.items = tray.extra.items or {}

    tray.extra.products[#tray.extra.products + 1] = material.type
    tray.extra.items[#tray.extra.items + 1] = material.extra.item or FOOD_ITEMS[material.type] or false

    send(mapping, 'restaurant:attachTrayProduct', trayId, material.type)
end

m:OnNetCb('restaurant:getMaterial', function(playerId, reply, societyId, materialType)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    materialType = tonumber(materialType)

    if materialType ~= MT.TRAY and materialType ~= MT.EMPTY_CUP and materialType ~= MT.TAKE_AWAY_BAG then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    local trayZone = toVec3(mapping.values.trayZone)

    if trayZone and distance(player:GetCoords(), trayZone) > ACTION_RANGE + 2.0 then
        return reply(ERR.TOO_FAR)
    end

    local extra = {}

    if materialType == MT.TRAY then
        extra.products = {}
        extra.items = {}
    elseif materialType == MT.TAKE_AWAY_BAG then
        extra.bagId = createBag()
    end

    if not setCarried(playerId, mapping, materialType, extra) then
        return reply(ERR.GENERIC)
    end

    reply(nil)
end)

m:OnNetCb('restaurant:throwCarriedMaterial', function(playerId, reply, societyId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    if not carried[playerId] then
        return reply(ERR.NOT_CARRYING_THIS)
    end

    local trash = toVec3(mapping.values.trashCoords)

    if trash and distance(player:GetCoords(), trash) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    dropCarried(playerId)
    reply(nil)
end)

m:OnNetCb('restaurant:putDownMaterial', function(playerId, reply, coords, heading)
    local material = carried[playerId]
    local mapping = material and mappingById(material.mappingId)
    local player = mapping and playerNear(playerId, mapping)

    coords = toVec3(coords)

    if not material or not mapping or not player or not coords then
        return reply(ERR.GENERIC)
    end

    if distance(player:GetCoords(), coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    if s.IsMaterialTypeFood(material.type) then
        for trayId, tray in pairs(mapping.placed) do
            if tray.type == MT.TRAY and distance(tray.coords, coords) <= 0.45 then
                if trayHas(tray, material.type) then
                    return reply(ERR.ALREADY_IN_TRAY)
                end

                addToTray(mapping, trayId, tray, material)
                clearCarried(playerId)

                return reply(nil, true)
            end
        end
    end

    placeMaterial(mapping, material.type, coords, tonumber(heading) or 0.0, material.extra)
    clearCarried(playerId)

    reply(nil, false)
end)

m:OnNetCb('restaurant:pickupPlacedMaterial', function(playerId, reply, societyId, materialId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    local placed = mapping.placed[tonumber(materialId) or -1]

    if not placed then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), placed.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    removePlaced(mapping, tonumber(materialId))
    setCarried(playerId, mapping, placed.type, placed.extra)

    reply(nil)
end)

m:OnNetCb('restaurant:addTrayProduct', function(playerId, reply, societyId, trayId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    local material = carried[playerId]
    local tray = mapping.placed[tonumber(trayId) or -1]

    if not material or not s.IsMaterialTypeFood(material.type) then
        return reply(ERR.NOT_CARRYING_THIS)
    end

    if not tray or tray.type ~= MT.TRAY then
        return reply(ERR.GENERIC)
    end

    if distance(player:GetCoords(), tray.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    if trayHas(tray, material.type) then
        return reply(ERR.ALREADY_IN_TRAY)
    end

    addToTray(mapping, tonumber(trayId), tray, material)
    clearCarried(playerId)

    reply(nil)
end)

m:OnNetCb('restaurant:getMaterialAsItem', function(playerId, reply)
    local material = carried[playerId]
    local player = SEED.GetPlayer(playerId)

    if not material or not player or not s.IsMaterialTypeFood(material.type) then
        return reply(ERR.NOT_CARRYING_THIS)
    end

    local itemName = material.extra.item or FOOD_ITEMS[material.type]

    if not itemName or not SEED.GetItem(itemName) then
        return reply(ERR.GENERIC)
    end

    local S = inventoryMod().Internal
    local inv = S and S.characterInventory(player)

    if not inv or not S.canHold(inv, itemName, 1, nil, nil, nil) then
        return reply(ERR.NOT_ENOUGH_SPACE)
    end

    S.addItem(inv, itemName, 1, nil, nil, nil)
    clearCarried(playerId)

    reply(nil)
end)

m:OnNetCb('restaurant:consumeTray', function(playerId, reply, mappingId, trayId)
    local mapping = mappingById(mappingId)
    local player = mapping and playerNear(playerId, mapping)
    local tray = mapping and mapping.placed[tonumber(trayId) or -1]

    if not player or not tray or tray.type ~= MT.TRAY then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), tray.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    local products = tray.extra.products or {}

    if #products == 0 then
        return reply(ERR.TRAY_EMPTY)
    end

    local statuses = {}
    local statusCfg = cfg().StatusPerProducts or {}

    for key, status in pairs(statusCfg) do
        local product = tonumber(status.product) or tonumber(key)

        if product then
            statuses[product] = status
        end
    end

    local isEat = false

    for _, product in ipairs(products) do
        local status = statuses[product]

        if status and status.type and tonumber(status.amount) then
            SEED.AddStatus(player, status.type, tonumber(status.amount))
        end

        if product ~= MT.FILLED_CUP then
            isEat = true
        end
    end

    mapping.placed[tonumber(trayId)] = nil
    mapping.netEvent.data.placedMaterial[tonumber(trayId)] = nil
    send(mapping, 'restaurant:deleteTrayWithProducts', tonumber(trayId))

    reply(nil, isEat)
end)

m:OnNetCb('restaurant:startCupFilling', function(playerId, reply, societyId, recipeId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    local material = carried[playerId]

    if not material or material.type ~= MT.EMPTY_CUP then
        return reply(ERR.NOT_CARRYING_THIS)
    end

    if distance(player:GetCoords(), mapping.values.drinkMachineCoords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    local recipe = findRecipe(mapping, recipeId, m.RecipesTypes and m.RecipesTypes.DRINK or 2)

    if not recipe then
        return reply(ERR.GENERIC)
    end

    local cupCoords = mapping.values.cupCoords or {}
    local index = nil

    for i = 1, #cupCoords do
        if not mapping.cups[i] then
            index = i
            break
        end
    end

    if not index then
        return reply(ERR.DRINK_MACHINE_BUSY)
    end

    local ok, missing = consumeItems(player, mapping, recipe.neededItems)

    if not ok then
        return reply(ERR.NOT_ENOUGH_INGREDIENTS, nil, itemLabel(missing))
    end

    clearCarried(playerId)

    local duration = tonumber(cfg().CupFillingDuration) or 15000
    local cup = { coordsIndex = index, full = false, recipeId = recipe.producedItem, societyId = mapping.societyId }

    mapping.cups[index] = cup
    table.insert(mapping.netEvent.data.fillingCups, cup)

    send(mapping, 'restaurant:createFillingCup', index, recipe.producedItem, mapping.societyId)

    SetTimeout(duration, function()
        if mapping.cups[index] == cup then
            cup.full = true
            send(mapping, 'restaurant:setCupAsFilled', index)
        end
    end)

    reply(nil, index, nil, duration)
end)

m:OnNetCb('restaurant:takeCup', function(playerId, reply, societyId, mappingId, coordsIndex)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    coordsIndex = tonumber(coordsIndex)

    local cup = mapping.id == mappingId and coordsIndex and mapping.cups[coordsIndex]

    if not cup or not cup.full then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), mapping.values.drinkMachineCoords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    mapping.cups[coordsIndex] = nil

    local cups = mapping.netEvent.data.fillingCups

    for i = #cups, 1, -1 do
        if cups[i] == cup or cups[i].coordsIndex == coordsIndex then
            table.remove(cups, i)
        end
    end

    send(mapping, 'restaurant:deleteFillingCup', coordsIndex)
    setCarried(playerId, mapping, MT.FILLED_CUP, { item = cup.recipeId })

    reply(nil)
end)

local COOKABLES <const> = { raw_steak = true, cs_bread = true }

local pendingPlacement = {}

m:OnNetCb('restaurant:startCooking', function(playerId, reply, societyId, itemName)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    if not COOKABLES[itemName] then
        return reply(ERR.GENERIC)
    end

    if countItem(player, itemName, mapping.societyId) < 1 then
        return reply(ERR.NOT_ENOUGH_INGREDIENTS)
    end

    pendingPlacement[playerId] = { item = itemName, societyId = societyId, at = GetGameTimer() }

    reply(nil)
end)

local function takePending(playerId, itemName, societyId)
    local pending = pendingPlacement[playerId]

    if not pending or pending.item ~= itemName or pending.societyId ~= societyId or GetGameTimer() - pending.at > 120000 then
        return false
    end

    pendingPlacement[playerId] = nil

    return true
end

m:OnNetCb('restaurant:startRawSteakCooking', function(playerId, reply, societyId, coords)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    coords = toVec3(coords)

    if not coords or not takePending(playerId, 'raw_steak', societyId) then
        return reply(ERR.GENERIC)
    end

    if distance(coords, mapping.values.steakZone) > 2.0 or distance(player:GetCoords(), coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    if not consumeItems(player, mapping, { { name = 'raw_steak', amount = 1 } }) then
        return reply(ERR.NOT_ENOUGH_INGREDIENTS)
    end

    local steakId = nextId()
    local steak = { societyId = mapping.societyId, coords = coords, done = false }
    local duration = tonumber(cfg().SteakCookingDuration) or 20000

    mapping.steaks[steakId] = steak
    mapping.netEvent.data.cookingSteaks[steakId] = steak

    send(mapping, 'restaurant:startSteakCooking', steakId, mapping.societyId, coords)

    SetTimeout(duration, function()
        if mapping.steaks[steakId] == steak then
            steak.done = true
            send(mapping, 'restaurant:setSteakAsCooked', steakId)
        end
    end)

    reply(nil, steakId, duration)
end)

m:OnNetCb('restaurant:getCookedSteak', function(playerId, reply, societyId, steakId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    steakId = tonumber(steakId)

    local steak = steakId and mapping.steaks[steakId]

    if not steak or not steak.done then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), steak.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    mapping.steaks[steakId] = nil
    mapping.netEvent.data.cookingSteaks[steakId] = nil

    send(mapping, 'restaurant:removeCookedSteak', steakId)
    setCarried(playerId, mapping, MT.COOKED_STEAK, {})

    reply(nil)
end)

local function burgerElements()
    return cfg().BurgerElements or {}
end

m:OnNetCb('restaurant:placeBurgerBottomBun', function(playerId, reply, societyId, coords)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    coords = toVec3(coords)

    if not coords or not takePending(playerId, 'cs_bread', societyId) then
        return reply(ERR.GENERIC)
    end

    local burgerCoords = toVec3(mapping.values.burgerCoords)

    if (burgerCoords and distance(coords, burgerCoords) > 2.0) or distance(player:GetCoords(), coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    if not consumeItems(player, mapping, { { name = 'cs_bread', amount = 1 } }) then
        return reply(ERR.NOT_ENOUGH_INGREDIENTS)
    end

    local bunId = nextId()
    local bun = { societyId = mapping.societyId, coords = coords, elementCount = 0 }

    mapping.buns[bunId] = bun
    mapping.netEvent.data.buns[bunId] = bun

    send(mapping, 'restaurant:createBurgerBottomBun', bunId, mapping.societyId, coords)

    reply(nil, bunId)
end)

local function nonEmpty(value)
    if value == nil or value == '' then
        return nil
    end

    return value
end

m:OnNetCb('restaurant:addElementToBurger', function(playerId, reply, societyId, bunId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    bunId = tonumber(bunId)

    local bun = bunId and mapping.buns[bunId]

    if not bun then
        return reply(ERR.GENERIC)
    end

    if distance(player:GetCoords(), bun.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    local index = bun.elementCount + 1
    local element = burgerElements()[index]

    if not element then
        return reply(ERR.GENERIC)
    end

    local neededMaterialType = tonumber(nonEmpty(element.neededMaterialType))
    local item = nonEmpty(element.item)
    local removedCarried = false

    if neededMaterialType then
        local material = carried[playerId]

        if not material or material.type ~= neededMaterialType then
            return reply(ERR.NOT_CARRYING_THIS, false, element.label or '')
        end

        clearCarried(playerId)
        removedCarried = true
    elseif item then
        if not consumeItems(player, mapping, { { name = item, amount = 1 } }) then
            return reply(ERR.NOT_ENOUGH_INGREDIENTS, false, itemLabel(item))
        end
    end

    bun.elementCount = index

    send(mapping, 'restaurant:addBurgerElement', bunId, index)

    reply(nil, removedCarried)
end)

m:OnNetCb('restaurant:pickupBurger', function(playerId, reply, societyId, bunId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    bunId = tonumber(bunId)

    local bun = bunId and mapping.buns[bunId]

    if not bun or bun.elementCount < #burgerElements() then
        return reply(ERR.GENERIC)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), bun.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    mapping.buns[bunId] = nil
    mapping.netEvent.data.buns[bunId] = nil

    send(mapping, 'restaurant:removeBurger', bunId)
    setCarried(playerId, mapping, MT.BURGER, {})

    reply(nil)
end)

local friesPouring = {}

local function setFriesCount(mapping, count)
    mapping.cookedFries = math.max(0, count)
    mapping.netEvent.data.cookedFriesCount = mapping.cookedFries

    send(mapping, 'restaurant:updateCookedFriesCount', mapping.cookedFries)
end

m:OnNetCb('restaurant:startFriesCooking', function(playerId, reply, societyId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    if distance(player:GetCoords(), mapping.values.fryerZone) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    if friesPouring[playerId] then
        return reply(ERR.WAIT)
    end

    if not consumeItems(player, mapping, { { name = 'cs_fries_bag', amount = 1 } }) then
        return reply(ERR.NOT_ENOUGH_INGREDIENTS, itemLabel('cs_fries_bag'))
    end

    friesPouring[playerId] = { societyId = societyId, at = GetGameTimer() }

    reply(nil)
end)

m:OnNetCb('restaurant:doneFriesCooking', function(playerId, reply, societyId)
    local player, mapping, err = member(playerId, societyId)
    local pouring = friesPouring[playerId]

    friesPouring[playerId] = nil

    if not player then return reply(err) end

    if not pouring or pouring.societyId ~= societyId then
        return reply(ERR.GENERIC)
    end

    if GetGameTimer() - pouring.at < 2000 then
        return reply(ERR.WAIT)
    end

    local duration = tonumber(cfg().FriesCookingDuration) or 20000

    SetTimeout(duration, function()
        setFriesCount(mapping, mapping.cookedFries + FRIES_PER_BAG)
    end)

    reply(nil, duration)
end)

m:OnNetCb('restaurant:getFriesFromFryer', function(playerId, reply, societyId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    if mapping.cookedFries < 1 then
        return reply(ERR.NOT_ENOUGH_FRIES)
    end

    if carried[playerId] then
        return reply(ERR.ALREADY_CARRYING)
    end

    if distance(player:GetCoords(), mapping.values.fryerZone) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    setFriesCount(mapping, mapping.cookedFries - 1)
    setCarried(playerId, mapping, MT.COOKED_FRIES, {})

    reply(nil)
end)

local function pricesOf(societyId)
    local document = DB.Get(PRICES_COLLECTION, societyId)
    return document and document.prices or {}, document
end

local function priceOf(societyId, itemName)
    local prices = pricesOf(societyId)
    return tonumber(prices[itemName]) or s.GetDefaultItemPrice(itemName)
end

local function payRestaurant(societyId, amount, reason)
    local society = societyMod()

    if amount > 0 and society and society.AddTreasury then
        society.AddTreasury(societyId, amount, reason)
    end
end

local function chargeCustomer(player, amount, method)
    if amount <= 0 then
        return true
    end

    local payment = Modules.Get('payment-gateway-gta5')
    method = tonumber(method) or (payment and payment.Methods and payment.Methods.CASH) or 1

    if payment and payment.Methods and method == payment.Methods.SOCIETY_ACCOUNT then
        method = payment.Methods.CASH
    end

    if payment and payment.Charge then
        return payment.Charge(player, amount, method, { reason = 'restaurant', label = 'Restaurant' }) and true or false
    end

    return player:RemoveCurrency('cash', amount, 'restaurant') and true or false
end

local function placedBag(mapping, materialId)
    local placed = mapping.placed[tonumber(materialId) or -1]
    return placed and placed.type == MT.TAKE_AWAY_BAG and placed or nil
end

m:OnNetCb('restaurant:toggleTakeAwayBag', function(playerId, reply, societyId, materialId, open)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    local bag = placedBag(mapping, materialId)
    local bagId = bag and bag.extra.bagId

    if not bagId then
        return reply(ERR.GENERIC)
    end

    local inventoryId = bagInventoryId(bagId)

    if open == false then
        inventoryMod().CloseInventoryFor(playerId, inventoryId)
        return reply(nil, bagId)
    end

    if distance(player:GetCoords(), bag.coords) > ACTION_RANGE then
        return reply(ERR.TOO_FAR)
    end

    inventoryMod().OpenInventoryFor(playerId, inventoryId)

    reply(nil, bagId)
end)

local function bagMember(playerId, societyId, bagId)
    local player, mapping = member(playerId, societyId)
    bagId = tonumber(bagId)

    if not player or not bagId then
        return nil
    end

    for _, placed in pairs(mapping.placed) do
        if placed.type == MT.TAKE_AWAY_BAG and placed.extra.bagId == bagId then
            return player, bagInventoryId(bagId)
        end
    end

    return nil
end

m:OnNet('restaurant:getBagItem', function(playerId, societyId, name, amount, uniqueId, bagId, toSlot, fromSlot)
    local player, inventoryId = bagMember(playerId, societyId, bagId)
    if not player then return end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = inventoryMod().TransferToCharacter(player, inventoryId, name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('restaurant:putBagItem', function(playerId, societyId, name, amount, uniqueId, bagId, toSlot, fromSlot)
    local player, inventoryId = bagMember(playerId, societyId, bagId)
    if not player then return end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return
    end

    local ok, reason = inventoryMod().TransferFromCharacter(player, inventoryId, name, math.floor(amount), uniqueId, toSlot, fromSlot)

    if not ok and reason then
        player:Notify(reason)
    end
end)

m:OnNet('restaurant:dropBagItem', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:Notify('Prends l\'objet du sac d\'abord.')
    end
end)

m:OnNet('restaurant:putBagLoot', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:Notify('Ramasse l\'objet d\'abord, puis range-le.')
    end
end)

m:OnNetCb('restaurant:getBagContent', function(playerId, reply, mappingId, materialId)
    local mapping = mappingById(mappingId)
    local player = mapping and playerNear(playerId, mapping)
    local bag = mapping and placedBag(mapping, materialId)

    if not player or not bag or not bag.extra.bagId then
        return reply(ERR.GENERIC)
    end

    if distance(player:GetCoords(), bag.coords) > ACTION_RANGE + 2.0 then
        return reply(ERR.TOO_FAR)
    end

    local inventory = inventoryMod()
    local bagInv = inventory.GetInventory(bagInventoryId(bag.extra.bagId))
    local records = bagInv and bagInv.items or {}

    if #records == 0 then
        return reply(ERR.TRAY_EMPTY)
    end

    local S = inventory.Internal
    local inv = S and S.characterInventory(player)

    if not inv then
        return reply(ERR.GENERIC)
    end

    local total = 0

    for _, record in ipairs(records) do
        local price = priceOf(mapping.societyId, record.name)

        if not price then
            return reply(ERR.NO_PRICE)
        end

        total = total + price * (record.amount or 1)

        if not S.canHold(inv, record.name, record.amount or 1, record.extra, nil, nil) then
            return reply(ERR.NOT_ENOUGH_SPACE)
        end
    end

    if not chargeCustomer(player, total) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    for i = #records, 1, -1 do
        local record = records[i]
        inventory.TransferToCharacter(player, bagInv.id, record.name, record.amount, record.uniqueId)
    end

    payRestaurant(mapping.societyId, total, 'restaurant_sale')

    removePlaced(mapping, tonumber(materialId))
    destroyBag(bag.extra.bagId)

    reply(nil)
end)

local function shopInventoryId(societyId)
    return ('restaurant_shop:%s'):format(societyId)
end

local function ensureShop(societyId)
    local inventory = inventoryMod()
    local id = shopInventoryId(societyId)

    if not inventory.GetInventory(id) then
        inventory.RegisterInventory(id, {
            name = 'Distributeur',
            maxWeight = tonumber(cfg().OfflineShopMaxWeight) or 400.0,
            slots = 40,
        })
    end

    return id
end

local function isMember(player, societyId)
    return player:IsOwner() or m.GetMembership(player, societyId) ~= nil
end

m:OnNetCb('restaurant:toggleOfflineShop', function(playerId, reply, societyId, open)
    local mapping = mappingOfSociety(societyId)
    local player = mapping and playerNear(playerId, mapping)

    if not player then
        return reply(ERR.GENERIC)
    end

    local inventory = inventoryMod()
    local inventoryId = ensureShop(societyId)

    if open == false then
        inventory.CloseInventoryFor(playerId, inventoryId)
        return reply(nil)
    end

    if isMember(player, societyId) then
        inventory.OpenInventoryFor(playerId, inventoryId)
    else
        inventory.Internal.syncInit(playerId, inventory.GetInventory(inventoryId))
    end

    reply(nil, inventoryId, pricesOf(societyId))
end)

m:OnNetCb('restaurant:getOfflineShopItem', function(playerId, reply, societyId, name, amount, uniqueId, paymentMethod, toSlot, fromSlot)
    local mapping = mappingOfSociety(societyId)
    local player = mapping and playerNear(playerId, mapping)

    amount = tonumber(amount) or 0

    if not player or type(name) ~= 'string' or not (amount >= 1 and amount <= 100000) then
        return reply(ERR.GENERIC)
    end

    amount = math.floor(amount)

    local inventory = inventoryMod()
    local inventoryId = ensureShop(societyId)
    local record = inventory.FindRecord(inventoryId, name, uniqueId)

    if not record then
        return reply(ERR.GENERIC)
    end

    amount = math.min(amount, record.amount or 1)

    local price = priceOf(societyId, name)

    if not price then
        return reply(ERR.NO_PRICE)
    end

    local S = inventory.Internal
    local inv = S.characterInventory(player)

    if not inv or not S.canHold(inv, name, amount, record.extra, nil, nil) then
        return reply(ERR.NOT_ENOUGH_SPACE)
    end

    local total = math.floor(price * amount)

    if not chargeCustomer(player, total, paymentMethod) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    local ok = inventory.TransferToCharacter(player, inventoryId, name, amount, uniqueId, toSlot, fromSlot)

    if not ok then
        player:AddCurrency('cash', total, 'restaurant_refund')
        return reply(ERR.GENERIC)
    end

    payRestaurant(societyId, total, 'restaurant_vending')

    reply(nil)
end)

m:OnNetCb('restaurant:putOfflineShopItem', function(playerId, reply, societyId, name, amount, uniqueId, toSlot, fromSlot)
    local mapping = mappingOfSociety(societyId)
    local player = mapping and playerNear(playerId, mapping)

    if not player or not isMember(player, societyId) then
        return reply(ERR.NOT_ENOUGH_PERMS)
    end

    amount = tonumber(amount)

    if type(name) ~= 'string' or not amount or not (amount >= 1 and amount <= 100000) then
        return reply(ERR.GENERIC)
    end

    if not s.GetDefaultItemPrice(name) and not pricesOf(societyId)[name] then
        return reply(ERR.NOT_SALEABLE)
    end

    local ok = inventoryMod().TransferFromCharacter(player, ensureShop(societyId), name, math.floor(amount), uniqueId, toSlot, fromSlot)

    reply(not ok and ERR.NOT_ENOUGH_SPACE or nil)
end)

m:OnNetCb('restaurant:openOfflineShopPrices', function(playerId, reply, societyId)
    local mapping = mappingOfSociety(societyId)
    local player = mapping and playerNear(playerId, mapping)

    if not player or not isMember(player, societyId) then
        return reply(ERR.NOT_ENOUGH_PERMS)
    end

    local labels = {}

    for _, saleable in ipairs(cfg().SaleableItemsDefaultPrices or {}) do
        labels[saleable.item] = itemLabel(saleable.item)
    end

    for itemName in pairs(cfg().SaleableItemsDefaultPrices or {}) do
        if type(itemName) == 'string' then
            labels[itemName] = itemLabel(itemName)
        end
    end

    reply(nil, pricesOf(societyId), labels)
end)

m:OnNetCb('restaurant:setItemsPrices', function(playerId, reply, societyId, newPrices)
    local mapping = mappingOfSociety(societyId)
    local player = mapping and playerNear(playerId, mapping)

    if not player or not isMember(player, societyId) or type(newPrices) ~= 'table' then
        return reply(ERR.NOT_ENOUGH_PERMS)
    end

    local prices, document = pricesOf(societyId)
    local cooldown = tonumber(cfg().PricesUpdateCooldown) or 30000

    if document and document.updatedAt and (os.time() - document.updatedAt) * 1000 < cooldown then
        return reply(ERR.WAIT)
    end

    for itemName, price in pairs(newPrices) do
        price = math.floor(tonumber(price) or 0)

        if type(itemName) ~= 'string' or not s.GetDefaultItemPrice(itemName) then
            return reply(ERR.NOT_SALEABLE)
        end

        if not (price >= 1 and price <= 999999999) then
            return reply(ERR.GENERIC)
        end

        prices[itemName] = price
    end

    DB.Set(PRICES_COLLECTION, societyId, { prices = prices, updatedAt = os.time() })

    reply(nil)
end)

local posterEditedAt = {}

local function postersOfSociety(mapping)
    local count = 0

    for _, poster in pairs(mapping.netEvent.data.posters) do
        if poster.societyId == mapping.societyId then
            count = count + 1
        end
    end

    return count
end

m:OnNetCb('restaurant:placePoster', function(playerId, reply, societyId, coords, heading)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    coords = toVec3(coords)

    if not coords or distance(player:GetCoords(), coords) > ACTION_RANGE + 4.0 then
        return reply(ERR.TOO_FAR)
    end

    if postersOfSociety(mapping) >= (tonumber(cfg().PostersCountLimit) or 1) then
        return reply(ERR.TOO_MANY_POSTERS)
    end

    local id = DB.GenerateId()
    local poster = { societyId = mapping.societyId, coords = coords, heading = tonumber(heading) or 0.0 }

    mapping.netEvent.data.posters[id] = poster

    DB.Set(POSTERS_COLLECTION, id, {
        id = id,
        mappingId = mapping.id,
        societyId = mapping.societyId,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        heading = poster.heading,
    })

    send(mapping, 'restaurant:addPoster', mapping.societyId, id, coords, poster.heading)

    reply(nil)
end)

local function isImageUrl(url)
    if type(url) ~= 'string' or #url > 500 or not url:match('^https://[%w%-%.]+%.[%a]+/') then
        return false
    end

    return url:lower():match('%.png') or url:lower():match('%.jpe?g') or url:lower():match('%.webp') or url:lower():match('%.gif') or false
end

m:OnNetCb('restaurant:addPosterImage', function(playerId, reply, societyId, posterId, url)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    local poster = type(posterId) == 'string' and mapping.netEvent.data.posters[posterId]

    if not poster then
        return reply(ERR.GENERIC)
    end

    if not isImageUrl(url) then
        return reply(ERR.INVALID_LINK)
    end

    local cooldown = tonumber(cfg().PosterUpdateCooldown) or 30000
    local last = posterEditedAt[posterId]

    if last and GetGameTimer() - last < cooldown then
        return reply(ERR.WAIT)
    end

    posterEditedAt[posterId] = GetGameTimer()
    poster.imageUrl = url

    local document = DB.Get(POSTERS_COLLECTION, posterId)

    if document then
        document.imageUrl = url
        DB.Set(POSTERS_COLLECTION, posterId, document)
    end

    send(mapping, 'restaurant:updatePosterImageUrl', posterId, url)

    reply(nil)
end)

m:OnNetCb('restaurant:removePoster', function(playerId, reply, societyId, posterId)
    local player, mapping, err = member(playerId, societyId)
    if not player then return reply(err) end

    if type(posterId) ~= 'string' or not mapping.netEvent.data.posters[posterId] then
        return reply(ERR.GENERIC)
    end

    mapping.netEvent.data.posters[posterId] = nil
    DB.Delete(POSTERS_COLLECTION, posterId)

    send(mapping, 'restaurant:removePoster', posterId)

    reply(nil)
end)

local function forget(playerId)
    dropCarried(playerId)
    pendingPlacement[playerId] = nil
    friesPouring[playerId] = nil
end

AddEventHandler('playerDropped', function()
    local playerId = source
    local material = carried[playerId]

    if material and material.type == MT.TAKE_AWAY_BAG then
        destroyBag(material.extra.bagId)
    end

    carried[playerId] = nil
    pendingPlacement[playerId] = nil
    friesPouring[playerId] = nil
end)

SEED.On('player:characterUnloaded', function(player)
    if player and player.source then
        forget(player.source)
    end
end)

CreateThread(function()
    while not DB or not DB.IsReady() do
        Wait(1000)
    end

    Wait(5000)

    for _, item in ipairs(KITCHEN_ITEMS) do
        if not SEED.GetItem(item.name) then
            SEED.RegisterItem(item.name, item.label, {
                category = 'consumable',
                weight = item.weight,
                description = item.description,
            })
        end
    end

    refreshMappings()

    local count = 0

    for _ in pairs(mappings) do
        count = count + 1
    end

    IO.Debug(('restaurant: %d mapping(s) ready'):format(count))

    while true do
        Wait(5000)

        refreshMappings()

        for _, mapping in pairs(mappings) do
            local ok, err = pcall(updateFridgeStock, mapping)

            if not ok then
                IO.Warn(('restaurant: fridge stock of %s: %s'):format(mapping.id, tostring(err)))
            end
        end
    end
end)
