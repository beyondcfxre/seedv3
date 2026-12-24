--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('instance')

if not m then
    return
end

local FIRST_BUCKET <const> = 1000
local LAST_BUCKET <const> = 60000

local instancesByBucket = {}

m.instances = m.instances or {}

m.playerInstance = m.playerInstance or {}

local function allocateBucket()
    for bucket = FIRST_BUCKET, LAST_BUCKET do
        if not instancesByBucket[bucket] then
            return bucket
        end
    end

    return 0
end

function m.GetPlayerInstance(playerId)
    local instanceId = m.playerInstance[playerId]
    return instanceId and m.instances[instanceId] or nil
end

function m.GetInstance(instanceId)
    return m.instances[instanceId]
end

function m.GetInstances()
    local list = {}

    for _, instance in pairs(m.instances) do
        list[#list + 1] = instance
    end

    return list
end

local function broadcast(instance, eventName, ...)
    local players = {}

    for playerId in pairs(instance.players) do
        players[#players + 1] = playerId
    end

    if #players > 0 then
        m:EmitClients(eventName, players, ...)
    end
end

local function setPlayerBucket(instance, playerId)
    local player = SEED.GetPlayer(playerId)

    if SetPlayerRoutingBucket then
        SetPlayerRoutingBucket(playerId, instance.bucket)
    end

    if player then
        player:SetSession('routingBucket', instance.bucket)
        player:SetSession('instanceId', instance.id)

        local ped = player:GetPed()
        if ped and ped ~= 0 and DoesEntityExist(ped) and SetEntityRoutingBucket then
            SetEntityRoutingBucket(ped, instance.bucket)
        end
    end
end

local function clearPlayerBucket(playerId)
    local player = SEED.GetPlayer(playerId)

    if SetPlayerRoutingBucket then
        SetPlayerRoutingBucket(playerId, 0)
    end

    if player then
        player:SetSession('routingBucket', 0)
        player:SetSession('instanceId', nil)

        local ped = player:GetPed()
        if ped and ped ~= 0 and DoesEntityExist(ped) and SetEntityRoutingBucket then
            SetEntityRoutingBucket(ped, 0)
        end
    end
end

function m.CreateInstance(_type, options)
    options = options or {}

    local hostServerId = options.hostServerId
    local bucket = allocateBucket()

    local instance = {
        id = DB.GenerateId(),
        type = tostring(_type or 'generic'),
        bucket = bucket,
        hostServerId = hostServerId,
        players = {},
        extra = options.extra or {},
        maxPlayers = options.maxPlayers or 32,
        public = options.public == true,
        createdAt = os.time(),
    }

    m.instances[instance.id] = instance
    instancesByBucket[bucket] = instance

    if hostServerId then
        m.EnterInstance(hostServerId, instance.id)
    end

    return instance
end

function m.CloseInstance(instanceId)
    local instance = m.instances[instanceId]

    if not instance then
        return false
    end

    local playerIds = {}

    for playerId in pairs(instance.players) do
        playerIds[#playerIds + 1] = playerId
    end

    for i = 1, #playerIds do
        m.ExitInstance(playerIds[i], instance)
    end

    m.instances[instanceId] = nil
    instancesByBucket[instance.bucket] = nil

    for _, player in pairs(SEED.GetPlayers()) do
        m:EmitClient('closed', player.source, instanceId)
    end

    SEED.Emit('instance:closed', instance)
    return true
end

function m.EnterInstance(playerId, instanceId)
    local player = SEED.GetPlayer(playerId)
    local instance = m.instances[instanceId]

    if not player or not instance then
        return false
    end

    if m.playerInstance[playerId] then
        m.ExitInstance(playerId)
    end

    local count = 0
    for _ in pairs(instance.players) do
        count = count + 1
    end

    if count >= (instance.maxPlayers or 32) then
        return false
    end

    instance.players[playerId] = true
    m.playerInstance[playerId] = instance.id

    setPlayerBucket(instance, playerId)

    m:EmitClient('entered', playerId, instance)

    local others = {}

    for otherId in pairs(instance.players) do
        if otherId ~= playerId then
            others[#others + 1] = otherId
        end
    end

    if #others > 0 then
        m:EmitClients('playerEntered', others, instance.id, playerId, player:GetFullName() or player:GetName())
    end

    SEED.Emit('instance:entered', player, instance)
    return true
end

function m.ExitInstance(playerId, knownInstance)
    local instanceId = m.playerInstance[playerId]
    local instance = knownInstance or (instanceId and m.instances[instanceId])

    m.playerInstance[playerId] = nil

    if not instance then
        clearPlayerBucket(playerId)
        return false
    end

    instance.players[playerId] = nil

    clearPlayerBucket(playerId)
    m:EmitClient('exited', playerId, instance.id)

    local player = SEED.GetPlayer(playerId)
    local name = player and (player:GetFullName() or player:GetName()) or ''

    broadcast(instance, 'playerExited', instance.id, playerId, name)
    SEED.Emit('instance:exited', player, instance)

    return true
end

function m.SetHost(instanceId, playerId)
    local instance = m.instances[instanceId]

    if not instance then
        return
    end

    instance.hostServerId = playerId
    broadcast(instance, 'hostChanged', instanceId, playerId)
end

m:OnNet('createInstance', function(playerId, _type, extra)
    local player = SEED.GetPlayer(playerId)

    if not player or type(_type) ~= 'string' or #_type > 64 then
        return
    end

    local existing = m.GetPlayerInstance(playerId)

    if existing then
        m:EmitClient('created', playerId, existing, true)
        return
    end

    for otherId, other in pairs(m.instances) do
        if other.hostServerId == playerId and next(other.players) == nil then
            m.CloseInstance(otherId)
        end
    end

    extra = type(extra) == 'table' and extra or {}
    extra.invited = nil

    local instance = m.CreateInstance(_type, {
        hostServerId = playerId,
        extra = extra,
    })

    m:EmitClient('created', playerId, instance, false)
end)

m:OnNet('enterInstance', function(playerId, instanceId)
    if type(instanceId) ~= 'string' then
        return
    end

    local instance = m.instances[instanceId]

    if not instance then
        return
    end

    if not instance.public and instance.hostServerId ~= playerId then
        if not instance.players[playerId] and not (instance.extra.invited and instance.extra.invited[playerId]) then
            return
        end
    end

    m.EnterInstance(playerId, instanceId)
end)

m:OnNet('exitInstance', function(playerId)
    m.ExitInstance(playerId)
end)

m:OnNet('closeInstance', function(playerId, instanceId)
    local instance = m.instances[instanceId]

    if not instance then
        return
    end

    local player = SEED.GetPlayer(playerId)

    if instance.hostServerId ~= playerId and not (player and player:HasPermission('staff')) then
        return
    end

    m.CloseInstance(instanceId)
end)

m:OnNet('inviteToInstance', function(playerId, targetServerId)
    local instance = m.GetPlayerInstance(playerId)
    local target = SEED.GetPlayer(targetServerId)

    if not instance or not target or instance.id ~= m.playerInstance[playerId] then
        return
    end

    instance.extra.invited = instance.extra.invited or {}
    instance.extra.invited[targetServerId] = true

    m:EmitClient('invitedToInstance', targetServerId, instance.id, instance.type)
end)

SEED.On('player:characterUnloaded', function(player)
    if m.playerInstance[player.source] then
        m.ExitInstance(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local instanceId = m.playerInstance[src]

    if not instanceId then
        return
    end

    local instance = m.instances[instanceId]
    m.playerInstance[src] = nil

    if not instance then
        return
    end

    instance.players[src] = nil

    if instance.hostServerId == src and next(instance.players) == nil then
        m.CloseInstance(instanceId)
        return
    end

    local playerName = GetPlayerName(src) or ''
    broadcast(instance, 'playerExited', instanceId, src, playerName)
end)

exports('CreateInstance', m.CreateInstance)
exports('EnterInstance', m.EnterInstance)
exports('ExitInstance', m.ExitInstance)
exports('CloseInstance', m.CloseInstance)
exports('GetInstance', m.GetInstance)
