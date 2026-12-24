--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-gta5')
local CFG = m:CFG()

local COLLECTION <const> = 'pets'
local ERR <const> = {
    GENERIC = 0x1,
    TOO_MANY = 0x2,
    NEEDS_VETERINARY = 0x3,
    NOT_ENOUGH_MONEY = 0x4,
    NOT_DEAD = 0x5,
    NEEDS_NAME = 0x6
}
local PET_RELATIONSHIP <const> = 'pet'
local FOLLOW_REFRESH_MS <const> = 4000
local PETTING_COOLDOWN_MS <const> = 15000
local PETTING_GAIN <const> = 3

local pets = {}
local loaded = false
local spawned = {}
local droppedBalls = {}

local function statusConfigs()
    local list = {}

    for key, status in pairs(CFG.Statuses or {}) do
        if type(status) == 'table' then
            list[#list + 1] = {
                type = status.type or key,
                maximum = tonumber(status.maximum) or 100,
                interval = tonumber(status.update and status.update.interval) or 600,
                decreaseBy = tonumber(status.update and status.update.decreaseBy) or 1
            }
        end
    end

    return list
end

local function statusConfig(statusType)
    for _, status in ipairs(statusConfigs()) do
        if status.type == statusType then
            return status
        end
    end

    return nil
end

local function foodConfig(itemName)
    for _, food in ipairs(CFG.Items or {}) do
        if food.name == itemName then
            return food
        end
    end

    return nil
end

function m.GetPetType(petType)
    local shop = Modules.Get('pets-shop-gta5')

    if shop and shop.RetrievePetCfg then
        local ok, node = pcall(shop.RetrievePetCfg, petType)

        if ok and node then
            return node
        end
    end

    for _, pet in ipairs(shop and shop:CFG().Pets or {}) do
        if pet.uniqueId == petType then
            return pet
        end
    end

    return nil
end

local function vetPrice(petType)
    local cfg = m.GetPetType(petType)
    local eco = Modules.Get('economy')
    local price = tonumber(cfg and cfg.price) or 0

    if eco and eco.SA then
        price = eco.SA(price, eco.AT.LIFE_COSTS)
    end

    return math.floor(price * (CFG.VeterinaryPriceMultiplier or 0.05))
end

local function load()
    if loaded then
        return
    end

    loaded = true

    for id, record in pairs(DB.All(COLLECTION) or {}) do
        if type(record) == 'table' and record.characterId then
            record.statuses = type(record.statuses) == 'table' and record.statuses or {}
            pets[tostring(id)] = record
        end
    end
end

local function save(id)
    local record = pets[id]

    if record then
        DB.Set(COLLECTION, id, record)
    end
end

local function fullStatuses()
    local statuses = {}

    for _, status in ipairs(statusConfigs()) do
        statuses[status.type] = status.maximum
    end

    return statuses
end

function m.CreatePet(characterId, petType, name)
    load()

    local id = DB.GenerateId()

    pets[id] = {
        characterId = tostring(characterId),
        petType = petType,
        name = name,
        namePending = name == nil or nil,
        statuses = fullStatuses(),
        createdAt = os.time()
    }

    save(id)
    return id
end

function m.DeletePet(id)
    pets[id] = nil
    DB.Delete(COLLECTION, id)
end

function m.GetPet(id)
    load()
    return pets[tostring(id)]
end

function m.GetPetsOfCharacter(characterId)
    load()

    local list = {}

    for id, record in pairs(pets) do
        if record.characterId == tostring(characterId) then
            list[id] = record
        end
    end

    return list
end

function m.CountPets(characterId)
    local count = 0

    for _ in pairs(m.GetPetsOfCharacter(characterId)) do
        count = count + 1
    end

    return count
end

function m.SetPetName(id, name)
    local record = m.GetPet(id)

    if record then
        record.name = name
        record.namePending = nil
        save(id)
    end
end

function m.IsPetOut(id)
    return spawned[id] ~= nil
end

local function ownPet(player, id)
    local record = player and m.GetPet(id)

    if record and record.characterId == tostring(player:GetCharacterId()) then
        return record
    end

    return nil
end

local function checkVeterinary(id, record)
    if record.veterinaryUntil and os.time() >= record.veterinaryUntil then
        record.veterinaryUntil = nil
        record.isDead = nil

        for statusType, maximum in pairs(fullStatuses()) do
            record.statuses[statusType] = math.floor(maximum / 2)
        end

        save(id)
    end
end

local function deleteEntity(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function despawn(id)
    local out = spawned[id]
    spawned[id] = nil

    if out then
        if out.ball then
            deleteEntity(out.ball.entity)
        end

        deleteEntity(out.ped)
    end
end

local function follow(out)
    local ownerPed = GetPlayerPed(out.ownerId)

    if ownerPed ~= 0 and DoesEntityExist(out.ped) then
        TaskGoToEntity(out.ped, ownerPed, -1, 2.0, 2.5, 1073741824, 0)
        out.lastFollow = GetGameTimer()
    end
end

local function statusesFor(record)
    local statuses = {}

    for _, status in ipairs(statusConfigs()) do
        statuses[status.type] = { amount = record.statuses[status.type] or status.maximum }
    end

    return statuses
end

local function changeStatus(id, statusType, delta)
    local record = pets[id]
    local status = statusConfig(statusType)

    if not record or not status then
        return
    end

    local amount = math.max(0, math.min(status.maximum, (record.statuses[statusType] or status.maximum) + delta))

    if amount == record.statuses[statusType] then
        return
    end

    record.statuses[statusType] = amount
    save(id)

    local out = spawned[id]

    if out and GetPlayerName(out.ownerId) then
        m:EmitClient('petStatusUpdated', out.ownerId, id, statusType, amount)
    end
end

local function aliveOutCount(characterId)
    local count = 0

    for id in pairs(spawned) do
        local record = pets[id]

        if record and record.characterId == tostring(characterId) and not record.isDead then
            count = count + 1
        end
    end

    return count
end

m:OnNetCb('retrieveOwnedPets', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacterId() then
        return reply(nil)
    end

    local list = {}

    for id, record in pairs(m.GetPetsOfCharacter(player:GetCharacterId())) do
        checkVeterinary(id, record)

        local petType = m.GetPetType(record.petType)

        list[#list + 1] = {
            dbId = id,
            name = record.name or (petType and petType.label) or '?',
            petType = record.petType,
            petTypeLabel = petType and petType.label or record.petType,
            namePending = record.namePending == true,
            isDead = record.isDead == true,
            isAtVeterinary = record.veterinaryUntil ~= nil
        }
    end

    table.sort(list, function(a, b)
        return a.name < b.name
    end)

    reply(list)
end)

m:OnNetCb('invokePet', function(playerId, reply, id)
    local player = SEED.GetPlayer(playerId)
    local record = ownPet(player, id)

    if not record then
        return reply(ERR.GENERIC)
    end

    checkVeterinary(id, record)

    if record.isDead or record.veterinaryUntil then
        return reply(ERR.NEEDS_VETERINARY)
    end

    if record.namePending or not record.name then
        return reply(ERR.NEEDS_NAME)
    end

    if spawned[id] then
        despawn(id)
    end

    if aliveOutCount(player:GetCharacterId()) >= (CFG.MaxAlivePetsPerCharacter or 1) then
        return reply(ERR.TOO_MANY)
    end

    local petType = m.GetPetType(record.petType)
    local ownerPed = GetPlayerPed(playerId)

    if not petType or not petType.model or ownerPed == 0 then
        return reply(ERR.GENERIC)
    end

    local coords = GetEntityCoords(ownerPed)
    local heading = GetEntityHeading(ownerPed)
    local rad = math.rad(heading)
    local spot = coords + vector3(-math.sin(rad) * -1.5, math.cos(rad) * -1.5, 0.0)
    local ped = CreatePed(28, joaat(petType.model), spot.x, spot.y, spot.z - 0.9, heading, true, true)
    local deadline = GetGameTimer() + 3000

    while not DoesEntityExist(ped) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not DoesEntityExist(ped) then
        return reply(ERR.GENERIC)
    end

    SetEntityRoutingBucket(ped, GetPlayerRoutingBucket(playerId))
    Entity(ped).state:set('petId', id, true)
    Entity(ped).state:set('petOwner', playerId, true)

    local out = { ped = ped, ownerId = playerId, busyUntil = 0, lastFollow = 0, decay = {}, pettedAt = 0 }

    for _, status in ipairs(statusConfigs()) do
        out.decay[status.type] = os.time()
    end

    spawned[id] = out
    follow(out)
    reply(nil, NetworkGetNetworkIdFromEntity(ped), statusesFor(record))
end)

m:OnNetCb('dismissPet', function(playerId, reply, id)
    local record = ownPet(SEED.GetPlayer(playerId), id)

    if not record or not spawned[id] then
        return reply(ERR.GENERIC)
    end

    despawn(id)
    reply(nil)
end)

local function lostPet(playerId, id)
    local record = ownPet(SEED.GetPlayer(playerId), id)

    if record and spawned[id] and spawned[id].ownerId == playerId then
        despawn(id)
    end
end

m:OnNet('petTooFar', lostPet)
m:OnNet('petLost', lostPet)

m:OnNetCb('sendPetToVeterinary', function(playerId, reply, id, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local record = ownPet(player, id)

    if not record then
        return reply(ERR.GENERIC)
    end

    if not record.isDead or record.veterinaryUntil then
        return reply(ERR.NOT_DEAD)
    end

    local price = vetPrice(record.petType)
    local payment = Modules.Get('payment-gateway-gta5')

    if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'pet_veterinary' })) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    despawn(id)
    record.veterinaryUntil = os.time() + (CFG.VeterinaryDuration or 3600)
    save(id)

    reply(nil, os.date('%d/%m %H:%M', SEED.GetSvLocalTime and (SEED.GetSvLocalTime() + (CFG.VeterinaryDuration or 3600)) or record.veterinaryUntil))
end)

local function outPetNear(playerId, id, range)
    local out = spawned[id]
    local ped = GetPlayerPed(playerId)

    if not out or out.ownerId ~= playerId or ped == 0 or not DoesEntityExist(out.ped) then
        return nil
    end

    if #(GetEntityCoords(ped) - GetEntityCoords(out.ped)) > range then
        return nil
    end

    return out
end

m:OnNetCb('feedPet', function(playerId, reply, id, itemName)
    local player = SEED.GetPlayer(playerId)
    local record = ownPet(player, id)
    local food = foodConfig(itemName)
    local out = record and outPetNear(playerId, id, (CFG.MaxDistanceToFeedPet or 2.0) + 1.5)

    if not record or not food or not out or record.isDead then
        return reply(ERR.GENERIC)
    end

    if (player:GetItemCount(food.name) or 0) < 1 or not player:RemoveItem(food.name, 1) then
        return reply(ERR.GENERIC)
    end

    for _, change in ipairs(food.status or {}) do
        changeStatus(id, change[1], tonumber(change[2]) or 0)
    end

    m:EmitClient('petFed', playerId, NetworkGetNetworkIdFromEntity(out.ped), food.label, record.name)
    reply(nil)
end)

m:OnNet('petHasBeenPetted', function(playerId, id)
    local record = ownPet(SEED.GetPlayer(playerId), id)
    local out = record and outPetNear(playerId, id, 4.0)
    local nowMs = GetGameTimer()

    if out and nowMs - out.pettedAt >= PETTING_COOLDOWN_MS then
        out.pettedAt = nowMs
        changeStatus(id, 'happiness', PETTING_GAIN)
        follow(out)
    end
end)

local function petOf(playerId)
    for id, out in pairs(spawned) do
        local record = pets[id]

        if out.ownerId == playerId and record and not record.isDead and DoesEntityExist(out.ped) then
            return id, out, record
        end
    end

    return nil
end

m:OnNet('ownerAttacked', function(playerId, attackerId)
    attackerId = tonumber(attackerId)

    local _, out = petOf(playerId)
    local attackerPed = attackerId and GetPlayerName(attackerId) and GetPlayerPed(attackerId) or 0

    if not out or attackerPed == 0 or attackerId == playerId then
        return
    end

    if #(GetEntityCoords(attackerPed) - GetEntityCoords(out.ped)) > 40.0 then
        return
    end

    TaskCombatPed(out.ped, attackerPed, 0, 16)
    out.busyUntil = GetGameTimer() + (CFG.Combat and CFG.Combat.attackDuration or 20000)
end)

local BALL = CFG.Ball

local function spawnBall(coords)
    local entity = CreateObjectNoOffset(type(BALL.model) == 'number' and BALL.model or joaat(BALL.model), coords.x, coords.y, coords.z, true, true, false)
    local deadline = GetGameTimer() + 2000

    while not DoesEntityExist(entity) and GetGameTimer() < deadline do
        Wait(0)
    end

    return DoesEntityExist(entity) and entity or nil
end

local function dropBall(coords)
    local entity = spawnBall(coords)

    if entity then
        FreezeEntityPosition(entity, true)
        droppedBalls[NetworkGetNetworkIdFromEntity(entity)] = { entity = entity, expiresAt = GetGameTimer() + (BALL.droppedTtl or 60000) }
    end
end

local function ballItemUse(player)
    local _, out, record = petOf(player.source)

    if not out then
        return player:Notify(i18n('generic_error'))
    end

    if (record.statuses.happiness or 100) < (BALL.minHappiness or 0) then
        return player:Notify(i18n('generic_error'))
    end

    if out.ball then
        return
    end

    out.ballPending = GetGameTimer()
    m:EmitClient('petPlayBall', player.source)
end

m:OnNet('ballLanded', function(playerId, coords)
    local player = SEED.GetPlayer(playerId)
    local id, out = petOf(playerId)
    local ped = GetPlayerPed(playerId)

    if not player or not out or not out.ballPending or type(coords) ~= 'vector3' or ped == 0 then
        return
    end

    out.ballPending = nil

    if #(GetEntityCoords(ped) - coords) > (BALL.throwDistance or 10.0) + 5.0 then
        return
    end

    if (player:GetItemCount(BALL.name) or 0) < 1 or not player:RemoveItem(BALL.name, 1) then
        return
    end

    local entity = spawnBall(coords)

    if not entity then
        player:AddItem(BALL.name, 1)
        return
    end

    FreezeEntityPosition(entity, true)
    out.ball = { entity = entity, coords = coords, thrownAt = GetGameTimer(), stage = 'fetch' }
    out.busyUntil = GetGameTimer() + (BALL.fetchTimeout or 20000) * 2
    TaskGoStraightToCoord(out.ped, coords.x, coords.y, coords.z, 3.0, BALL.fetchTimeout or 20000, 0.0, 0.5)

    m:Thread(function()
        local ball = out.ball
        local nowMs = GetGameTimer()

        while spawned[id] == out and out.ball == ball and DoesEntityExist(out.ped) do
            nowMs = GetGameTimer()

            local reached = #(GetEntityCoords(out.ped) - coords) <= (BALL.fetchReachDistance or 2.0)

            if (reached and nowMs - ball.thrownAt >= (BALL.minFetchDuration or 3000)) or nowMs - ball.thrownAt > (BALL.fetchTimeout or 20000) then
                break
            end

            Wait(250)
        end

        if spawned[id] ~= out or out.ball ~= ball then
            return
        end

        if #(GetEntityCoords(out.ped) - coords) > (BALL.fetchReachDistance or 2.0) + 1.0 then
            droppedBalls[NetworkGetNetworkIdFromEntity(ball.entity)] = { entity = ball.entity, expiresAt = GetGameTimer() + (BALL.droppedTtl or 60000) }
            out.ball, out.busyUntil = nil, 0
            follow(out)
            return
        end

        deleteEntity(ball.entity)
        follow(out)

        local backAt = GetGameTimer()

        while spawned[id] == out and DoesEntityExist(out.ped) and GetGameTimer() - backAt < (BALL.fetchTimeout or 20000) do
            local ownerPed = GetPlayerPed(out.ownerId)

            if ownerPed == 0 or #(GetEntityCoords(ownerPed) - GetEntityCoords(out.ped)) <= (BALL.returnDistance or 1.5) + 1.0 then
                break
            end

            Wait(250)
        end

        if spawned[id] ~= out then
            return
        end

        out.ball, out.busyUntil = nil, 0
        dropBall(GetEntityCoords(out.ped) - vector3(0.0, 0.0, 0.4))
        changeStatus(id, 'happiness', BALL.happinessGain or 10)
    end)
end)

m:OnNetCb('pickUpBall', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    local ball = droppedBalls[tonumber(netId) or -1]
    local ped = GetPlayerPed(playerId)

    if not player or not ball or ped == 0 or not DoesEntityExist(ball.entity) then
        return reply(ERR.GENERIC)
    end

    if #(GetEntityCoords(ped) - GetEntityCoords(ball.entity)) > (BALL.pickupDistance or 2.0) + 1.5 then
        return reply(ERR.GENERIC)
    end

    droppedBalls[tonumber(netId)] = nil

    if not player:AddItem(BALL.name, 1) then
        droppedBalls[tonumber(netId)] = ball
        return reply(ERR.GENERIC)
    end

    deleteEntity(ball.entity)
    reply(nil)
end)

local function tick()
    local now, nowMs = os.time(), GetGameTimer()

    for id, out in pairs(spawned) do
        local record = pets[id]

        if not record or not GetPlayerName(out.ownerId) or not DoesEntityExist(out.ped) then
            despawn(id)
        elseif not record.isDead and GetEntityHealth(out.ped) <= 0 then
            record.isDead = true
            save(id)
            out.diedAt = nowMs
        elseif record.isDead then
            if nowMs - (out.diedAt or nowMs) > 60000 then
                despawn(id)
            end
        else
            for _, status in ipairs(statusConfigs()) do
                local last = out.decay[status.type] or now

                if now - last >= status.interval then
                    out.decay[status.type] = now
                    changeStatus(id, status.type, -status.decreaseBy)
                end
            end

            if nowMs >= out.busyUntil and nowMs - out.lastFollow >= FOLLOW_REFRESH_MS then
                local ownerPed = GetPlayerPed(out.ownerId)

                if ownerPed ~= 0 and #(GetEntityCoords(ownerPed) - GetEntityCoords(out.ped)) > 80.0 then
                    despawn(id)
                    m:EmitClient('petStatusUpdated', out.ownerId, id, 'happiness', record.statuses.happiness or 0)
                else
                    follow(out)
                end
            end
        end
    end

    for netId, ball in pairs(droppedBalls) do
        if nowMs >= ball.expiresAt or not DoesEntityExist(ball.entity) then
            deleteEntity(ball.entity)
            droppedBalls[netId] = nil
        end
    end
end

local function registerItem(name, label, weight, description, icon)
    local item = SEED.GetItem(name)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(name, label, { category = 'misc', icon = icon or name, weight = weight or 0.1, description = description })
    end

    return item
end

m:OnStart(function()
    for _, food in ipairs(CFG.Items or {}) do
        registerItem(food.name, food.label, food.weight, food.description, food.icon)
    end

    local ball = BALL and registerItem(BALL.name, BALL.label, BALL.weight, BALL.description, BALL.icon)

    if ball and ball.Action then
        ball:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                ballItemUse(player)
            end
        end)
    end

    m:Thread(function()
        Wait(5000)

        while not DB.IsReady or not DB.IsReady() do
            Wait(500)
        end

        load()

        while true do
            local ok, err = pcall(tick)

            if not ok then
                IO.Warn(('[pets] %s'):format(err))
            end

            Wait(1000)
        end
    end)
end)

m:OnStop(function()
    for id in pairs(spawned) do
        despawn(id)
    end

    for _, ball in pairs(droppedBalls) do
        deleteEntity(ball.entity)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    for id, out in pairs(spawned) do
        if out.ownerId == playerId then
            despawn(id)
        end
    end
end)
