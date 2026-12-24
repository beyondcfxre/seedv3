--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('music-gta5')

local function guard(playerId, trackId)
    local player = SEED.GetPlayer(playerId)

    if not m.CanModerate(player) then
        return nil, 'NOT_ALLOWED'
    end

    local track = m.GetTrackById(trackId)

    if not track then
        return nil, 'NOT_FOUND'
    end

    return player, track
end

local function cleanReason(reason)
    if type(reason) ~= 'string' then
        return nil
    end

    reason = reason:sub(1, 200)

    return reason ~= '' and reason or nil
end

m:OnNetCb('moderation:approve', function(playerId, reply, trackId)
    local player, track = guard(playerId, trackId)

    if not player then
        return reply(track)
    end

    if track.status ~= 'pending' then
        return reply('ALREADY_REVIEWED')
    end

    track.status = 'approved'
    track.reviewedAt = os.time()
    track.reviewedBy = player:GetCharacterId()
    m.save(track)

    m.emitModerators('music:pending:remove', track.id)
    m.emitAll('music:catalogue:add', m.clientTrack(track))

    reply(nil)
end)

m:OnNetCb('moderation:reject', function(playerId, reply, trackId, reason)
    local player, track = guard(playerId, trackId)

    if not player then
        return reply(track)
    end

    if track.status ~= 'pending' then
        return reply('ALREADY_REVIEWED')
    end

    track.status = 'rejected'
    track.reviewedAt = os.time()
    track.reviewedBy = player:GetCharacterId()
    track.reviewNote = cleanReason(reason)
    m.Refund(track)
    m.save(track)

    m.emitModerators('music:pending:remove', track.id)

    reply(nil)
end)

m:OnNetCb('moderation:remove', function(playerId, reply, trackId, reason)
    local player, track = guard(playerId, trackId)

    if not player then
        return reply(track)
    end

    if track.status ~= 'approved' then
        return reply('ALREADY_REVIEWED')
    end

    track.status = 'removed'
    track.reviewedAt = os.time()
    track.reviewedBy = player:GetCharacterId()
    track.reviewNote = cleanReason(reason)
    m.save(track)

    m.emitAll('music:catalogue:remove', track.id)

    reply(nil)
end)

m:OnNetCb('moderation:edit', function(playerId, reply, trackId, fields)
    local player, track = guard(playerId, trackId)

    if not player then
        return reply(track)
    end

    if type(fields) ~= 'table' then
        return reply('INVALID_TITLE')
    end

    for _, name in ipairs({ 'title', 'artist' }) do
        local value = fields[name]

        if value ~= nil then
            if type(value) ~= 'string' or #value == 0 or #value > 60 then
                return reply(name == 'title' and 'INVALID_TITLE' or 'INVALID_ARTIST')
            end

            track[name] = value
        end
    end

    m.save(track)

    if track.status == 'approved' then
        m.emitAll('music:catalogue:update', m.clientTrack(track))
    elseif track.status == 'pending' then
        m.emitModerators('music:pending:update', track)
    end

    reply(nil)
end)
