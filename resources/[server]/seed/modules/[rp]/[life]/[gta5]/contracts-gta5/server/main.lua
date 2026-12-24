local m = Modules.Get("contracts-gta5")

if not m then
    return
end

local registry = {}
local order = {}
local editors = {}
local active = {}
local watchers = {}

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false
    end

    local results = table.pack(pcall(fn, ...))

    if not results[1] then
        IO.Warn(("contracts: callback failed: %s"):format(tostring(results[2])))
        return false
    end

    return true, table.unpack(results, 2, results.n)
end

local function resolve(value, ...)
    if type(value) == "function" then
        local ok, result = safeCall(value, ...)
        return ok and result or nil
    end

    return value
end

local function toPlain(coords)
    if not coords then
        return nil
    end

    if type(coords) == "table" and coords[1] and not coords.x then
        coords = coords[1]
    end

    local x, y, z = tonumber(coords.x), tonumber(coords.y), tonumber(coords.z)

    if not x or not y then
        return nil
    end

    return { x = x, y = y, z = z or 0.0 }
end

local function serialize(contract, player)
    local payout = resolve(contract.payout)
    local spot = toPlain(resolve(contract.coords)) or toPlain(resolve(contract.adminCoords))
    local timeLeft, timeout

    if contract.offer and player then
        local ok, left, total = safeCall(contract.offer, player)

        if ok then
            timeLeft, timeout = left, total
        end
    end

    return {
        id = contract.id,
        group = contract.group or contract.id,
        listed = true,
        settings = contract.settings,
        name = contract.name,
        kind = contract.kind,
        rating = contract.rating,
        description = contract.description,
        image = contract.image or false,
        minPlayers = contract.minPlayers,
        minCops = resolve(contract.minCops) or 0,
        entryFee = contract.entryFee,
        items = contract.items,
        payout = payout,
        crewXp = contract.crewXp,
        influence = contract.influence,
        x = spot and spot.x or nil,
        y = spot and spot.y or nil,
        offerTimeLeft = timeLeft,
        offerTimeout = timeout,
    }
end

local function buildList(player)
    local list = {}

    for _, id in ipairs(order) do
        local contract = registry[id]

        if contract and m.IsUnlocked(player and player.character, id) then
            list[#list + 1] = serialize(contract, player)
        end
    end

    return { contracts = list, crewAvailable = false }
end

function m.WithConfig(defaults, cfg)
    local contract = {}

    for key, value in pairs(defaults or {}) do
        contract[key] = value
    end

    if type(cfg) == "table" then
        if cfg.ContractName and cfg.ContractName ~= "" then
            contract.name = cfg.ContractName
        end

        if cfg.ContractDescription and cfg.ContractDescription ~= "" then
            contract.description = cfg.ContractDescription
        end

        if tonumber(cfg.ContractRating) then
            contract.rating = tonumber(cfg.ContractRating)
        end

        if cfg.ContractImage and cfg.ContractImage ~= "" then
            contract.image = cfg.ContractImage
        end

        if type(cfg.ContractItems) == "table" and next(cfg.ContractItems) then
            contract.items = cfg.ContractItems
        end

        if tonumber(cfg.ContractMinPlayers) then
            contract.minPlayers = tonumber(cfg.ContractMinPlayers)
        end
    end

    return contract
end

function m.Register(contract)
    if type(contract) ~= "table" or not contract.id then
        IO.Warn("contracts: Register called without an id")
        return
    end

    local id = tostring(contract.id)
    contract.id = id

    if not registry[id] then
        order[#order + 1] = id
    end

    registry[id] = contract
    m.Refresh(id)
end

function m.RegisterEditor(moduleId, defaults)
    editors[moduleId] = defaults
end

function m.Get(id)
    return registry[tostring(id)]
end

function m.Refresh(id)
    for source in pairs(watchers) do
        local player = SEED.GetPlayer(source)

        if player then
            m:EmitClient("setContracts", source, buildList(player))
        else
            watchers[source] = nil
        end
    end
end

function m.HasActive(player)
    local source = type(player) == "table" and player.source or player
    return source ~= nil and active[source] ~= nil
end

function m.Release(player)
    local source = type(player) == "table" and player.source or player

    if source and active[source] then
        active[source] = nil

        if SEED.GetPlayer(source) then
            m:EmitClient("setActive", source, false)
        end
    end
end

function m.IsUnlocked(_character, _id)
    return true
end

m:OnNetCb("watch", function(playerId, reply, state)
    if state then
        watchers[playerId] = true
        local player = SEED.GetPlayer(playerId)
        return reply(player and buildList(player) or nil)
    end

    watchers[playerId] = nil
    reply(nil)
end)

m:OnNetCb("accept", function(playerId, reply, id)
    local player = SEED.GetPlayer(playerId)
    local contract = id and registry[tostring(id)]

    if not player or not contract then
        return reply(i18n("generic_error"))
    end

    if active[playerId] and active[playerId] ~= contract.id then
        return reply(i18n("contracts_already_active"))
    end

    if contract.onAccept then
        local ok, err = safeCall(contract.onAccept, player)

        if not ok then
            return reply(i18n("generic_error"))
        end

        if err then
            return reply(err)
        end

        active[playerId] = contract.id
        m:EmitClient("setActive", playerId, false)
        return reply(nil)
    end

    local spot = toPlain(resolve(contract.coords)) or toPlain(resolve(contract.adminCoords))

    if not spot then
        return reply(i18n("generic_error"))
    end

    active[playerId] = contract.id
    reply(nil, { id = contract.id, x = spot.x, y = spot.y, objective = contract.name })
end)

m:OnNetCb("cancel", function(playerId, reply)
    local id = active[playerId]
    local contract = id and registry[id]
    local player = SEED.GetPlayer(playerId)

    active[playerId] = nil

    if contract and player then
        safeCall(contract.onCancel, player)
    end

    m:EmitClient("setActive", playerId, false)
    reply(nil)
end)

m:OnNet("cancelMarker", function(playerId)
    active[playerId] = nil
end)

local function canManage(player)
    return player and player:HasPermission("manage_players_cooldowns")
end

m:OnNetCb("getResettable", function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not canManage(player) then
        return reply({})
    end

    local entries = {}

    for _, id in ipairs(order) do
        local contract = registry[id]

        if contract and contract.reset then
            local spot = resolve(contract.adminCoords) or resolve(contract.coords)

            if type(spot) == "table" and spot[1] and not spot.x then
                spot = spot[1]
            end

            entries[#entries + 1] = {
                id = id,
                label = contract.adminLabel or contract.name or id,
                coords = spot,
                state = {},
            }
        end
    end

    reply(entries)
end)

m:OnNetCb("reset", function(playerId, reply, id)
    local player = SEED.GetPlayer(playerId)

    if not canManage(player) then
        return reply(false)
    end

    if id then
        local contract = registry[tostring(id)]
        return reply(contract ~= nil and safeCall(contract.reset))
    end

    for _, contract in pairs(registry) do
        safeCall(contract.reset)
    end

    reply(true)
end)

AddEventHandler("playerDropped", function()
    local source = source
    watchers[source] = nil
    active[source] = nil
end)

m:OnStart(function()
    IO.Debug(("module %s: %d contract(s) registered"):format(m.name, #order))
end)
