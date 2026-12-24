--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

local SCHEMA <const> = 'ambulance'
local REVIVE_PLAYER <const> = 1

local function cfg()
    return s:Get('cfg') or {}
end

local function medicOf(playerId, jobId, inService)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return nil
    end

    local entry, society = m.CheckJob(player, jobId, SCHEMA, inService ~= false)

    if not entry then
        return nil
    end

    return player, entry, society
end

local function targetNear(playerId, targetId, maxDistance)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not target or not target:GetCharacter() or target.source == playerId then
        return nil
    end

    if m.Distance(playerId, target.source) > (maxDistance or 5.0) then
        return nil
    end

    return target
end

local function isDead(playerId)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and GetEntityHealth(ped) <= 0
end

local hospitals = {}

local function vec(value)
    if type(value) == 'table' and type(value.x) == 'number' then
        return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
    end

    return nil
end

local function refreshHospitals()
    local editor = Modules.Get('world-editor')
    local list = {}

    for id, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == SCHEMA and not record.disabled then
            local values = record.values or {}
            local outside = vec(values.hospitalOutside)

            if outside then
                list[#list + 1] = {
                    id = id,
                    societyId = values.societyId,
                    outside = outside,
                    inside = vec(values.hospitalInside),
                    healerNpc = values.healerNpc,
                    pharmacyNpc = values.pharmacyNpc,
                }
            end
        end
    end

    hospitals = list

    local shared = {}
    for i = 1, #list do
        shared[i] = { id = list[i].id, outside = list[i].outside, inside = list[i].inside }
    end

    GlobalState.Hospitals = shared
end

local function hospitalById(id)
    for i = 1, #hospitals do
        if hospitals[i].id == id then
            return hospitals[i]
        end
    end

    return nil
end

local function closestHospital(coords)
    local best, bestDistance = nil, math.huge

    for i = 1, #hospitals do
        local distance = #(hospitals[i].outside - coords)

        if distance < bestDistance then
            best, bestDistance = hospitals[i], distance
        end
    end

    return best, bestDistance
end

CreateThread(function()
    GlobalState.Hospitals = GlobalState.Hospitals or {}

    local editor = Modules.Get('world-editor')
    while not editor or not editor.Store or not editor.Store.ready do
        Wait(500)
        editor = Modules.Get('world-editor')
    end

    while true do
        refreshHospitals()
        Wait(60000)
    end
end)

SEED.On('worldEditor:nodesChanged', function()
    refreshHospitals()
end)

local downSince = {}

CreateThread(function()
    while true do
        Wait(1000)

        for _, player in pairs(SEED.GetPlayers()) do
            local id = player.source

            if player:GetCharacter() then
                if isDead(id) then
                    if not downSince[id] then
                        downSince[id] = GetGameTimer()
                        SEED.Emit('ambulance:playerDown', player)
                    end
                elseif downSince[id] then
                    downSince[id] = nil
                end
            end
        end
    end
end)

function s.GetDownTime(playerId)
    local since = downSince[playerId]
    return since and (GetGameTimer() - since) or nil
end

local function removeWeaponsAfterDeath(player)
    if not cfg().RemoveWeaponsAfterRPDeath then
        return
    end

    local inventory = Modules.Get('inventory')
    local character = player:GetCharacter()

    if not inventory or not inventory.GetInventory or not character then
        return
    end

    local invId = inventory.GetCharacterInventoryId and inventory.GetCharacterInventoryId(player)
    local inv = invId and inventory.GetInventory(invId)

    if not inv or not inv.items then
        return
    end

    local licensed = character.extra and character.extra.licenses and character.extra.licenses.weapon ~= nil
    local keep = {}

    if licensed then
        for _, keptGroup in ipairs(cfg().DontRemoveWeaponsGroupsWithLicense or {}) do
            keep[tostring(keptGroup):lower()] = true
        end
    end

    local toRemove = {}

    for _, item in pairs(inv.items) do
        local def = SEED.GetItem and SEED.GetItem(item.name) or nil
        local category = item.category or (def and def.category)
        local canRemove = item.canRemove ~= false and (not def or def.canRemove ~= false)
        local group = def and def.weaponGroup and tostring(def.weaponGroup):lower() or nil

        if category == 'weapon' and canRemove and not (group and keep[group]) then
            toRemove[#toRemove + 1] = { name = item.name, amount = item.amount or 1 }
        end
    end

    for i = 1, #toRemove do
        pcall(inventory.RemoveItemFromCharacter, player, toRemove[i].name, toRemove[i].amount)
    end
end

local function respawnCoordsOf(playerId)
    local hospital = closestHospital(m.PlayerCoords(playerId))
    return hospital and hospital.outside or nil
end

m:OnNetCb('ambulance:removeItemsAfterRPDeath', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return reply(nil)
    end

    local down = s.GetDownTime(playerId)

    if not down then
        return reply(nil)
    end

    local allowAfter = tonumber(cfg().AllowRespawn) or 0

    if down and down + 5000 < allowAfter then
        return reply(false, down)
    end

    removeWeaponsAfterDeath(player)

    local character = player:GetCharacter()
    character.markedAsDeadOnLoad = nil
    character.timeDownMs = nil

    downSince[playerId] = nil
    s.StopDistress(playerId)

    reply(respawnCoordsOf(playerId))
end)

m:OnNetCb('ambulance:autoRespawnPurge', function(playerId, reply)
    downSince[playerId] = nil
    s.StopDistress(playerId)
    reply(true)
end)

SEED.On('player:dropped', function(player)
    local id = player and player.source
    local character = player and player:GetCharacter()

    if id and character and downSince[id] then
        character.markedAsDeadOnLoad = true
        character.timeDownMs = nil
        pcall(SEED.SaveCharacter, character)
    end

    if id then
        downSince[id] = nil
        s.StopDistress(id)
    end
end)

local calls = {}

local function phoneNumberOf(player)
    local character = player:GetCharacter()
    local number = character and (character.phoneNumber or (character.extra and character.extra.phoneNumber))

    return tostring(number or ('ID %d'):format(player.source))
end

local function callsList()
    local list = {}

    for _, call in pairs(calls) do
        if not call.takenBy then
            list[#list + 1] = { phoneNumber = call.phoneNumber, coords = call.coords, emitTime = call.emitTime }
        end
    end

    return list
end

local function forEachMedic(fn)
    for _, member in ipairs(m.GetSchemaMembers(SCHEMA, true)) do
        fn(member)
    end
end

function s.StopDistress(playerId)
    for number, call in pairs(calls) do
        if call.playerId == playerId then
            calls[number] = nil

            forEachMedic(function(member)
                m:EmitClient('ambulance:callRejected', member.source, number, nil)
            end)
        end
    end
end

m:OnNetCb('ambulance:sendDistress', function(playerId, reply, coords)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() or not isDead(playerId) then
        return reply(false)
    end

    coords = m.PlayerCoords(playerId)

    local number = phoneNumberOf(player)
    calls[number] = { phoneNumber = number, coords = coords, emitTime = os.time(), playerId = playerId }

    forEachMedic(function(member)
        m:EmitClient('ambulance:newCall', member.source, number, coords, os.time())
    end)

    reply(true)
end)

m:OnNet('ambulance:stopDistress', function(playerId)
    s.StopDistress(playerId)
end)

m:OnNet('ambulance:takeCall', function(playerId, jobId, phoneNumber)
    local player = medicOf(playerId, jobId)
    local call = calls[tostring(phoneNumber)]

    if not player or not call or call.takenBy then
        return
    end

    call.takenBy = playerId

    local from = { id = playerId, name = m.FullName(player) }

    forEachMedic(function(member)
        m:EmitClient('ambulance:callTaken', member.source, call.phoneNumber, from)
    end)

    if SEED.GetPlayer(call.playerId) then
        m:EmitClient('ambulance:yourCallTaken', call.playerId)
    end
end)

m:OnNet('ambulance:rejectCall', function(playerId, jobId, phoneNumber)
    local player = medicOf(playerId, jobId)
    local call = calls[tostring(phoneNumber)]

    if not player or not call then
        return
    end

    calls[call.phoneNumber] = nil

    local from = { id = playerId, name = m.FullName(player) }

    forEachMedic(function(member)
        m:EmitClient('ambulance:callRejected', member.source, call.phoneNumber, from)
    end)
end)

SEED.On('jobsbuilder:serviceChanged', function(player, societyId, inService, schema)
    if schema == SCHEMA and inService then
        m:EmitClient('ambulance:updateCalls', player.source, callsList())
    end
end)

CreateThread(function()
    while true do
        Wait(10000)

        for number, call in pairs(calls) do
            if not SEED.GetPlayer(call.playerId) or not isDead(call.playerId) then
                calls[number] = nil

                forEachMedic(function(member)
                    m:EmitClient('ambulance:callRejected', member.source, number, nil)
                end)
            end
        end
    end
end)

local pendingRevives = {}
local reviveRewardAt = {}
local restockAt = {}

local function billPatient(target, society, serviceType)
    local amount = (cfg().Bills or {})[serviceType]
    local billing = Modules.Get('billing-gta5')

    if not amount or amount <= 0 or not billing or not billing.SendPermanentBill or not society then
        return
    end

    local labels = { small_heal = 'Petits soins', big_heal = 'Soins importants', revive = 'Réanimation' }

    pcall(billing.SendPermanentBill, target, {
        societyId = society.id,
        societyName = society.name,
        societyLogoUrl = society.logoUrl,
        schemaName = SCHEMA,
        items = { { label = labels[serviceType] or serviceType, quantity = 1, unitPrice = amount } },
        location = 'Intervention médicale',
        authorName = society.name,
    })
end

m:OnNetCb('ambulance:revivePlayer', function(playerId, reply, jobId, targetId, cprOrigin)
    local player, _, society = medicOf(playerId, jobId)
    if not player then
        return reply(0x7)
    end

    local target = targetNear(playerId, targetId, 5.0)
    if not target then
        return reply(0x3)
    end

    if not isDead(target.source) then
        return reply(0x1)
    end

    if type(cprOrigin) ~= 'vector4' then
        local coords = m.PlayerCoords(target.source)
        cprOrigin = vector4(coords.x, coords.y, coords.z, 0.0)
    end

    pendingRevives[playerId] = { target = target.source, societyId = jobId, startedAt = os.time() }

    s.StopDistress(target.source)
    downSince[target.source] = nil

    local medicPed = GetPlayerPed(playerId)
    m:EmitClient('ambulance:revive', target.source, REVIVE_PLAYER, NetworkGetNetworkIdFromEntity(medicPed), cprOrigin)

    billPatient(target, society, 'revive')

    local reward = tonumber(cfg().ReviveReward) or 0
    if reward > 0 and (reviveRewardAt[target.source] or 0) <= os.time() then
        reviveRewardAt[target.source] = os.time() + 300
        player:AddCurrency('cash', reward, 'ambulance_revive')
    end

    local character = target:GetCharacter()
    character.markedAsDeadOnLoad = nil

    reply(nil)
end)

m:OnNetCb('ambulance:cprSuccess', function(playerId, reply)
    local revive = pendingRevives[playerId]

    if not revive or os.time() - revive.startedAt > 120 then
        pendingRevives[playerId] = nil
        return reply(0x1)
    end

    if SEED.GetPlayer(revive.target) then
        m:EmitClient('ambulance:nextCprAnim', revive.target)
    end

    reply(nil)
end)

local HEALS <const> = { small_heal = 50, big_heal = nil }

local function statuses()
    return Modules.Get('statuses-gta5')
end

local function healPlayer(target, amount)
    local mod = statuses()

    if mod and mod.EmitClient then
        mod:EmitClient('healHealth', target.source, amount)
    else
        local ped = GetPlayerPed(target.source)

        if ped ~= 0 and GetEntityHealth(ped) > 0 then
            local max = GetEntityMaxHealth(ped)
            SetEntityHealth(ped, amount and math.min(max, GetEntityHealth(ped) + amount) or max)
        end
    end
end

m:OnNetCb('ambulance:heal', function(playerId, reply, jobId, targetId, serviceType)
    local player, _, society = medicOf(playerId, jobId)
    if not player then
        return reply(0x7)
    end

    local target = targetNear(playerId, targetId, 4.0)
    if not target then
        return reply(0x3)
    end

    if isDead(target.source) then
        return reply(0x1)
    end

    serviceType = serviceType == 'big_heal' and 'big_heal' or 'small_heal'

    local duration = tonumber(cfg().TimeOfAnimation) or 10000

    SetTimeout(duration, function()
        if SEED.GetPlayer(target.source) and m.Distance(playerId, target.source) <= 5.0 and not isDead(target.source) then
            healPlayer(target, HEALS[serviceType])
            billPatient(target, society, serviceType)
        end
    end)

    reply(nil)
end)

m:OnNetCb('ambulance:buyItem', function(playerId, reply, jobId, index)
    local player = medicOf(playerId, jobId)
    if not player then
        return reply(0x7)
    end

    local item = (cfg().RestockItems or {})[tonumber(index)]
    local inventory = Modules.Get('inventory')

    if not item or not inventory or not inventory.AddItemToCharacter then
        return reply(0x1)
    end

    if (restockAt[playerId] or 0) > GetGameTimer() then
        return reply(0xF)
    end

    restockAt[playerId] = GetGameTimer() + 3000

    local ok = inventory.AddItemToCharacter(player, item.value, 1)

    if ok == false then
        return reply(0xF)
    end

    reply(nil)
end)

local function medicOnDutyNear(coords)
    local range = tonumber(cfg().HealerMedicRange) or 0

    if range <= 0 then
        return false
    end

    for _, member in ipairs(m.GetSchemaMembers(SCHEMA, true)) do
        if #(m.PlayerCoords(member.source) - coords) <= range then
            return true
        end
    end

    return false
end

local function isFullHealth(playerId)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and GetEntityHealth(ped) >= GetEntityMaxHealth(ped)
end

m:OnNetCb('ambulance:healerInfo', function(playerId, reply, hospitalId)
    local hospital = hospitalById(hospitalId)
    local coords = hospital and (hospital.inside or hospital.outside) or m.PlayerCoords(playerId)

    reply(nil, {
        price = tonumber(cfg().HealerPrice) or 0,
        medicOnDuty = medicOnDutyNear(coords),
        fullHealth = isFullHealth(playerId),
    })
end)

m:OnNetCb('ambulance:healerHeal', function(playerId, reply, hospitalId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    if not player then
        return reply(0x1)
    end

    local hospital = hospitalById(hospitalId)
    local coords = hospital and (hospital.inside or hospital.outside) or m.PlayerCoords(playerId)

    if medicOnDutyNear(coords) then
        return reply(0xC)
    end

    if isFullHealth(playerId) then
        return reply(0xD)
    end

    local price = tonumber(cfg().HealerPrice) or 0
    local gateway = Modules.Get('payment-gateway-gta5')

    if price > 0 then
        if not gateway or not gateway.Charge or not gateway.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'hospital_healer' }) then
            return reply(0xE)
        end

        if hospital and hospital.societyId and gateway.CreditSociety then
            gateway.CreditSociety(hospital.societyId, price, 'hospital_healer')
        end
    end

    healPlayer(player, nil)
    reply(nil)
end)

m:OnNetCb('ambulance:pharmacyInfo', function(playerId, reply, hospitalId)
    local items = {}
    local inventory = Modules.Get('inventory')

    for index, entry in ipairs(cfg().PharmacyItems or {}) do
        local def = SEED.GetItem and SEED.GetItem(entry.name) or nil

        items[#items + 1] = {
            index = index,
            name = entry.name,
            label = entry.label or (def and def.label) or entry.name,
            price = tonumber(entry.price) or 0,
            health = tonumber(entry.health) or 0,
        }
    end

    reply(nil, items)
end)

m:OnNetCb('ambulance:pharmacyBuy', function(playerId, reply, hospitalId, index, amount, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local entry = (cfg().PharmacyItems or {})[tonumber(index)]
    amount = math.floor(tonumber(amount) or 1)

    if not player or not entry or amount < 1 or amount > 10 then
        return reply(0x1)
    end

    local total = (tonumber(entry.price) or 0) * amount
    local gateway = Modules.Get('payment-gateway-gta5')
    local inventory = Modules.Get('inventory')

    if not inventory or not inventory.AddItemToCharacter then
        return reply(0x1)
    end

    if total > 0 and (not gateway or not gateway.Charge(player, total, tonumber(paymentMethod) or 1, { reason = 'hospital_pharmacy' })) then
        return reply(0x4)
    end

    local ok = inventory.AddItemToCharacter(player, entry.name, amount)

    if ok == false then
        if total > 0 then
            player:AddCurrency('cash', total, 'hospital_pharmacy_refund')
        end

        return reply(0xF)
    end

    local hospital = hospitalById(hospitalId)
    if total > 0 and hospital and hospital.societyId and gateway.CreditSociety then
        gateway.CreditSociety(hospital.societyId, total, 'hospital_pharmacy')
    end

    reply(nil)
end)

m:OnNet('ambulance:spawnHelicopter', function(playerId, jobId)
    local player = medicOf(playerId, jobId)
    if player then
        m.SpawnJobHelicopter(player, jobId, `polmav`, 'EMS')
    end
end)

local function equipmentUnavailable(_, reply)
    reply(0x1)
end

m:OnNetCb('ambulance:push', equipmentUnavailable)
m:OnNetCb('ambulance:take', equipmentUnavailable)
m:OnNetCb('ambulance:stopPush', equipmentUnavailable)
m:OnNetCb('ambulance:takeEquipment', equipmentUnavailable)
m:OnNetCb('ambulance:storeEquipment', function(_, reply)
    reply(0xA, false)
end)

SEED.On('player:dropped', function(player)
    local id = player and player.source
    if not id then
        return
    end

    s.StopDistress(id)
    pendingRevives[id] = nil
    reviveRewardAt[id] = nil
    restockAt[id] = nil

    SetTimeout(0, function()
        downSince[id] = nil
    end)
end)

IO.Info('jobsbuilder: ambulance server ready')
