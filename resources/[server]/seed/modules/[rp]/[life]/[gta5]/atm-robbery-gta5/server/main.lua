local m = Modules.Get('atm-robbery-gta5')

if not m then
    return
end

local CFG = m:CFG()

local DRILL_ITEM <const> = 'drill'
local DRILL_GROUP <const> = `atm_drill`
local DRILL_MODEL <const> = `hei_prop_heist_drill`
local DRILL_STATE_KEY <const> = 'netAttachedEntity:6'
local ATM_DISTANCE <const> = 3.0
local MAX_DRILL_DURATION <const> = 5 * 60 * 1000
local MIN_DRILL_DURATION <const> = 8000
local POLICE_ALERT_DURATION <const> = 10 * 60 * 1000

local robbedAt = {}
local drilling = {}
local drops = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function atmCoords(atmId)
    local x, y, z = tostring(atmId):match('^(.-):(.-):(.-)$')
    x, y, z = tonumber(x), tonumber(y), tonumber(z)

    if not x or not y or not z then
        return nil
    end

    return vector3(x, y, z)
end

local function playerCoords(playerId)
    local ped = GetPlayerPed(playerId)
    return ped and ped ~= 0 and GetEntityCoords(ped) or nil
end

local function isPolice(player)
    local h = heists()
    return h and h.IsOnDutyPolice and h.IsOnDutyPolice(player) or false
end

local function countPolice()
    local h = heists()
    return h and h.CountOnDutyPolice and h.CountOnDutyPolice() or 0
end

local drillRegistered = false

local function registerDrill()
    if drillRegistered then
        return
    end

    local item = SEED.GetItem(DRILL_ITEM)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(DRILL_ITEM, 'Perceuse', {
            category = 'tool',
            icon = 'drill',
            weight = 2.5,
            description = 'Une perceuse industrielle. Tenez-la en main près d\'un distributeur pour le percer.',
        })
    end

    if item and item.Action then
        drillRegistered = true
        item:Action('hold', i18n('drugs_action_hold'), nil, function(player, invItem)
            local inventory = Modules.Get('inventory')
            if inventory and inventory.UseInHand then
                inventory.UseInHand(player, invItem, 'atm-drill')
            end
        end)
    end
end

local attachSeq = 0

local function attachDrill(playerId)
    attachSeq = attachSeq + 1

    Player(playerId).state:set(DRILL_STATE_KEY, SEED.PackNetAttachedEntity({
        id = 0x5B000000 + attachSeq,
        type = 3,
        group = DRILL_GROUP,
        model = DRILL_MODEL,
        state = 0,
        attach = {
            boneTag = 28422,
            offset = vector3(0.0, 0.0, 0.0),
            rotation = vector3(0.0, 0.0, 0.0),
            detachWhenDead = true,
            rotOrder = 2,
        },
    }), true)
end

local function detachDrill(playerId)
    if GetPlayerName(playerId) then
        Player(playerId).state:set(DRILL_STATE_KEY, nil, true)
    end
end

local function unusableFor(atmId)
    local at = robbedAt[atmId]
    if not at then
        return nil
    end

    local elapsed = GetGameTimer() - at
    local longest = math.max(CFG.AtmUnavailableDuration or 0, CFG.RobbingDisabledDuration or 0)

    if elapsed >= longest then
        robbedAt[atmId] = nil
        return nil
    end

    return elapsed
end

m:OnNetCb('robAtm', function(playerId, reply, atmId)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(false)
    end

    local coords = atmCoords(atmId)
    local pc = playerCoords(playerId)
    if not coords or not pc or #(pc - coords) > ATM_DISTANCE then
        return reply(false)
    end

    if drilling[playerId] then
        return reply(false)
    end

    if isPolice(player) then
        return reply(false, 'drugs_err_not_now')
    end

    local elapsed = unusableFor(atmId)
    if elapsed and elapsed < (CFG.RobbingDisabledDuration or 0) then
        return reply(false, 'atm_has_already_been_robbed_recently')
    end

    for _, other in pairs(drilling) do
        if other.atmId == atmId then
            return reply(false, 'atm_has_already_been_robbed_recently')
        end
    end

    local heists = Modules.Get('heists-handler-gta5')
    local required = DEV and 0 or (CFG.RobberyPoliceAmountRequired or 0)
    if heists and heists.RequiredCops then
        required = heists.RequiredCops(required)
    end

    if countPolice() < required then
        return reply(false, 'not_enough_cops')
    end

    if player:GetItemCount(DRILL_ITEM) < 1 then
        return reply(false, 'atm_robbery_drill_use')
    end

    player:RemoveItem(DRILL_ITEM, 1)

    drilling[playerId] = { atmId = atmId, coords = coords, startedAt = GetGameTimer() }
    attachDrill(playerId)
    reply(true)

    if CFG.EnablePoliceAlert ~= false then
        local h = heists()
        if h and h.AlertPolice then
            h.AlertPolice(m, 'addPoliceAlert', atmId, coords)
        end

        SEED.SetTimeout(POLICE_ALERT_DURATION, function()
            m:EmitClient('removePoliceAlert', -1, atmId)
        end)
    end
end)

m:OnNet('atmRobbingDone', function(playerId, success)
    local state = drilling[playerId]
    drilling[playerId] = nil
    detachDrill(playerId)

    if not state or not success then
        return
    end

    local drillTime = GetGameTimer() - state.startedAt

    if drillTime > MAX_DRILL_DURATION or drillTime < MIN_DRILL_DURATION then
        return
    end

    local pc = playerCoords(playerId)
    if not pc or #(pc - state.coords) > ATM_DISTANCE + 2.0 then
        return
    end

    robbedAt[state.atmId] = GetGameTimer()

    local reward = CFG.RewardAmount or { min = 6800, max = 7400 }
    local total = math.random(math.floor(reward.min or reward[1] or 6800), math.floor(reward.max or reward[2] or 7400))
    local count = math.max(1, math.floor(CFG.CashBundlesCount or 6))

    drops[state.atmId] = {
        coords = state.coords,
        left = count,
        taken = {},
        perBundle = math.floor(total / count),
        robberId = playerId,
    }

    m:EmitClient('atmCashDropped', -1, state.atmId, state.coords)

    local player = SEED.GetPlayer(playerId)
    local h = heists()
    if player and h and h.RewardActivityInfluence then
        h.RewardActivityInfluence(player, state.coords, CFG.InfluencePoints)
    end

    local atmId = state.atmId
    SEED.SetTimeout(CFG.CashPickupDuration or 120000, function()
        if drops[atmId] then
            drops[atmId] = nil
            m:EmitClient('atmCashEnded', -1, atmId)
        end
    end)
end)

m:OnNetCb('collectAtmCash', function(playerId, reply, atmId, index)
    local player = SEED.GetPlayer(playerId)
    local drop = drops[atmId]
    index = math.floor(tonumber(index) or 0)

    if not player or not player:GetCharacter() or not drop then
        return reply(false)
    end

    if index < 1 or index > (CFG.CashBundlesCount or 6) or drop.taken[index] then
        return reply(false)
    end

    local pc = playerCoords(playerId)
    if not pc or #(pc - drop.coords) > 6.0 then
        return reply(false)
    end

    drop.taken[index] = true
    drop.left = drop.left - 1

    local h = heists()
    local paid = h and h.PayReward and h.PayReward(player, drop.perBundle, 'atm_robbery')
        or player:AddCurrency('black_cash', drop.perBundle, 'atm_robbery')

    if paid == false then
        drop.taken[index] = nil
        drop.left = drop.left + 1
        return reply(false)
    end

    reply(true)
    m:EmitClient('atmCashTaken', -1, atmId, index)

    if drop.left <= 0 then
        drops[atmId] = nil
    end
end)

m:OnNetCb('isAtmUsable', function(playerId, reply, atmId)
    local elapsed = atmId ~= nil and unusableFor(atmId) or nil

    reply(not (elapsed and elapsed < (CFG.AtmUnavailableDuration or 0)))
end)

m:OnNetCb('getUnusableAtms', function(playerId, reply, atmIds)
    local list = {}

    for _, atmId in ipairs(rawtype(atmIds) == 'table' and atmIds or {}) do
        local elapsed = unusableFor(atmId)

        if elapsed and elapsed < (CFG.AtmUnavailableDuration or 0) then
            list[#list + 1] = { atmId, elapsed }
        end
    end

    reply(list)
end)

m:OnNet('acceptPoliceAlert', function(playerId, atmId)
    local player = SEED.GetPlayer(playerId)
    if not player or not isPolice(player) then
        return
    end

    local h = heists()
    for _, officerId in ipairs(h and h.GetOnDutyPolice() or {}) do
        if officerId ~= playerId then
            local officer = SEED.GetPlayer(officerId)
            if officer then
                officer:Notify(('%s se rend sur le braquage de distributeur.'):format(player:GetName()))
            end
        end
    end
end)

function m.IsAtmUsable(atmId)
    local elapsed = unusableFor(atmId)
    return not elapsed or elapsed >= (CFG.AtmUnavailableDuration or 0)
end

local function forget(playerId)
    if drilling[playerId] then
        drilling[playerId] = nil
        detachDrill(playerId)
    end
end

SEED.On('player:dropped', function(player)
    forget(player.source)
end)

m:On('settingsInit', registerDrill)
m:OnStart(function()
    registerDrill()
end)
