--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CFG = m:CFG()

local SLOP <const> = 2000

m.Jammers = m.Jammers or {}

local ERROR <const> = {
    GENERIC = 0x1,
    NEEDS_WALL = 0x2,
    TOO_FAR = 0x3,
    GONE = 0x4,
    CANCELLED = 0x5,
}

S.Register(CFG.Jammer.ItemName or 'signal_jammer', i18n('jammer'), {
    category = 'device',
    icon = 'jammer',
    weight = 2.0,
    isUnique = true,
    objectModelKey = 'ch_prop_ch_mobile_jammer_01x'
})

local function playerJammers(player)
    local list = player:GetSession('jammers') or {}
    player:SetSession('jammers', list)

    return list
end

local function findJammer(player, id)
    local jammer = m.Jammers[id]

    if not jammer then
        return nil
    end

    if jammer.ownerCharacterId ~= player:GetCharacterId() then
        return nil
    end

    return jammer
end

local function removeJammer(id, reason)
    local jammer = m.Jammers[id]

    if not jammer then
        return
    end

    m.Jammers[id] = nil
    DB.Delete('jammers', id)
    SEED.Emit('jammer:removed', jammer, reason)
end

m:OnNetCb('jammer:place', function(playerId, reply, coords, normal, heading)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return reply(ERROR.GENERIC)
    end

    if type(coords) ~= 'vector3' or type(normal) ~= 'vector3' then
        return reply(ERROR.GENERIC)
    end

    if #(player:GetCoords() - coords) > (CFG.Jammer.MaxPlacementDistance or 3.0) + 1.0 then
        return reply(ERROR.TOO_FAR)
    end

    local item = S.FindItem(player, nil, CFG.Jammer.ItemName or 'signal_jammer')

    if not item then
        return reply(ERROR.GENERIC)
    end

    local id = DB.GenerateId()

    S.Consume(player, item, 1)

    m.Jammers[id] = {
        id = id,
        ownerCharacterId = player:GetCharacterId(),
        ownerPlayerId = player.source,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        heading = tonumber(heading) or 0.0,
        radius = CFG.Jammer.Radius or 80.0,
        createdAt = os.time(),
        expiresAt = os.time() + math.floor((CFG.Jammer.Duration or 300000) / 1000),
        shots = 0,
    }

    DB.Set('jammers', id, m.Jammers[id])
    playerJammers(player)[#playerJammers(player) + 1] = id

    player:Notify(i18n('jammer_placed') or 'Brouilleur posé.')
    S.Log(player, 'items.jammer.placed', '${actor} a posé un brouilleur', { id = id })

    reply(nil, id)
end)

m:OnNet('jammer:cancelPlacement', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('jammer:placing')
    end
end)

m:OnNetCb('jammer:startDestroy', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) then
        return reply(ERROR.GENERIC)
    end

    local jammer, id = nil, nil

    for candidateId, candidate in pairs(m.Jammers) do
        local distance = #(vector3(candidate.coords.x, candidate.coords.y, candidate.coords.z) - player:GetCoords())

        if distance <= (CFG.Jammer.MaxDestroyDistance or 3.0) + 1.0 then
            jammer, id = candidate, candidateId
            break
        end
    end

    if not jammer then
        return reply(ERROR.GONE)
    end

    player:SetSession('jammer:destroying', {
        id = id,
        startedAt = GetGameTimer(),
    })

    reply(nil, CFG.Jammer.DestroyDuration or 5000)
end)

m:OnNet('jammer:cancelDestroy', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('jammer:destroying')
    end
end)

m:OnNetCb('jammer:destroy', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local work = player and player:GetSession('jammer:destroying')

    if not player or not work then
        return reply(ERROR.CANCELLED)
    end

    player:ClearSession('jammer:destroying')

    if GetGameTimer() - work.startedAt < (CFG.Jammer.DestroyDuration or 5000) - SLOP then
        return reply(ERROR.CANCELLED)
    end

    if not m.Jammers[work.id] then
        return reply(ERROR.GONE)
    end

    removeJammer(work.id, 'destroyed')

    S.Log(player, 'items.jammer.destroyed', '${actor} a détruit un brouilleur', { id = work.id })
    reply(nil)
end)

m:OnNet('jammer:shot', function(playerId, netId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local now = GetGameTimer()

    if now - (player:GetSession('jammer:lastShot') or 0) < 500 then
        return
    end

    player:SetSession('jammer:lastShot', now)

    for id, jammer in pairs(m.Jammers) do
        local distance = #(vector3(jammer.coords.x, jammer.coords.y, jammer.coords.z) - player:GetCoords())

        if distance <= (CFG.Jammer.MaxShotDistance or 250.0) then
            jammer.shots = (jammer.shots or 0) + 1

            if jammer.shots >= (CFG.Jammer.ShotsToBreak or 3) then
                removeJammer(id, 'shot')
            end

            return
        end
    end
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    m.Jammers = DB.All('jammers')

    while true do
        Wait(5000)

        local now = os.time()

        for id, jammer in pairs(m.Jammers) do
            if (jammer.expiresAt or 0) <= now then
                removeJammer(id, 'expired')
            end
        end
    end
end)

local jammerItem = SEED.GetItem(CFG.Jammer.ItemName or 'signal_jammer')

if jammerItem then
    jammerItem:Action('use', i18n('use'), nil, function(player, invItem)
        if not S.CanAct(player) then
            return
        end

        player:SetSession('jammer:placing', true)
        m:EmitClient('jammer:startPlacement', player.source)
    end)
end
