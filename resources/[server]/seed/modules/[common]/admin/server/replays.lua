--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}
local COLLECTION <const> = 'admin_replays'

local replaysByPlayer = {}

local pendingByPlayer = {}

local function replaysOf(playerId)
    local replays = replaysByPlayer[playerId]

    if not replays then
        replays = {}
        replaysByPlayer[playerId] = replays
    end

    return replays
end

function m.StoreReplayUrl(player, key, url)
    local replays = replaysOf(player.source)

    replays[key] = replays[key] or { key = key, label = ('Replay %s'):format(key), reason = 'unknown' }
    replays[key].url = url

    DB.Set(COLLECTION, ('%s:%s'):format(player:GetCharacterId() or player:GetName(), key), {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        key = key,
        url = url,
        createdAt = os.time(),
    })
end

m:OnNetCb('getPlayerReplays', function(playerId, reply, targetId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'view_player_replays') then
        return reply(ERR.NO_PERMISSION)
    end

    local target = SEED.GetPlayer(tonumber(targetId) or -1)

    if not target then
        return reply(ERR.INVALID_PARAM)
    end

    local list = {}
    local cached = replaysByPlayer[target.source] or {}

    for key, replay in pairs(cached) do
        list[#list + 1] = {
            key = replay.key,
            label = replay.label or ('Replay %s'):format(key),
            reason = replay.reason or 'unknown',
            uploading = replay.uploading == true,
            url = replay.url,
        }
    end

    table.sort(list, function(a, b)
        return tostring(a.key) < tostring(b.key)
    end)

    if #list == 0 then
        for _, document in pairs(DB.All(COLLECTION)) do
            if document.characterId == target:GetCharacterId() and document.url then
                list[#list + 1] = {
                    key = tonumber(document.key) or document.key,
                    label = ('Replay %s'):format(document.key),
                    reason = 'unknown',
                    url = document.url,
                }
            end
        end
    end

    reply(nil, list)
end)

m:OnNetCb('uploadPlayerReplay', function(playerId, reply, targetId, key)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'view_player_replays') then
        return reply(ERR.NO_PERMISSION)
    end

    local target = SEED.GetPlayer(tonumber(targetId) or -1)

    if not target then
        return reply('not_found')
    end

    local replays = replaysOf(target.source)
    local replay = replays[tostring(key)]

    if not replay then
        return reply('not_found')
    end

    if replay.uploading then
        return reply('uploading')
    end

    replay.uploading = true
    pendingByPlayer[target.source] = playerId

    m:EmitClient('uploadReplay', target.source, key, replay.url)

    reply(nil)
end)

m:OnNet('replayUploaded', function(playerId, key, ok, url, missing)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local replays = replaysOf(player.source)
    local replay = replays[tostring(key)]

    if replay then
        replay.uploading = false

        if ok == true and type(url) == 'string' and url ~= '' then
            replay.url = url
            m.StoreReplayUrl(player, tostring(key), url)
        end
    end

    local staffId = pendingByPlayer[player.source]
    pendingByPlayer[player.source] = nil

    if staffId then
        local staff = SEED.GetPlayer(staffId)

        if staff then
            if ok == true and type(url) == 'string' then
                m:EmitClient('playerReplayUploaded', staff.source, player.source, key, url)
            else
                m:EmitClient('playerReplayUploadFailed', staff.source, player.source, key, missing == true)
            end
        end
    end
end)

m:OnNet('replayStoreFailed', function(playerId, key)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local staffId = pendingByPlayer[player.source]
    pendingByPlayer[player.source] = nil

    local staff = staffId and SEED.GetPlayer(staffId)

    if staff then
        m:EmitClient('playerReplayUploadFailed', staff.source, player.source, key, true)
    end
end)

SEED.On('player:dropped', function(player)
    replaysByPlayer[player.source] = nil
    pendingByPlayer[player.source] = nil
end)
