--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('achievements-gta5')

local CFG = m:CFG()

local CHARACTERS <const> = 'achievements'
local ACCOUNTS <const> = 'achievements_accounts'
local FIRSTS <const> = 'achievements_firsts'
local HOUR_MS <const> = 60 * 60 * 1000
local LEGEND_ID <const> = 'par:legend'

local defs = {}
local defList = {}

for _, category in ipairs(CFG.Categories) do
    for _, achievement in ipairs(category.achievements) do
        local key = ('%s:%s'):format(category.id, achievement.id)

        achievement.key = key
        achievement.categoryId = category.id
        achievement.goals = achievement.tiers or { 1 }

        defs[key] = achievement
        defList[#defList + 1] = achievement
    end
end

m.Definitions = defs

local loaded = {}
local holders = {}
local population = { characters = 1, accounts = 1 }
local firsts = {}

local function newDoc(id)
    return { id = id, values = {}, tiers = {}, sets = {} }
end

local function docOf(state, def)
    return def.scope == 'account' and state.account or state.char
end

local function save(state)
    if not state.dirty then
        return
    end

    state.dirty = false

    if state.char then
        DB.Set(CHARACTERS, state.char.id, state.char)
    end

    if state.account then
        DB.Set(ACCOUNTS, state.account.id, state.account)
    end
end

local function playTimeOf(state)
    return (state.account.playTime or 0) + (GetGameTimer() - state.loadedAt)
end

local function tierRarity(def, tier)
    local count = #def.goals

    if count <= 1 then
        return def.rarity
    end

    local shown = math.max(tier, 1)
    return math.max(CFG.Rarity.COMMON, def.rarity - (count - shown))
end

local function unlockedBy(def)
    local total = def.scope == 'account' and population.accounts or population.characters
    local count = holders[def.key] or 0

    return math.floor(count / math.max(total, 1) * 1000 + 0.5) / 10
end

local function entryOf(state, def)
    local doc = docOf(state, def)
    local tier = doc.tiers[def.key] or 0
    local count = #def.goals
    local goal = def.goals[math.min(tier + 1, count)]
    local value = doc.values[def.key] or 0

    if def.key == 'par:seniority' then
        value = playTimeOf(state) / HOUR_MS
    end

    return {
        id = def.key,
        category = def.categoryId,
        icon = def.icon,
        rarity = tierRarity(def, tier),
        tier = tier,
        tiers = count,
        current = math.floor(math.min(value, goal)),
        goal = goal,
        unit = def.unit,
        secret = (def.secret and tier == 0) or nil,
        unlockedBy = unlockedBy(def),
        rank = def.key == LEGEND_ID and state.legendRank or nil,
    }
end

local function entriesOf(state)
    local list = {}

    for _, def in ipairs(defList) do
        local tier = docOf(state, def).tiers[def.key] or 0

        if not def.legacy or tier > 0 then
            list[#list + 1] = entryOf(state, def)
        end
    end

    return list
end

local refreshLegend

local function announceFirst(player, def)
    if def.rarity ~= CFG.Rarity.LEGENDARY or firsts[def.key] then
        return
    end

    firsts[def.key] = true
    DB.Set(FIRSTS, def.key, { id = def.key, characterId = player:GetCharacterId(), at = os.time() })

    m:EmitClient('firstLegendary', -1, player:GetFullName() or player:GetName(), def.key)
end

local function setValue(playerId, key, value, keepHigher)
    local state = loaded[playerId]
    local def = defs[key]

    if not state or not def or (def.legacy and not state.allowLegacy) then
        return false
    end

    local doc = docOf(state, def)
    local current = doc.values[key] or 0

    value = tonumber(value) or 0

    if keepHigher and value <= current then
        return false
    end

    doc.values[key] = value
    state.dirty = true

    local tier = doc.tiers[key] or 0
    local unlockedAny = false
    local player = SEED.GetPlayer(playerId)

    while tier < #def.goals and value >= def.goals[tier + 1] do
        tier = tier + 1
        doc.tiers[key] = tier
        unlockedAny = true

        if tier == 1 then
            holders[key] = (holders[key] or 0) + 1
        end

        m:EmitClient('unlocked', playerId, def.goals[tier], tierRarity(def, tier), entryOf(state, def))

        if tier == #def.goals and player then
            announceFirst(player, def)
        end
    end

    if unlockedAny then
        if key ~= LEGEND_ID then
            refreshLegend(playerId)
        end
    else
        m:EmitClient('progressed', playerId, { entryOf(state, def) })
    end

    return unlockedAny
end

function refreshLegend(playerId)
    local state = loaded[playerId]

    if not state then
        return
    end

    local total, held = 0, 0

    for _, def in ipairs(defList) do
        if not def.legacy and def.key ~= LEGEND_ID then
            total = total + 1

            if (docOf(state, def).tiers[def.key] or 0) > 0 then
                held = held + 1
            end
        end
    end

    setValue(playerId, LEGEND_ID, math.floor(held / math.max(total, 1) * 100), true)
end

local function playerIdOf(player)
    return type(player) == 'table' and player.source or tonumber(player)
end

function m.Add(player, key, amount)
    local playerId = playerIdOf(player)
    local state = playerId and loaded[playerId]
    local def = defs[key]

    if not state or not def then
        return false
    end

    return setValue(playerId, key, (docOf(state, def).values[key] or 0) + (tonumber(amount) or 1), false)
end

function m.Reach(player, key, value)
    local playerId = playerIdOf(player)
    return playerId ~= nil and setValue(playerId, key, value, true)
end

function m.Unlock(player, key)
    local def = defs[key]
    return def ~= nil and m.Reach(player, key, def.goals[#def.goals])
end

function m.AddUnique(player, key, uniqueKey)
    local playerId = playerIdOf(player)
    local state = playerId and loaded[playerId]
    local def = defs[key]

    if not state or not def then
        return false
    end

    local doc = docOf(state, def)
    doc.sets[key] = doc.sets[key] or {}

    uniqueKey = tostring(uniqueKey)

    if doc.sets[key][uniqueKey] then
        return false
    end

    doc.sets[key][uniqueKey] = true

    local count = 0

    for _ in pairs(doc.sets[key]) do
        count = count + 1
    end

    return setValue(playerId, key, count, true)
end

function m.GrantLegacy(player, key)
    local playerId = playerIdOf(player)
    local state = playerId and loaded[playerId]

    if not state then
        return false
    end

    state.allowLegacy = true
    local result = m.Unlock(playerId, key)
    state.allowLegacy = nil

    return result
end

function m.IsLoaded(player)
    local playerId = playerIdOf(player)
    return playerId ~= nil and loaded[playerId] ~= nil
end

function m.GetState(player)
    return loaded[playerIdOf(player)]
end

local function unload(playerId)
    local state = loaded[playerId]

    if not state then
        return
    end

    state.account.playTime = playTimeOf(state)
    state.dirty = true
    save(state)

    loaded[playerId] = nil
end

local function load(player)
    local playerId = player.source
    local charId = player:GetCharacterId()
    local accountId = player:GetAccountId()

    unload(playerId)

    if not charId or not accountId then
        return
    end

    local state = {
        charId = charId,
        accountId = accountId,
        char = DB.Get(CHARACTERS, tostring(charId)) or newDoc(tostring(charId)),
        account = DB.Get(ACCOUNTS, tostring(accountId)) or newDoc(tostring(accountId)),
        loadedAt = GetGameTimer(),
    }

    for _, doc in ipairs({ state.char, state.account }) do
        doc.values = doc.values or {}
        doc.tiers = doc.tiers or {}
        doc.sets = doc.sets or {}
    end

    loaded[playerId] = state

    m:EmitClient('loaded', playerId, entriesOf(state), state.account.playTime or 0)
    m:Emit('loaded', player, state)
end

SEED.On('player:characterSelected', function(player)
    load(player)
end)

SEED.On('player:characterUnloaded', function(player)
    if player and player.source then
        unload(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    unload(source)
end)

local CLAIMS <const> = {
    ['par:survivor'] = 24 * 365,
    ['par:loyal'] = 400,
    ['exp:hiker'] = 100000,
    ['veh:mileage'] = 1000000,
    ['veh:trucker'] = 1000000,
    ['veh:cleanDriving'] = 100000,
    ['veh:speed'] = 420,
    ['veh:carpool'] = 16,
    ['veh:daredevil'] = 1,
}

m:OnNet('reached', function(playerId, key, value, truckNetId)
    local state = loaded[playerId]

    if not state or type(key) ~= 'string' then
        return
    end

    if key == 'par:seniority' then
        return setValue(playerId, key, playTimeOf(state) / HOUR_MS, true)
    end

    local cap = CLAIMS[key]
    value = tonumber(value)

    if not cap or not value or value ~= value or value < 0 then
        return
    end

    if key == 'veh:trucker' then
        local vehicle = NetworkGetEntityFromNetworkId(tonumber(truckNetId) or 0)

        if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) or not CFG.TruckerModels[GetEntityModel(vehicle)] then
            return
        end
    end

    setValue(playerId, key, math.min(value, cap), true)
end)

m:OnNet('reachedCrowd', function(playerId, crowd)
    local state = loaded[playerId]

    if not state or type(crowd) ~= 'table' then
        return
    end

    local coords = GetEntityCoords(GetPlayerPed(playerId))
    local radius = CFG.SceneRadius * 1.5
    local seen, count = {}, 0
    local jobsbuilder = Modules.Get('jobsbuilder')
    local function onDuty(id)
        local p = SEED.GetPlayer(id)
        return p ~= nil and jobsbuilder ~= nil and jobsbuilder.GetPlayerJobOfSchema ~= nil
            and (jobsbuilder.GetPlayerJobOfSchema(p, 'police', true) ~= nil or jobsbuilder.GetPlayerJobOfSchema(p, 'ambulance', true) ~= nil)
    end
    local officers = onDuty(playerId) and 1 or 0

    for i = 1, math.min(#crowd, CFG.MaxCrowd) do
        local id = tonumber(crowd[i])

        if id and id ~= playerId and not seen[id] and GetPlayerName(id) then
            seen[id] = true

            local ped = GetPlayerPed(id)

            if ped ~= 0 and #(GetEntityCoords(ped) - coords) <= radius then
                count = count + 1

                if officers > 0 and onDuty(id) then
                    officers = officers + 1
                end
            end
        end
    end

    setValue(playerId, 'soc:bigScene', count + 1, true)

    if officers > 0 then
        setValue(playerId, 'srv:bigOperation', officers, true)
    end
end)

local function refreshHolders()
    local counts = {}
    local chars, accounts = 0, 0

    for _, doc in pairs(DB.All(CHARACTERS) or {}) do
        chars = chars + 1

        for key, tier in pairs(doc.tiers or {}) do
            if tier > 0 then
                counts[key] = (counts[key] or 0) + 1
            end
        end
    end

    for _, doc in pairs(DB.All(ACCOUNTS) or {}) do
        accounts = accounts + 1

        for key, tier in pairs(doc.tiers or {}) do
            if tier > 0 then
                counts[key] = (counts[key] or 0) + 1
            end
        end
    end

    holders = counts
    population.characters = math.max(chars, 1)
    population.accounts = math.max(accounts, 1)

    local legends = {}

    for playerId, state in pairs(loaded) do
        legends[#legends + 1] = { playerId = playerId, value = state.account.values[LEGEND_ID] or state.char.values[LEGEND_ID] or 0 }
    end

    table.sort(legends, function(a, b) return a.value > b.value end)

    for rank, entry in ipairs(legends) do
        if loaded[entry.playerId] then
            loaded[entry.playerId].legendRank = entry.value > 0 and rank <= 10 and rank or nil
        end
    end
end

m:OnStart(function()
    for key in pairs(DB.All(FIRSTS) or {}) do
        firsts[key] = true
    end

    refreshHolders()

    m:Thread(function()
        while true do
            Wait(CFG.SaveInterval or 60000)

            for _, state in pairs(loaded) do
                save(state)
            end
        end
    end)

    m:Thread(function()
        while true do
            Wait(CFG.HoldersRefreshInterval or 600000)
            refreshHolders()
        end
    end)

    for _, playerId in ipairs(GetPlayers()) do
        local player = SEED.GetPlayer(tonumber(playerId))

        if player and player:GetCharacter() then
            load(player)
        end
    end
end)

m:OnStop(function()
    for playerId in pairs(loaded) do
        unload(playerId)
    end
end)
