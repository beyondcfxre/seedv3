--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

local playlists = m.Store('music_playlists')
local saved = m.Store('music_saved')

local function musicMod()
    return Modules.Get('music-gta5')
end

local function ownPlaylist(number, id)
    local row = playlists:Get(tonumber(id))
    return row and row.phone_number == number and row or nil
end

m.cb.Register('music:getPlaylists', function(_, number)
    local rows = {}

    local function add(playlist)
        local songs = playlist.songs or {}

        if #songs == 0 then
            rows[#rows + 1] = { id = playlist.id, name = playlist.name, cover = playlist.cover, phone_number = playlist.phone_number }
        end

        for _, song in ipairs(songs) do
            rows[#rows + 1] = { id = playlist.id, name = playlist.name, cover = playlist.cover, phone_number = playlist.phone_number, song_id = song }
        end
    end

    for _, playlist in ipairs(playlists:Filter(function(r) return r.phone_number == number end)) do
        add(playlist)
    end

    for _, entry in ipairs(saved:Filter(function(r) return r.phone_number == number end)) do
        local playlist = playlists:Get(entry.playlist_id)

        if playlist then
            add(playlist)
        end
    end

    return rows
end, { default = {} })

m.cb.Register('music:createPlaylist', function(_, number, name)
    name = m.sv.Str(name, 30)

    if not name or name == '' then
        return false
    end

    return playlists:Insert({ phone_number = number, name = name, songs = {} }).id
end, { default = false })

m.cb.Register('music:editPlaylist', function(_, number, id, title, cover)
    local playlist = ownPlaylist(number, id)
    title = m.sv.Str(title, 30)

    if not playlist or not title or title == '' then
        return false
    end

    cover = m.sv.Str(cover, 500)

    playlist.name = title
    playlist.cover = cover and m.media.IsMediaLinkAllowed(cover) and cover or nil
    playlists:Save(playlist)

    return true
end, { default = false })

m.cb.Register('music:deletePlaylist', function(_, number, id)
    id = tonumber(id)

    local playlist = ownPlaylist(number, id)

    if playlist then
        playlists:Delete(playlist.id)
        saved:DeleteWhere(function(r) return r.playlist_id == playlist.id end)

        return true
    end

    return saved:DeleteWhere(function(r) return r.phone_number == number and r.playlist_id == id end) > 0
end, { default = false })

m.cb.Register('music:savePlaylist', function(_, number, id)
    local playlist = playlists:Get(tonumber(id))

    if not playlist or playlist.phone_number == number then
        return false
    end

    if not saved:First(function(r) return r.phone_number == number and r.playlist_id == playlist.id end) then
        saved:Insert({ phone_number = number, playlist_id = playlist.id })
    end

    return true
end, { default = false })

m.cb.Register('music:addSong', function(_, number, id, song)
    local playlist = ownPlaylist(number, id)
    local music = musicMod()

    if not playlist or type(song) ~= 'string' or (music and music.GetTrackById and not music.GetTrackById(song)) then
        return false
    end

    playlist.songs = type(playlist.songs) == 'table' and playlist.songs or {}

    for _, existing in ipairs(playlist.songs) do
        if existing == song then
            return true
        end
    end

    if #playlist.songs >= 200 then
        return false
    end

    playlist.songs[#playlist.songs + 1] = song
    playlists:Save(playlist)

    return true
end, { default = false })

m.cb.Register('music:removeSong', function(_, number, id, song)
    local playlist = ownPlaylist(number, id)

    if not playlist then
        return false
    end

    for i = #(playlist.songs or {}), 1, -1 do
        if playlist.songs[i] == song then
            table.remove(playlist.songs, i)
        end
    end

    playlists:Save(playlist)

    return true
end, { default = false })

m.cb.Register('music:getRights', function(source)
    local music = musicMod()
    local rights = music and music.GetRights and music.GetRights(SEED.GetPlayer(source)) or { allowed = false }

    return {
        allowed = rights.allowed == true,
        staff = rights.staff == true,
        autoApprove = rights.autoApprove == true,
        cost = rights.cost or 0,
        societyName = rights.societyName,
    }
end, { default = { allowed = false } })

m.cb.Register('music:getMyPublications', function(source)
    local music = musicMod()

    return music and music.GetPublications and music.GetPublications(SEED.GetPlayer(source)) or {}
end, { default = {} })

m.cb.Register('music:publish', function(source, _, data)
    local music = musicMod()

    if not music or not music.Publish then
        return { ok = false, error = 'GENERIC' }
    end

    return music.Publish(SEED.GetPlayer(source), data)
end, { default = { ok = false, error = 'GENERIC' } })

m.cb.Register('music:editPublication', function(source, _, data)
    local music = musicMod()

    if not music or not music.EditPublication then
        return { ok = false, error = 'GENERIC' }
    end

    return music.EditPublication(SEED.GetPlayer(source), data)
end, { default = { ok = false, error = 'GENERIC' } })

m.sv.OnFactoryReset(function(number)
    playlists:DeleteWhere(function(r) return r.phone_number == number end)
    saved:DeleteWhere(function(r) return r.phone_number == number end)
end)
