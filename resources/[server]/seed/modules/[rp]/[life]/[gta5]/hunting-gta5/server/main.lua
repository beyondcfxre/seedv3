--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('hunting-gta5')
local CFG = m:CFG()

local CUT_REACH <const> = 3.5
local CUT_MIN_MS <const> = 6000
local DEALER_REACH <const> = 8.0
local EMPTY_ZONE_CLEANUP_MS <const> = 120000

local zonePlayers = {}
local zoneAnimals = {}
local zoneState = {}
local cutting = {}
local meatByModel = {}

local function u32(hash)
    return (tonumber(hash) or 0) & 0xFFFFFFFF
end

local function normalize()
    table.wipe(meatByModel)

    if type(CFG.Animals) == 'table' and CFG.Animals[1] == nil and type(CFG.Items) == 'table' then
        local list = {}

        for itemName, item in pairs(CFG.Items) do
            local animal = CFG.Animals[item.model] or {}
            list[#list + 1] = { item = itemName, model = item.model, name = animal.name or item.label, price = item.price }
        end

        CFG.Animals = list
    end

    for _, animal in ipairs(CFG.Animals or {}) do
        local model = type(animal.model) == 'number' and animal.model or joaat(animal.model or '')
        meatByModel[u32(model)] = animal.item
    end
end

local function priceOf(itemName)
    for _, animal in ipairs(CFG.Animals or {}) do
        if animal.item == itemName then
            return animal.price or (CFG.Items and CFG.Items[itemName] and CFG.Items[itemName].price) or 0
        end
    end

    return nil
end

local function getZone(zoneId)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode(zoneId)

    if not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= 'hunting-zones') then
        return nil
    end

    return node
end

local function countAnimals(zoneId)
    local count = 0

    for entity in pairs(zoneAnimals[zoneId] or {}) do
        if DoesEntityExist(entity) then
            count = count + 1
        else
            zoneAnimals[zoneId][entity] = nil
        end
    end

    return count
end

local function spawnAnimal(zoneId, zone)
    local points = zone.spawnCoords or {}
    local models = zone.authorizedModels or {}
    local state = zoneState[zoneId]

    if #points == 0 or #models == 0 then
        return
    end

    local nowMs = GetGameTimer()
    local free = {}

    for i = 1, #points do
        if nowMs - (state.pointUsedAt[i] or -1e9) >= (CFG.SpawnDelayPerCoords or 60000) then
            free[#free + 1] = i
        end
    end

    if #free == 0 then
        return
    end

    local index = free[math.random(1, #free)]
    local point = points[index]
    local model = models[math.random(1, #models)]
    local hash = type(model) == 'number' and model or joaat(model)

    state.pointUsedAt[index] = nowMs

    local entity = CreatePed(28, hash, point.x + 0.0, point.y + 0.0, point.z + 0.0, math.random(0, 359) + 0.0, true, true)
    local timeout = nowMs + 3000

    while not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not DoesEntityExist(entity) then
        return
    end

    Entity(entity).state:set('huntingAnimal', true, true)
    Entity(entity).state:set('huntingZone', zoneId, true)

    zoneAnimals[zoneId] = zoneAnimals[zoneId] or {}
    zoneAnimals[zoneId][entity] = true

    if DEV then
        for playerId in pairs(zonePlayers[zoneId] or {}) do
            m:EmitClient('animalCreated', playerId, NetworkGetNetworkIdFromEntity(entity))
        end
    end
end

local function clearZone(zoneId)
    for entity in pairs(zoneAnimals[zoneId] or {}) do
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end

    zoneAnimals[zoneId] = nil
    zoneState[zoneId] = nil
end

local function tick()
    local nowMs = GetGameTimer()

    for zoneId, players in pairs(zonePlayers) do
        for playerId in pairs(players) do
            if not GetPlayerName(playerId) then
                players[playerId] = nil
            end
        end

        local zone = getZone(zoneId)
        local state = zoneState[zoneId]

        if not zone then
            zonePlayers[zoneId] = nil
            clearZone(zoneId)
        elseif next(players) then
            if not state then
                state = { nextSpawnAt = 0, pointUsedAt = {} }
                zoneState[zoneId] = state
            end

            state.emptySince = nil

            if nowMs >= state.nextSpawnAt and countAnimals(zoneId) < (tonumber(zone.spawnLimit) or 10) then
                state.nextSpawnAt = nowMs + (CFG.SpawnDelayPerZone or 30000)
                spawnAnimal(zoneId, zone)
            end
        elseif state then
            state.emptySince = state.emptySince or nowMs

            if nowMs - state.emptySince >= EMPTY_ZONE_CLEANUP_MS then
                zonePlayers[zoneId] = nil
                clearZone(zoneId)
            end
        end
    end
end

m:OnNet('enteredZone', function(playerId, zoneId)
    if type(zoneId) ~= 'string' or not getZone(zoneId) then
        return
    end

    zonePlayers[zoneId] = zonePlayers[zoneId] or {}
    zonePlayers[zoneId][playerId] = true
end)

m:OnNet('exitedZone', function(playerId, zoneId)
    if zonePlayers[zoneId] then
        zonePlayers[zoneId][playerId] = nil
    end
end)

local function animalOf(netId)
    local entity = tonumber(netId) and NetworkGetEntityFromNetworkId(tonumber(netId)) or 0

    if entity == 0 or not DoesEntityExist(entity) or not Entity(entity).state.huntingAnimal then
        return nil
    end

    return entity
end

m:OnNet('startedCutup', function(playerId, _, netId)
    local entity = animalOf(netId)

    if not entity or cutting[playerId] then
        return
    end

    local state = Entity(entity).state

    if state.isCutupActive or GetEntityHealth(entity) > 100 then
        return
    end

    if #(GetEntityCoords(entity) - GetEntityCoords(GetPlayerPed(playerId))) > CUT_REACH then
        return
    end

    state:set('isCutupActive', playerId, true)
    cutting[playerId] = { entity = entity, at = GetGameTimer() }
end)

m:OnNet('cutFinish', function(playerId, _, netId)
    local player = SEED.GetPlayer(playerId)
    local session = cutting[playerId]
    cutting[playerId] = nil

    local entity = animalOf(netId)

    if not player or not session or not entity or session.entity ~= entity then
        return
    end

    if GetGameTimer() - session.at < CUT_MIN_MS then
        Entity(entity).state:set('isCutupActive', false, true)
        return
    end

    local itemName = meatByModel[u32(GetEntityModel(entity))]

    if not itemName then
        Entity(entity).state:set('isCutupActive', false, true)
        return player:Notify('Vous ne pouvez pas dépecer cet animal.')
    end

    if not player:AddItem(itemName, 1) then
        Entity(entity).state:set('isCutupActive', false, true)
        return player:Notify(i18n('not_enough_space'))
    end

    local zoneId = Entity(entity).state.huntingZone

    if zoneId and zoneAnimals[zoneId] then
        zoneAnimals[zoneId][entity] = nil
    end

    DeleteEntity(entity)
end)

m:OnNetCb('sellMeat', function(playerId, reply, nodeId, itemName, amount)
    local player = SEED.GetPlayer(playerId)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode(nodeId)
    local price = priceOf(itemName)

    amount = math.floor(tonumber(amount) or 0)

    if not player or not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= 'hunting-resellers') or not price or amount <= 0 then
        return reply('Une erreur est survenue.')
    end

    local npc = node.npc

    if type(npc) == 'string' then
        npc = editor.GetNode(npc)
    end

    local c = type(npc) == 'table' and npc.coords

    if c and c.x and #(GetEntityCoords(GetPlayerPed(playerId)) - vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)) > DEALER_REACH then
        return reply('Vous êtes trop loin.')
    end

    amount = math.min(amount, player:GetItemCount(itemName) or 0)

    if amount <= 0 or not player:RemoveItem(itemName, amount) then
        return reply("Vous n'avez rien à vendre.")
    end

    local eco = Modules.Get('economy')
    local unit = eco and eco.SA and eco.SA(price, eco.AT.LEGAL_EARNINGS) or price

    player:AddCurrency('cash', math.floor(unit * amount), 'hunting_sell')
    reply(nil)
end)

m:OnStart(function()
    normalize()

    for itemName, item in pairs(CFG.Items or {}) do
        if not SEED.GetItem(itemName) and SEED.RegisterItem then
            SEED.RegisterItem(itemName, item.label, { category = 'food', icon = itemName, weight = item.weight or 0.5, description = item.description })
        end
    end

    m:Thread(function()
        while true do
            Wait(5000)

            local ok, err = pcall(tick)

            if not ok then
                IO.Warn(('[hunting] %s'):format(err))
            end
        end
    end)
end)

m:On('settingsChanged', normalize)

m:OnStop(function()
    for zoneId in pairs(zoneAnimals) do
        clearZone(zoneId)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local session = cutting[playerId]
    cutting[playerId] = nil

    if session and DoesEntityExist(session.entity) then
        Entity(session.entity).state:set('isCutupActive', false, true)
    end

    for _, players in pairs(zonePlayers) do
        players[playerId] = nil
    end
end)