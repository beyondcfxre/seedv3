--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local Init = m.Init
local cache = {}

function Init.BuildContent(nodeType)
    if nodeType == m.INIT_SETTINGS_SEGMENT then
        local values = {}

        for settingsId, record in pairs(m.Store.settings) do
            if type(settingsId) == 'string' and settingsId:sub(1, 7) ~= 'folder:' then
                values[settingsId] = record.values or {}
            end
        end

        return values
    end

    local list = m.Store.GetNodesOfType(nodeType)
    local content = {}

    for i = 1, #list do
        content[i] = m.Store.BuildClientData(list[i])
    end

    return content
end

function Init.BuildSegment(key)
    local cached = cache[key]

    if cached then
        return cached
    end

    local content = Init.BuildContent(key)
    local blob = msgpack.pack(content)
    local segment = {
        fingerprint = Crypto.hash64(blob),
        blob = blob,
        size = #blob,
    }

    cache[key] = segment

    return segment
end

function Init.Invalidate(nodeType)
    if nodeType then
        cache[nodeType] = nil
    else
        table.wipe(cache)
    end
end

function Init.CanReceive(playerId, key)
    if key == m.INIT_SETTINGS_SEGMENT then
        return true
    end

    local manager = m.WorldRoot.nodeManagers[key]

    if not manager then
        return false
    end

    if not manager.serverOnly then
        return true
    end

    return m.HasEditorAccess(SEED.GetPlayer(playerId))
end

function Init.Manifest(playerId)
    local manifest = {}

    for nodeType in pairs(m.WorldRoot.nodeManagers) do
        if not playerId or Init.CanReceive(playerId, nodeType) then
            manifest[nodeType] = Init.BuildSegment(nodeType).fingerprint
        end
    end

    manifest[m.INIT_SETTINGS_SEGMENT] = Init.BuildSegment(m.INIT_SETTINGS_SEGMENT).fingerprint

    return manifest
end

function Init.Live()
    return {}
end

function Init.Send(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        if player:GetSession('worldEditorInitSent') then
            return
        end

        player:SetSession('worldEditorInitSent', true)
    end

    m:EmitClient('initWorldEditor', playerId, Init.Manifest(playerId), Init.Live())
end

function Init.SendSegments(playerId, keys)
    local segments = {}

    for key in pairs(keys) do
        if Init.CanReceive(playerId, key) then
            segments[key] = Init.BuildSegment(key)
        end
    end

    m:EmitClient('initWorldEditorSegments', playerId, segments)
end
