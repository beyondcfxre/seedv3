--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('npcs')

if not m then
    return
end

local ServerNpc = SEED.Classes.ServerNpc

m.Npcs = m.Npcs or {}
local bucketByKey = {}

local function keyOf(uid)
    return m.EncodeNpcSyncKey(uid)
end

function m.AddNpc(uid, data)
    if type(data) ~= 'table' or not data.model or not data.coords then
        IO.Warn('npcs#AddNpc expects a data table with model and coords')
        return nil
    end

    local key = keyOf(uid)
    local existing = m.Npcs[key]

    if existing then
        return m.UpdateNpc(uid, data)
    end

    local npc = ServerNpc(uid, data)
    m.Npcs[key] = npc

    local bucket = math.floor(tonumber(data.bucket) or 0)
    bucketByKey[key] = bucket

    m.NpcsSync:Upsert(key, npc:ToSyncRecord(), bucket)

    SEED.Emit('npc:added', npc)
    return npc
end

function m.RemoveNpc(uid)
    local key = keyOf(uid)
    local npc = m.Npcs[key]

    if not npc then
        return false
    end

    m.Npcs[key] = nil
    bucketByKey[key] = nil
    m.NpcsSync:Remove(key)

    SEED.Emit('npc:removed', npc)
    return true
end

function m.UpdateNpc(uid, data)
    local key = keyOf(uid)
    local npc = m.Npcs[key]

    if not npc then
        return nil
    end

    npc:Update(data)

    local bucket = math.floor(tonumber(data.bucket) or bucketByKey[key] or 0)
    bucketByKey[key] = bucket

    m.NpcsSync:Upsert(key, npc:ToSyncRecord(), bucket)

    SEED.Emit('npc:updated', npc)
    return npc
end

function m.GetNpc(uid)
    return m.Npcs[keyOf(uid)]
end

function m.GetNpcs()
    return m.Npcs
end

function m.GetNpcsByBucket(bucketName)
    local found = {}

    for key, npc in pairs(m.Npcs) do
        if (bucketByKey[key] or 0) == bucketName then
            found[key] = npc
        end
    end

    return found
end

function m.Clear()
    for key, npc in pairs(m.Npcs) do
        m.NpcsSync:Remove(key)
        m.Npcs[key] = nil
        bucketByKey[key] = nil
        SEED.Emit('npc:removed', npc)
    end
end

local interactionListeners = {}

function m.OnInteract(fn)
    if type(fn) == 'function' then
        interactionListeners[#interactionListeners + 1] = fn
    end

    return m
end

m:OnNet('interact', function(playerId, npcUid)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local npc = m.GetNpc(npcUid)

    if not npc then
        return
    end

    if #(player:GetCoords() - vector3(npc.coords.x, npc.coords.y, npc.coords.z)) > 15.0 then
        return
    end

    for i = 1, #interactionListeners do
        local ok, err = pcall(interactionListeners[i], player, npc)

        if not ok then
            IO.Error(('npcs: interaction listener failed: %s'):format(tostring(err)))
        end
    end

    SEED.Emit('npc:interacted', player, npc)
end)

function m.RequestRpc(npcUid, funcName, argsPayload, playerId)
    if playerId then
        m:EmitClient('rpc', playerId, npcUid, funcName, argsPayload)
        return
    end

    for _, player in pairs(SEED.GetPlayers()) do
        m:EmitClient('rpc', player.source, npcUid, funcName, argsPayload)
    end
end

CreateThread(function()
    local worldEditor = Modules.Get('world-editor')

    if not worldEditor then
        return
    end

    local function syncNode(node)
        if not node or node.nodeType ~= 'npcs' then
            return
        end

        if type(node.toSyncData) == 'function' then
            local ok, data = pcall(node.toSyncData, node)
            if ok then
                m.AddNpc(node.uid or node.id, data)
            end
        end
    end

    if type(worldEditor.On) == 'function' then
        worldEditor:On('nodeSpawned', syncNode)
        worldEditor:On('nodeRemoved', function(node)
            if node and node.nodeType == 'npcs' then
                m.RemoveNpc(node.uid or node.id)
            end
        end)
    end
end)

m:OnStart(function()
    IO.Debug(('npcs: %d npcs registered'):format((function()
        local count = 0
        for _ in pairs(m.Npcs) do
            count = count + 1
        end
        return count
    end)()))
end)

exports('AddNpc', m.AddNpc)
exports('RemoveNpc', m.RemoveNpc)
exports('UpdateNpc', m.UpdateNpc)
exports('GetNpc', m.GetNpc)
exports('RequestRpc', m.RequestRpc)
