local m = Modules.Get('doors-gta5')

if not m then
    return
end

local RAM_ITEM <const> = 'police_ram'

local kinds = {}

local breaches = {}

function m.RegisterBreachKind(kind, handlers)
    kinds[kind] = handlers
end

local function cfg()
    return m:CFG().Breach
end

local function nowMs()
    return GetGameTimer()
end

local function takenBySomeoneElse(kind, id, playerId)
    for otherId, breach in pairs(breaches) do
        if otherId ~= playerId and breach.kind == kind and breach.id == id and nowMs() - breach.lastAt < cfg().IdleTimeoutMs then
            return true
        end
    end

    return false
end

local function splitDoorId(id)
    local groupId, doorIdx = tostring(id):match('^(.+):(%d+)$')
    return groupId, tonumber(doorIdx)
end

local function broadcastBreak(state, animate)
    m:EmitClient('doorBreakState', -1, state.groupId, state.doorIdx, state.broken or false, state.locked == true, animate == true)
end

local function readFall(fall)
    if type(fall) ~= 'table' or type(fall.leaves) ~= 'table' then
        return {}
    end

    local leaves = {}

    for i = 1, math.min(#fall.leaves, 2) do
        local leaf = fall.leaves[i]
        local clean = {}

        if type(leaf) ~= 'table' then
            return {}
        end

        for _, key in ipairs({ 'pos', 'fwd', 'right', 'up' }) do
            local v = leaf[key]

            if type(v) ~= 'table' or type(v[1]) ~= 'number' or type(v[2]) ~= 'number' or type(v[3]) ~= 'number' then
                return {}
            end

            clean[key] = { v[1], v[2], v[3] }
        end

        clean.side = leaf.side == -1 and -1 or 1
        leaves[i] = clean
    end

    return { leaves = leaves }
end

function m.RepairDoor(groupId, doorIdx)
    local state = m.GetDoorState(groupId, doorIdx)
    local _, door = m.GetStoredDoor(groupId, doorIdx)

    if not state or not state.broken then
        return false
    end

    state.broken = nil
    state.repairAt = nil
    state.locked = door and door.defaultLocked == true or false
    m.DoorsSync:Upsert(state.syncId, { groupId = state.groupId, doorIdx = state.doorIdx, locked = state.locked })
    broadcastBreak(state, false)

    return true
end

m.RegisterBreachKind('door', {
    canBreach = function(player, id)
        local groupId, doorIdx = splitDoorId(id)
        local _, door = m.GetStoredDoor(groupId, doorIdx)
        local state = m.GetDoorState(groupId, doorIdx)

        if not door or not state then
            return 'Porte introuvable'
        end

        if door.unbreakable then
            return 'Cette porte ne cède pas'
        end

        if state.broken or not state.locked then
            return 'La porte est déjà ouverte'
        end

        local coords = door.object and door.object.coords
        local ped = GetPlayerPed(player.source)

        if not coords or ped == 0 or #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) > cfg().Distance + 3.0 then
            return 'Trop loin de la porte'
        end
    end,
    onBreached = function(player, id, fall)
        local groupId, doorIdx = splitDoorId(id)
        local _, door = m.GetStoredDoor(groupId, doorIdx)
        local state = m.GetDoorState(groupId, doorIdx)

        if not state then
            return false
        end

        local delay = tonumber(door and door.breachRepairDelay) or cfg().RepairDelay

        state.broken = readFall(fall)
        state.locked = false
        state.repairAt = os.time() + math.floor(delay * 60)
        m.DoorsSync:Upsert(state.syncId, { groupId = state.groupId, doorIdx = state.doorIdx, locked = false })
        broadcastBreak(state, true)

        return true
    end,
})

m.RegisterBreachKind('property', {
    canBreach = function(player, id)
        local properties = Modules.Get('properties-gta5')

        if not properties or not properties.GrantEmergencyEntry then
            return 'Indisponible'
        end

        local property = properties.GetProperty and properties.GetProperty(id)
        local extra = property and property.extra
        local parent = extra and extra.parentId and properties.GetProperty(extra.parentId)
        local coords = extra and (extra.coords or parent and parent.extra and parent.extra.coords)
        local ped = GetPlayerPed(player.source)

        if not coords then
            return 'Porte introuvable'
        end

        if ped == 0 or #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) > cfg().Distance + 3.0 then
            return 'Trop loin de la porte'
        end
    end,
    onBreached = function(player, id)
        local properties = Modules.Get('properties-gta5')
        properties.GrantEmergencyEntry(id)
        player:Notify("La porte a cédé : l'entrée est ouverte un moment.")

        return true
    end,
})

m:OnNetCb('breach:begin', function(playerId, reply, kind, id)
    local player = SEED.GetPlayer(playerId)
    local handlers = type(kind) == 'string' and kinds[kind]

    if not player or not handlers or id == nil then
        return reply('Impossible')
    end

    if not player:HasItem(RAM_ITEM) then
        return reply('Il vous faut un bélier')
    end

    if takenBySomeoneElse(kind, id, playerId) then
        return reply("Quelqu'un enfonce déjà cette porte")
    end

    local err = handlers.canBreach(player, id)

    if err then
        return reply(err)
    end

    breaches[playerId] = { kind = kind, id = id, stage = 1, stageAt = nowMs(), lastAt = nowMs() }
    reply(nil)
end)

m:OnNetCb('breach:stage', function(playerId, reply, won)
    local breach = breaches[playerId]

    if not breach then
        return reply(false)
    end

    local at = nowMs()

    if at - breach.stageAt < cfg().MinStageMs then
        won = false
    end

    breach.lastAt = at
    breach.stageAt = at

    if won == true then
        breach.stage = breach.stage + 1
    end

    local ped = GetPlayerPed(playerId)
    local coords = ped ~= 0 and GetEntityCoords(ped) or nil

    if coords then
        for _, other in pairs(SEED.GetPlayers()) do
            local otherPed = other.source ~= playerId and GetPlayerPed(other.source) or 0

            if otherPed ~= 0 and #(GetEntityCoords(otherPed) - coords) < cfg().FxDistance then
                m:EmitClient('breachHit', other.source, breach.kind, breach.id, coords, won == true and 2 or 1)
            end
        end
    end

    reply(breach.stage)
end)

m:OnNetCb('breach:finish', function(playerId, reply, fall)
    local breach = breaches[playerId]
    local player = SEED.GetPlayer(playerId)
    breaches[playerId] = nil

    if not breach or not player or breach.stage <= #cfg().Stages then
        return reply(false)
    end

    local handlers = kinds[breach.kind]

    if handlers.canBreach(player, breach.id) then
        return reply(false)
    end

    local ok, result = pcall(handlers.onBreached, player, breach.id, fall)

    if not ok then
        IO.Warn(('doors: breach %s %s failed: %s'):format(breach.kind, tostring(breach.id), tostring(result)))
    end

    reply(ok and result ~= false)
end)

m:OnNet('breach:cancel', function(playerId)
    breaches[playerId] = nil
end)

m:OnNet('repairDoor', function(playerId, groupId, doorIdx)
    local player = SEED.GetPlayer(playerId)
    local record, door = m.GetStoredDoor(groupId, doorIdx)

    if not player or not record or not door or not m.CanUseDoorsGroup(player, record) then
        return
    end

    local coords = door.object and door.object.coords
    local ped = GetPlayerPed(playerId)

    if coords and ped ~= 0 and #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) < 10.0 then
        m.RepairDoor(groupId, doorIdx)
    end
end)

SEED.On('player:dropped', function(player)
    if player then
        breaches[player.source] = nil
    end
end)

SEED.On('player:characterSelected', function(player)
    for _, state in pairs(m.DoorStates or {}) do
        if state.broken then
            m:EmitClient('doorBreakState', player.source, state.groupId, state.doorIdx, state.broken, state.locked == true, false)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(30000)

        local now = os.time()

        for _, state in pairs(m.DoorStates or {}) do
            if state.broken and state.repairAt and state.repairAt <= now then
                m.RepairDoor(state.groupId, state.doorIdx)
            end
        end
    end
end)
