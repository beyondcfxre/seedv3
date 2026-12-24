--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local JOB <const> = 'mine'
local STONE_REACH <const> = 5.0
local BARROW_REACH <const> = 4.0
local SELL_BARROW_REACH <const> = 25.0

local stones = {}
local mining = {}
local carrying = {}
local barrows = {}
local grounds = {}

local function oreOf(oreType)
    for _, stone in ipairs(CFG.Stones or {}) do
        if stone.type == oreType then
            return stone
        end
    end

    return nil
end

local function randomOre()
    local total, weights = 0, {}

    for i, stone in ipairs(CFG.Stones or {}) do
        weights[i] = 10000 / math.max(1, stone.price or 1)
        total = total + weights[i]
    end

    local roll = math.random() * total

    for i, stone in ipairs(CFG.Stones or {}) do
        roll = roll - weights[i]

        if roll <= 0 then
            return stone
        end
    end

    return (CFG.Stones or {})[1]
end

local function stonesPayload()
    local payload = {}

    for id, stone in pairs(stones) do
        payload[id] = { model = stone.model, coords = stone.coords, mined = stone.mined == true }
    end

    return payload
end

local function generateStones()
    local area = CFG.MineArea
    local models = CFG.StonesModel or {}

    table.wipe(stones)

    if not area or #models == 0 then
        return
    end

    local center = area.spawnCenterCoords

    for i = 1, area.stonesCount or 0 do
        local angle = math.random() * math.pi * 2
        local distance = math.sqrt(math.random()) * (area.radius or 20.0)

        stones['s' .. i] = {
            model = m.ModelHash(models[math.random(1, #models)]),
            coords = vector3(center.x + math.cos(angle) * distance, center.y + math.sin(angle) * distance, center.z),
        }
    end
end

local function setMined(id, mined)
    local stone = stones[id]

    if stone then
        stone.mined = mined or nil
        m:EmitClient('mine:setStoneMinedStatus', -1, id, mined)
    end
end

local function forward(playerId, distance)
    local ped = GetPlayerPed(playerId)
    local coords = GetEntityCoords(ped)
    local heading = math.rad(GetEntityHeading(ped))

    return vector3(coords.x - math.sin(heading) * distance, coords.y + math.cos(heading) * distance, coords.z - 0.9)
end

local function carry(playerId, ore)
    carrying[playerId] = ore.type
    m.SetCarryProp(playerId, { model = `prop_ld_rubble_02`, boneTag = 60309, offset = vector3(0.1, 0.15, 0.25), rotation = vector3(0.0, 0.0, 0.0) })
    m:EmitClient('startStoneCarrying', playerId, ore.label)
end

local function pushBarrow(playerId)
    local barrow = barrows[playerId]

    barrow.pushing = true
    barrow.coords = nil
    m.SetCarryProp(playerId, { model = `prop_wheelbarrow01a`, boneTag = 28422, offset = vector3(-0.2, 0.0, -0.3), rotation = vector3(0.0, 0.0, 90.0) })
    m:EmitClient('startWheelBarrowPush', playerId)
end

local function busy(playerId)
    return mining[playerId] ~= nil or carrying[playerId] ~= nil or (barrows[playerId] and barrows[playerId].pushing)
end

m:OnNetCb('mine:getMinedStones', function(playerId, reply)
    local list = {}

    for id, stone in pairs(stones) do
        if stone.mined then
            list[id] = true
        end
    end

    reply(list)
end)

m:OnNet('mine:startedMining', function(playerId, id)
    local stone = stones[id]

    if not stone or stone.mined or not m.IsOnDuty(playerId, JOB) or busy(playerId) then
        return
    end

    if not m.IsNear(playerId, stone.coords, STONE_REACH) then
        return
    end

    mining[playerId] = { id = id, at = GetGameTimer() }
end)

m:OnNet('mine:finishedMining', function(playerId)
    local session = mining[playerId]
    mining[playerId] = nil

    local stone = session and stones[session.id]

    if not stone or stone.mined or not m.IsOnDuty(playerId, JOB) then
        return
    end

    if GetGameTimer() - session.at < (CFG.MiningDuration or 15000) - 2000 then
        return
    end

    setMined(session.id, true)

    SetTimeout(CFG.StoneMinedStateDuration or 240000, function()
        setMined(session.id, false)
    end)

    local ore = randomOre()

    if ore then
        carry(playerId, ore)
    end
end)

m:OnNet('mine:putCarriedStoneDown', function(playerId)
    local oreType = carrying[playerId]

    if not oreType then
        return
    end

    carrying[playerId] = nil
    m.SetCarryProp(playerId, nil)

    local coords = forward(playerId, 1.0)
    grounds[playerId] = grounds[playerId] or {}
    table.insert(grounds[playerId], { coords = coords, ore = oreType })

    m:EmitClient('setupGroundStone', playerId, coords)
end)

m:OnNet('mine:takeBackGroundStone', function(playerId, coords)
    local list = grounds[playerId]

    if not list or type(coords) ~= 'vector3' and type(coords) ~= 'table' or busy(playerId) then
        return
    end

    local wanted = vector3((coords.x or 0) + 0.0, (coords.y or 0) + 0.0, (coords.z or 0) + 0.0)

    for i, ground in ipairs(list) do
        if #(ground.coords - wanted) <= 2.0 and m.IsNear(playerId, ground.coords, 4.0) then
            table.remove(list, i)

            local ore = oreOf(ground.ore)

            if ore then
                carry(playerId, ore)
            end

            return
        end
    end
end)

m:OnNet('mine:putWheelBarrowDown', function(playerId)
    local barrow = barrows[playerId]

    if not barrow or not barrow.pushing then
        return
    end

    barrow.pushing = false
    barrow.coords = forward(playerId, 1.0)
    m.SetCarryProp(playerId, nil)
    m:EmitClient('setupFakeWheelBarrow', playerId, #barrow.ores)
end)

m:OnNet('mine:takeBackWheelBarrow', function(playerId)
    local barrow = barrows[playerId]

    if not barrow or barrow.pushing or carrying[playerId] or mining[playerId] then
        return
    end

    if barrow.coords and not m.IsNear(playerId, barrow.coords, BARROW_REACH + 2.0) then
        return
    end

    pushBarrow(playerId)
end)

m:OnNet('mine:putStoneInWheelBarrow', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local barrow = barrows[playerId]
    local oreType = carrying[playerId]

    if not player or not barrow or barrow.pushing or not oreType then
        return
    end

    if barrow.coords and not m.IsNear(playerId, barrow.coords, BARROW_REACH + 2.0) then
        return player:Notify(i18n('too_far'))
    end

    if #barrow.ores >= (CFG.WheelBarrowStonesLimit or 10) then
        return player:Notify(i18n('wheel_barrow_now_full'))
    end

    carrying[playerId] = nil
    m.SetCarryProp(playerId, nil)
    barrow.ores[#barrow.ores + 1] = oreType
    m:EmitClient('putStoneInWheelBarrow:success', playerId, #barrow.ores)
end)

m:OnNet('mine:sellStones', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local barrow = barrows[playerId]

    if not player or not barrow or not m.IsOnDuty(playerId, JOB) then
        return
    end

    if not m.IsNearDutyPed(playerId, JOB, 8.0) then
        return player:Notify(i18n('too_far'))
    end

    local job = m.GetJobConfig(JOB)

    if not barrow.pushing and barrow.coords and job and #(barrow.coords - vector3(job.dutyPedCoords.x, job.dutyPedCoords.y, job.dutyPedCoords.z)) > SELL_BARROW_REACH then
        return player:Notify('Rapprochez votre brouette.')
    end

    if #barrow.ores == 0 then
        return player:Notify('Votre brouette est vide.')
    end

    local total = 0

    for _, oreType in ipairs(barrow.ores) do
        local ore = oreOf(oreType)
        total = total + (ore and ore.price or 0)
    end

    barrow.ores = {}

    local paid = m.Pay(player, total, 'temp_job_mine')
    player:Notify(('Minerais vendus : +%d $'):format(paid))

    if not barrow.pushing then
        m:EmitClient('setupFakeWheelBarrow', playerId, 0)
    end
end)

m.OnDutyChange(function(playerId, jobId, started)
    if jobId ~= JOB then
        return
    end

    mining[playerId] = nil
    carrying[playerId] = nil
    grounds[playerId] = nil

    if started then
        barrows[playerId] = { pushing = false, ores = {} }
        m:EmitClient('sendStonesData', playerId, stonesPayload())
        pushBarrow(playerId)
    else
        barrows[playerId] = nil
    end
end)

SEED.On('player:characterSelected', function(player)
    if player and player.source then
        m:EmitClient('sendStonesData', player.source, stonesPayload())
    end
end)

m:OnStart(function()
    m.NormalizeLegacySettings()
    generateStones()
    m:EmitClient('sendStonesData', -1, stonesPayload())
end)