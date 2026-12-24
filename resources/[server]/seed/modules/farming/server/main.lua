--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('farming')
if not m then
    return
end

local limits = {}

m:On('settingsInit', function()
    local cfg = m:CFG() or {}
    IO.Debug(('farming: %d schema delay(s) configured'):format(#(cfg.SchemasDelays or {})))
end)

m.IsLimitReached = function(player, farmId, dailyLimit)
    local character = player and player:GetCharacter()

    if not character then
        return true
    end

    local key = ('%s:%s'):format(character.id, farmId)
    local entry = limits[key]
    local today = os.date('!%Y-%m-%d')

    if not entry or entry.day ~= today then
        entry = { day = today, earned = 0 }
        limits[key] = entry
    end

    local limit = math.max(0, math.floor(tonumber(dailyLimit) or 0))
    return limit > 0 and entry.earned >= limit, entry
end

function m.AddDailyGain(player, farmId, amount, dailyLimit)
    local character = player and player:GetCharacter()

    if not character then
        return 0
    end

    local reached, entry = m.IsLimitReached(player, farmId, dailyLimit)

    if reached then
        m.NotifyLimitReached(player.source, farmId)
        return 0
    end

    local limit = math.max(0, math.floor(tonumber(dailyLimit) or 0))
    local gain = math.max(0, tonumber(amount) or 0)
    local accepted = gain

    if limit > 0 then
        accepted = math.min(limit - entry.earned, gain)
    end

    entry.earned = entry.earned + accepted

    if limit > 0 and entry.earned >= limit then
        m.NotifyLimitReached(player.source, farmId)
    end

    return accepted
end

function m.CanFarm(farmId, playerId, requirement)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return false
    end

    if requirement and requirement.whitelistedJob then
        local character = player:GetCharacter()
        local matches = false

        for _, society in ipairs(character.societies or {}) do
            if society.id == requirement.whitelistedJob or society.scriptId == requirement.whitelistedJob then
                matches = true
                break
            end
        end

        if not matches and not (requirement.forcePublic == true) then
            return false
        end
    end

    return true
end

local ACTION_REACH <const> = 4.0
local PED_REACH <const> = 6.0
local MAX_BATCH <const> = 500

local pending = {}
local tokens = 0

local function farmNode(farmId)
    local editor = Modules.Get('world-editor')
    local node = editor and type(farmId) == 'string' and editor.GetNode(farmId)

    if not node or node.nodeType ~= 'farms' or node.nodeDisabled then
        return nil
    end

    return node
end

local function toVec3(v)
    return type(v) == 'table' and v.x and vector3(v.x + 0.0, v.y + 0.0, (v.z or 0.0) + 0.0) or (type(v) == 'vector3' and v or nil)
end

local function isNearFarm(player, node)
    local at = player:GetCoords()

    if not at then
        return false
    end

    for _, c in ipairs(type(node.coords) == 'table' and node.coords or {}) do
        local coords = toVec3(c)

        if coords and #(at - coords) <= ACTION_REACH + (tonumber(node.radius) or 1.0) then
            return true
        end
    end

    local ped = type(node.ped) == 'table' and toVec3(node.ped.coords)

    return ped ~= nil and #(at - ped) <= PED_REACH
end

local function hasNeeded(player, needed, times)
    for _, entry in ipairs(needed) do
        if player:GetItemCount(entry.name) < (math.max(1, math.floor(tonumber(entry.amount) or 1))) * times then
            return false
        end
    end

    return true
end

local function batches(player, node)
    local needed = type(node.itemsNeeded) == 'table' and node.itemsNeeded or {}

    if #needed == 0 then
        return 1
    end

    if not node.processAll then
        return hasNeeded(player, needed, 1) and 1 or 0
    end

    local count = MAX_BATCH

    for _, entry in ipairs(needed) do
        count = math.min(count, player:GetItemCount(entry.name) // math.max(1, math.floor(tonumber(entry.amount) or 1)))
    end

    return count
end

local function takeNeeded(player, node, times)
    for _, entry in ipairs(type(node.itemsNeeded) == 'table' and node.itemsNeeded or {}) do
        player:RemoveItem(entry.name, math.max(1, math.floor(tonumber(entry.amount) or 1)) * times)
    end
end

local function giveItems(player, node, times)
    local given = 0

    for _, reward in ipairs(type(node.itemsReward) == 'table' and node.itemsReward or {}) do
        if reward.name and SEED.GetItem(reward.name) then
            local amount = 0

            for _ = 1, times do
                if math.random() * 100 < (tonumber(reward.dropRate) or 100) then
                    local minAmount = math.max(0, math.floor(tonumber(reward.minAmount) or 1))
                    local maxAmount = math.max(minAmount, math.floor(tonumber(reward.maxAmount) or minAmount))
                    amount = amount + math.random(minAmount, maxAmount)
                end
            end

            if amount > 0 then
                if player:AddItem(reward.name, amount) then
                    given = given + amount
                else
                    player:Notify('~r~Vous ne pouvez pas porter plus.')
                end
            end
        end
    end

    return given
end

local function companyOf(player, node)
    if not node.whitelistedJob then
        return nil
    end

    for _, society in ipairs((player:GetCharacter() or {}).societies or {}) do
        if society.id == node.whitelistedJob or society.scriptId == node.whitelistedJob then
            return society.id
        end
    end

    return nil
end

local function sell(player, node, times)
    local currency = node.currencyReward

    if not currency or currency == '' then
        return 0
    end

    local minReward = math.max(0, math.floor(tonumber(node.minReward) or 0))
    local maxReward = math.max(minReward, math.floor(tonumber(node.maxReward) or minReward))
    local total = 0

    for _ = 1, times do
        total = total + math.random(minReward, maxReward)
    end

    if total <= 0 then
        return 0
    end

    local limit = tonumber(node.dailyRewardLimit) or 0
    local allowed, remaining = m.ConsumeDailyLimit(player, node.nodeId, total, limit)

    if not allowed then
        m.NotifyLimitReached(player.source, node.nodeId)
        return 0
    end

    local companyId = companyOf(player, node)
    local playerShare = total

    if companyId then
        local cut = math.max(0, math.min(100, tonumber(node.employeeRewardDistribution) or m.DefaultEmployeeRewardCut or 70))
        playerShare = math.floor(total * cut / 100)

        local society = Modules.Get('society')

        if society and society.AddTreasury and total - playerShare > 0 then
            society.AddTreasury(companyId, total - playerShare, 'farm_sell')
        end
    end

    if playerShare > 0 then
        player:AddCurrency(currency, playerShare, 'farm_sell')
        player:Notify(('Vente : ~g~+%s'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(playerShare, currency, true) or tostring(playerShare)))
    end

    if limit > 0 and remaining <= 0 then
        m.NotifyLimitReached(player.source, node.nodeId)
    end

    return total
end

local function moveMarker(playerId, node)
    if node.staticCoords or type(node.coords) ~= 'table' or #node.coords < 2 then
        return
    end

    m:EmitClient('changeMarker', playerId, node.nodeId, math.random(1, #node.coords))
end

local function perform(player, node)
    local farmType = tonumber(node.type) or 1
    local times = batches(player, node)

    if times <= 0 then
        player:Notify("~r~Vous n'avez pas ce qu'il faut.")
        return
    end

    local limit = tonumber(node.dailyRewardLimit) or 0

    if farmType ~= 3 and limit > 0 and m.IsDailyLimitReached(player, node.nodeId, limit) then
        m.NotifyLimitReached(player.source, node.nodeId)
        return
    end

    takeNeeded(player, node, times)

    if farmType == 3 then
        sell(player, node, times)
    else
        local given = giveItems(player, node, times)

        if given > 0 and limit > 0 then
            local allowed, remaining = m.ConsumeDailyLimit(player, node.nodeId, given, limit)

            if not allowed or remaining <= 0 then
                m.NotifyLimitReached(player.source, node.nodeId)
            end
        end

        if node.currencyReward and node.currencyReward ~= '' and (tonumber(node.maxReward) or 0) > 0 then
            local amount = math.random(math.floor(tonumber(node.minReward) or 0), math.floor(tonumber(node.maxReward)))

            if amount > 0 then
                player:AddCurrency(node.currencyReward, amount, 'farm')
            end
        end
    end

    moveMarker(player.source, node)
end

m:OnNet('startAction', function(playerId, farmId)
    local player = SEED.GetPlayer(playerId)
    local node = farmNode(farmId)

    if not player or not node or pending[playerId] then
        return
    end

    if not m.CanFarm(farmId, playerId, { whitelistedJob = node.whitelistedJob, forcePublic = node.forcePublic }) then
        return
    end

    if not isNearFarm(player, node) then
        return
    end

    tokens = tokens + 1

    local token = tokens
    pending[playerId] = { farmId = farmId, token = token }

    local schemaName = (m.Schemas or {})[tonumber(node.schema) or 1] or 'NormalFarm'
    local delay = m.GetSchemaDelay and m.GetSchemaDelay(schemaName) or 5000

    SetTimeout(math.max(0, delay - 500), function()
        local current = pending[playerId]

        if not current or current.token ~= token then
            return
        end

        pending[playerId] = nil

        local stillThere = SEED.GetPlayer(playerId)
        local stillNode = farmNode(farmId)

        if stillThere and stillNode and isNearFarm(stillThere, stillNode) then
            perform(stillThere, stillNode)
        end
    end)
end)

m:OnNet('stopAction', function(playerId, farmId)
    local current = pending[playerId]

    if current and current.farmId == farmId then
        pending[playerId] = nil
    end
end)

AddEventHandler('playerDropped', function()
    pending[source] = nil
end)

CreateThread(function()
    while true do
        Wait(10 * 60 * 1000)

        local today = os.date('!%Y-%m-%d')
        for key, entry in pairs(limits) do
            if entry.day ~= today then
                limits[key] = nil
            end
        end
    end
end)
