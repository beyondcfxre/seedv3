local m = Modules.Get('bank-heists-gta5')

if not m then
    return
end

local CFG = m:CFG()

local NODE_TYPE <const> = 'bank-heists'
local CARD_ITEM <const> = 'bank_vault_card'
local ITEMS_NEEDED <const> = { { CARD_ITEM, 1 } }
local CASH_MODEL <const> = `h4_prop_h4_cash_stack_01a`
local BAG_MODEL <const> = `hei_p_m_bag_var22_arm_s`
local GUARD_MODEL <const> = `s_m_m_prisguard_01`

local DOOR_MODEL_NAMES <const> = {
    'v_ilev_gb_vauldr', 'hei_prop_heist_sec_door', 'v_ilev_cbankvaulgate02', 'v_ilev_bk_vauldoor',
}

local banks = {}
local states = {}
local grabbing = {}
local bags = {}
local grabStartedAt = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function vec3(v)
    return heists().ToVec3(v)
end

local function vec4(v)
    return heists().ToVec4(v)
end

local function publish()
    local value = {}

    for id, state in pairs(states) do
        value[id] = {
            cardScanned = state.cardScanned,
            doorOpened = state.doorOpened,
            cashGrabbed = state.cashGrabbed,
            cashObjectNet = state.cashObjectNet,
        }
    end

    GlobalState.BankHeists = value
end

local function near(playerId, coords, distance)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or not coords then
        return false
    end

    return #(GetEntityCoords(ped) - coords) <= distance
end

local function deleteEntity(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function spawnObject(model, coords, heading)
    local entity = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, true, true, false)
    local timeout = GetGameTimer() + 3000

    while (not entity or entity == 0 or not DoesEntityExist(entity)) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    if heading then
        SetEntityHeading(entity, heading + 0.0)
    end

    FreezeEntityPosition(entity, true)
    return entity
end

local function startBank(nodeId)
    local bank = banks[nodeId]
    if not bank then
        return
    end

    deleteEntity(bank.cash)

    local cashCoords = vec4(bank.node.cashCoords)
    local cash = cashCoords and spawnObject(CASH_MODEL, cashCoords, cashCoords.w)
    bank.cash = cash

    states[nodeId] = {
        cardScanned = false,
        doorOpened = false,
        cashGrabbed = false,
        cashObjectNet = cash and NetworkGetNetworkIdFromEntity(cash) or nil,
    }

    publish()
end

local function resetBank(nodeId)
    local bank = banks[nodeId]
    if bank then
        deleteEntity(bank.cash)
        bank.cash = nil
    end

    states[nodeId] = nil

    for playerId, id in pairs(grabbing) do
        if id == nodeId then
            grabbing[playerId] = nil
        end
    end

    publish()
end

local function registerNode(node)
    local nodeId = node.nodeId or node.id
    local h = heists()
    local start = vec4(node.startPedCoords)

    if not h or not h.Heist or not start then
        return
    end

    local rewardMin = tonumber(node.rewardMin) or 200000
    local rewardMax = math.max(rewardMin, tonumber(node.rewardMax) or rewardMin)

    local contract = {
        group = 'bank_heist',
        name = i18n('bank_heist'),
        rating = 4,
        minPlayers = 3,
        items = ITEMS_NEEDED,
        description = 'bank_heists_contract_desc',
        adminCoords = function() return start end,
        payout = function() return { min = rewardMin, max = rewardMax } end,
    }

    local heist = h.Heist('bank_heist_' .. nodeId, node.label or i18n('bank_heist'), nil, {
        ['start'] = {
            ped = { coords = start, model = GUARD_MODEL, scenario = 'WORLD_HUMAN_GUARD_STAND' },
        },
    }, (CFG.NextLaunchDelayMinutes or 180) * 60 * 1000, CFG.MinCopsToStart or 0, ITEMS_NEEDED, contract, CFG)

    if not heist then
        return
    end

    banks[nodeId] = { node = node, heist = heist }

    heist:on('serverStarted', function()
        startBank(nodeId)
    end)

    heist:on('shouldRegenerate', function()
        resetBank(nodeId)
    end)
end

local function unregisterNode(nodeId)
    local bank = banks[nodeId]
    if not bank then
        return
    end

    resetBank(nodeId)

    if bank.heist then
        bank.heist:Destroy()
    end

    banks[nodeId] = nil
end

local ERR_NO_CARD <const> = 0x2

m:OnNetCb('scanCard', function(playerId, reply, nodeId)
    local player = SEED.GetPlayer(playerId)
    local bank = banks[nodeId]
    local state = states[nodeId]

    if not player or not bank or not state or state.cardScanned then
        return reply(0x1)
    end

    if not near(playerId, vec3(bank.node.cardCoords), 3.0) then
        return reply(0x1)
    end

    if player:GetItemCount(CARD_ITEM) < 1 then
        return reply(ERR_NO_CARD)
    end

    player:RemoveItem(CARD_ITEM, 1)
    state.cardScanned = true
    publish()

    reply(nil)

    SEED.SetTimeout((CFG.VaultOpeningDelay or 480) * 1000, function()
        if states[nodeId] ~= state then
            return
        end

        state.doorOpened = true
        publish()

        m:EmitClient('openDoor', -1, nodeId)
    end)
end)

m:OnNetCb('createBagObject', function(playerId, reply)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 then
        return reply(0)
    end

    deleteEntity(bags[playerId])

    local coords = GetEntityCoords(ped)
    local bag = spawnObject(BAG_MODEL, vector3(coords.x, coords.y, coords.z - 3.0))
    if not bag then
        return reply(0)
    end

    FreezeEntityPosition(bag, false)
    bags[playerId] = bag

    reply(NetworkGetNetworkIdFromEntity(bag))
end)

m:OnNet('deleteGrabbingBag', function(playerId)
    deleteEntity(bags[playerId])
    bags[playerId] = nil
end)

m:OnNetCb('startedCashGrabbing', function(playerId, reply, nodeId)
    local bank = banks[nodeId]
    local state = states[nodeId]

    if not bank or not state or not state.doorOpened or state.cashGrabbed then
        return reply(false)
    end

    for otherId, id in pairs(grabbing) do
        if id == nodeId and otherId ~= playerId then
            return reply(false)
        end
    end

    if not near(playerId, vec3(bank.node.grabCoords), 3.0) then
        return reply(false)
    end

    grabbing[playerId] = nodeId
    grabStartedAt[playerId] = GetGameTimer()
    reply(true)
end)

m:OnNet('stopCashGrabbing', function(playerId)
    local nodeId = grabbing[playerId]
    local startedAt = grabStartedAt[playerId]
    grabStartedAt[playerId] = nil
    grabbing[playerId] = nil

    local bank = nodeId and banks[nodeId]
    local state = nodeId and states[nodeId]
    local player = SEED.GetPlayer(playerId)

    if not bank or not state or state.cashGrabbed or not player or not startedAt or GetGameTimer() - startedAt < 8000 or not near(playerId, vec3(bank.node.grabCoords), 6.0) then
        return
    end

    state.cashGrabbed = true
    publish()

    local rewardMin = math.floor(tonumber(bank.node.rewardMin) or 200000)
    local rewardMax = math.max(rewardMin, math.floor(tonumber(bank.node.rewardMax) or rewardMin))
    local amount = math.random(rewardMin, rewardMax)

    local h = heists()
    h.PayReward(player, amount, 'bank_heist')
    h.RewardActivityInfluence(player, vec3(bank.node.grabCoords), CFG.InfluencePoints)

    player:Notify(i18n('bank_heists_collected', SEED.LocalizeCurrency and SEED.LocalizeCurrency(amount, 'black_cash', true) or tostring(amount)))

    local cash = bank.cash
    bank.cash = nil
    SEED.SetTimeout(5000, function()
        deleteEntity(cash)
    end)
end)

SEED.On('player:dropped', function(player)
    grabbing[player.source] = nil
    grabStartedAt[player.source] = nil
    deleteEntity(bags[player.source])
    bags[player.source] = nil
end)

local function registerCard()
    if SEED.GetItem(CARD_ITEM) or not SEED.RegisterItem then
        return
    end

    SEED.RegisterItem(CARD_ITEM, i18n('bank_heists_item_card'), {
        category = 'tool',
        icon = CARD_ITEM,
        weight = 0.05,
        description = i18n('bank_heists_item_card_desc'),
    })
end

local function doorModelName(model)
    if rawtype(model) == 'string' then
        return model
    end

    for _, name in ipairs(DOOR_MODEL_NAMES) do
        if joaat(name) == model or (joaat(name) & 0xFFFFFFFF) == (model & 0xFFFFFFFF) then
            return name
        end
    end

    return 'v_ilev_gb_vauldr'
end

m:OnStart(function()
    registerCard()

    local h = heists()
    if not h then
        IO.Warn('bank-heists-gta5: heists-handler-gta5 missing')
        return
    end

    GlobalState.BankHeists = {}

    h.SeedEditorNodes('bankHeists', 'Braquages de banques', NODE_TYPE, function()
        local list = {}

        for index, bank in ipairs(CFG.BankHeists or {}) do
            list[#list + 1] = {
                label = ('Banque Fleeca %d'):format(index),
                values = {
                    label = ('Banque Fleeca %d'):format(index),
                    startPedCoords = h.PlainCoords(bank.startPedCoords),
                    cardCoords = h.PlainCoords(bank.cardCoords),
                    grabCoords = h.PlainCoords(bank.grabCoords),
                    cashCoords = h.PlainCoords(bank.cashCoords),
                    doorModel = doorModelName(bank.door and bank.door.model),
                    doorCoords = h.PlainCoords(bank.door and bank.door.coords),
                    rewardMin = bank.reward and bank.reward.min,
                    rewardMax = bank.reward and bank.reward.max,
                },
            }
        end

        return list
    end)

    h.WatchEditorNodes(NODE_TYPE, registerNode, unregisterNode)
end)
