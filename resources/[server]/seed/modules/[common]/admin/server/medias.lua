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

local TARGET_PLAYER <const> = 1
local TARGET_ZONE <const> = 2
local TARGET_SERVER <const> = 3

local MEDIA_VIDEO <const> = 1
local MEDIA_AUDIO <const> = 2

local function sendPlayMedia(playerId, mediaType, link, placementType)
    local player = SEED.GetPlayer(playerId)

    if player then
        m:EmitClient('playMedia', playerId, mediaType, link, placementType)
    end
end

m:OnNetCb('tryPlayMedia', function(playerId, reply, mediaType, link, targetType, targetInfos, placementType)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'play_video') then
        return reply(ERR.NO_PERMISSION)
    end

    mediaType = tonumber(mediaType)

    if mediaType ~= MEDIA_VIDEO and mediaType ~= MEDIA_AUDIO then
        return reply(ERR.INVALID_PARAM)
    end

    if type(link) ~= 'string' or not Utils.IsValidYoutubeUrl(link) then
        return reply(ERR.INVALID_PARAM)
    end

    placementType = tonumber(placementType) or 2

    if placementType ~= 1 and placementType ~= 2 then
        placementType = 2
    end

    targetType = tonumber(targetType)

    if targetType == TARGET_PLAYER then
        local target = SEED.GetPlayer(tonumber(targetInfos) or -1)

        if not target then
            return reply(ERR.INVALID_PARAM)
        end

        sendPlayMedia(target.source, mediaType, link, placementType)
        return reply(nil)
    end

    if targetType == TARGET_ZONE then
        local radius = math.max(1.0, math.min(500.0, tonumber(targetInfos) or 0.0))
        local coords = caller:GetCoords()

        for _, player in ipairs(ServerPlayer.GetNearby(coords, radius, caller.source)) do
            sendPlayMedia(player.source, mediaType, link, placementType)
        end

        return reply(nil)
    end

    if targetType == TARGET_SERVER then
        for _, player in pairs(SEED.GetPlayers()) do
            sendPlayMedia(player.source, mediaType, link, placementType)
        end

        return reply(nil)
    end

    reply(ERR.INVALID_PARAM)
end)

function m.StopMedia(playerId, mediaType)
    mediaType = tonumber(mediaType) or MEDIA_VIDEO

    if playerId then
        m:EmitClient('stopMedia', playerId, mediaType)
        return
    end

    for _, player in pairs(SEED.GetPlayers()) do
        m:EmitClient('stopMedia', player.source, mediaType)
    end
end
