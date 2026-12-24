local m = Modules.Get('pacific-bank-heist-gta5')

if not m then
    return
end

local CFG = m:CFG()

local THERMAL_ITEM <const> = 'bank_thermal_charge'
local HACKING_ITEM <const> = 'bank_hacking_kit'
local TROLLEY_MODEL <const> = `hei_prop_hei_cash_trolly_01`
local SPOT_DISTANCE <const> = 4.0
local OBJECT_MODELS <const> = {
    [`hei_p_m_bag_var22_arm_s`] = true,
    [`hei_prop_hst_laptop`] = true,
    [`hei_prop_heist_card_hack_02`] = true,
}

local doorsBurning = {}
local hacker = nil
local hackStartedAt = 0
local grabbing = {}
local trolleys = {}
local grabStartedAt = {}
local playerObjects = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function isActive()
    local h = heists()
    return h and h.IsHeistActive and h.IsHeistActive('pacific-bank') or false
end

local function near(playerId, coords, distance)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 or not coords then
        return false
    end

    return #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) <= distance
end

local function copy(t)
    local out = {}
    for k, v in pairs(t or {}) do
        out[k] = v
    end
    return out
end

local function setDoorStatus(index, status)
    local doors = copy(GlobalState.PacificDoorsStatus)
    doors[index] = status
    GlobalState.PacificDoorsStatus = doors
end

local function setUsedZone(key)
    local used = copy(GlobalState.PacificUsedZones)
    used[key] = true
    GlobalState.PacificUsedZones = used
end

local function deleteEntity(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function createObject(model, coords, heading, network)
    local entity = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, network ~= false, true, false)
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

    return entity
end

local function deletePlayerObjects(playerId, models)
    local list = playerObjects[playerId]
    if not list then
        return
    end

    local wanted = nil
    if models then
        wanted = {}
        for _, model in ipairs(rawtype(models) == 'table' and models or { models }) do
            wanted[tonumber(model)] = true
        end
    end

    for i = #list, 1, -1 do
        local entity = list[i]

        if not DoesEntityExist(entity) then
            table.remove(list, i)
        elseif not wanted or wanted[GetEntityModel(entity)] then
            DeleteEntity(entity)
            table.remove(list, i)
        end
    end
end

local function spawnTrolleys()
    local nets = {}

    for i, trolley in ipairs(CFG.Trolleys or {}) do
        deleteEntity(trolleys[i])

        local coords = trolley.coords
        local entity = createObject(TROLLEY_MODEL, coords, coords.w)

        if entity then
            FreezeEntityPosition(entity, true)
            trolleys[i] = entity
            nets[i] = NetworkGetNetworkIdFromEntity(entity)
        end
    end

    GlobalState.TrolleysNets = nets
end

local function resetWorld()
    for i, entity in pairs(trolleys) do
        deleteEntity(entity)
        trolleys[i] = nil
    end

    for playerId in pairs(playerObjects) do
        deletePlayerObjects(playerId)
    end

    table.wipe(doorsBurning)
    table.wipe(grabbing)
    hacker = nil

    GlobalState.PacificDoorsStatus = {}
    GlobalState.PacificUsedZones = {}
    GlobalState.PacificVaultOpened = false
    GlobalState.TrolleysNets = {}
end

local function bindHeist()
    if not m.heist then
        return false
    end

    if not m.heist.pacificServerBound then
        m.heist.pacificServerBound = true
        m.heist:on('serverStarted', function()
            resetWorld()
        end)
        m.heist:on('shouldRegenerate', resetWorld)
    end

    return true
end

m:OnNetCb('createObject', function(playerId, reply, model, coords)
    model = tonumber(model)

    if not model or not OBJECT_MODELS[model] or not isActive() or rawtype(coords) ~= 'vector3' and rawtype(coords) ~= 'table' then
        return reply(0)
    end

    if not near(playerId, coords, 10.0) then
        return reply(0)
    end

    local list = playerObjects[playerId] or {}
    playerObjects[playerId] = list

    if #list >= 8 then
        deletePlayerObjects(playerId)
    end

    local entity = createObject(model, coords)
    if not entity then
        return reply(0)
    end

    list[#list + 1] = entity
    reply(NetworkGetNetworkIdFromEntity(entity))
end)

m:OnNet('deleteEntity', function(playerId, models)
    deletePlayerObjects(playerId, models)
end)

m:OnNetCb('startDoorUnlock', function(playerId, reply, index)
    index = math.floor(tonumber(index) or 0)
    local spot = (CFG.UnlockSpots or {})[index]
    local player = SEED.GetPlayer(playerId)

    if not player or not spot or not isActive() then
        return reply(0x1)
    end

    local status = (GlobalState.PacificDoorsStatus or {})[index]
    if status == 1 or status == 2 or doorsBurning[index] then
        return reply(0x1)
    end

    if not near(playerId, spot.zoneCoords, SPOT_DISTANCE) then
        return reply(0x1)
    end

    if player:GetItemCount(THERMAL_ITEM) < 1 then
        return reply(0x2)
    end

    player:RemoveItem(THERMAL_ITEM, 1)
    doorsBurning[index] = { playerId = playerId, at = GetGameTimer() }
    setDoorStatus(index, 1)

    reply(nil)
end)

m:OnNet('createParticles', function(playerId, index)
    index = math.floor(tonumber(index) or 0)
    local burning = doorsBurning[index]

    if burning and burning.playerId == playerId then
        m:EmitClient('startParticles', -1, index)
    end
end)

local function openDoor(index)
    doorsBurning[index] = nil
    setDoorStatus(index, 2)
end

m:OnNet('unlockDoor', function(playerId, index)
    index = math.floor(tonumber(index) or 0)
    local burning = doorsBurning[index]

    if not burning or burning.playerId ~= playerId then
        return
    end

    if GetGameTimer() - burning.at < (CFG.ThermalChargeDuration or 300) * 1000 - 5000 then
        return
    end

    openDoor(index)
end)

m:OnNetCb('startedHacking', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not isActive() or GlobalState.PacificVaultOpened then
        return reply(0x1)
    end

    if not near(playerId, CFG.HackSpot.zoneCoords, SPOT_DISTANCE) then
        return reply(0x1)
    end

    if hacker and hacker ~= playerId and SEED.GetPlayer(hacker) then
        return reply(0x3)
    end

    if player:GetItemCount(HACKING_ITEM) < 1 then
        return reply(0x2)
    end

    hacker = playerId
    hackStartedAt = GetGameTimer()
    reply(nil)
end)

m:OnNet('cancelledHacking', function(playerId)
    if hacker == playerId then
        hacker = nil
    end
end)

m:OnNetCb('openVaultDoor', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or hacker ~= playerId or not isActive() or GetGameTimer() - hackStartedAt < 5000 or not near(playerId, CFG.HackSpot.zoneCoords, SPOT_DISTANCE + 4.0) then
        return reply(false)
    end

    hacker = nil

    if not player:RemoveItem(HACKING_ITEM, 1) then
        return reply(false)
    end

    setUsedZone('hacking')
    spawnTrolleys()
    GlobalState.PacificVaultOpened = true

    local h = heists()
    if h and h.RewardActivityInfluence then
        h.RewardActivityInfluence(player, CFG.VaultCoords, (CFG.InfluencePoints or 0) / 2)
    end

    reply(true)
end)

m:OnNetCb('startedCashGrabbing', function(playerId, reply, index)
    index = math.floor(tonumber(index) or 0)
    local trolley = (CFG.Trolleys or {})[index]

    if not trolley or not isActive() or not GlobalState.PacificVaultOpened then
        return reply(false)
    end

    if (GlobalState.PacificUsedZones or {})['trolley_' .. index] or grabbing[index] then
        return reply(false)
    end

    if not near(playerId, trolley.coords, SPOT_DISTANCE) then
        return reply(false)
    end

    grabbing[index] = playerId
    grabStartedAt[index] = GetGameTimer()
    setUsedZone('trolley_' .. index)
    reply(true)
end)

m:OnNet('stopGrabbing', function(playerId, index)
    index = math.floor(tonumber(index) or 0)

    if grabbing[index] ~= playerId or GetGameTimer() - (grabStartedAt[index] or 0) < 5000 then
        return
    end

    grabbing[index] = false

    local player = SEED.GetPlayer(playerId)
    if not player then
        return
    end

    local reward = CFG.TrolleyCashReward or { min = 0, max = 0 }
    local amount = math.random(math.floor(reward.min), math.floor(math.max(reward.min, reward.max)))

    local h = heists()
    if h and h.PayReward then
        h.PayReward(player, amount, 'pacific_heist')
    else
        player:AddCurrency('black_cash', amount, 'pacific_heist')
    end

    if h and h.RewardActivityInfluence then
        h.RewardActivityInfluence(player, CFG.VaultCoords, (CFG.InfluencePoints or 0) / 2 / math.max(#(CFG.Trolleys or {}), 1))
    end

    SEED.SetTimeout(5000, function()
        deleteEntity(trolleys[index])
        trolleys[index] = nil
    end)
end)

SEED.On('player:dropped', function(player)
    local playerId = player.source

    if hacker == playerId then
        hacker = nil
    end

    for index, burning in pairs(doorsBurning) do
        if burning.playerId == playerId then
            local remaining = math.max(0, (CFG.ThermalChargeDuration or 300) * 1000 - (GetGameTimer() - burning.at))
            SEED.SetTimeout(remaining, function()
                if doorsBurning[index] == burning then
                    openDoor(index)
                end
            end)
        end
    end

    deletePlayerObjects(playerId)
    playerObjects[playerId] = nil
end)

local function registerItems()
    if not SEED.RegisterItem then
        return
    end

    if not SEED.GetItem(THERMAL_ITEM) then
        SEED.RegisterItem(THERMAL_ITEM, 'Charge thermique', {
            category = 'tool', icon = THERMAL_ITEM, weight = 1.0,
            description = 'Fait fondre les grilles d\'une banque.',
        })
    end

    if not SEED.GetItem(HACKING_ITEM) then
        SEED.RegisterItem(HACKING_ITEM, 'Kit de piratage', {
            category = 'tool', icon = HACKING_ITEM, weight = 1.5,
            description = 'Un ordinateur et une carte pour pirater un panneau de sécurité.',
        })
    end
end

m:OnStart(function()
    registerItems()

    GlobalState.PacificDoorsStatus = {}
    GlobalState.PacificUsedZones = {}
    GlobalState.PacificVaultOpened = false
    GlobalState.TrolleysNets = {}

    CreateThread(function()
        local timeout = GetGameTimer() + 30000
        while not bindHeist() and GetGameTimer() < timeout do
            Wait(500)
        end
    end)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end

    for _, entity in pairs(trolleys) do
        deleteEntity(entity)
    end

    for _, list in pairs(playerObjects) do
        for _, entity in ipairs(list) do
            deleteEntity(entity)
        end
    end
end)
