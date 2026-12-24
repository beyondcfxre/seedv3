local m = Modules.Get('drugs-selling-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()
local VARS <const> = CFG.variables or {}

local COLLECTION <const> = 'drug_networks'
local MAX_MESSAGES <const> = 60
local TICK_MS <const> = 5000
local MEETING_DISTANCE <const> = 3.0
local SAMPLE_COOLDOWN_MS <const> = 8000

local networks = {}
local sampleCooldowns = {}
local busyPeds = {}

local function now()
    return os.time()
end

local function drugsMod()
    return Modules.Get('drugs-gta5')
end

local function npcsMod()
    return Modules.Get('npcs')
end

local function getDrug(drugId)
    local mod = drugsMod()
    return mod and mod.GetDrug and mod.GetDrug(drugId) or nil
end

local function scaleEarning(amount)
    local economy = Modules.Get('economy')

    if economy and economy.SA and economy.AT then
        local ok, scaled = pcall(economy.SA, amount, economy.AT.ILLEGAL_EARNINGS)
        if ok and tonumber(scaled) then
            return math.floor(scaled)
        end
    end

    return math.floor(amount)
end

local function randomBetween(range, fallbackMin, fallbackMax)
    local min = tonumber(range and range.min) or fallbackMin
    local max = tonumber(range and range.max) or fallbackMax
    return math.random(math.floor(min), math.floor(math.max(min, max)))
end

local function messageType(baseType)
    local variants = m.TranslationKeys and m.TranslationKeys[baseType] or 1
    return ('%s_%d'):format(baseType, math.random(1, math.max(1, variants)))
end

local function levelOf(xp)
    local levels = CFG.networkLevels or { 0 }
    local level = 1

    for i = 1, #levels do
        if xp >= levels[i] then
            level = i
        end
    end

    return level
end

local function playerCoords(player)
    local ped = GetPlayerPed(player.source)
    if not ped or ped == 0 then
        return nil
    end

    return GetEntityCoords(ped)
end

local function policePlayers()
    local list = {}

    for _, player in pairs(SEED.GetPlayers()) do
        local character = player:GetCharacter()

        for _, society in ipairs(character and character.societies or {}) do
            local schema = society.extra and society.extra.SchemaName
            if society.isPolice or schema == 'police' then
                list[#list + 1] = player
                break
            end
        end
    end

    return list
end

local function alertPolice(coords)
    for _, cop in ipairs(policePlayers()) do
        m:EmitClient('drugSaleAlert', cop.source, coords)
    end
end

local function payDirty(player, amount)
    if amount <= 0 then
        return
    end

    local currency = VARS.cashItem or 'black_cash'

    if GlobalCFG.Currencies and GlobalCFG.Currencies[currency] then
        player:AddCurrency(currency, amount, 'drug_sale')
    else
        player:AddItem(currency, amount)
    end
end

local function loadNetwork(characterId)
    local network = networks[characterId]

    if network then
        return network
    end

    network = DB.Get(COLLECTION, characterId) or {
        characterId = characterId,
        level = 1,
        xp = 0,
        status = true,
        deals = 0,
        customers = {},
        conversations = {},
    }

    network.customers = network.customers or {}
    network.conversations = network.conversations or {}
    network.level = network.level or levelOf(network.xp or 0)
    network.xp = network.xp or 0

    networks[characterId] = network
    return network
end

local function saveNetwork(network)
    DB.Set(COLLECTION, network.characterId, network)
end

local function networkOf(player)
    local characterId = player and player:GetCharacterId()
    return characterId and loadNetwork(tostring(characterId)) or nil
end

local function customersCount(network)
    local count = 0

    for _ in pairs(network.customers) do
        count = count + 1
    end

    return count
end

local function ownerOf(network)
    if not SEED.GetPlayerByCharacterId then
        return nil
    end

    return SEED.GetPlayerByCharacterId(network.characterId)
        or SEED.GetPlayerByCharacterId(tonumber(network.characterId))
end

local function customerClientData(customer)
    return {
        id = customer.id,
        name = customer.name,
        mugshot = customer.mugshot or './assets/img/no-pfp.png',
        satisfaction = math.floor(customer.satisfaction or 50),
        drug = customer.drug,
    }
end

local function conversationClientData(conversation, full)
    local messages = conversation.messages or {}

    return {
        id = conversation.id,
        customerId = conversation.customerId,
        unread = conversation.unread == true,
        messages = full and messages or { messages[#messages] },
    }
end

local function conversationOf(network, customer)
    local id = ('conv_%s'):format(customer.id)
    local conversation = network.conversations[id]

    if conversation then
        return conversation, false
    end

    conversation = { id = id, customerId = customer.id, unread = true, messages = {} }
    network.conversations[id] = conversation

    return conversation, true
end

local function pushMessage(network, customer, baseType, fields)
    local conversation, created = conversationOf(network, customer)
    local message = {
        id = DB.GenerateId(),
        type = messageType(baseType),
        createdAt = now(),
    }

    for key, value in pairs(fields or {}) do
        message[key] = value
    end

    conversation.messages[#conversation.messages + 1] = message

    while #conversation.messages > MAX_MESSAGES do
        table.remove(conversation.messages, 1)
    end

    local isIncoming = baseType:sub(1, 7) ~= 'drug_pl' and baseType ~= m.MessageType.PLAYER_COUNTER_OFFER
    if isIncoming then
        conversation.unread = true
    end

    local owner = ownerOf(network)

    if owner then
        if created or #conversation.messages == 1 then
            m:EmitClient('newConversation', owner.source, {
                conversation = conversationClientData(conversation, true),
                customer = customerClientData(customer),
            })
        else
            m:EmitClient('newMessage', owner.source, conversation.id, message)
        end
    end

    return message
end

local function markDeal(network, customer, messageId, accepted)
    local conversation = conversationOf(network, customer)

    for i = #conversation.messages, 1, -1 do
        local message = conversation.messages[i]

        if message.id == messageId then
            message.dealAccepted = accepted
            break
        end
    end
end

local function changeSatisfaction(network, customer, delta)
    customer.satisfaction = math.max(0, math.min(100, (customer.satisfaction or 50) + delta))

    local owner = ownerOf(network)
    if owner then
        m:EmitClient('newCustomerSatisfaction', owner.source, customer.id, math.floor(customer.satisfaction))
    end
end

local function removeCustomer(network, customerId)
    local customer = network.customers[customerId]

    if customer and customer.meeting then
        local npcs = npcsMod()
        if npcs then
            npcs.RemoveNpc(customer.meeting.npcUid)
        end
    end

    network.customers[customerId] = nil
    network.conversations[('conv_%s'):format(customerId)] = nil

    local owner = ownerOf(network)
    if owner then
        m:EmitClient('removeCustomer', owner.source, customerId)
    end
end

local function addXp(network, amount)
    amount = math.floor(amount)

    if amount <= 0 then
        return
    end

    local levels = CFG.networkLevels or { 0 }
    local oldXp = network.xp or 0
    local oldLevel = network.level or levelOf(oldXp)

    network.xp = oldXp + amount
    network.level = levelOf(network.xp)

    local owner = ownerOf(network)
    if owner then
        local capIndex = math.min(#levels, network.level + 1)
        m:EmitClient('levelUp', owner.source, oldLevel, network.level, oldXp, network.xp, levels[oldLevel] or 0, levels[capIndex] or network.xp)
    end
end

local function setPedState(entity, value)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        Entity(entity).state:set('drugselling', value, true)
    end
end

m:OnNetCb('tryNewCustomer', function(playerId, reply, isMale, model, mugshot, components, pedNetId, itemName)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local mod = drugsMod()

    if not network or not mod then
        return reply(false)
    end

    local drug = mod.GetDrugByItem(itemName)
    if not drug or player:GetItemCount(itemName) < 1 then
        return reply(false)
    end

    if (network.level or 1) < (drug.minNetworkLevel or 1) then
        player:Notify(i18n('drugs_selling_network_too_low'))
        return reply(false)
    end

    local timer = GetGameTimer()
    if sampleCooldowns[playerId] and timer < sampleCooldowns[playerId] then
        player:Notify(i18n('drugs_err_come_back_later'))
        return reply(false)
    end

    local ped = NetworkGetEntityFromNetworkId(tonumber(pedNetId) or 0)
    if not ped or ped == 0 or not DoesEntityExist(ped) or busyPeds[ped] then
        return reply(false)
    end

    local coords = playerCoords(player)
    if coords and #(coords - GetEntityCoords(ped)) > 5.0 then
        return reply(false)
    end

    if customersCount(network) >= (VARS.maxCustomersPerNetwork or 8) then
        player:Notify(i18n('drugs_selling_npc_go_away'))
        return reply(false)
    end

    sampleCooldowns[playerId] = timer + SAMPLE_COOLDOWN_MS
    busyPeds[ped] = true
    reply(true)

    CreateThread(function()
        local playerPed = GetPlayerPed(playerId)
        local playerPedNetId = NetworkGetNetworkIdFromEntity(playerPed)

        setPedState(ped, playerPedNetId)
        m:EmitClient('animationPlayer', playerId, 'step1', pedNetId)
        Wait(1500)

        setPedState(ped, 'step2')
        m:EmitClient('animationPlayer', playerId, 'step2', pedNetId)
        Wait(2000)

        setPedState(ped, 'step3')
        m:EmitClient('animationPlayer', playerId, 'step3', pedNetId)
        if not player:RemoveItem(itemName, 1) then
            setPedState(ped, nil)
            busyPeds[ped] = nil
            return
        end

        Wait(2000)

        setPedState(ped, 'step4')
        m:EmitClient('animationPlayer', playerId, 'step4', pedNetId)
        Wait(2000)

        setPedState(ped, 'step5')
        busyPeds[ped] = nil

        local isFirst = customersCount(network) == 0
        local acceptChance = isFirst and (VARS.chanceForFirstCustomerToAccept or 0.7) or (VARS.chanceForOtherCustomersToAccept or 0.5)
        local copsChance = isFirst and (VARS.chanceForFirstCustomerToCallCops or 0.1) or (VARS.chanceForOtherCustomersToCallCops or 0.15)

        if math.random() > acceptChance then
            player:Notify(i18n('drugs_selling_sample_bad'))

            if math.random() < copsChance and coords then
                alertPolice(coords)
            end

            return
        end

        local customerId = DB.GenerateId()
        local customer = {
            id = customerId,
            name = m.GenerateName(isMale == true),
            mugshot = type(mugshot) == 'string' and #mugshot < 200000 and mugshot or nil,
            isMale = isMale == true,
            model = (type(model) == 'string' or type(model) == 'number') and model or nil,
            components = type(components) == 'table' and components or nil,
            drug = drug.id,
            satisfaction = 50,
            createdAt = now(),
            lastActivityAt = now(),
            nextDealAt = now() + (VARS.timeForFirstDeal or 60),
        }

        network.customers[customerId] = customer
        addXp(network, drug.xpPerUnit or 10)

        player:Notify(i18n('drugs_selling_sample_good'))

        SetTimeout(((VARS.timeForIntroduction or 15) * 1000), function()
            if network.customers[customerId] then
                pushMessage(network, customer, m.MessageType.CUSTOMER_ADHESION)
                saveNetwork(network)
            end
        end)

        saveNetwork(network)
    end)
end)

local function proposeDeal(network, customer)
    local drug = getDrug(customer.drug)
    if not drug then
        return
    end

    local bulk = customer.isBulk == true
    local amount = math.random(drug.minAmount or 1, drug.maxAmount or 3)

    if bulk then
        amount = amount * (VARS.bulkCustomerDealAmountMultiplier or 10)
    end

    local fairPrice = scaleEarning((drug.basePrice or 1000) * amount)
    local factor = 0.8 + 0.25 * ((customer.satisfaction or 50) / 100)
    local price = math.max(1, math.floor(fairPrice * factor))

    local message = pushMessage(network, customer, bulk and m.MessageType.BULK_CUSTOMER_DEAL or m.MessageType.CUSTOMER_DEAL, {
        dealDrug = drug.label or drug.id,
        dealAmount = amount,
        dealPrice = price,
        fairPrice = fairPrice,
    })

    customer.pendingDeal = {
        messageId = message.id,
        drug = drug.id,
        amount = amount,
        price = price,
        fairPrice = fairPrice,
        expiresAt = now() + (VARS.timeToAnswerDeal or 300),
    }

    network.nextProposalAt = now() + randomBetween(VARS.networkDealProposalCooldown, 120, 210)
end

local function meetingSpot(player)
    local origin = playerCoords(player) or vector3(0.0, 0.0, 0.0)
    local worldEditor = Modules.Get('world-editor')
    local candidates = {}

    if worldEditor and worldEditor.GetNodesOfType then
        for _, node in ipairs(worldEditor.GetNodesOfType('drug-generators')) do
            if not node.nodeDisabled then
                for _, pos in ipairs(node.positions or {}) do
                    local spot = vector3(pos.x, pos.y, pos.z)
                    local distance = #(spot - origin)

                    if distance > 100.0 and distance < 1500.0 then
                        candidates[#candidates + 1] = { spot = spot, heading = pos.w or 0.0 }
                    end
                end
            end
        end
    end

    if #candidates > 0 then
        local pick = candidates[math.random(1, #candidates)]
        return pick.spot, pick.heading
    end

    return origin + vector3(4.0, 4.0, 0.0), 0.0
end

local function startMeeting(network, customer, price, player)
    local deal = customer.pendingDeal
    local spot, heading = meetingSpot(player)
    local npcUid = ('drugcustomer:%s'):format(customer.id)

    customer.pendingDeal = nil
    customer.meeting = {
        drug = deal.drug,
        amount = deal.amount,
        price = price,
        coords = { x = spot.x, y = spot.y, z = spot.z },
        npcUid = npcUid,
        expiresAt = now() + (VARS.timeToHonorDeal or 360),
    }

    local npcs = npcsMod()
    if npcs then
        npcs.AddNpc(npcUid, {
            model = (type(customer.model) == 'string' and GetHashKey(customer.model)) or tonumber(customer.model) or `a_m_y_stwhi_01`,
            coords = spot,
            heading = heading,
            name = customer.name,
            components = customer.components,
        })
    end

    return spot
end

local function endMeeting(network, customer)
    local meeting = customer.meeting
    customer.meeting = nil

    if meeting then
        local npcUid = meeting.npcUid
        SetTimeout(6000, function()
            local npcs = npcsMod()
            if npcs then
                npcs.RemoveNpc(npcUid)
            end
        end)
    end

    customer.nextDealAt = now() + randomBetween(VARS.timeBetweenCustomerDeals, 660, 840)
end

local function resolveDeal(playerId, customerId)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local customer = network and network.customers[customerId]

    if not customer or not customer.pendingDeal then
        return nil
    end

    return player, network, customer
end

m:OnNetCb('acceptDeal', function(playerId, reply, customerId)
    local player, network, customer = resolveDeal(playerId, customerId)

    if not customer then
        return reply(false)
    end

    local deal = customer.pendingDeal
    markDeal(network, customer, deal.messageId, true)
    pushMessage(network, customer, m.MessageType.PLAYER_ACCEPT)

    local spot = startMeeting(network, customer, deal.price, player)
    pushMessage(network, customer, m.MessageType.CUSTOMER_ACCEPT, { gps = { x = spot.x, y = spot.y, z = spot.z } })

    saveNetwork(network)
    reply(true)
end)

m:OnNetCb('refuseDeal', function(playerId, reply, customerId)
    local _, network, customer = resolveDeal(playerId, customerId)

    if not customer then
        return reply(false)
    end

    markDeal(network, customer, customer.pendingDeal.messageId, false)
    customer.pendingDeal = nil

    pushMessage(network, customer, m.MessageType.PLAYER_REFUSAL)
    pushMessage(network, customer, m.MessageType.CUSTOMER_REFUSAL_RESPONSE)

    customer.nextDealAt = now() + randomBetween(VARS.timeBetweenCustomerDeals, 660, 840)
    saveNetwork(network)
    reply(true)
end)

m:OnNetCb('counterOffer', function(playerId, reply, customerId, offer)
    local player, network, customer = resolveDeal(playerId, customerId)
    offer = math.floor(tonumber(offer) or 0)

    if not customer or offer <= 0 then
        return reply(false)
    end

    local deal = customer.pendingDeal
    local fairPrice = deal.fairPrice or deal.price

    pushMessage(network, customer, m.MessageType.PLAYER_COUNTER_OFFER, {
        dealDrug = (getDrug(deal.drug) or {}).label or deal.drug,
        dealAmount = deal.amount,
        dealPrice = offer,
        fairPrice = fairPrice,
    })

    local ratio = offer / math.max(1, fairPrice)
    local chance = 1.0

    if ratio > 1.0 then
        chance = math.max(0.0, 1.0 - (ratio - 1.0) * 2.5) * (0.5 + (customer.satisfaction or 50) / 200)
    end

    if math.random() <= chance then
        markDeal(network, customer, deal.messageId, true)
        local spot = startMeeting(network, customer, offer, player)
        pushMessage(network, customer, m.MessageType.CUSTOMER_COUNTER_ACCEPT, { gps = { x = spot.x, y = spot.y, z = spot.z } })
        saveNetwork(network)
        return reply(true)
    end

    markDeal(network, customer, deal.messageId, false)
    customer.pendingDeal = nil
    changeSatisfaction(network, customer, (VARS.customerSatisfactionPercentDecrease or -12) / 2)
    pushMessage(network, customer, m.MessageType.CUSTOMER_COUNTER_REFUSAL)
    customer.nextDealAt = now() + randomBetween(VARS.timeBetweenCustomerDeals, 660, 840)

    saveNetwork(network)
    reply(false)
end)

local function completeMeeting(player, network, customer)
    local meeting = customer.meeting
    local drug = getDrug(meeting.drug)

    if not drug then
        endMeeting(network, customer)
        return
    end

    if player:GetItemCount(drug.item) < meeting.amount then
        player:Notify(i18n('drugs_selling_npc_no_product'))
        changeSatisfaction(network, customer, VARS.customerSatisfactionPercentDecrease or -12)
        pushMessage(network, customer, m.MessageType.CUSTOMER_REFUSAL)
        endMeeting(network, customer)
        return
    end

    if not player:RemoveItem(drug.item, meeting.amount) then
        return
    end

    m:EmitClient('animationPlayer', player.source, 'selling', nil)
    m:EmitClient('rotatePed', player.source, meeting.npcUid)

    local price = meeting.price
    local coords = vector3(meeting.coords.x, meeting.coords.y, meeting.coords.z)

    payDirty(player, price)
    addXp(network, (drug.xpPerUnit or 10) * meeting.amount)
    changeSatisfaction(network, customer, VARS.customerSatisfactionPercentIncrease or 18)

    network.deals = (network.deals or 0) + 1
    customer.lastActivityAt = now()
    player:Notify(i18n('drugs_selling_npc_done'))

    if network.deals >= (VARS.minDealsToCallCopsOnSale or 5) and math.random() < (VARS.chanceForCustomerToCallCopsOnSale or 0.05) then
        alertPolice(coords)
    end

    endMeeting(network, customer)
end

local function tickNetwork(network, player)
    local time = now()
    local changed = false
    local coords = playerCoords(player)

    for customerId, customer in pairs(network.customers) do
        local inactiveHours = (time - (customer.lastActivityAt or time)) / 3600
        if inactiveHours >= 1 then
            changeSatisfaction(network, customer, (VARS.customerSatisfactionPercentDecreaseInactive or -0.8) * math.floor(inactiveHours))
            customer.lastActivityAt = time
            changed = true
        end

        if customer.pendingDeal and time >= customer.pendingDeal.expiresAt then
            markDeal(network, customer, customer.pendingDeal.messageId, false)
            customer.pendingDeal = nil
            changeSatisfaction(network, customer, VARS.customerSatisfactionPercentDecrease or -12)
            pushMessage(network, customer, m.MessageType.CUSTOMER_REFUSAL)
            customer.nextDealAt = time + randomBetween(VARS.timeBetweenCustomerDeals, 660, 840)
            changed = true
        elseif customer.meeting then
            local meeting = customer.meeting
            local spot = vector3(meeting.coords.x, meeting.coords.y, meeting.coords.z)

            if coords and #(coords - spot) <= MEETING_DISTANCE then
                completeMeeting(player, network, customer)
                changed = true
            elseif time >= meeting.expiresAt then
                changeSatisfaction(network, customer, VARS.customerSatisfactionPercentDecrease or -12)
                pushMessage(network, customer, m.MessageType.CUSTOMER_REFUSAL)
                endMeeting(network, customer)
                changed = true
            end
        elseif network.status ~= false
            and time >= (customer.nextDealAt or 0)
            and time >= (network.nextProposalAt or 0) then
            proposeDeal(network, customer)
            changed = true
        end

        if network.customers[customerId] and (customer.satisfaction or 50) <= 0 then
            pushMessage(network, customer, m.MessageType.CUSTOMER_BYE)
            removeCustomer(network, customerId)
            changed = true
        end
    end

    if changed then
        saveNetwork(network)
    end
end

CreateThread(function()
    while true do
        Wait(TICK_MS)

        for _, player in pairs(SEED.GetPlayers()) do
            local characterId = player:GetCharacterId()
            local network = characterId and networks[tostring(characterId)]

            if network then
                local ok, err = pcall(tickNetwork, network, player)
                if not ok then
                    IO.Warn(('drugs-selling: tick failed for %s: %s'):format(tostring(characterId), tostring(err)))
                end
            end
        end
    end
end)

m:OnNetCb('fetchCustomers', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local list = {}

    for _, customer in pairs(network and network.customers or {}) do
        list[#list + 1] = customerClientData(customer)
    end

    reply(list)
end)

m:OnNetCb('fetchConversations', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local list = {}

    for _, conversation in pairs(network and network.conversations or {}) do
        if #(conversation.messages or {}) > 0 then
            list[#list + 1] = conversationClientData(conversation, false)
        end
    end

    reply(list)
end)

m:OnNetCb('getConversationMessages', function(playerId, reply, conversationId)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local conversation = network and network.conversations[conversationId]

    if not conversation then
        return reply({})
    end

    conversation.unread = false
    reply(conversation.messages or {})
end)

m:OnNetCb('deleteConversation', function(playerId, reply, conversationId)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)
    local conversation = network and network.conversations[conversationId]

    if not conversation then
        return reply(false)
    end

    conversation.messages = {}
    saveNetwork(network)
    reply(true)
end)

m:OnNetCb('deleteCustomer', function(playerId, reply, customerId)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)

    if not network or not network.customers[customerId] then
        return reply(false)
    end

    removeCustomer(network, customerId)
    saveNetwork(network)
    reply(true)
end)

m:OnNetCb('getNetworkStatus', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)

    reply(network ~= nil and network.status ~= false)
end)

m:OnNetCb('setNetworkStatus', function(playerId, reply, status)
    local player = SEED.GetPlayer(playerId)
    local network = player and networkOf(player)

    if not network then
        return reply(false)
    end

    network.status = status == true
    saveNetwork(network)
    reply(true)
end)

local function isStaff(playerId)
    local player = SEED.GetPlayer(playerId)
    local admin = Modules.Get('admin')

    if not player then
        return false
    end

    if player:IsOwner() then
        return true
    end

    return admin ~= nil and admin.HasPermission ~= nil and admin.HasPermission(player, 'access_players_list')
end

m:OnNetCb('getPlayerDrugNetwork', function(playerId, reply, targetServerId)
    if not isStaff(playerId) then
        return reply(nil)
    end

    local target = SEED.GetPlayer(tonumber(targetServerId) or -1)
    local network = target and networkOf(target)

    if not network then
        return reply(nil)
    end

    reply({ playerServerId = targetServerId, level = network.level or 1, xp = network.xp or 0 })
end)

m:OnNetCb('updatePlayerNetwork', function(playerId, reply, targetServerId, level, xp)
    if not isStaff(playerId) then
        return reply(false)
    end

    local target = SEED.GetPlayer(tonumber(targetServerId) or -1)
    local network = target and networkOf(target)
    local maxLevel = #(CFG.networkLevels or { 0 })

    level = math.floor(tonumber(level) or 0)
    xp = math.floor(tonumber(xp) or -1)

    if not network or level < 1 or level > maxLevel or xp < 0 then
        return reply(false)
    end

    network.level = level
    network.xp = xp
    saveNetwork(network)

    m:EmitClient('setNetworkLevel', target.source, level)
    reply(true)
end)

local function onCharacterReady(player)
    local network = networkOf(player)

    if network then
        m:EmitClient('setNetworkLevel', player.source, network.level or 1)
    end
end

SEED.On('player:characterSelected', function(player)
    onCharacterReady(player)
end)

SEED.On('player:positionReady', function(player)
    onCharacterReady(player)
end)

SEED.On('player:dropped', function(player)
    sampleCooldowns[player.source] = nil

    local characterId = player:GetCharacterId()
    local network = characterId and networks[tostring(characterId)]

    if not network then
        return
    end

    for _, customer in pairs(network.customers) do
        if customer.meeting then
            local npcs = npcsMod()
            if npcs then
                npcs.RemoveNpc(customer.meeting.npcUid)
            end

            customer.meeting = nil
            customer.nextDealAt = now() + 60
        end
    end

    saveNetwork(network)
    networks[tostring(characterId)] = nil
end)

CreateThread(function()
    Wait(5000)

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() then
            onCharacterReady(player)
        end
    end
end)

m:OnStart(function()
    IO.Debug('drugs-selling-gta5: server ready')
end)
