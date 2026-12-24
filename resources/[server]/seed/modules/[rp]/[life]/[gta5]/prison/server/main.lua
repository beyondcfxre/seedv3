--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')
local CFG = m:CFG()

local TABLE <const> = 'prisoners'

local YEAR_SECONDS <const> = CFG.PrisonYearSeconds or 48 * 60
local MAX_YEARS <const> = 15

local WORK_REDUCTION <const> = CFG.PrisonWorkReduction or 30
local WORK_MIN_INTERVAL <const> = 10

local JAIL_REACH <const> = 6.0

local prisoners = {}

local online = {}

local lastMeal = {}

local function jobs()
    return Modules.Get('jobsbuilder')
end

local function characterIdOf(player)
    local character = player and player:GetCharacter()
    return character and character.id and tostring(character.id) or nil
end

local function save(characterId)
    local record = prisoners[characterId]

    if record then
        DB.Set(TABLE, characterId, record)
    else
        DB.Delete(TABLE, characterId)
    end
end

function m.GetPrisonRecord(player)
    local characterId = characterIdOf(player)
    return characterId and prisoners[characterId] or nil
end

function m.IsPrisoner(player)
    local record = m.GetPrisonRecord(player)
    return record ~= nil and record.expiration > os.time()
end

local function canJail(player)
    if player:IsOwner() then
        return true
    end

    local jb = jobs()
    local character = player:GetCharacter()

    if not jb or not character then
        return false
    end

    for _, entry in ipairs(character.societies or {}) do
        if entry.type == 'job' and jb.GetSocietySchema(entry.id) == 'police' then
            local values = jb.GetJobNodeValues(entry.id)
            local power = values and tonumber(values.prisonPower) or 0

            if power == 1 then
                return true
            end

            if power == 2 and jb.HasJobPermission(player, entry.id, E.SGPG.POLICE.JAIL, 'POLICE') then
                return true
            end
        end
    end

    return false
end

function m.SetPrisoner(target, seconds, by)
    local characterId = characterIdOf(target)

    if not characterId then
        return false
    end

    if seconds <= 0 then
        return m.FreePrisoner(target)
    end

    local wasPrisoner = m.IsPrisoner(target)

    prisoners[characterId] = { expiration = os.time() + math.floor(seconds), by = by, at = os.time() }
    save(characterId)

    online[target.source] = online[target.source] or { lastWorkAt = 0 }

    if wasPrisoner then
        m:EmitClient('updatePrisonerExpiration', target.source, prisoners[characterId].expiration)
    else
        m:EmitClient('newPrisoner', target.source, prisoners[characterId].expiration)
    end

    return true
end

function m.FreePrisoner(target)
    local characterId = characterIdOf(target)

    if not characterId or not prisoners[characterId] then
        return false
    end

    prisoners[characterId] = nil
    save(characterId)
    online[target.source] = nil

    m:EmitClient('freePrisoner', target.source)

    return true
end

m:OnNetCb('getPlayerRpName', function(playerId, reply, targetId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)

    if not player or not target or not canJail(player) then
        return reply('?')
    end

    local character = target:GetCharacter()

    reply(character and ('%s %s'):format(character.firstname or '', character.lastname or '') or '?')
end)

m:OnNet('sendInPrison', function(playerId, targetId, years)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)

    years = math.tointeger(tonumber(years))

    if not player or not target or not years or years < 1 or years > MAX_YEARS then
        return
    end

    if not canJail(player) then
        player:Notify(i18n('generic_error'))
        return
    end

    local from, to = player:GetCoords(), target:GetCoords()

    if not from or not to or #(from - to) > JAIL_REACH then
        player:Notify('La personne doit être présente devant le guichet.')
        return
    end

    if m.SetPrisoner(target, years * YEAR_SECONDS, characterIdOf(player)) then
        player:Notify(('Détention appliquée : %d an(s).'):format(years))
        IO.Info(('prison: %s sent %s in for %d year(s)'):format(player:GetName(), target:GetName(), years))
    end
end)

m:OnNet('prisonerIntroFinished', function()
end)

m:OnNet('prisonerStartWork', function(playerId, workName)
    local player = SEED.GetPlayer(playerId)

    if player and m.IsPrisoner(player) and type(workName) == 'string' and CFG.Works and CFG.Works[workName] then
        online[playerId] = online[playerId] or { lastWorkAt = 0 }
        online[playerId].work = workName
    end
end)

m:OnNet('prisonerEndWork', function(playerId)
    if online[playerId] then
        online[playerId].work = nil
    end
end)

m:OnNet('prisonerWorking', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local state = online[playerId]
    local record = player and m.GetPrisonRecord(player)

    if not record or not state or not state.work then
        return
    end

    local now = os.time()

    if now - (state.lastWorkAt or 0) < WORK_MIN_INTERVAL then
        return
    end

    state.lastWorkAt = now
    record.expiration = math.max(now, record.expiration - WORK_REDUCTION)
    save(characterIdOf(player))

    m:EmitClient('updatePrisonerExpiration', playerId, record.expiration)
end)

m:OnNet('getMeal', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.IsPrisoner(player) then
        return
    end

    local characterId = characterIdOf(player)
    local now = os.time()
    local delay = CFG.PrisonMealDelay or 3600

    if lastMeal[characterId] and now - lastMeal[characterId] < delay then
        local left = delay - (now - lastMeal[characterId])
        player:Notify(('Kevin : Reviens dans %d minute(s) pour ton prochain plateau.'):format(math.ceil(left / 60)))
        return
    end

    lastMeal[characterId] = now

    SEED.AddStatus(player, 'hunger', 60)
    SEED.AddStatus(player, 'thirst', 60)

    player:Notify('Kevin : Bon appétit.')
end)

local deadGuards = {}

m:OnNet('guardKilled', function(playerId, guardId)
    if not SEED.GetPlayer(playerId) or type(guardId) ~= 'string' and type(guardId) ~= 'number' or #tostring(guardId) > 64 then
        return
    end

    local now = GetGameTimer()
    local respawnMs = (CFG.GuardsRespawnDelay or 300) * 1000

    if deadGuards[guardId] and now - deadGuards[guardId] < respawnMs then
        return
    end

    deadGuards[guardId] = now
    m:EmitClient('guardGotKilled', -1, guardId, 0)
end)

local function sendDeadGuards(playerId)
    local now = GetGameTimer()
    local respawnMs = (CFG.GuardsRespawnDelay or 300) * 1000

    for guardId, deadAt in pairs(deadGuards) do
        if now - deadAt < respawnMs then
            m:EmitClient('guardGotKilled', playerId, guardId, now - deadAt)
        else
            deadGuards[guardId] = nil
        end
    end
end

local function insidePolygon(point, polygon)
    local inside, j = false, #polygon

    for i = 1, #polygon do
        local a, b = polygon[i], polygon[j]

        if ((a.y > point.y) ~= (b.y > point.y)) and (point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x) then
            inside = not inside
        end

        j = i
    end

    return inside
end

local function isInPrison(coords)
    local polygon = CFG.BolingbrokeArea or CFG.BollingBrokeCoords

    if type(polygon) == 'table' and #polygon >= 3 then
        return insidePolygon(coords, polygon)
    end

    return #(vector2(coords.x, coords.y) - vector2(1690.0, 2590.0)) < 250.0
end

m:OnNetCb('prisonerEscaped', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.IsPrisoner(player) or not (online[playerId] and online[playerId].inside) then
        return reply(false)
    end

    local coords = player:GetCoords()

    if not coords or isInPrison(coords) then
        return reply(false)
    end

    local characterId = characterIdOf(player)

    prisoners[characterId] = nil
    save(characterId)
    online[playerId] = nil

    IO.Info(('prison: %s escaped from Bolingbroke'):format(player:GetName()))

    reply(true)
end)

local function restore(player)
    local record = m.GetPrisonRecord(player)

    if not record then
        return
    end

    if record.expiration <= os.time() then
        local characterId = characterIdOf(player)
        prisoners[characterId] = nil
        save(characterId)
        return
    end

    online[player.source] = { lastWorkAt = 0 }
    m:EmitClient('setPrisoner', player.source, record.expiration)
end

SEED.On('player:characterSelected', function(player)
    SetTimeout(3000, function()
        if SEED.GetPlayer(player.source) == player then
            restore(player)
            sendDeadGuards(player.source)
        end
    end)
end)

AddEventHandler('playerDropped', function()
    online[source] = nil
end)

m:OnStart(function()
    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        local count = 0

        for characterId, record in pairs(DB.All(TABLE) or {}) do
            if type(record) == 'table' and tonumber(record.expiration) then
                prisoners[tostring(characterId)] = record
                count = count + 1
            end
        end

        IO.Debug(('prison: %d prisoner record(s)'):format(count))

        for _, player in pairs(SEED.GetPlayers()) do
            restore(player)
        end

        while true do
            Wait(5000)

            local now = os.time()

            for playerId in pairs(online) do
                local player = SEED.GetPlayer(playerId)
                local record = player and m.GetPrisonRecord(player)

                if not record then
                    online[playerId] = nil
                elseif not online[playerId].inside and player:GetCoords() and isInPrison(player:GetCoords()) then
                    online[playerId].inside = true
                elseif record.expiration <= now then
                    m.FreePrisoner(player)
                    player:Notify('Vous avez purgé votre peine. Vous êtes libre.')
                end
            end
        end
    end)
end)

RegisterCommand('jail', function(source, args)
    local player = source > 0 and SEED.GetPlayer(source)

    if source > 0 and (not player or not player:IsOwner()) then
        return
    end

    local target = SEED.GetPlayer(tonumber(args[1]) or -1)
    local years = math.tointeger(tonumber(args[2])) or 1

    if target then
        m.SetPrisoner(target, math.max(1, math.min(MAX_YEARS, years)) * YEAR_SECONDS, 'staff')
    end
end, false)

RegisterCommand('unjail', function(source, args)
    local player = source > 0 and SEED.GetPlayer(source)

    if source > 0 and (not player or not player:IsOwner()) then
        return
    end

    local target = SEED.GetPlayer(tonumber(args[1]) or -1)

    if target then
        m.FreePrisoner(target)
    end
end, false)
