local m = Modules.Get('drugs-gta5')

if not m then
    return
end

local CFG = m:CFG()

local function propertiesMod()
    return Modules.Get('properties-gta5')
end

local ERR <const> = {
    GENERIC = 0x1,
    PLANT_INSIDE = 0x2,
    NOT_ALLOWED_HERE = 0x3,
    WATER_READY = 0x6,
    ALREADY_WATERED = 0x7,
    NOT_READY = 0x8,
    PROPERTY_FULL = 0x9,
    INVENTORY_FULL = 0xA,
    NOT_NOW = 0xB,
    NO_PERMISSION = 0xE,
    NO_COCA_LEAF = 0xF,
    BAG_FULL = 0x10,
    NEED_SOLVENT = 0x11,
    NO_COCA_PASTE = 0x12,
    NO_INGREDIENT = 0x13,
    FRIDGE_FULL = 0x15,
    CANT_PLANT_SEED = 0x16,
}

local MAX_PLANTS_PER_PROPERTY <const> = 40
local MAX_FURNITURES_PER_PROPERTY <const> = 20
local INTERACT_DISTANCE <const> = 4.0

local COKE_ETHER <const> = 1
local COKE_ACID <const> = 2
local COKE_INGREDIENT_ITEMS <const> = { [COKE_ETHER] = 'ether', [COKE_ACID] = 'sulfuric_acid' }

local METH_INGREDIENT_ITEMS <const> = {
    [1] = 'methylamine',
    [2] = 'red_phosphorus',
    [3] = 'solvent',
}

local METH_TRAY_MODEL <const> = `bkr_prop_meth_tray_02a`
local METH_TRAY_GROUP <const> = `meth_tray`
local ATTACH_STATE_KEY <const> = 'netAttachedEntity:7'

local function nowMs()
    return os.time() * 1000
end

local function interval(value, defaultMin, defaultMax)
    if rawtype(value) ~= 'table' then
        return defaultMin, defaultMax
    end

    local min = tonumber(value.min or value[1]) or defaultMin
    local max = tonumber(value.max or value[2]) or defaultMax

    if min > max then
        min, max = max, min
    end

    return min, max
end

local function clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

local function toVec3(c)
    if not c then
        return nil
    end

    return vector3((c.x or c[1]) + 0.0, (c.y or c[2]) + 0.0, (c.z or c[3]) + 0.0)
end

local function plainCoords(c)
    return { x = c.x + 0.0, y = c.y + 0.0, z = c.z + 0.0 }
end

local function pedCoords(playerId)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 then
        return nil
    end

    return GetEntityCoords(ped)
end

local function getPlayer(playerId)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return nil
    end

    return player
end

local function copy(t)
    local out = {}

    for k, v in pairs(t or {}) do
        out[k] = rawtype(v) == 'table' and copy(v) or v
    end

    return out
end

local function stateOf(property)
    property.extra = property.extra or {}

    local drugs = property.extra.drugs
    if rawtype(drugs) ~= 'table' then
        drugs = {}
        property.extra.drugs = drugs
    end

    drugs.plants = drugs.plants or {}
    drugs.furnitures = drugs.furnitures or {}
    drugs.cokeSpots = drugs.cokeSpots or {}
    drugs.meth = drugs.meth or {}

    local meth = drugs.meth
    meth.largeTank = meth.largeTank or {}
    meth.fridge = meth.fridge or { temperature = 0, trays = {} }
    meth.fridge.trays = meth.fridge.trays or {}
    meth.fridge.temperature = meth.fridge.temperature or 0
    meth.tables = meth.tables or {}

    return drugs
end

local dirty = {}

local function markDirty(property)
    dirty[property.id] = true
end

local function flushDirty()
    local props = propertiesMod()
    if not props then
        return
    end

    for propertyId in pairs(dirty) do
        local property = props.GetProperty(propertyId)
        if property then
            props.SaveProperty(property)
        end
    end

    table.wipe(dirty)
end

local function save(property)
    dirty[property.id] = nil

    local props = propertiesMod()
    if props then
        props.SaveProperty(property)
    end
end

local function playersIn(property)
    local props = propertiesMod()
    return props and props.GetPlayersInside(property.id) or {}
end

local function emitInside(property, exceptId, eventName, ...)
    for _, playerId in ipairs(playersIn(property)) do
        if playerId ~= exceptId then
            m:EmitClient(eventName, playerId, ...)
        end
    end
end

local function workProperty(player, allowAny)
    local props = propertiesMod()
    local state = props and props.GetPlayerInside(player.source)
    if not state then
        return nil, ERR.PLANT_INSIDE
    end

    local property = props.GetProperty(state.propertyId)
    if not property then
        return nil, ERR.GENERIC
    end

    local PPP = props.PropertyPlayerPermission
    local permission = state.permission or 0

    if not allowAny and (permission == PPP.BURGLAR or permission == PPP.EMERGENCY_SERVICE) then
        return nil, ERR.NO_PERMISSION
    end

    return property, nil, state
end

local function interiorIdOf(property)
    return property.extra and property.extra.interiorId
end

local function isCartelProperty(property)
    local holder = property.holder
    return rawtype(holder) == 'table' and holder.faction == 'cartel' or false
end

local attachSeq = 0

local function attachTray(playerId)
    attachSeq = attachSeq + 1

    local packed = SEED.PackNetAttachedEntity({
        id = 0x5C000000 + attachSeq,
        type = 3,
        group = METH_TRAY_GROUP,
        model = METH_TRAY_MODEL,
        state = 0,
        attach = {
            boneTag = 28422,
            offset = vector3(0.0, -0.18, -0.12),
            rotation = vector3(0.0, 0.0, 0.0),
            detachWhenDead = true,
            rotOrder = 2,
        },
    })

    Player(playerId).state:set(ATTACH_STATE_KEY, packed, true)
end

local function detachTray(playerId)
    if GetPlayerName(playerId) then
        Player(playerId).state:set(ATTACH_STATE_KEY, nil, true)
    end
end

local lastPlantTick = GetGameTimer()

local function plantCfgOf(plantType)
    return (CFG.Plants or {})[plantType]
end

local function plantDecreases(plant, plantCfg, currentTime)
    local caring = plantCfg.caring or {}
    local water = caring.water or { duration = 720, decrease = { 1.0 } }
    local light = caring.light or { decrease = { 1.0, 0.0 } }

    local ratio = clamp((currentTime - (plant.lastWateredTime or 0)) / (water.duration or 720), 0, 1)
    local steps = #water.decrease
    local index = clamp(math.floor(ratio * steps), 1, steps)
    local waterDecrease = math.max(water.decrease[index] or 0, 0)

    local lightDecrease = (plant.illuminatedAmount or 0) > 0 and (light.decrease[1] or 1.0) or (light.decrease[2] or 0.0)

    return waterDecrease, lightDecrease
end

local function tickPlants(property, drugs, currentTime)
    local changed = false
    local bonus = isCartelProperty(property) and (CFG.PlantGrowthCartelBonus or 0) or 0

    for _, plant in ipairs(drugs.plants) do
        local plantCfg = plantCfgOf(plant.type)

        if plantCfg and plant.progress < plantCfg.duration then
            local waterDecrease, lightDecrease = plantDecreases(plant, plantCfg, currentTime)
            waterDecrease, lightDecrease = waterDecrease / 2, lightDecrease / 2

            if waterDecrease > 0 and lightDecrease > 0 then
                plant.progress = plant.progress + (m.CHECK_INTERVAL / 1000) * (waterDecrease + lightDecrease + bonus / 100)
                changed = true
            end
        end
    end

    return changed
end

local function plantClientData(plant)
    return {
        id = plant.id,
        type = plant.type,
        coords = toVec3(plant.coords),
        startTime = plant.startTime,
        progress = plant.progress,
        lastWateredTime = plant.lastWateredTime,
        illuminatedAmount = plant.illuminatedAmount or 0,
    }
end

local function furnitureClientData(furniture)
    return {
        id = furniture.id,
        itemName = furniture.itemName,
        coords = toVec3(furniture.coords),
        extra = furniture.extra or {},
    }
end

local function findPlant(drugs, plantId)
    for i, plant in ipairs(drugs.plants) do
        if plant.id == plantId then
            return plant, i
        end
    end

    return nil
end

local function plantModelOf(plantType, progress)
    local plantCfg = plantCfgOf(plantType)
    if not plantCfg then
        return nil
    end

    local models = plantCfg.model
    local step = plantCfg.duration / #models

    for i = #models, 1, -1 do
        if progress >= step * i then
            return models[i]
        end
    end

    return models[1]
end

local function lampsReaching(drugs, coords)
    local count = 0

    for _, furniture in ipairs(drugs.furnitures) do
        local cfg = (CFG.Furnitures or {})[furniture.itemName]

        if cfg and cfg.type == m.FurnitureType.LIGHT and #(toVec3(furniture.coords) - coords) <= (cfg.radius or 40.0) then
            count = count + 1
        end
    end

    return count
end

local function plantsInRadius(drugs, coords, radius)
    local list = {}

    for _, plant in ipairs(drugs.plants) do
        if #(toVec3(plant.coords) - coords) <= radius then
            list[plant.id] = true
        end
    end

    return list
end

local function countPlantsOfType(drugs, plantType)
    local count = 0

    for _, plant in ipairs(drugs.plants) do
        if plant.type == plantType then
            count = count + 1
        end
    end

    return count
end

local function removeOneItem(player, itemName, itemId)
    if itemId then
        local removed = player:RemoveItem(itemName, 1, function(item)
            return item.id == itemId or item.uniqueId == itemId
        end)

        if removed then
            return true
        end
    end

    if player:GetItemCount(itemName) < 1 then
        return false
    end

    return player:RemoveItem(itemName, 1)
end

local function itemExtra(player, itemName, itemId)
    for _, item in ipairs(player:GetItemsByName(itemName)) do
        if not itemId or item.id == itemId or item.uniqueId == itemId then
            return item.extra or {}
        end
    end

    return {}
end

local function placementCoords(playerId, forwardVector, groundZ)
    local coords = pedCoords(playerId)
    if not coords then
        return nil
    end

    local fx, fy = 0.0, 0.0
    if forwardVector then
        fx, fy = tonumber(forwardVector.x) or 0.0, tonumber(forwardVector.y) or 0.0
    end

    local length = math.sqrt(fx * fx + fy * fy)
    if length > 1.01 then
        fx, fy = fx / length, fy / length
    end

    local z = tonumber(groundZ) or coords.z - 1.0
    if math.abs(z - coords.z) > 3.0 then
        return nil
    end

    return vector3(coords.x + fx * 0.7, coords.y + fy * 0.7, z)
end

local function isNear(playerId, coords, distance)
    local pc = pedCoords(playerId)
    return pc ~= nil and coords ~= nil and #(pc - toVec3(coords)) <= (distance or INTERACT_DISTANCE)
end

m:OnNetCb('plantSeed', function(playerId, reply, itemName, itemId, forwardVector, groundZ)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = ERR.GENERIC })
    end

    local property, err = workProperty(player)
    if not property then
        return reply({ err = err })
    end

    local seedCfg = m.GetSeedPlant(itemName)
    local plantCfg = seedCfg and plantCfgOf(seedCfg.plant)
    if not plantCfg then
        return reply({ err = ERR.CANT_PLANT_SEED })
    end

    local drugs = stateOf(property)
    if #drugs.plants >= MAX_PLANTS_PER_PROPERTY then
        return reply({ err = ERR.PROPERTY_FULL })
    end

    if seedCfg.plant == 'coca' and CFG.CocaMaxPlantsPerLab and countPlantsOfType(drugs, 'coca') >= CFG.CocaMaxPlantsPerLab then
        return reply({ err = ERR.PROPERTY_FULL })
    end

    local coords = placementCoords(playerId, forwardVector, groundZ)
    if not coords then
        return reply({ err = ERR.CANT_PLANT_SEED })
    end

    for _, other in ipairs(drugs.plants) do
        if #(toVec3(other.coords) - coords) < 0.5 then
            return reply({ err = ERR.CANT_PLANT_SEED })
        end
    end

    local extra = itemExtra(player, itemName, itemId)
    if not removeOneItem(player, itemName, itemId) then
        return reply({ err = ERR.GENERIC })
    end

    local currentTime = SEED.GetSvTime()
    local plant = {
        id = tostring(DB.GenerateId()),
        type = seedCfg.plant,
        coords = plainCoords(coords),
        startTime = currentTime,
        progress = 0,
        lastWateredTime = currentTime,
        illuminatedAmount = lampsReaching(drugs, coords),
        quality = tonumber(extra.quality) or 0,
        plantedBy = player:GetCharacterId(),
    }

    drugs.plants[#drugs.plants + 1] = plant
    save(property)

    local data = plantClientData(plant)
    reply({ plant = data })

    SEED.SetTimeout(CFG.PlantAnimationDuration or 1000, function()
        emitInside(property, playerId, 'seedPlanted', data, plantModelOf(plant.type, 0))
    end)
end)

m:OnNetCb('tryToWaterPlant', function(playerId, reply, plantId)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err = workProperty(player)
    if not property then
        return reply(err)
    end

    local drugs = stateOf(property)
    local plant = findPlant(drugs, plantId)
    if not plant or not isNear(playerId, plant.coords) then
        return reply(ERR.GENERIC)
    end

    local plantCfg = plantCfgOf(plant.type)
    if plantCfg and plant.progress >= plantCfg.duration then
        return reply(ERR.WATER_READY)
    end

    local currentTime = SEED.GetSvTime()
    if currentTime - (plant.lastWateredTime or 0) < (CFG.WateringCooldown or 60) then
        return reply(ERR.ALREADY_WATERED)
    end

    plant.lastWateredTime = currentTime
    save(property)

    reply(nil)
    emitInside(property, playerId, 'wateringPlant', plant.id)
end)

local function removePlant(property, drugs, index)
    table.remove(drugs.plants, index)
    save(property)
end

m:OnNetCb('tryToHarvestPlant', function(playerId, reply, plantId)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err = workProperty(player)
    if not property then
        return reply(err)
    end

    local drugs = stateOf(property)
    local plant, index = findPlant(drugs, plantId)
    if not plant or not isNear(playerId, plant.coords) then
        return reply(ERR.GENERIC)
    end

    local plantCfg = plantCfgOf(plant.type)
    if not plantCfg then
        return reply(ERR.GENERIC)
    end

    if plant.progress < plantCfg.duration then
        return reply(ERR.NOT_READY)
    end

    local base = plantCfg.lootBaseAmount or 1
    local amount

    if rawtype(base) == 'table' then
        local min, max = interval(base, 1, 1)
        amount = math.random(math.floor(min), math.floor(max))
    else
        amount = math.floor(tonumber(base) or 1)
    end

    local scaler = tonumber(plantCfg.lootQualityAmountScaler) or 0
    if scaler > 0 then
        amount = amount + math.floor((plant.quality or 0) / scaler)
    end

    if not plantCfg.loot or not player:AddItem(plantCfg.loot, amount) then
        return reply(ERR.INVENTORY_FULL)
    end

    removePlant(property, drugs, index)

    reply(nil)
    emitInside(property, playerId, 'harvestingPlant', plant.id)
end)

m:OnNetCb('tryToDestroyPlant', function(playerId, reply, plantId)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err = workProperty(player, true)
    if not property then
        return reply(err)
    end

    local drugs = stateOf(property)
    local plant, index = findPlant(drugs, plantId)
    if not plant or not isNear(playerId, plant.coords) then
        return reply(ERR.GENERIC)
    end

    removePlant(property, drugs, index)

    reply(nil)
    emitInside(property, playerId, 'harvestingPlant', plant.id)
end)

local function findFurnitureAt(drugs, itemName, coords)
    local target = toVec3(coords)
    if not target then
        return nil
    end

    local best, bestIndex, bestDistance = nil, nil, 1.0

    for i, furniture in ipairs(drugs.furnitures) do
        if furniture.itemName == itemName then
            local distance = #(toVec3(furniture.coords) - target)

            if distance < bestDistance then
                best, bestIndex, bestDistance = furniture, i, distance
            end
        end
    end

    return best, bestIndex
end

local function setPlantsIlluminated(drugs, plantsAffected, delta)
    for _, plant in ipairs(drugs.plants) do
        if plantsAffected[plant.id] then
            plant.illuminatedAmount = math.max(0, (plant.illuminatedAmount or 0) + delta)
        end
    end
end

m:OnNetCb('placeFurniture', function(playerId, reply, itemName, itemId, forwardVector, groundZ)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = ERR.GENERIC })
    end

    local property, err = workProperty(player)
    if not property then
        return reply({ err = err })
    end

    local furnitureCfg = (CFG.Furnitures or {})[itemName]
    if not furnitureCfg then
        return reply({ err = ERR.GENERIC })
    end

    local drugs = stateOf(property)
    if #drugs.furnitures >= MAX_FURNITURES_PER_PROPERTY then
        return reply({ err = ERR.PROPERTY_FULL })
    end

    local coords = placementCoords(playerId, forwardVector, groundZ)
    if not coords then
        return reply({ err = ERR.NOT_ALLOWED_HERE })
    end

    local extra = copy(itemExtra(player, itemName, itemId))
    if not removeOneItem(player, itemName, itemId) then
        return reply({ err = ERR.GENERIC })
    end

    local furniture = {
        id = tostring(DB.GenerateId()),
        itemName = itemName,
        coords = plainCoords(coords),
        extra = { leafAmount = tonumber(extra.leafAmount) or nil },
    }

    local plantsAffected = {}
    if furnitureCfg.type == m.FurnitureType.LIGHT then
        plantsAffected = plantsInRadius(drugs, coords, furnitureCfg.radius or 40.0)
        setPlantsIlluminated(drugs, plantsAffected, 1)
    end

    drugs.furnitures[#drugs.furnitures + 1] = furniture
    save(property)

    local data = furnitureClientData(furniture)
    reply({ furniture = data, plantsAffected = plantsAffected })
    emitInside(property, playerId, 'drugFurniturePlaced', data, plantsAffected)
end)

m:OnNetCb('tryToTidyUpDrugFurniture', function(playerId, reply, itemName, coords)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = ERR.GENERIC })
    end

    local property, err = workProperty(player)
    if not property then
        return reply({ err = err })
    end

    local drugs = stateOf(property)
    local furniture, index = findFurnitureAt(drugs, itemName, coords)
    if not furniture or not isNear(playerId, furniture.coords) then
        return reply({ err = ERR.GENERIC })
    end

    local furnitureCfg = (CFG.Furnitures or {})[itemName] or {}
    local leafAmount = tonumber(furniture.extra and furniture.extra.leafAmount) or 0

    if not player:AddItem(itemName, 1) then
        return reply({ err = ERR.INVENTORY_FULL })
    end

    if leafAmount > 0 then
        player:AddItem('coca_leaf', leafAmount)
    end

    local plantsAffected = {}
    if furnitureCfg.type == m.FurnitureType.LIGHT then
        plantsAffected = plantsInRadius(drugs, toVec3(furniture.coords), furnitureCfg.radius or 40.0)
        setPlantsIlluminated(drugs, plantsAffected, -1)
    end

    table.remove(drugs.furnitures, index)
    save(property)

    reply({ plantsAffected = plantsAffected })
    emitInside(property, playerId, 'removeSeedFurniture', furniture.id, plantsAffected)
end)

local function packingBag(player, itemName, coords)
    local property, err = workProperty(player)
    if not property then
        return nil, err
    end

    local furnitureCfg = (CFG.Furnitures or {})[itemName]
    if not furnitureCfg or furnitureCfg.type ~= m.FurnitureType.COCA_PACKING_BAG then
        return nil, ERR.GENERIC
    end

    local drugs = stateOf(property)
    local furniture = findFurnitureAt(drugs, itemName, coords)
    if not furniture or not isNear(player.source, furniture.coords) then
        return nil, ERR.GENERIC
    end

    furniture.extra = furniture.extra or {}
    return furniture, nil, property
end

local function setLeafAmount(property, furniture, value)
    furniture.extra.leafAmount = value
    save(property)

    emitInside(property, nil, 'updateSeedFurnitureExtra', furniture.id, 'leafAmount', value)
end

m:OnNetCb('addBagCocaLeafs', function(playerId, reply, itemName, coords)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = ERR.GENERIC })
    end

    local furniture, err, property = packingBag(player, itemName, coords)
    if not furniture then
        return reply({ err = err })
    end

    local limit = CFG.CocaLeafLimitPerBag or 50
    local current = tonumber(furniture.extra.leafAmount) or 0
    if current >= limit then
        return reply({ err = ERR.BAG_FULL })
    end

    local owned = player:GetItemCount('coca_leaf')
    if owned < 1 then
        return reply({ err = ERR.NO_COCA_LEAF })
    end

    local added = math.min(owned, limit - current)
    if not player:RemoveItem('coca_leaf', added) then
        return reply({ err = ERR.GENERIC })
    end

    setLeafAmount(property, furniture, current + added)
    reply({ leafAmount = added })
end)

m:OnNetCb('transformBagCocaLeafs', function(playerId, reply, itemName, coords)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = ERR.GENERIC })
    end

    local furniture, err, property = packingBag(player, itemName, coords)
    if not furniture then
        return reply({ err = err })
    end

    local limit = CFG.CocaLeafLimitPerBag or 50
    if (tonumber(furniture.extra.leafAmount) or 0) < limit then
        return reply({ err = ERR.NOT_READY })
    end

    if player:GetItemCount('solvent') < 1 then
        return reply({ err = ERR.NEED_SOLVENT })
    end

    player:RemoveItem('solvent', 1)
    setLeafAmount(property, furniture, 0)
    reply({})

    SEED.SetTimeout(CFG.CocaLeafsTransformAnimDuration or 30000, function()
        if not player:AddItem('coca_paste', 1) then
            player:Notify(i18n('drugs_err_inventory_full'))
        end
    end)
end)

local lastCokeTick = GetGameTimer()

local function cokeLabOf(property)
    local spots = m.GetCokeLabSpots(interiorIdOf(property))
    return spots
end

local function cokeSpotArgs(player, spotIndex)
    local property, err = workProperty(player)
    if not property then
        return nil, err
    end

    local cfgSpots = cokeLabOf(property)
    spotIndex = math.floor(tonumber(spotIndex) or 0)

    local cfgSpot = cfgSpots and cfgSpots[spotIndex]
    if not cfgSpot then
        return nil, ERR.NOT_ALLOWED_HERE
    end

    if not isNear(player.source, cfgSpot.coords, 3.0) then
        return nil, ERR.NOT_ALLOWED_HERE
    end

    return property, nil, spotIndex
end

m:OnNetCb('coke:transformPaste', function(playerId, reply, spotIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, index = cokeSpotArgs(player, spotIndex)
    if not property then
        return reply(err)
    end

    local drugs = stateOf(property)
    local key = tostring(index)
    if drugs.cokeSpots[key] then
        return reply(ERR.NOT_NOW)
    end

    if player:GetItemCount('coca_paste') < 1 then
        return reply(ERR.NO_COCA_PASTE)
    end

    player:RemoveItem('coca_paste', 1)

    drugs.cokeSpots[key] = { progress = 0, etherAmount = 0, acidAmount = 0 }
    save(property)

    reply(nil)
    emitInside(property, nil, 'coke:initSpot', index)
end)

m:OnNetCb('coke:addIngredient', function(playerId, reply, spotIndex, ingredientId)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, index = cokeSpotArgs(player, spotIndex)
    if not property then
        return reply(err)
    end

    ingredientId = tonumber(ingredientId)
    local itemName = COKE_INGREDIENT_ITEMS[ingredientId]
    if not itemName then
        return reply(ERR.GENERIC)
    end

    local spot = stateOf(property).cokeSpots[tostring(index)]
    if not spot or spot.progress >= 100 then
        return reply(ERR.NOT_NOW)
    end

    local field = ingredientId == COKE_ETHER and 'etherAmount' or 'acidAmount'
    if spot[field] >= 100 then
        return reply(ERR.NOT_NOW)
    end

    if player:GetItemCount(itemName) < 1 then
        return reply(ERR.NO_INGREDIENT)
    end

    player:RemoveItem(itemName, 1)

    local perBottle = ingredientId == COKE_ETHER and (CFG.EtherPerBottle or 60) or (CFG.AcidPerBottle or 40)
    spot[field] = clamp(spot[field] + perBottle, 0, 100)
    save(property)

    reply(nil)
    emitInside(property, nil, 'coke:refreshIngredient', index, ingredientId, spot[field])
end)

m:OnNetCb('coke:getPouches', function(playerId, reply, spotIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, index = cokeSpotArgs(player, spotIndex)
    if not property then
        return reply(err)
    end

    local drugs = stateOf(property)
    local key = tostring(index)
    local spot = drugs.cokeSpots[key]
    if not spot or spot.progress < 100 then
        return reply(ERR.NOT_READY)
    end

    local drug = m.GetDrug('coke')
    local amount = CFG.PouchesRewardPerSpot or 5
    if not drug or not player:AddItem(drug.item, amount) then
        return reply(ERR.INVENTORY_FULL)
    end

    drugs.cokeSpots[key] = nil
    save(property)

    reply(nil)
    emitInside(property, nil, 'coke:removeSpot', index)
end)

local pouring = {}
local carrying = {}
local smashing = {}
local lastLabTick = GetGameTimer()

local function methLabOf(property)
    return m.GetMethLabSpots(interiorIdOf(property))
end

local function methArgs(player)
    local property, err = workProperty(player)
    if not property then
        return nil, err
    end

    local cfgSpots = methLabOf(property)
    if not cfgSpots then
        return nil, ERR.NOT_ALLOWED_HERE
    end

    return property, nil, cfgSpots, stateOf(property).meth
end

local function simmeringDuration(meth)
    if not meth.isSimmeringActive or not meth.simmeringStartedAt then
        return 0
    end

    return math.max(0, nowMs() - meth.simmeringStartedAt)
end

local function wipeTank(property, meth)
    table.wipe(meth.largeTank)
    meth.isSimmeringActive = false
    meth.simmeringStartedAt = nil
    meth.needsPressureRelease = nil
    meth.pressureAlertAt = nil
    meth.lastPressureReleaseAt = nil

    emitInside(property, nil, 'meth:wipeLargeTank')
end

local RECIPE_COLLECTION <const> = 'drugs_meth'
local RECIPE_ID <const> = 'perfectRecipe'
local perfectRecipe = nil

local function randomBetween(min, max, decimals)
    local factor = 10 ^ (decimals or 0)
    return math.floor((min + math.random() * (max - min)) * factor + 0.5) / factor
end

local function getPerfectRecipe()
    local nowSec = os.time()

    if perfectRecipe and nowSec < (perfectRecipe.expiresAt or 0) then
        return perfectRecipe
    end

    if DB and DB.IsReady and DB.IsReady() then
        local stored = DB.Get(RECIPE_COLLECTION, RECIPE_ID)
        if stored and nowSec < (stored.expiresAt or 0) then
            perfectRecipe = stored
            return perfectRecipe
        end
    end

    local ingredients = {}
    for _, ingredientId in pairs(m.MethIngredients) do
        local min, max = interval(m.GetMethPerfectIngredientInterval and m.GetMethPerfectIngredientInterval(ingredientId), 1, m.GetMethIngredientCapacity(ingredientId))
        ingredients[tostring(ingredientId)] = randomBetween(min, max, 2)
    end

    local simMin, simMax = interval(CFG.MethPerfectSimmeringTimeInterval, 240000, 480000)
    local fridgeMin, fridgeMax = interval(CFG.MethPerfectFridgeTimeInterval, 1800000, 3000000)
    local tempMin, tempMax = interval(CFG.MethFridgeTempLimitInterval, -10, 10)

    perfectRecipe = {
        id = RECIPE_ID,
        ingredients = ingredients,
        simmeringTime = math.floor(randomBetween(simMin, simMax) / 1000) * 1000,
        fridgeTime = math.floor(randomBetween(fridgeMin, fridgeMax) / 1000) * 1000,
        fridgeTemp = math.random(math.floor(tempMin), math.floor(tempMax)),
        createdAt = nowSec,
        expiresAt = nowSec + (CFG.MethNewRecipeInterval or 14 * 24 * 3600),
    }

    if DB and DB.IsReady and DB.IsReady() then
        DB.Set(RECIPE_COLLECTION, RECIPE_ID, perfectRecipe)
    end

    return perfectRecipe
end

local function closeness(value, perfect, tolerance, range)
    local diff = math.abs((value or 0) - perfect)
    if diff <= tolerance then
        return 1.0
    end

    return clamp(1.0 - (diff - tolerance) / math.max(range, 0.0001), 0, 1)
end

local function recipeScore(recipe)
    local perfect = getPerfectRecipe()
    local weights = CFG.MethRecipeScoreWeights or {}
    local tolerances = CFG.MethRecipeScoreTolerances or {}

    local ingredientsScore, count = 0, 0
    for _, ingredientId in pairs(m.MethIngredients) do
        local key = tostring(ingredientId)
        local capacity = math.max(m.GetMethIngredientCapacity(ingredientId), 1)

        ingredientsScore = ingredientsScore + closeness((recipe.ingredients or {})[key], perfect.ingredients[key] or 0, tolerances.ingredients or 2.0, capacity / 2)
        count = count + 1
    end
    ingredientsScore = count > 0 and ingredientsScore / count or 0

    local simMin, simMax = interval(CFG.MethPerfectSimmeringTimeInterval, 240000, 480000)
    local fridgeMin, fridgeMax = interval(CFG.MethPerfectFridgeTimeInterval, 1800000, 3000000)

    local simmeringScore = closeness(recipe.simmeringTime, perfect.simmeringTime, tolerances.simmeringTime or 5000, math.max(simMax - simMin, 60000))
    local fridgeTimeScore = closeness(recipe.fridgeTime, perfect.fridgeTime, tolerances.fridgeTime or 10000, math.max(fridgeMax - fridgeMin, 60000))
    local fridgeTempScore = closeness(recipe.fridgeTemp, perfect.fridgeTemp, tolerances.fridgeTemp or 0.5, 10)

    local wIng = weights.ingredients or 60
    local wSim = weights.simmeringTime or 20
    local wTime = weights.fridgeTime or 10
    local wTemp = weights.fridgeTemp or 10
    local total = wIng + wSim + wTime + wTemp

    local score = (ingredientsScore * wIng + simmeringScore * wSim + fridgeTimeScore * wTime + fridgeTempScore * wTemp) / total * 100
    return math.floor(score + 0.5)
end

m:OnNetCb('meth:getPerfectRecipe', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player or not (player:HasPermission('access_admin_menu') or player:IsOwner()) then
        return reply(0x7)
    end

    reply(nil, getPerfectRecipe())
end)

m:OnNetCb('meth:startIngredientPouring', function(playerId, reply, ingredientId)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, cfgSpots, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    ingredientId = tonumber(ingredientId)
    local itemName = METH_INGREDIENT_ITEMS[ingredientId]
    if not itemName then
        return reply(ERR.GENERIC)
    end

    if meth.isSimmeringActive or carrying[playerId] then
        return reply(ERR.NOT_NOW)
    end

    if not isNear(playerId, cfgSpots['large_tank'].coords, 4.0) then
        return reply(ERR.NOT_ALLOWED_HERE)
    end

    local capacity = m.GetMethIngredientCapacity(ingredientId)
    if (meth.largeTank[tostring(ingredientId)] or 0) >= capacity then
        return reply(ERR.NOT_NOW)
    end

    if player:GetItemCount(itemName) < 1 then
        return reply(ERR.NO_INGREDIENT)
    end

    player:RemoveItem(itemName, 1)
    pouring[playerId] = { propertyId = property.id, ingredientId = ingredientId, startedAt = GetGameTimer() }

    reply(nil)
end)

m:OnNetCb('meth:stopIngredientPouring', function(playerId, reply, pouredLitters)
    local state = pouring[playerId]
    pouring[playerId] = nil

    local player = getPlayer(playerId)
    if not player or not state then
        return reply(ERR.GENERIC)
    end

    local property, err, _, meth = methArgs(player)
    if not property or property.id ~= state.propertyId then
        return reply(err or ERR.GENERIC)
    end

    if meth.isSimmeringActive then
        return reply(ERR.NOT_NOW)
    end

    local capacity = m.GetMethIngredientCapacity(state.ingredientId)
    local maxByTime = (GetGameTimer() - state.startedAt) / 50 * 0.01 + 0.5
    local litters = clamp(tonumber(pouredLitters) or 0, 0, math.min(capacity, maxByTime))

    local key = tostring(state.ingredientId)
    local total = clamp((meth.largeTank[key] or 0) + litters, 0, capacity)
    total = math.floor(total * 100 + 0.5) / 100

    meth.largeTank[key] = total
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:refreshLargeTankIngredient', state.ingredientId, total)
end)

m:OnNetCb('meth:startSimmering', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, _, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    if meth.isSimmeringActive then
        return reply(ERR.NOT_NOW)
    end

    local hasIngredient = false
    for _, litters in pairs(meth.largeTank) do
        if litters > 0 then
            hasIngredient = true
        end
    end

    if not hasIngredient then
        return reply(ERR.NO_INGREDIENT)
    end

    meth.isSimmeringActive = true
    meth.simmeringStartedAt = nowMs()
    meth.lastPressureReleaseAt = meth.simmeringStartedAt
    meth.needsPressureRelease = nil
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:startMethSimmering')
end)

m:OnNetCb('meth:releaseTankPressure', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, _, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    if not meth.isSimmeringActive or not meth.needsPressureRelease then
        return reply(ERR.NOT_NOW)
    end

    meth.needsPressureRelease = nil
    meth.pressureAlertAt = nil
    meth.lastPressureReleaseAt = nowMs()
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:tankPressureReleased')
end)

m:OnNetCb('meth:pickupMixture', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, cfgSpots, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    if carrying[playerId] then
        return reply(ERR.NOT_NOW)
    end

    local duration = simmeringDuration(meth)
    if not meth.isSimmeringActive or duration < (CFG.MethMinTimeToPickupMixture or 240000) then
        return reply(ERR.NOT_READY)
    end

    if not isNear(playerId, cfgSpots['large_tank'].coords, 4.0) then
        return reply(ERR.NOT_ALLOWED_HERE)
    end

    carrying[playerId] = {
        propertyId = property.id,
        recipe = {
            ingredients = copy(meth.largeTank),
            simmeringTime = duration,
        },
    }

    wipeTank(property, meth)
    save(property)

    attachTray(playerId)
    reply(nil)
end)

local function carriedTray(player, property)
    local tray = carrying[player.source]
    if not tray or tray.propertyId ~= property.id then
        return nil
    end

    return tray
end

local function dropCarried(playerId)
    carrying[playerId] = nil
    detachTray(playerId)
end

m:OnNetCb('meth:addTrayToFridge', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, cfgSpots, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    local tray = carriedTray(player, property)
    if not tray then
        return reply(ERR.NOT_NOW)
    end

    local slots = cfgSpots['fridge'].traySlots or {}
    local limit = math.min(CFG.MethFridgeTraysLimit or 26, #slots)
    local freeIndex = nil

    for i = 1, limit do
        if not meth.fridge.trays[tostring(i)] then
            freeIndex = i
            break
        end
    end

    if not freeIndex then
        return reply(ERR.FRIDGE_FULL)
    end

    local trayId = tostring(freeIndex)
    meth.fridge.trays[trayId] = { timeInFridge = {}, recipe = tray.recipe }
    dropCarried(playerId)
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:cacheNewFridgeTray', trayId, { timeInFridge = {} })
end)

m:OnNetCb('meth:setFridgeTemperature', function(playerId, reply, temperature)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, _, meth = methArgs(player)
    if not property then
        return reply(err)
    end

    local min, max = interval(CFG.MethFridgeTempLimitInterval, -10, 10)
    temperature = math.floor(tonumber(temperature) or 0)

    if temperature < min or temperature > max then
        return reply(ERR.NOT_ALLOWED_HERE)
    end

    meth.fridge.temperature = temperature
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:updateFridgeTemperature', temperature)
end)

m:OnNet('meth:pickupTrayFromFridge', function(playerId, trayId)
    local player = getPlayer(playerId)
    if not player then
        return
    end

    local property, _, _, meth = methArgs(player)
    if not property or carrying[playerId] then
        return
    end

    trayId = tostring(trayId)
    local tray = meth.fridge.trays[trayId]
    if not tray then
        return
    end

    local totalTime = m.GetTotalTimeInFridge(tray.timeInFridge or {})
    if totalTime <= (CFG.MethMinTimeToPickupTray or 1800000) then
        return
    end

    local recipe = copy(tray.recipe or {})
    recipe.fridgeTime = totalTime
    recipe.fridgeTemp = m.GetAverageTemp(tray.timeInFridge or {})

    meth.fridge.trays[trayId] = nil
    carrying[playerId] = { propertyId = property.id, recipe = recipe }
    save(property)

    attachTray(playerId)
    emitInside(property, nil, 'meth:removeFridgeTray', trayId)
end)

local function tableArgs(player, tableIndex)
    local property, err, cfgSpots, meth = methArgs(player)
    if not property then
        return nil, err
    end

    tableIndex = math.floor(tonumber(tableIndex) or 0)
    local tableCfg = (cfgSpots['tables'] or {})[tableIndex]
    if not tableCfg then
        return nil, ERR.GENERIC
    end

    if not isNear(player.source, tableCfg.coords, 3.0) then
        return nil, ERR.NOT_ALLOWED_HERE
    end

    local key = tostring(tableIndex)
    return property, nil, meth, tableIndex, key
end

m:OnNetCb('meth:putTrayOnTable', function(playerId, reply, tableIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, meth, index, key = tableArgs(player, tableIndex)
    if not property then
        return reply(err)
    end

    local tray = carriedTray(player, property)
    if not tray then
        return reply(ERR.NOT_NOW)
    end

    local current = meth.tables[key]
    if current and (current.tray or current.bag) then
        return reply(ERR.NOT_NOW)
    end

    meth.tables[key] = { tray = { smashed = false, recipe = tray.recipe } }
    dropCarried(playerId)
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:addTableTray', index)
end)

m:OnNetCb('meth:startSmashingMinigame', function(playerId, reply, tableIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, meth, index, key = tableArgs(player, tableIndex)
    if not property then
        return reply(err)
    end

    local current = meth.tables[key]
    if not current or not current.tray or current.tray.smashed then
        return reply(ERR.NOT_NOW)
    end

    for otherId, state in pairs(smashing) do
        if otherId ~= playerId and state.propertyId == property.id and state.tableIndex == index then
            return reply(ERR.NOT_NOW)
        end
    end

    smashing[playerId] = { propertyId = property.id, tableIndex = index, startedAt = GetGameTimer() }
    reply(nil)
end)

m:OnNet('meth:stopSmashingMinigame', function(playerId, brokeTray)
    local state = smashing[playerId]
    smashing[playerId] = nil

    if not state or not brokeTray then
        return
    end

    if GetGameTimer() - state.startedAt < (CFG.MethMinAllowedTimeToSmash or 4000) then
        return
    end

    local props = propertiesMod()
    local property = props and props.GetProperty(state.propertyId)
    if not property then
        return
    end

    local meth = stateOf(property).meth
    local current = meth.tables[tostring(state.tableIndex)]
    if not current or not current.tray or current.tray.smashed then
        return
    end

    current.tray.smashed = true
    save(property)

    emitInside(property, nil, 'meth:markTrayAsSmashed', state.tableIndex)
end)

m:OnNetCb('meth:pourTrayIntoBag', function(playerId, reply, tableIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, meth, index, key = tableArgs(player, tableIndex)
    if not property then
        return reply(err)
    end

    local current = meth.tables[key]
    if not current or not current.tray or not current.tray.smashed or current.bag then
        return reply(ERR.NOT_NOW)
    end

    current.bag = { recipe = current.tray.recipe }
    current.tray = nil
    save(property)

    reply(nil)
    emitInside(property, nil, 'meth:removeTableTray', index)
end)

m:OnNetCb('meth:getPouchesFromBag', function(playerId, reply, tableIndex)
    local player = getPlayer(playerId)
    if not player then
        return reply(ERR.GENERIC)
    end

    local property, err, meth, index, key = tableArgs(player, tableIndex)
    if not property then
        return reply(err)
    end

    local current = meth.tables[key]
    if not current or not current.bag then
        return reply(ERR.NOT_NOW)
    end

    local score = recipeScore(current.bag.recipe or {})
    local minPouches = CFG.MethMinPouchesReward or 1
    local maxPouches = CFG.MethMaxPouchesReward or 16
    local pouches = math.floor(minPouches + (maxPouches - minPouches) * score / 100 + 0.5)

    local drug = m.GetDrug('meth')
    if not drug or not player:AddItem(drug.item, pouches) then
        return reply(ERR.INVENTORY_FULL)
    end

    current.bag = nil
    if not current.tray then
        meth.tables[key] = nil
    end
    save(property)

    reply(nil, score, pouches)
    emitInside(property, nil, 'meth:resetTableBag', index)
end)

local function forEachDrugProperty(fn)
    local props = propertiesMod()
    if not props then
        return
    end

    for _, property in pairs(props.GetAllProperties()) do
        local drugs = property.extra and property.extra.drugs
        if rawtype(drugs) == 'table' then
            fn(property, stateOf(property))
        end
    end
end

CreateThread(function()
    while true do
        Wait(m.CHECK_INTERVAL)
        lastPlantTick = GetGameTimer()

        local currentTime = SEED.GetSvTime()
        forEachDrugProperty(function(property, drugs)
            if #drugs.plants > 0 and tickPlants(property, drugs, currentTime) then
                markDirty(property)
            end
        end)

        flushDirty()
    end
end)

CreateThread(function()
    while true do
        Wait(m.COKE_CHECK_INTERVAL)
        lastCokeTick = GetGameTimer()

        forEachDrugProperty(function(property, drugs)
            for _, spot in pairs(drugs.cokeSpots) do
                if m.TickCokeSpot(spot) then
                    markDirty(property)
                end
            end
        end)

        flushDirty()
    end
end)

CreateThread(function()
    local maxSimmering = (CFG.MethMaxSimmeringTimeBeforeExplosion or 720) * 1000
    local releaseWindow = (CFG.MethTimeToReleasePressure or 20) * 1000
    local saveEvery, ticks = 12, 0

    while true do
        Wait(m.LabsChecksInterval)
        lastLabTick = GetGameTimer()
        ticks = ticks + 1

        local now = nowMs()

        forEachDrugProperty(function(property, drugs)
            local meth = drugs.meth

            local temperatureKey = tostring(meth.fridge.temperature or 0)
            for _, tray in pairs(meth.fridge.trays) do
                tray.timeInFridge = tray.timeInFridge or {}
                tray.timeInFridge[temperatureKey] = (tray.timeInFridge[temperatureKey] or 0) + m.LabsChecksInterval

                if ticks % saveEvery == 0 then
                    markDirty(property)
                end
            end

            if meth.isSimmeringActive then
                local sinceRelease = now - (meth.lastPressureReleaseAt or meth.simmeringStartedAt or now)

                if not meth.needsPressureRelease and sinceRelease >= maxSimmering - releaseWindow then
                    meth.needsPressureRelease = true
                    meth.pressureAlertAt = now
                    markDirty(property)
                    emitInside(property, nil, 'meth:tankExplosionAlert')
                elseif meth.needsPressureRelease and now - (meth.pressureAlertAt or now) >= releaseWindow then
                    wipeTank(property, meth)
                    markDirty(property)

                    for _, playerId in ipairs(playersIn(property)) do
                        m:EmitClient('meth:triggerTankExplosion', playerId)
                    end
                end
            end
        end)

        flushDirty()
    end
end)

local function timeLeft(lastTick, interval)
    return math.max(0, interval - (GetGameTimer() - lastTick))
end

local function provideClientData(property, data)
    local drugs = property.extra and property.extra.drugs
    if rawtype(drugs) ~= 'table' then
        data.seedPlants.isCartel = isCartelProperty(property)
        data.seedPlants.nextCheckTimeleft = timeLeft(lastPlantTick, m.CHECK_INTERVAL)
        data.nextCheckTimeLeft = timeLeft(lastCokeTick, m.COKE_CHECK_INTERVAL)
        data.nextFridgeCheckTimeLeft = timeLeft(lastLabTick, m.LabsChecksInterval)
        return
    end

    drugs = stateOf(property)

    local plants, furnitures = {}, {}
    for i, plant in ipairs(drugs.plants) do
        plants[i] = plantClientData(plant)
    end
    for i, furniture in ipairs(drugs.furnitures) do
        furnitures[i] = furnitureClientData(furniture)
    end

    data.seedPlants = {
        plants = plants,
        furnitures = furnitures,
        isCartel = isCartelProperty(property),
        nextCheckTimeleft = timeLeft(lastPlantTick, m.CHECK_INTERVAL),
    }

    data.cokeSpots = copy(drugs.cokeSpots)
    data.nextCheckTimeLeft = timeLeft(lastCokeTick, m.COKE_CHECK_INTERVAL)

    local meth = drugs.meth
    local trays = {}
    for trayId, tray in pairs(meth.fridge.trays) do
        trays[trayId] = { timeInFridge = copy(tray.timeInFridge) }
    end

    local tables = {}
    for key, entry in pairs(meth.tables) do
        tables[key] = {
            tray = entry.tray and { smashed = entry.tray.smashed == true } or nil,
            bag = entry.bag and {} or nil,
        }
    end

    data.largeTank = copy(meth.largeTank)
    data.isSimmeringActive = meth.isSimmeringActive == true
    data.simmeringDuration = simmeringDuration(meth)
    data.needsPressureRelease = meth.needsPressureRelease
    data.fridge = { temperature = meth.fridge.temperature or 0, trays = trays }
    data.tables = tables
    data.nextFridgeCheckTimeLeft = timeLeft(lastLabTick, m.LabsChecksInterval)
end

local function registerProvider()
    local props = propertiesMod()
    if props and props.AddClientDataProvider then
        props.AddClientDataProvider('drugs-gta5', provideClientData)
        return true
    end

    return false
end

if not registerProvider() then
    m:OnStart(registerProvider)
end

function m.RemoveAllPlants(propertyId)
    local props = propertiesMod()
    local property = props and props.GetProperty(propertyId)
    if not property then
        return 0
    end

    local drugs = stateOf(property)
    local count = #drugs.plants
    drugs.plants = {}
    save(property)

    for _, playerId in ipairs(playersIn(property)) do
        m:EmitClient('removeAllDrugPlants', playerId)
    end

    return count
end

local function forgetPlayer(playerId)
    pouring[playerId] = nil
    smashing[playerId] = nil

    if carrying[playerId] then
        dropCarried(playerId)
    end
end

SEED.On('player:dropped', function(player)
    forgetPlayer(player.source)
end)

CreateThread(function()
    while true do
        Wait(3000)

        local props = propertiesMod()
        if props then
            for playerId, tray in pairs(carrying) do
                local state = props.GetPlayerInside(playerId)
                if not state or state.propertyId ~= tray.propertyId then
                    forgetPlayer(playerId)
                end
            end
        end
    end
end)

m.Errors = m.Errors or ERR
