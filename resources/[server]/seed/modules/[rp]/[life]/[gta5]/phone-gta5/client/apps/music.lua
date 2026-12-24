--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local music <const> = Modules.Get('music-gta5')

local function getConfig()
    local songs, artists = {}, {}

    for _, track in ipairs(music.GetCatalogue()) do
        songs[track.id] = { Title = track.title, Artist = track.artist, Cover = track.cover, Src = track.url, CreatedAt = track.createdAt }
        artists[track.artist] = artists[track.artist] or {}
    end

    return { Artists = artists, Albums = {}, Songs = songs }
end

function m.impl.GetMusicByUrl(url)
    for _, track in ipairs(music.GetCatalogue()) do
        if track.url == url then
            return { Title = track.title, Artist = track.artist, Cover = track.cover }
        end
    end

    return nil
end

music:On('catalogueChanged', function()
    m.UI.Send('music:catalogueChanged')
end)

SEED.On('playerEnteredVehicle', function()
    m.UI.Send('music:vehicleChanged')
end)

SEED.On('playerExitedVehicle', function()
    m.UI.Send('music:vehicleChanged')
end)

local LINK_WATCH_MS <const> = 500

local link = nil

local function watchLink(kind, id)
    if type(kind) ~= 'string' or (type(id) ~= 'string' and type(id) ~= 'number') then
        link = nil
        return
    end

    local watched = { kind = kind, id = id, inRange = true }
    link = watched

    CreateThread(function()
        while link == watched do
            local inRange = music.IsCastTargetInRange(watched.kind, watched.id)

            if inRange ~= watched.inRange then
                watched.inRange = inRange
                m.UI.Send('music:vehicleRange', inRange)
            end

            Wait(LINK_WATCH_MS)
        end
    end)
end

local function getPlaylists()
    local rows = m.AwaitCallback('music:getPlaylists')
    local playlists, byId = {}, {}

    for _, row in ipairs(type(rows) == 'table' and rows or {}) do
        local playlist = byId[row.id]

        if not playlist then
            playlist = { Id = row.id, Title = row.name, Cover = row.cover, IsOwner = row.phone_number == m.phoneState.number, Songs = {} }
            byId[row.id] = playlist
            playlists[#playlists + 1] = playlist
        end

        if row.song_id then
            playlist.Songs[#playlist.Songs + 1] = row.song_id
        end
    end

    return playlists
end

m.UI.On('Music', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'getConfig' then
        cb(getConfig())
    elseif action == 'createPlaylist' then
        m.TriggerCallback('music:createPlaylist', cb, data.name)
    elseif action == 'editPlaylist' then
        m.TriggerCallback('music:editPlaylist', cb, data.id, data.title, data.cover)
    elseif action == 'getPlaylists' then
        cb(getPlaylists())
    elseif action == 'deletePlaylist' then
        m.TriggerCallback('music:deletePlaylist', cb, data.id)
    elseif action == 'savePlaylist' then
        m.TriggerCallback('music:savePlaylist', cb, data.id)
    elseif action == 'addSong' then
        m.TriggerCallback('music:addSong', cb, data.id, data.song)
    elseif action == 'removeSong' then
        m.TriggerCallback('music:removeSong', cb, data.id, data.song)
    elseif action == 'getRights' then
        m.TriggerCallback('music:getRights', cb)
    elseif action == 'getMyPublications' then
        m.TriggerCallback('music:getMyPublications', cb)
    elseif action == 'publish' then
        if not m.impl.CanInteract() then
            return cb({ ok = false, error = 'RATE_LIMITED' })
        end

        m.TriggerCallback('music:publish', cb, data)
    elseif action == 'editPublication' then
        if not m.impl.CanInteract() then
            return cb({ ok = false, error = 'RATE_LIMITED' })
        end

        m.TriggerCallback('music:editPublication', cb, data)
    elseif action == 'getCastTargets' then
        cb(music.GetCastTargets())
    elseif action == 'cast' then
        local targetId = type(data.id) == 'number' and math.tointeger(data.id) or data.id

        local offset = type(data.offset) == 'number' and data.offset or nil

        if (data.sync ~= true and not m.impl.CanInteract()) or not music.Cast(data.kind, targetId, data.song, cb, offset) then
            cb(false)
        end
    elseif action == 'castStop' then
        local targetId = type(data.id) == 'number' and math.tointeger(data.id) or data.id

        cb(music.StopCast(data.kind, targetId))
    elseif action == 'vehicleLink' then
        watchLink(data.kind, type(data.id) == 'number' and math.tointeger(data.id) or data.id)
        cb(true)
    end
end)
