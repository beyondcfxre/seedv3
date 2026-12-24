local m = Modules.Get('drugs-gta5')

if not m then
    return
end

local ERR <const> = {
    GENERIC = 0x1,
    NO_SPACE_BUY = 0x4,
    NOT_ENOUGH_MONEY = 0x5,
    NOT_ALLOWED_HERE = 0x3,
}

m.Errors = m.Errors or ERR

local SELLER_DISTANCE <const> = 6.0

local function playerCoords(player)
    local ped = GetPlayerPed(player.source)
    return ped and ped ~= 0 and GetEntityCoords(ped) or nil
end

local function scaleCost(amount)
    local economy = Modules.Get('economy')

    if economy and economy.SA and economy.AT then
        local ok, scaled = pcall(economy.SA, amount, economy.AT.LIFE_COSTS)
        if ok and tonumber(scaled) then
            return math.floor(scaled)
        end
    end

    return math.floor(amount)
end

m:OnNetCb('buyDrugSeed', function(playerId, reply, paymentMethod, sellerNodeId, itemName, quantity)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(ERR.GENERIC)
    end

    local worldEditor = Modules.Get('world-editor')
    local node = worldEditor and worldEditor.GetNode(sellerNodeId)
    if not node or node.nodeType ~= 'drug-sellers' or node.nodeDisabled then
        return reply(ERR.GENERIC)
    end

    local coords = playerCoords(player)
    local sellerCoords = node.coords and vector3(node.coords.x, node.coords.y, node.coords.z)
    if coords and sellerCoords and #(coords - sellerCoords) > SELLER_DISTANCE then
        return reply(ERR.NOT_ALLOWED_HERE)
    end

    local seed = m.GetSeedPlant(itemName)
    if not seed or seed.isUnique or not seed.price or m.IsSynthesisSeed(seed.name) then
        return reply(ERR.GENERIC)
    end

    quantity = math.floor(tonumber(quantity) or 0)
    if quantity < 1 or quantity > 100 then
        return reply(ERR.GENERIC)
    end

    local total = scaleCost(seed.price) * quantity
    local payment = Modules.Get('payment-gateway-gta5')

    if payment and payment.CanPay and not payment.CanPay(player, total, paymentMethod) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    local paid = false
    if payment and payment.Charge then
        paid = payment.Charge(player, total, paymentMethod, { reason = 'drug_seed' })
    else
        paid = player:RemoveCurrency('cash', total, 'drug_seed')
    end

    if not paid then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    if not player:AddItem(seed.name, quantity) then
        player:AddCurrency(paymentMethod == 4 and 'black_cash' or 'cash', total, 'drug_seed_refund')
        return reply(ERR.NO_SPACE_BUY)
    end

    reply(nil)
end)

local function bindPropertyItems()
    for _, seed in ipairs(m.GetSeedPlantsList()) do
        local item = SEED.GetItem(seed.name)

        if item then
            item:Action('use', i18n('plant'), nil, function(player, invItem)
                m:EmitClient('tryPlantSeed', player.source, invItem.name, invItem.uniqueId or invItem.id)
            end)
        end
    end

    local cfg = m:CFG()
    for furnitureName in pairs(cfg.Furnitures or {}) do
        local item = SEED.GetItem(furnitureName)

        if item then
            item:Action('use', i18n('place'), nil, function(player, invItem)
                m:EmitClient('tryPlaceDrugFurniture', player.source, invItem.name, invItem.uniqueId or invItem.id)
            end)
        end
    end
end

m:On('settingsInit', bindPropertyItems)
m:On('settingsChanged', bindPropertyItems)

local consumptions = {}

m:OnNet('consumedDrug', function(playerId)
    local list = consumptions[playerId] or {}
    local time = os.time()

    list[#list + 1] = time

    while #list > 0 and (time - list[1] > 3600 or #list > 100) do
        table.remove(list, 1)
    end

    consumptions[playerId] = list
end)

function m.GetRecentConsumptions(playerId)
    return #(consumptions[playerId] or {})
end

SEED.On('player:dropped', function(player)
    consumptions[player.source] = nil
end)

m:OnStart(function()
    IO.Debug('drugs-gta5: server ready')
end)
