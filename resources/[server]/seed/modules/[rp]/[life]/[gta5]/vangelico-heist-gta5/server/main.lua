local m = Modules.Get('vangelico-heist-gta5')

if not m then
    return
end

local CFG = m:CFG()

local STORE_NET_EVENT_ID <const> = 'vangelico-store'
local CABINET_DISTANCE <const> = 3.0
local SMASH_RESERVATION <const> = 60 * 1000
local BUYER_DISTANCE <const> = 6.0

local JEWEL_ITEMS <const> = {
    robbed_ring = { label = 'Bague volée', weight = 0.05 },
    robbed_watch = { label = 'Montre volée', weight = 0.1 },
    robbed_gold_necklace = { label = 'Collier en or volé', weight = 0.15 },
}

local gasStartedAt = nil
local cabinets = {}
local smashing = {}
local rewarded = {}
local deadPeds = {}
local storeEvent = nil
local pendingSales = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function isActive()
    local h = heists()
    return h and h.IsHeistActive and h.IsHeistActive('vangelico') or false
end

local function publishCabinets()
    local list = {}

    for i = 1, #(CFG.CabinetsList or {}) do
        list[i] = cabinets[i]
    end

    GlobalState.CabinetsStates = list
end

local function near(playerId, coords, distance)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or not coords then
        return false
    end

    return #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) <= distance
end

local function gasOver()
    return gasStartedAt ~= nil and GetGameTimer() - gasStartedAt >= (CFG.GasDuration or 0) - 1000
end

local function isBroken(index)
    local state = cabinets[index]
    return state == 6 or state == 9 or state == -1
end

local function startStore()
    gasStartedAt = GetGameTimer()
    table.wipe(cabinets)
    table.wipe(smashing)
    table.wipe(rewarded)
    deadPeds = {}

    if storeEvent then
        storeEvent.data = { deadPeds = deadPeds }
    end

    publishCabinets()
end

local function resetStore()
    gasStartedAt = nil
    table.wipe(cabinets)
    table.wipe(smashing)
    table.wipe(rewarded)
    deadPeds = {}

    if storeEvent then
        storeEvent.data = { deadPeds = deadPeds }
    end

    publishCabinets()
end

local function bindHeist()
    if not m.heist or m.heist.vangelicoServerBound then
        return m.heist ~= nil
    end

    m.heist.vangelicoServerBound = true

    m.heist:on('serverStarted', startStore)
    m.heist:on('shouldRegenerate', resetStore)

    return true
end

m:OnNetCb('getGasTimeElapsed', function(playerId, reply)
    if not gasStartedAt then
        return reply(CFG.GasDuration or 0)
    end

    reply(GetGameTimer() - gasStartedAt)
end)

m:OnNetCb('beginCabinetSmash', function(playerId, reply, index)
    index = math.floor(tonumber(index) or 0)
    local cabinet = (CFG.CabinetsList or {})[index]

    if not cabinet or not isActive() or not gasOver() then
        return reply(false, i18n('drugs_err_not_now'))
    end

    if isBroken(index) or rewarded[index] then
        return reply(false, i18n('drugs_err_not_now'))
    end

    if not near(playerId, cabinet.coords, CABINET_DISTANCE) then
        return reply(false, i18n('drugs_err_not_allowed_here'))
    end

    local current = smashing[index]
    if current and current.playerId ~= playerId and GetGameTimer() - current.at < SMASH_RESERVATION then
        return reply(false, i18n('drugs_err_not_now'))
    end

    smashing[index] = { playerId = playerId, at = GetGameTimer(), armed = false }
    reply(true)
end)

m:OnNetCb('armCabinetScene', function(playerId, reply, index)
    index = math.floor(tonumber(index) or 0)
    local current = smashing[index]

    if not current or current.playerId ~= playerId or isBroken(index) then
        return reply(false)
    end

    current.armed = true
    current.at = GetGameTimer()
    reply(true)
end)

m:OnNet('setCabState', function(playerId, index, state)
    index = math.floor(tonumber(index) or 0)
    state = tonumber(state)
    local current = smashing[index]

    if not current or current.playerId ~= playerId or not current.armed then
        return
    end

    if state ~= 4 and state ~= 6 then
        return
    end

    if cabinets[index] == 6 then
        return
    end

    cabinets[index] = state
    publishCabinets()
end)

m:OnNet('smashSound', function(playerId, index)
    local current = smashing[tonumber(index) or 0]
    if not current or current.playerId ~= playerId then
        return
    end

    m:EmitClient('playSmashSound', -1, tonumber(index), playerId)
end)

m:OnNet('getCabinetReward', function(playerId, index)
    index = math.floor(tonumber(index) or 0)
    local current = smashing[index]
    local cabinet = (CFG.CabinetsList or {})[index]
    local player = SEED.GetPlayer(playerId)

    if not player or not cabinet or not current or current.playerId ~= playerId or not current.armed or rewarded[index] then
        return
    end

    smashing[index] = nil
    rewarded[index] = true
    cabinets[index] = 6
    publishCabinets()

    local cabData = m.cabinetsData and m.cabinetsData[cabinet.smashType]
    local reward = cabData and cabData.rewardItem
    if reward and not player:AddItem(reward.name, reward.amount or 1) then
        player:Notify(i18n('vangelico_heist_no_space'))
    end

    local h = heists()
    local count = math.max(#(CFG.CabinetsList or {}), 1)
    if h and h.RewardActivityInfluence then
        h.RewardActivityInfluence(player, vector3(cabinet.coords.x, cabinet.coords.y, cabinet.coords.z), (CFG.InfluencePoints or 0) / count)
    end
end)

m:OnNet('storePedKilled', function(playerId, model)
    if not isActive() or rawtype(model) ~= 'number' or deadPeds[model] or not CFG.StartPedCoords or not near(playerId, CFG.StartPedCoords, 100.0) then
        return
    end

    deadPeds[model] = true

    if storeEvent then
        storeEvent.data = { deadPeds = deadPeds }
    end

    m:EmitClient('storePedDied', -1, model)
end)

local function nearBuyer(playerId)
    local editor = Modules.Get('world-editor')
    if not editor or not editor.GetNodesOfType then
        return false
    end

    for _, node in ipairs(editor.GetNodesOfType('vangelico-buyers') or {}) do
        local npc = node.npc
        if rawtype(npc) ~= 'table' and npc then
            npc = editor.GetNode(npc)
        end

        local coords = npc and (npc.coords or (npc.values and npc.values.coords))
        if not node.nodeDisabled and coords and near(playerId, coords, BUYER_DISTANCE) then
            return true
        end
    end

    return false
end

local function jewelsOf(player)
    local list, total = {}, 0

    for name, price in pairs(CFG.RobbedJewelsPrices or {}) do
        local count = player:GetItemCount(name)

        if count > 0 then
            list[name] = count
            total = total + count * price
        end
    end

    return list, total
end

m:OnNetCb('sellAllJewels', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(false)
    end

    if not nearBuyer(playerId) then
        return reply(false)
    end

    local _, total = jewelsOf(player)
    if total <= 0 then
        player:Notify(i18n('drugs_err_nothing_to_sell'))
        return reply(false)
    end

    pendingSales[playerId] = true
    reply(true)
end)

m:OnNet('finishJewelsSale', function(playerId)
    if not pendingSales[playerId] then
        return
    end

    pendingSales[playerId] = nil

    local player = SEED.GetPlayer(playerId)
    if not player or not nearBuyer(playerId) then
        return
    end

    local list = jewelsOf(player)
    local paid = 0

    for name, count in pairs(list) do
        if player:RemoveItem(name, count) then
            paid = paid + count * (CFG.RobbedJewelsPrices[name] or 0)
        end
    end

    if paid > 0 then
        local h = heists()
        if h and h.PayReward then
            h.PayReward(player, paid, 'vangelico_sale')
        else
            player:AddCurrency('black_cash', paid, 'vangelico_sale')
        end

        player:Notify(('Vous avez vendu vos bijoux pour %s.'):format(SEED.LocalizeCurrency and SEED.LocalizeCurrency(paid, 'black_cash', true) or tostring(paid)))
    end
end)

SEED.On('player:dropped', function(player)
    pendingSales[player.source] = nil

    for index, current in pairs(smashing) do
        if current.playerId == player.source then
            smashing[index] = nil
        end
    end
end)

local function registerItems()
    if not SEED.RegisterItem then
        return
    end

    for name, item in pairs(JEWEL_ITEMS) do
        if not SEED.GetItem(name) then
            SEED.RegisterItem(name, item.label, {
                category = 'misc',
                icon = name,
                weight = item.weight,
                description = 'Un bijou volé. Un receleur le rachètera.',
            })
        end
    end
end

local function createStoreEvent()
    local netEvents = Modules.Get('net-event')
    local start = CFG.StartPedCoords

    if storeEvent or not netEvents or not netEvents.NetEvent or not start then
        return
    end

    storeEvent = netEvents.NetEvent(STORE_NET_EVENT_ID, vector3(start.x, start.y, start.z), 0, { deadPeds = deadPeds }, 60.0)
    storeEvent:Replicate()
end

m:OnStart(function()
    registerItems()
    GlobalState.CabinetsStates = {}

    CreateThread(function()
        local timeout = GetGameTimer() + 30000
        while not bindHeist() and GetGameTimer() < timeout do
            Wait(500)
        end

        local ok, err = pcall(createStoreEvent)
        if not ok then
            IO.Warn(('vangelico-heist-gta5: store net event: %s'):format(tostring(err)))
        end
    end)

    local h = heists()
    if h and h.SeedEditorNodes and CFG.Buyer and CFG.Buyer.coords and CFG.Buyer.coords[1] then
        h.SeedEditorNodes('vangelicoBuyer', 'Braquages', 'vangelico-buyers', function()
            local list = {}

            for index, coords in ipairs(CFG.Buyer.coords) do
                list[#list + 1] = {
                    label = ('Receleur de bijoux %d'):format(index),
                    values = {
                        npc = {
                            model = (CFG.Buyer.model or joaat('a_m_y_salton_01')) & 0xFFFFFFFF,
                            coords = h.PlainCoords(coords),
                            name = 'Receleur',
                        },
                    },
                }
            end

            return list
        end)
    end
end)
