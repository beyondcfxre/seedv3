--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('airdrop-gta5')
local CFG = m:CFG()

local ERR <const> = m.ERRORS
local REACH_MARGIN <const> = 2.0

local current = nil
local lastId = 0

local function inventoryMod()
    return Modules.Get('inventory')
end

local function illegalMod()
    return Modules.Get('illegal-core-gta5')
end

local function crateInventoryId(id)
    return ('airdrop_crate_%d'):format(id)
end

local function isStaff(player)
    return player ~= nil and (player:HasPermission('give_items') or player:IsOwner())
end

local function organizations()
    local illegal = illegalMod()
    local list = {}

    for _, node in ipairs(illegal and illegal.GetOrganizationNodes and illegal.GetOrganizationNodes() or {}) do
        list[#list + 1] = { id = node.nodeId, label = node.orgLabel or node.nodeId }
    end

    table.sort(list, function(a, b) return tostring(a.label) < tostring(b.label) end)

    return list
end

local function isInvited(player, event)
    if not player then
        return false
    end

    if event.launcher == player:GetCharacterId() then
        return true
    end

    local illegal = illegalMod()
    local orgId = illegal and illegal.GetPlayerOrgId and illegal.GetPlayerOrgId(player)

    return orgId ~= nil and event.organizations[orgId] == true
end

local function recipients(event)
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if isInvited(player, event) then
            list[#list + 1] = player.source
        end
    end

    return list
end

local function elapsedOf(event)
    return GetGameTimer() - event.startedAt
end

local function sendStarted(event, playerId)
    local f = event.flight

    m:EmitClient('started', playerId, event.id, event.center.x, event.center.y, event.radius, f.heading, f.speed, f.altitude, f.before, f.flightMs, elapsedOf(event), event.phase)
end

local function sendDropped(event, playerId)
    local netEvents = Modules.Get('net-event')

    if not netEvents or not event.droppedAt then
        return
    end

    netEvents:EmitClient('airdrop:dropped', playerId, event.id, event.landing.x, event.landing.y, event.landing.z, event.flight.dropMs, event.descentMs, GetGameTimer() - event.droppedAt, event.phase == m.Phase.EMPTIED)
end

local function finish(event, reason)
    if current ~= event then
        return
    end

    current = nil

    for _, playerId in ipairs(recipients(event)) do
        m:EmitClient('ended', playerId, event.id, reason)
    end

    local inventory = inventoryMod()

    for playerId in pairs(event.viewers) do
        m:EmitClient('forceClose', playerId, crateInventoryId(event.id))
    end

    if inventory and inventory.UnregisterInventory then
        pcall(inventory.UnregisterInventory, crateInventoryId(event.id))
    end

    if event.netEvent and event.netEvent.Destroy then
        event.netEvent:Destroy()
    end
end

local function markEmptied(event)
    if event.phase == m.Phase.EMPTIED then
        return
    end

    event.phase = m.Phase.EMPTIED

    for _, playerId in ipairs(recipients(event)) do
        m:EmitClient('emptied', playerId, event.id)
    end

    SetTimeout((CFG.DeleteDelay or 30) * 1000, function()
        finish(event, m.EndReason.EMPTIED)
    end)
end

local function run(event)
    m:Thread(function()
        while current == event and elapsedOf(event) < event.flight.dropMs do
            Wait(250)
        end

        if current ~= event then
            return
        end

        event.phase = m.Phase.DESCENT
        event.droppedAt = GetGameTimer()

        local ne = Modules.Get('net-event')

        if ne then
            event.netEvent = ne.NetEvent(m.NetEventId(event.id), event.center, 0, {}, event.radius + m.SYNC_MARGIN)
        end

        local told = {}

        while current == event do
            if event.phase == m.Phase.DESCENT and GetGameTimer() - event.droppedAt >= event.descentMs then
                event.phase = m.Phase.LANDED
            end

            if event.netEvent then
                local subscribed = {}

                for _, playerId in ipairs(event.netEvent:getSubscribersServerIds()) do
                    subscribed[playerId] = true

                    if not told[playerId] then
                        told[playerId] = true
                        sendDropped(event, playerId)
                    end
                end

                for playerId in pairs(told) do
                    if not subscribed[playerId] then
                        told[playerId] = nil
                    end
                end
            end

            if elapsedOf(event) >= (CFG.MaxDuration or 1800) * 1000 then
                finish(event, m.EndReason.EXPIRED)
                return
            end

            Wait(500)
        end
    end)
end

local launchCooldowns = {}

local function inRange(value, limits)
    value = tonumber(value)
    return value ~= nil and value >= limits.min and value <= limits.max
end

m:OnNetCb('launch', function(playerId, reply, params)
    local player = SEED.GetPlayer(playerId)

    if not isStaff(player) then
        return reply(ERR.NO_PERMISSION)
    end

    if current then
        return reply(ERR.ALREADY_ACTIVE)
    end

    if launchCooldowns[playerId] and GetGameTimer() < launchCooldowns[playerId] then
        return reply(ERR.TOO_MANY_REQUESTS)
    end

    local L = m.Limits

    if type(params) ~= 'table' or type(params.center) ~= 'table' or not tonumber(params.center.x) or not tonumber(params.center.y)
        or not inRange(params.radius, L.radius) or not inRange(params.dropDelay, L.dropDelay) or not inRange(params.descent, L.descent)
        or not inRange(params.altitude, L.altitude) or type(params.items) ~= 'table' or #params.items == 0 or #params.items > L.entries then
        return reply(ERR.INVALID_PARAMS)
    end

    local items = {}

    for _, entry in ipairs(params.items) do
        local amount = math.tointeger(tonumber(type(entry) == 'table' and entry.amount))
        local item = type(entry) == 'table' and type(entry.name) == 'string' and SEED.GetItem(entry.name)

        if not item or not amount or amount < 1 or item.preventStaffGive or (item.staffGiveRequiredPerm and not player:HasPermission(item.staffGiveRequiredPerm)) then
            return reply(ERR.ITEMS_REFUSED)
        end

        items[#items + 1] = { name = entry.name, amount = amount }
    end

    local known, invited, count = {}, {}, 0

    for _, org in ipairs(organizations()) do
        known[org.id] = true
    end

    for _, orgId in ipairs(type(params.organizations) == 'table' and params.organizations or {}) do
        if known[orgId] and not invited[orgId] then
            invited[orgId] = true
            count = count + 1
        end
    end

    if count == 0 then
        return reply(ERR.NO_ORGANIZATIONS)
    end

    local radius = tonumber(params.radius) + 0.0
    local angle, distance = math.random() * 2 * math.pi, math.sqrt(math.random()) * radius * 0.6
    local center = vector3(tonumber(params.center.x) + 0.0, tonumber(params.center.y) + 0.0, tonumber(params.center.z) or 0.0)
    local landing = vector3(center.x + math.cos(angle) * distance, center.y + math.sin(angle) * distance, center.z)
    local flight = m.BuildFlightPath(center.x, center.y, math.random(0, 359) + 0.0, landing, tonumber(params.altitude) + 0.0, math.floor(tonumber(params.dropDelay) * 1000))

    local inventory = inventoryMod()

    if not inventory or not inventory.CreateInventory then
        return reply(ERR.NOT_AVAILABLE)
    end

    lastId = lastId + 1

    local id = lastId
    local inventoryId = crateInventoryId(id)

    pcall(inventory.UnregisterInventory, inventoryId)
    inventory.CreateInventory(inventoryId, { name = 'Caisse largu\195\169e', persist = false, slots = math.max(10, #items) })

    for _, entry in ipairs(items) do
        inventory.AddItemToInventory(inventoryId, entry.name, entry.amount)
    end

    current = {
        id = id,
        launcher = player:GetCharacterId(),
        organizations = invited,
        center = center,
        radius = radius,
        landing = landing,
        flight = flight,
        descentMs = math.floor(tonumber(params.descent) * 1000),
        startedAt = GetGameTimer(),
        phase = m.Phase.FLIGHT,
        viewers = {}
    }

    launchCooldowns[playerId] = GetGameTimer() + 10000

    for _, target in ipairs(recipients(current)) do
        sendStarted(current, target)
    end

    run(current)

    IO.Info(('airdrop-gta5: airdrop %d launched by %s (%d organization(s), %d item(s))'):format(id, player:GetName(), count, #items))

    reply(nil)
end)

local function nearCrate(player, event)
    local coords = player:GetCoords()
    local landing = event.landing

    return coords ~= nil and #(vector2(coords.x, coords.y) - vector2(landing.x, landing.y)) <= (CFG.InteractDistance or 2.5) + REACH_MARGIN
        and math.abs(coords.z - landing.z) < 60.0
end

m:OnNetCb('open', function(playerId, reply, id)
    local player = SEED.GetPlayer(playerId)
    local event = current

    if not player or not event or event.id ~= tonumber(id) or event.phase ~= m.Phase.LANDED then
        return reply(ERR.NOT_AVAILABLE)
    end

    if not isInvited(player, event) then
        return reply(ERR.NOT_INVITED)
    end

    if not nearCrate(player, event) then
        return reply(ERR.TOO_FAR)
    end

    local inventory = inventoryMod()
    local inventoryId = crateInventoryId(event.id)

    if not inventory or not inventory.GetInventoryById(inventoryId) then
        return reply(ERR.NOT_AVAILABLE)
    end

    event.viewers[playerId] = true
    inventory.OpenInventoryFor(playerId, inventoryId)

    reply(nil, inventoryId)
end)

local function take(playerId, id, name, amount)
    local player = SEED.GetPlayer(playerId)
    local event = current
    local inventory = inventoryMod()

    if not player or not event or event.id ~= tonumber(id) or event.phase ~= m.Phase.LANDED or not event.viewers[playerId] or not inventory then
        return
    end

    if type(name) ~= 'string' or not nearCrate(player, event) then
        return
    end

    local inventoryId = crateInventoryId(event.id)
    local available = inventory.GetItemCount(inventoryId, name)

    amount = math.min(math.floor(tonumber(amount) or 0), available)

    if amount < 1 then
        return
    end

    inventory.RemoveItemFromInventory(inventoryId, name, amount)

    if not inventory.AddItemToCharacter(player, name, amount) then
        inventory.AddItemToInventory(inventoryId, name, amount)
        player:Notify('Vous ne pouvez pas porter plus.')
        return
    end

    local inv = inventory.GetInventoryById(inventoryId)

    if not inv or #inv.items == 0 then
        markEmptied(event)
    end
end

m:OnNet('takeItem', function(playerId, id, name, amount)
    take(playerId, id, name, amount)
end)

m:OnNet('dropItem', function(playerId, id, name, amount)
    take(playerId, id, name, amount)
end)

m:OnNet('close', function(playerId, id)
    local event = current

    if event and event.id == tonumber(id) then
        event.viewers[playerId] = nil
    end
end)

local function openMenu(player)
    m:EmitClient('openLaunchMenu', player.source, current ~= nil, organizations())
end

RegisterCommand('airdrop', function(source, args)
    local player = SEED.GetPlayer(source)

    if not isStaff(player) then
        return
    end

    if args[1] == 'stop' then
        if current then
            finish(current, m.EndReason.STOPPED)
            player:Notify('Largage arr\195\170t\195\169.')
        end

        return
    end

    openMenu(player)
end, false)

SEED.On('player:characterSelected', function(player)
    SetTimeout(4000, function()
        local event = current

        if event and SEED.GetPlayer(player.source) and isInvited(player, event) then
            sendStarted(event, player.source)
        end
    end)
end)

AddEventHandler('playerDropped', function()
    if current then
        current.viewers[source] = nil
    end

    launchCooldowns[source] = nil
end)

m:OnStop(function()
    if current then
        finish(current, m.EndReason.STOPPED)
    end
end)
