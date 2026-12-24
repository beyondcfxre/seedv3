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

local MAX_SESSION <const> = 4 * 60 * 60

S.Register('bodycam', i18n('bodycam.label'), {
    category = 'device',
    icon = 'bodycam',
    weight = 0.3,
    isUnique = true,
    objectModelKey = 'gn_pd_prop_bodycam'
})

local function isRecording(player)
    return player:GetSession('bodycam:secret') ~= nil
end

local function storeSession(player, secret)
    local sessions = player:GetSession('bodycam:sessions') or {}
    player:SetSession('bodycam:sessions', sessions)

    sessions[secret] = {
        startedAt = os.time(),
        expiresAt = os.time() + MAX_SESSION,
    }
end

local function clearSession(player, secret)
    local sessions = player:GetSession('bodycam:sessions') or {}

    if secret then
        sessions[secret] = nil
    else
        sessions = {}
    end

    player:SetSession('bodycam:sessions', sessions)
    player:ClearSession('bodycam:secret')
    player:ClearSession('bodycam:startedAt')
end

local function startRecording(player)
    if isRecording(player) then
        return
    end

    local url = GetConvar('seed_bodycamUrl', '')

    if url == '' then
        url = GlobalCFG.BodycamUrl or ''
    end

    if url == '' then
        player:Notify(i18n('bodycam.error'))
        return
    end

    local secret = Utils.String.GetRandom(48)

    player:SetSession('bodycam:secret', secret)
    player:SetSession('bodycam:startedAt', os.time())
    storeSession(player, secret)

    m:EmitClient('bodycam:start', player.source, url, secret)

    S.Log(player, 'items.bodycam.started', '${actor} a démarré sa caméra-piéton', {})
end

local function stopRecording(player)
    if not isRecording(player) then
        return
    end

    local secret = player:GetSession('bodycam:secret')

    m:EmitClient('bodycam:stop', player.source)
    clearSession(player, secret)

    S.Log(player, 'items.bodycam.stopped', '${actor} a arrêté sa caméra-piéton', {})
end

m.StartRecording = startRecording
m.StopRecording = stopRecording
m.IsRecording = isRecording

m:OnNet('bodycam:ended', function(playerId, ok, error)
    local player = SEED.GetPlayer(playerId)
    local secret = player and player:GetSession('bodycam:secret')

    if not player then
        return
    end

    if error then
        player:Notify(i18n('bodycam.error'))
    end

    clearSession(player, secret)
end)

local bodycam = SEED.GetItem('bodycam')

if bodycam then
    bodycam:Action('use', i18n('use'), nil, function(player)
        if isRecording(player) then
            stopRecording(player)
        else
            startRecording(player)
        end
    end)
end

SEED.On('player:dropped', function(player)
    if isRecording(player) then
        clearSession(player)
    end
end)

SEED.On('player:characterDropped', function(player)
    if isRecording(player) then
        clearSession(player)
    end
end)
