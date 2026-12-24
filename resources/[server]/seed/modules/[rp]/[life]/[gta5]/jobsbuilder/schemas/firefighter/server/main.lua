--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('firefighter')

local SCHEMA <const> = 'firefighter'

local function cfg()
    return s:Get('cfg') or {}
end

local actionAt = {}

local function restockItems()
    return s:Get('RestockItems') or {}
end

local function firefighterOf(playerId, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.CheckJob(player, jobId, SCHEMA, true) then
        return nil
    end

    return player, m.CheckJob(player, jobId, SCHEMA, true)
end

m:OnNetCb('firefighter:getRestockLabels', function(_, reply)
    local labels = {}

    for i, entry in ipairs(restockItems()) do
        local def = SEED.GetItem and SEED.GetItem(entry.value)
        labels[i] = entry.label or (def and def.label) or entry.value
    end

    reply(labels)
end)

m:OnNetCb('firefighter:buyItem', function(playerId, reply, jobId, index)
    local player = firefighterOf(playerId, jobId)
    if not player then
        return reply(0x7)
    end

    local entry = restockItems()[tonumber(index)]
    local inventory = Modules.Get('inventory')

    if not entry or not inventory or not SEED.GetItem(entry.value) then
        return reply(0x1)
    end

    if (actionAt[playerId] or 0) > GetGameTimer() then
        return reply(0xF)
    end

    actionAt[playerId] = GetGameTimer() + 3000

    if inventory.AddItemToCharacter(player, entry.value, 1) == false then
        return reply(0xF)
    end

    reply(nil)
end)

m:OnNetCb('firefighter:heal', function(playerId, reply, jobId, targetId, serviceType)
    local player = SEED.GetPlayer(playerId)
    local entry, society = player and m.CheckJob(player, jobId, SCHEMA, true)

    if not entry then
        return reply(0x7)
    end

    local target = SEED.GetPlayer(tonumber(targetId))
    if not target or target.source == playerId or m.Distance(playerId, target.source) > 4.0 then
        return reply(0x3)
    end

    if (actionAt[playerId] or 0) > GetGameTimer() then
        return reply(0x3)
    end

    actionAt[playerId] = GetGameTimer() + (tonumber(cfg().TimeOfAnimation) or 10000)

    serviceType = serviceType == 'big_heal' and 'big_heal' or 'small_heal'

    SetTimeout(tonumber(cfg().TimeOfAnimation) or 10000, function()
        if not SEED.GetPlayer(target.source) or m.Distance(playerId, target.source) > 5.0 then
            return
        end

        local statuses = Modules.Get('statuses-gta5')
        if statuses then
            statuses:EmitClient('healHealth', target.source, serviceType == 'small_heal' and 50 or nil)
        end

        local amount = (cfg().Bills or {})[serviceType]
        local billing = Modules.Get('billing-gta5')

        if amount and amount > 0 and billing and billing.SendPermanentBill and society then
            pcall(billing.SendPermanentBill, target, {
                societyId = society.id,
                societyName = society.name,
                societyLogoUrl = society.logoUrl,
                schemaName = SCHEMA,
                items = { { label = serviceType == 'small_heal' and 'Petits soins' or 'Soins importants', quantity = 1, unitPrice = amount } },
                location = 'Intervention des pompiers',
                authorName = society.name,
            })
        end
    end)

    reply(nil)
end)

SEED.On('player:dropped', function(player)
    if player then
        actionAt[player.source] = nil
    end
end)

SEED.On('jobsbuilder:serviceChanged', function(player, _, inService, schema)
    if schema == SCHEMA and inService then
        m:EmitClient('firefighter:updateCalls', player.source, {})
    end
end)

IO.Info('jobsbuilder: firefighter server ready')
