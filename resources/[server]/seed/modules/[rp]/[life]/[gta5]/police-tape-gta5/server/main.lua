--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('police-tape-gta5')
local CFG = m:CFG()

local SYNC_DISTANCE <const> = 200.0

local tapes = {}
local lastId = 0
local count = 0

local known = {}
local lastPlace = {}

local function jobsbuilder()
    return Modules.Get('jobsbuilder')
end

local function hasJob(player, schemaName)
    local jb = jobsbuilder()
    return jb ~= nil and jb.GetPlayerJobOfSchema ~= nil and jb.GetPlayerJobOfSchema(player, schemaName) ~= nil
end

local function hasAnyJob(player)
    for _, job in ipairs(CFG.Jobs or {}) do
        if hasJob(player, job) then
            return true
        end
    end

    return false
end

local function isStaff(player)
    return player:HasPermission(CFG.StaffPermission or 'staff_remove_billboards')
end

local function publicData(tape)
    return { id = tape.id, a = tape.a, b = tape.b, s = tape.s, ap = tape.ap, bp = tape.bp, o = tape.o, t = tape.t }
end

local function middle(tape)
    return (tape.a + tape.b) / 2
end

local function nearPlayers(tape)
    local list, center = {}, middle(tape)

    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)

        local ped = GetPlayerPed(id)

        if ped ~= 0 and #(GetEntityCoords(ped) - center) <= SYNC_DISTANCE then
            list[#list + 1] = id
        end
    end

    return list
end

local function removeTapes(ids)
    local removed = {}

    for _, id in ipairs(ids) do
        if tapes[id] then
            tapes[id] = nil
            count = count - 1
            removed[#removed + 1] = id
        end
    end

    if #removed == 0 then
        return
    end

    for playerId, set in pairs(known) do
        local theirs = {}

        for _, id in ipairs(removed) do
            if set[id] then
                set[id] = nil
                theirs[#theirs + 1] = id
            end
        end

        if #theirs > 0 then
            m:EmitClient('removeTapes', playerId, theirs)
        end
    end
end

local function toVec3(v)
    if type(v) == 'vector3' then
        return v
    end

    return type(v) == 'table' and tonumber(v.x) and vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0) or nil
end

m:OnNet('requestPlacing', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and hasAnyJob(player) then
        m:EmitClient('startPlacing', playerId)
    end
end)

m:OnNet('place', function(playerId, a, b, postA, postB, styleIndex)
    local player = SEED.GetPlayer(playerId)
    local P = CFG.Placement or {}

    a, b, styleIndex = toVec3(a), toVec3(b), math.tointeger(tonumber(styleIndex))

    if not player or not a or not b or not styleIndex then
        return
    end

    local style = CFG.Styles[styleIndex]

    if not style or not hasJob(player, style.job) then
        return
    end

    if lastPlace[playerId] and GetGameTimer() - lastPlace[playerId] < (P.CooldownMs or 600) then
        return
    end

    local length = #(a - b)

    if not (length >= (P.MinLength or 0.75) and length <= (P.MaxLength or 15.0) + 0.5) then
        return
    end

    local at = player:GetCoords()
    local reach = (P.Reach or 8.0) + 3.0

    if not at or not (math.min(#(at - a), #(at - b)) <= reach) then
        return
    end

    local characterId = tostring(player:GetCharacterId())
    local mine = 0

    for _, tape in pairs(tapes) do
        if tape.o == characterId then
            mine = mine + 1
        end
    end

    local limits = CFG.Limits or {}

    if mine >= (limits.PerCharacter or 30) or count >= (limits.Total or 600) then
        player:Notify('~r~Trop de rubalise d\195\169j\195\160 pos\195\169e.')
        return
    end

    local function post(index)
        index = math.tointeger(tonumber(index))
        return index and CFG.Posts[index] and index or nil
    end

    lastPlace[playerId] = GetGameTimer()
    lastId = lastId + 1
    count = count + 1

    local tape = { id = lastId, a = a, b = b, s = styleIndex, ap = post(postA), bp = post(postB), o = characterId, at = os.time() }
    tapes[tape.id] = tape

    local data = publicData(tape)

    for _, id in ipairs(nearPlayers(tape)) do
        known[id] = known[id] or {}
        known[id][tape.id] = true
        m:EmitClient('addTape', id, data)
    end
end)

m:OnNet('tear', function(playerId, tapeId, tearAt)
    local tape = tapes[tonumber(tapeId)]
    tearAt = tonumber(tearAt)

    if not tape then
        return
    end

    local player = SEED.GetPlayer(playerId)
    local at = player and player:GetCoords()

    if tape.t or not tearAt or tearAt ~= tearAt or not (CFG.Physics or {}).Tear or not at or #(at - middle(tape)) > #(tape.a - tape.b) / 2 + 15.0 then
        m:EmitClient('restoreTape', playerId, publicData(tape))
        return
    end

    tape.t = tearAt
    tape.tornAt = os.time()

    for id, set in pairs(known) do
        if set[tape.id] and id ~= playerId then
            m:EmitClient('tearTape', id, tape.id, tearAt)
        end
    end
end)

m:OnNet('remove', function(playerId, tapeId)
    local player = SEED.GetPlayer(playerId)
    local tape = tapes[tonumber(tapeId)]

    if not player or not tape then
        return
    end

    local mayRemove = hasAnyJob(player) or isStaff(player) or tape.o == tostring(player:GetCharacterId())

    if not mayRemove then
        return
    end

    local at = player:GetCoords()

    if not at or math.min(#(at - tape.a), #(at - tape.b)) > (CFG.RemoveDistance or 5.0) then
        return
    end

    removeTapes({ tape.id })
end)

local function syncPlayer(playerId)
    local ped = GetPlayerPed(playerId)

    if ped == 0 then
        return
    end

    local coords = GetEntityCoords(ped)
    local set = known[playerId] or {}
    local added, removed = {}, {}

    known[playerId] = set

    for id, tape in pairs(tapes) do
        local near = #(coords - middle(tape)) <= SYNC_DISTANCE

        if near and not set[id] then
            set[id] = true
            added[#added + 1] = publicData(tape)
        elseif not near and set[id] then
            set[id] = nil
            removed[#removed + 1] = id
        end
    end

    for id in pairs(set) do
        if not tapes[id] then
            set[id] = nil
        end
    end

    if #added > 0 or #removed > 0 then
        m:EmitClient('syncTapes', playerId, added, removed)
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(CFG.SectorCheckIntervalMs or 1000)

            if next(tapes) then
                for _, id in ipairs(GetPlayers()) do
                    syncPlayer(tonumber(id))
                end

                local now, expired = os.time(), {}

                for id, tape in pairs(tapes) do
                    if tape.tornAt and now - tape.tornAt >= ((CFG.Physics or {}).TornRemoveAfter or 180) then
                        expired[#expired + 1] = id
                    end
                end

                removeTapes(expired)
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    known[source] = nil
    lastPlace[source] = nil
end)
