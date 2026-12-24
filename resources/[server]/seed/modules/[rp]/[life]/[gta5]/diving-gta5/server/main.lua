--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('diving-gta5')
local CFG = m:CFG()

local MASK_ITEM <const> = 'diving_mask'
local MASK_SLOT <const> = 'netAttachedEntity:11'
local MASK_ID_BASE <const> = 0x44560000
local CLAIM_DISTANCE <const> = 6.0
local SELL_DISTANCE <const> = 6.0
local DEFAULT_MODEL <const> = 'prop_ld_case_01'

local zones = {}
local masks = {}

local function editor()
    return Modules.Get('world-editor')
end

local function toVec3(c)
    local x, y, z = c and tonumber(c.x), c and tonumber(c.y), c and tonumber(c.z)
    return x and y and z and vector3(x, y, z) or nil
end

local function treasureOf(itemName)
    for key, entry in pairs(CFG.Items or {}) do
        if type(entry) == 'table' and (entry.item or key) == itemName then
            return entry
        end
    end

    return nil
end

local function modelOf(itemName)
    local treasure = treasureOf(itemName)
    local hash = treasure and treasure.hash

    if type(hash) == 'string' then
        hash = GetHashKey(hash)
    end

    return hash or GetHashKey(DEFAULT_MODEL)
end

local function rollLoot(node)
    local loot = type(node.loot) == 'table' and node.loot or {}
    local total = 0

    for _, entry in ipairs(loot) do
        total = total + math.max(0, tonumber(entry.chance) or 0)
    end

    if total > 0 then
        local roll = math.random() * total

        for _, entry in ipairs(loot) do
            roll = roll - math.max(0, tonumber(entry.chance) or 0)

            if roll <= 0 and type(entry.item) == 'string' then
                local amount = type(entry.amount) == 'table' and entry.amount or {}
                local min = math.max(1, math.floor(tonumber(amount.min) or 1))
                return entry.item, math.random(min, math.max(min, math.floor(tonumber(amount.max) or min)))
            end
        end
    end

    local names = {}

    for key, entry in pairs(CFG.Items or {}) do
        local name = type(entry) == 'table' and (entry.item or (type(key) == 'string' and key))

        if name then
            names[#names + 1] = name
        end
    end

    return names[1] and names[math.random(#names)] or nil, 1
end

local function deleteObject(object)
    if object and DoesEntityExist(object) then
        DeleteEntity(object)
    end
end

local function zoneNodes()
    local e = editor()
    local list = {}

    for _, node in pairs(e and e.GetNodesOfType and e.GetNodesOfType('diving-zones') or {}) do
        if not node.nodeDisabled and node.nodeId then
            list[node.nodeId] = node
        end
    end

    return list
end

local function spawnTreasure(zoneId, node, zone)
    local points = type(node.spawnCoords) == 'table' and node.spawnCoords or {}
    local free = {}
    local t = GetGameTimer()

    for i, c in ipairs(points) do
        local busy = false

        for _, data in pairs(zone.objects) do
            if data.point == i then
                busy = true
                break
            end
        end

        if not busy and (not zone.pointUsedAt[i] or t - zone.pointUsedAt[i] >= (CFG.SpawnDelayPerCoords or 120000)) and toVec3(c) then
            free[#free + 1] = i
        end
    end

    if #free == 0 then
        return
    end

    local point = free[math.random(#free)]
    local coords = toVec3(points[point])
    local itemName, amount = rollLoot(node)

    if not itemName then
        return
    end

    local object = CreateObjectNoOffset(modelOf(itemName), coords.x, coords.y, coords.z, true, true, false)

    if not object or object == 0 then
        return
    end

    FreezeEntityPosition(object, true)
    Entity(object).state:set('diving_reward', { zone = zoneId }, true)

    zone.objects[object] = { point = point, item = itemName, amount = amount }
    zone.pointUsedAt[point] = t
end

local function tick()
    local nodes = zoneNodes()
    local t = GetGameTimer()

    for zoneId, zone in pairs(zones) do
        if not nodes[zoneId] then
            for object in pairs(zone.objects) do
                deleteObject(object)
            end

            zones[zoneId] = nil
        end
    end

    for zoneId, node in pairs(nodes) do
        local zone = zones[zoneId]

        if not zone then
            zone = { objects = {}, nextAt = t, pointUsedAt = {} }
            zones[zoneId] = zone
        end

        for object in pairs(zone.objects) do
            if not DoesEntityExist(object) then
                zone.objects[object] = nil
            end
        end

        local count = 0

        for _ in pairs(zone.objects) do
            count = count + 1
        end

        if t >= zone.nextAt and count < (tonumber(node.spawnLimit) or 10) then
            zone.nextAt = t + (CFG.SpawnDelayPerZone or 60000)
            spawnTreasure(zoneId, node, zone)
        end
    end
end

m:OnNetCb('claimReward', function(playerId, reply, zoneId, netId)
    local player = SEED.GetPlayer(playerId)
    local zone = type(zoneId) == 'string' and zones[zoneId]
    local object = tonumber(netId) and NetworkGetEntityFromNetworkId(tonumber(netId)) or 0
    local data = zone and object ~= 0 and zone.objects[object]

    if not player or not data then
        return reply('Ce tr\195\169sor a d\195\169j\195\160 \195\169t\195\169 r\195\169cup\195\169r\195\169.')
    end

    if #(GetEntityCoords(GetPlayerPed(playerId)) - GetEntityCoords(object)) > CLAIM_DISTANCE then
        return reply('Vous \195\170tes trop loin du tr\195\169sor.')
    end

    zone.objects[object] = nil

    if not player:AddItem(data.item, data.amount) then
        zone.objects[object] = data
        return reply("Vous n'avez pas assez de place.")
    end

    deleteObject(object)
    reply(nil)
end)

local function resellerCoords(nodeId)
    local e = editor()
    local node = e and type(nodeId) == 'string' and e.GetNode(nodeId)

    if not node or node.nodeType ~= 'diving-resellers' or node.nodeDisabled then
        return nil, false
    end

    local npc = node.npc

    if type(npc) == 'string' then
        npc = e.GetNode(npc)
    end

    return toVec3(type(npc) == 'table' and (npc.coords or npc.position) or nil), true
end

m:OnNetCb('sellReward', function(playerId, reply, nodeId, itemName, amount)
    local player = SEED.GetPlayer(playerId)
    local treasure = type(itemName) == 'string' and treasureOf(itemName)
    amount = math.floor(tonumber(amount) or 0)

    if not player or not treasure or amount < 1 then
        return reply('Vente impossible.')
    end

    local coords, exists = resellerCoords(nodeId)

    if not exists then
        return reply('Antiquaire introuvable.')
    end

    if coords and #(GetEntityCoords(GetPlayerPed(playerId)) - coords) > SELL_DISTANCE then
        return reply("Vous \195\170tes trop loin de l'antiquaire.")
    end

    amount = math.min(amount, player:GetItemCount(itemName) or 0)

    if amount < 1 or not player:RemoveItem(itemName, amount) then
        return reply("Vous n'avez pas cet objet.")
    end

    local eco = Modules.Get('economy')
    local unit = eco and eco.SA and eco.SA(treasure.price or 0, eco.AT.LEGAL_EARNINGS) or (treasure.price or 0)

    player:AddCurrency('cash', math.floor(unit * amount), 'diving_sell')
    reply(nil)
end)

local function removeMask(playerId)
    masks[playerId] = nil

    if GetPlayerName(playerId) then
        Player(playerId).state:set(MASK_SLOT, nil, true)
    end
end

local function putMask(player)
    local playerId = player.source

    if masks[playerId] then
        return player:Notify('Vous portez d\195\169j\195\160 un masque de plong\195\169e.')
    end

    masks[playerId] = true

    Player(playerId).state:set(MASK_SLOT, SEED.PackNetAttachedEntity({
        id = MASK_ID_BASE + playerId,
        type = 3,
        group = GetHashKey('diving_mask_item'),
        model = 'p_s_scuba_tank_s',
        state = 0,
        attach = {
            boneTag = 24818,
            offset = vector3(-0.25, -0.25, 0.0),
            rotation = vector3(180.0, 90.0, 0.0),
            rotOrder = 0,
            detachWhenDead = true
        }
    }), true)

    m:EmitClient('putMask', playerId, CFG.DivingMaskTankDuration)
end

m:OnNet('unequipDivingMask', function(playerId)
    removeMask(playerId)
end)

local function ensureItem(name, label, options)
    local item = SEED.GetItem(name)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(name, label, options)
    end

    return item
end

m:OnStart(function()
    for key, entry in pairs(CFG.Items or {}) do
        local name = type(entry) == 'table' and (entry.item or (type(key) == 'string' and key))

        if name then
            ensureItem(name, entry.label or name, { category = 'misc', icon = name, weight = entry.weight or 1.0, description = entry.description })
        end
    end

    local mask = ensureItem(MASK_ITEM, 'Masque de plong\195\169e', { category = 'tool', icon = MASK_ITEM, weight = 3.0 })

    if mask and mask.Action then
        mask:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                putMask(player)
            end
        end)
    end

    m:Thread(function()
        Wait(5000)

        while true do
            local ok, err = pcall(tick)

            if not ok then
                IO.Warn(('[diving] %s'):format(err))
            end

            Wait(5000)
        end
    end)
end)

m:OnStop(function()
    for _, zone in pairs(zones) do
        for object in pairs(zone.objects) do
            deleteObject(object)
        end
    end

    for playerId in pairs(masks) do
        removeMask(playerId)
    end
end)

SEED.On('player:itemRemoved', function(player, name)
    if name == MASK_ITEM and player and masks[player.source] and (player:GetItemCount(MASK_ITEM) or 0) < 1 then
        removeMask(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    masks[source] = nil
end)
