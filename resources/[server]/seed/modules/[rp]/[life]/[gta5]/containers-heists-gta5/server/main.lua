local m = Modules.Get('containers-heists-gta5')

if not m then
    return
end

local CFG = m:CFG()

local NODE_TYPE <const> = 'container-heists'
local GRINDER_ITEM <const> = 'grinder'
local START_DISTANCE <const> = 6.0
local LOOT_DISTANCE <const> = 8.0
local POLICE_ALERT_DURATION <const> = 10 * 60 * 1000

local containers = {}
local states = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function inventoryMod()
    return Modules.Get('inventory')
end

local function rewardInventoryId(containerId)
    return ('containers_heist_reward_%s'):format(containerId)
end

local function stateOf(containerId)
    local state = states[containerId]

    if not state then
        state = { state = 'available' }
        states[containerId] = state
    end

    return state
end

local function near(playerId, coords, distance)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or not coords then
        return false
    end

    return #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) <= distance
end

local function broadcast(containerId)
    local state = stateOf(containerId)
    m:EmitClient('changeState', -1, containerId, state.state, state.propFull, state.propEmpty, state.rewardRetrieved == true)
end

local function deleteEntity(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function deleteSceneEntities(state)
    for key, entity in pairs(state.entities or {}) do
        deleteEntity(entity)
        state.entities[key] = nil
    end

    state.entities = nil
end

local function spawnObject(model, coords, heading)
    local hash = rawtype(model) == 'number' and model or joaat(model)
    local entity = CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, true, true, false)
    local timeout = GetGameTimer() + 3000

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    SetEntityHeading(entity, (heading or 0.0) + 0.0)
    FreezeEntityPosition(entity, true)

    return entity
end

local function pickReward()
    local rewards = CFG.Rewards or {}
    local total = 0

    for _, reward in ipairs(rewards) do
        total = total + (tonumber(reward.chance) or 0)
    end

    local roll = math.random() * total
    for _, reward in ipairs(rewards) do
        roll = roll - (tonumber(reward.chance) or 0)

        if roll <= 0 then
            return reward
        end
    end

    return rewards[1]
end

local function setAvailable(containerId)
    local state = stateOf(containerId)

    deleteSceneEntities(state)

    local inventory = inventoryMod()
    if inventory and inventory.UnregisterInventory then
        pcall(inventory.UnregisterInventory, rewardInventoryId(containerId))
    end

    states[containerId] = { state = 'available' }
    broadcast(containerId)
end

local function fail(containerId, state)
    deleteSceneEntities(state)

    if state.policeAlerted then
        m:EmitClient('removePoliceAlert', -1, containerId)
    end

    states[containerId] = { state = 'available' }
    broadcast(containerId)
end

m:OnNet('startRob', function(playerId, containerId)
    local player = SEED.GetPlayer(playerId)
    local container = containers[containerId]
    local state = container and stateOf(containerId)

    if not player or not player:GetCharacter() or not container then
        return
    end

    if state.state ~= 'available' or state.robberId then
        return player:Notify(i18n('containers_heists_already_robbed'))
    end

    if not near(playerId, container.coords, START_DISTANCE) then
        return
    end

    local h = heists()
    if h and h.IsOnDutyPolice and h.IsOnDutyPolice(player) then
        return player:Notify(i18n('drugs_err_not_now'))
    end

    local minCops = DEV and 0 or (CFG.MinCopsToStart or 0)
    if h and h.RequiredCops then
        minCops = h.RequiredCops(minCops)
    end
    if h and h.CountOnDutyPolice and h.CountOnDutyPolice() < minCops then
        return player:Notify(i18n('not_enough_cops'))
    end

    if player:GetItemCount(GRINDER_ITEM) < 1 then
        return player:Notify(i18n('drugs_err_no_ingredient'))
    end

    local pos = container.coords
    local objects = CFG.Objects or {}
    local entities = {
        container = spawnObject(objects.container or 'tr_prop_tr_container_01a', pos, pos.w),
        lock = spawnObject(objects.lock or 'tr_prop_tr_lock_01a', pos, pos.w),
        grinder = spawnObject(objects.grinder or 'tr_prop_tr_grinder_01a', pos, pos.w),
        bag = CFG.UseBagInAnim and spawnObject(objects.bag or 'hei_p_m_bag_var22_arm_s', pos, pos.w) or nil,
    }

    if not entities.container or not entities.lock or not entities.grinder then
        for _, entity in pairs(entities) do
            deleteEntity(entity)
        end

        return
    end

    for _, entity in pairs(entities) do
        FreezeEntityPosition(entity, false)
    end

    local reward = pickReward()

    state.robberId = playerId
    state.entities = entities
    state.reward = reward
    state.startedAt = GetGameTimer()

    local netIds = {}
    for key, entity in pairs(entities) do
        netIds[key] = NetworkGetNetworkIdFromEntity(entity)
    end

    m:EmitClient('beginCutting', playerId, containerId, netIds)

    if CFG.EnablePoliceAlert ~= false and h and h.AlertPolice then
        state.policeAlerted = true
        h.AlertPolice(m, 'addPoliceAlert', containerId, vector3(pos.x, pos.y, pos.z))

        SEED.SetTimeout(POLICE_ALERT_DURATION, function()
            m:EmitClient('removePoliceAlert', -1, containerId)
        end)
    end
end)

local function robberState(playerId, containerId)
    local state = states[containerId]
    if not state or state.robberId ~= playerId then
        return nil
    end

    return state
end

m:OnNetCb('armCuttingScene', function(playerId, reply, containerId)
    local state = robberState(playerId, containerId)
    if not state or state.state ~= 'available' or not state.entities then
        return reply(false)
    end

    state.state = 'cutting'
    state.propFull = state.reward and state.reward.propFull or nil
    state.propEmpty = state.reward and state.reward.propEmpty or nil
    state.rewardRetrieved = false
    broadcast(containerId)

    reply(true)
end)

m:OnNet('sceneStarted', function(playerId, containerId, scene)
    local state = robberState(playerId, containerId)
    local grinder = state and state.entities and state.entities.grinder

    if grinder and DoesEntityExist(grinder) then
        state.scene = scene
        Entity(grinder).state:set('container_cuttingScene', { scene = scene, hold = true }, true)
    end
end)

m:OnNet('grinderSparks', function(playerId, containerId, active)
    local state = robberState(playerId, containerId)
    local grinder = state and state.entities and state.entities.grinder

    if grinder and DoesEntityExist(grinder) then
        Entity(grinder).state:set('container_playPtfxAndSounds', active == true, true)
    end
end)

m:OnNet('minigameFailed', function(playerId, containerId, overheat)
    local state = robberState(playerId, containerId)
    if not state or (state.state ~= 'available' and state.state ~= 'cutting') then
        return
    end

    if overheat then
        local player = SEED.GetPlayer(playerId)
        if player then
            player:RemoveItem(GRINDER_ITEM, 1)
        end
    end

    fail(containerId, state)
end)

m:OnNet('cuttingAnimStarted', function(playerId, containerId)
    local state = robberState(playerId, containerId)
    if not state or state.state ~= 'cutting' then
        return
    end

    local grinder = state.entities and state.entities.grinder
    if grinder and DoesEntityExist(grinder) then
        Entity(grinder).state:set('container_cuttingScene', { scene = state.scene, hold = false }, true)
    end

    state.state = 'finishing'
    broadcast(containerId)
end)

local function scheduleClosing(containerId, state)
    local token = GetGameTimer()
    state.token = token

    SEED.SetTimeout((CFG.TimeBeforeClosingDoors or 300) * 1000, function()
        local current = states[containerId]
        if current ~= state or current.token ~= token then
            return
        end

        current.state = 'cooldown'
        broadcast(containerId)

        local inventory = inventoryMod()
        if inventory and inventory.UnregisterInventory then
            pcall(inventory.UnregisterInventory, rewardInventoryId(containerId))
        end

        local resetIn = math.max(0, (CFG.TimeBeforeReset or 7200) - (CFG.TimeBeforeClosingDoors or 300))
        SEED.SetTimeout(resetIn * 1000, function()
            if states[containerId] == current and current.token == token then
                setAvailable(containerId)
            end
        end)
    end)
end

m:OnNet('cuttingFinished', function(playerId, containerId)
    local state = robberState(playerId, containerId)
    if not state or state.state ~= 'finishing' or GetGameTimer() - (state.startedAt or 0) < 8000 then
        return
    end

    state.state = 'opened'
    state.openedAt = GetGameTimer()
    broadcast(containerId)

    if state.policeAlerted then
        SEED.SetTimeout(60000, function()
            m:EmitClient('removePoliceAlert', -1, containerId)
        end)
    end

    local entities = state.entities
    state.entities = nil
    SEED.SetTimeout(3000, function()
        for _, entity in pairs(entities or {}) do
            deleteEntity(entity)
        end
    end)

    local player = SEED.GetPlayer(playerId)
    local h = heists()
    if player and h and h.RewardActivityInfluence then
        h.RewardActivityInfluence(player, containers[containerId] and containers[containerId].coords, CFG.InfluencePoints)
    end

    scheduleClosing(containerId, state)
end)

local function markRetrieved(containerId, state)
    if state.rewardRetrieved then
        return
    end

    state.rewardRetrieved = true
    state.propFull = nil
    m:EmitClient('rewardRetrieved', -1, containerId)
end

local function rewardInventory(containerId, state)
    local inventory = inventoryMod()
    if not inventory or not inventory.CreateInventory then
        return nil
    end

    local id = rewardInventoryId(containerId)
    local inv = inventory.GetInventoryById and inventory.GetInventoryById(id)

    if not inv then
        inv = inventory.CreateInventory(id, { name = i18n('containers_heists_loot_crate'), persist = false, slots = 10 })

        local reward = state.reward
        if inv and reward and reward.item and SEED.GetItem(reward.item) then
            local amount = math.random(math.floor(reward.minAmount or 1), math.floor(reward.maxAmount or reward.minAmount or 1))
            inventory.AddItemToInventory(id, reward.item, amount)
        end
    end

    return inv
end

m:OnNet('lootContainer', function(playerId, containerId)
    local player = SEED.GetPlayer(playerId)
    local container = containers[containerId]
    local state = states[containerId]

    if not player or not container or not state or state.state ~= 'opened' or state.rewardRetrieved then
        return
    end

    if not near(playerId, container.coords, LOOT_DISTANCE) then
        return
    end

    local reward = state.reward

    if reward and reward.item and not SEED.GetItem(reward.item) then
        local amount = math.random(math.floor(reward.minAmount or 1), math.floor(reward.maxAmount or reward.minAmount or 1))
        player:AddCurrency(reward.item, amount, 'container_heist')
        player:Notify(('Vous avez trouvé %s.'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(amount, reward.item, true) or tostring(amount)))
        markRetrieved(containerId, state)
        return
    end

    local inv = rewardInventory(containerId, state)
    if not inv then
        return
    end

    local inventory = inventoryMod()
    inventory.OpenInventoryFor(playerId, inv)
end)

local function giveToPlayer(player, name, amount)
    local inventory = inventoryMod()

    if inventory and inventory.AddItemToCharacter then
        return inventory.AddItemToCharacter(player, name, amount) ~= nil
    end

    return player:AddItem(name, amount) ~= nil
end

local function inventoryIsEmpty(containerId)
    local inventory = inventoryMod()
    local inv = inventory and inventory.GetInventoryById and inventory.GetInventoryById(rewardInventoryId(containerId))
    return not inv or #inv.items == 0
end

local function takeFromCrate(playerId, containerId, name, amount)
    local player = SEED.GetPlayer(playerId)
    local container = containers[containerId]
    local state = states[containerId]
    local inventory = inventoryMod()

    if not player or not container or not state or state.state ~= 'opened' or not inventory then
        return
    end

    if not near(playerId, container.coords, LOOT_DISTANCE) then
        return
    end

    local id = rewardInventoryId(containerId)
    amount = math.floor(tonumber(amount) or 0)
    local available = inventory.GetItemCount(id, name)

    if amount < 1 or available < 1 then
        return
    end

    amount = math.min(amount, available)

    if not giveToPlayer(player, name, amount) then
        return player:Notify(i18n('drugs_err_inventory_full'))
    end

    inventory.RemoveItemFromInventory(id, name, amount)

    if inventoryIsEmpty(containerId) then
        markRetrieved(containerId, state)
    end
end

m:OnNet('getContainerInventoryItem', function(playerId, containerId, name, amount)
    takeFromCrate(playerId, containerId, name, amount)
end)

m:OnNet('dropContainerInventoryItem', function(playerId, containerId, name, amount)
    takeFromCrate(playerId, containerId, name, amount)
end)

m:OnNet('closeContainerInventory', function(playerId, containerId)
    local state = states[containerId]

    if state and state.state == 'opened' and not state.rewardRetrieved and state.reward and SEED.GetItem(state.reward.item or '') then
        local inventory = inventoryMod()
        local inv = inventory and inventory.GetInventoryById and inventory.GetInventoryById(rewardInventoryId(containerId))

        if inv and #inv.items == 0 then
            markRetrieved(containerId, state)
        end
    end
end)

m:OnNet('acceptPoliceAlert', function(playerId, containerId)
    local player = SEED.GetPlayer(playerId)
    local h = heists()

    if not player or not h or not h.IsOnDutyPolice(player) then
        return
    end

    for _, officerId in ipairs(h.GetOnDutyPolice()) do
        if officerId ~= playerId then
            local officer = SEED.GetPlayer(officerId)
            if officer then
                officer:Notify(('%s se rend sur le vol de conteneur.'):format(player:GetName()))
            end
        end
    end
end)

SEED.On('player:characterSelected', function(player)
    for containerId, state in pairs(states) do
        if state.state ~= 'available' then
            m:EmitClient('changeState', player.source, containerId, state.state, state.propFull, state.propEmpty, state.rewardRetrieved == true)
        end
    end
end)

SEED.On('player:dropped', function(player)
    for containerId, state in pairs(states) do
        if state.robberId == player.source and (state.state == 'available' or state.state == 'cutting' or state.state == 'finishing') then
            fail(containerId, state)
        end
    end
end)

local function registerGrinder()
    if SEED.GetItem(GRINDER_ITEM) or not SEED.RegisterItem then
        return
    end

    SEED.RegisterItem(GRINDER_ITEM, 'Disqueuse', {
        category = 'tool',
        icon = GRINDER_ITEM,
        weight = 2.0,
        description = 'Une disqueuse. Elle découpe les cadenas des conteneurs.',
    })
end

m:OnStart(function()
    registerGrinder()

    local h = heists()
    if not h then
        IO.Warn('containers-heists-gta5: heists-handler-gta5 missing')
        return
    end

    h.SeedEditorNodes('containersHeists', 'Braquages de conteneurs', NODE_TYPE, function()
        local list = {}

        for index, coords in ipairs(CFG.Containers or {}) do
            list[#list + 1] = {
                label = ('Conteneur %d'):format(index),
                values = { coords = h.PlainCoords(coords) },
            }
        end

        return list
    end)

    h.WatchEditorNodes(NODE_TYPE, function(node)
        local coords = h.ToVec4(node.coords)
        if coords then
            containers[node.nodeId or node.id] = { coords = coords }
        end
    end, function(nodeId)
        containers[nodeId] = nil

        local state = states[nodeId]
        if state then
            deleteSceneEntities(state)
            states[nodeId] = nil
        end
    end)
end)