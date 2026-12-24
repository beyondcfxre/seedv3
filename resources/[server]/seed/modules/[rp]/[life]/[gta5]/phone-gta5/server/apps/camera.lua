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

local photos = m.Store('photos')
local albums = m.Store('photo_albums')

local PER_PAGE <const> = 32
local MEDIA_TYPES <const> = { selfies = 'selfie', screenshots = 'screenshot', imports = 'import' }

local CONVARS <const> = { Image = 'phone_upload_key_image', Video = 'phone_upload_key_video', Audio = 'phone_upload_key_audio' }

local function uploadKey(uploadType)
    local convar = CONVARS[uploadType]
    local value = convar and GetConvar(convar, '') or ''

    local keys = {}

    for key in value:gmatch('[^;%s]+') do
        keys[#keys + 1] = key
    end

    return #keys > 0 and keys[math.random(#keys)] or nil
end

m.cb.Register('camera:getPresignedUrl', function(_, _, uploadType)
    local key = uploadKey(uploadType)

    if not key then
        IO.Warn(('phone: no upload key (convar %s) for %s uploads'):format(tostring(CONVARS[uploadType]), tostring(uploadType)))
        return nil
    end

    local p = promise.new()

    PerformHttpRequest('https://api.fivemanage.com/api/v3/file/presigned-url', function(status, body)
        if status ~= 200 or type(body) ~= 'string' then
            IO.Warn(('phone: presigned url request failed (%s)'):format(tostring(status)))
            p:resolve(nil)
            return
        end

        local ok, decoded = pcall(json.decode, body)
        p:resolve(ok and type(decoded) == 'table' and type(decoded.data) == 'table' and decoded.data.presignedUrl or nil)
    end, 'GET', '', { Authorization = key })

    return Citizen.Await(p)
end)

m.cb.Register('camera:canImport', function()
    return true
end, { default = false })

local function ownPhoto(number, id)
    local row = photos:Get(tonumber(id))
    return row and row.phone_number == number and row or nil
end

local function albumOf(number, id)
    local album = albums:Get(tonumber(id))

    if not album then
        return nil
    end

    if album.phone_number == number then
        return album, true
    end

    for _, member in ipairs(album.members or {}) do
        if member == number then
            return album, false
        end
    end

    return nil
end

local function toClient(row)
    return {
        id = row.id,
        link = row.link,
        is_video = row.is_video == true,
        metadata = row.metadata,
        is_favourite = row.is_favourite == true,
        timestamp = row.timestamp,
        size = row.size or 0,
    }
end

m.cb.Register('camera:saveToGallery', function(_, number, link, size, isVideo, mediaType)
    link = m.sv.Str(link, 500)

    if not link or not link:match('^https?://') or not m.media.IsMediaLinkAllowed(link) then
        return false
    end

    return photos:Insert({
        phone_number = number,
        link = link,
        size = math.floor(tonumber(size) or 0),
        is_video = isVideo == true,
        metadata = type(mediaType) == 'string' and mediaType:sub(1, 20) or nil,
        is_favourite = false,
        albums = {},
        timestamp = m.sv.Now(),
    }).id
end, { default = false })

m.cb.Register('camera:updateImage', function(_, number, id, src, size)
    local row = ownPhoto(number, id)
    src = m.sv.Str(src, 500)

    if not row or not src or not m.media.IsMediaLinkAllowed(src) then
        return false
    end

    row.link = src
    row.size = math.floor(tonumber(size) or row.size or 0)
    photos:Save(row)

    return true
end, { default = false })

m.cb.Register('camera:deleteFromGallery', function(_, number, ids)
    if type(ids) ~= 'table' then
        return false
    end

    for _, id in ipairs(ids) do
        local row = ownPhoto(number, id)

        if row then
            photos:Delete(row.id)
        end
    end

    return true
end, { default = false })

m.cb.Register('camera:toggleFavourites', function(_, number, favourite, ids)
    if type(ids) ~= 'table' then
        return false
    end

    for _, id in ipairs(ids) do
        local row = ownPhoto(number, id)

        if row then
            row.is_favourite = favourite == true
            photos:Save(row)
        end
    end

    return true
end, { default = false })

m.cb.Register('camera:getLastImage', function(_, number)
    local row = photos:Filter(function(r) return r.phone_number == number end, true)[1]

    return row and row.link or false
end, { default = false })

m.cb.Register('camera:getImages', function(_, number, filter, page)
    filter = type(filter) == 'table' and filter or {}

    local album = filter.album and albumOf(number, filter.album)
    local showPhotos = filter.showPhotos ~= false
    local showVideos = filter.showVideos ~= false

    if filter.album and not album then
        return {}
    end

    local seen = {}

    local rows = photos:Filter(function(row)
        if album then
            if not (row.albums and row.albums[tostring(album.id)]) then
                return false
            end
        elseif row.phone_number ~= number then
            return false
        end

        if (row.is_video and not showVideos) or (not row.is_video and not showPhotos) then
            return false
        end

        if filter.favourites and not row.is_favourite then
            return false
        end

        if filter.type and row.metadata ~= filter.type then
            return false
        end

        return true
    end, true)

    if filter.duplicates then
        local dup = {}

        for _, row in ipairs(rows) do
            if seen[row.link] then
                dup[#dup + 1] = row
            end

            seen[row.link] = true
        end

        rows = dup
    end

    local list = {}

    for _, row in ipairs(m.sv.Page(rows, page, PER_PAGE)) do
        list[#list + 1] = toClient(row)
    end

    return list
end, { default = {} })

local function homePageData(number)
    local own = photos:Filter(function(row) return row.phone_number == number end, true)

    local function stats(list, id, title, removable)
        local videos = 0

        for _, row in ipairs(list) do
            if row.is_video then
                videos = videos + 1
            end
        end

        return {
            id = id,
            title = title,
            removable = removable,
            cover = list[1] and list[1].link or nil,
            count = #list,
            videoCount = videos,
            photoCount = #list - videos,
        }
    end

    local favourites = {}

    for _, row in ipairs(own) do
        if row.is_favourite then
            favourites[#favourites + 1] = row
        end
    end

    local list = {
        stats(own, 'recents', 'Recents', false),
        stats(favourites, 'favourites', 'Favourites', false),
    }

    for _, album in ipairs(albums:Filter(function(a) return albumOf(number, a.id) ~= nil end)) do
        local key = tostring(album.id)
        local content = photos:Filter(function(row) return row.albums and row.albums[key] == true end, true)
        local entry = stats(content, album.id, album.title, true)

        entry.shared = album.shared == true or #(album.members or {}) > 0
        entry.isOwner = album.phone_number == number
        list[#list + 1] = entry
    end

    local mediaTypes = {}
    local seen = {}

    for _, row in ipairs(own) do
        local suffix = row.is_video and 'Videos' or 'Photos'

        if row.is_video then
            mediaTypes['videos' .. suffix] = (mediaTypes['videos' .. suffix] or 0) + 1
        end

        for id, metadata in pairs(MEDIA_TYPES) do
            if row.metadata == metadata then
                mediaTypes[id .. suffix] = (mediaTypes[id .. suffix] or 0) + 1
            end
        end

        if seen[row.link] then
            mediaTypes['duplicates' .. suffix] = (mediaTypes['duplicates' .. suffix] or 0) + 1
        end

        seen[row.link] = true
    end

    return { albums = list, mediaTypes = mediaTypes }
end

m.cb.Register('camera:getHomePageData', function(_, number)
    return homePageData(number)
end, { default = false })

local function emitToAlbum(album, except, event, ...)
    local numbers = { album.phone_number }

    for _, member in ipairs(album.members or {}) do
        numbers[#numbers + 1] = member
    end

    for _, number in ipairs(numbers) do
        local source = number ~= except and m.GetSourceFromNumber(number)

        if source then
            m:EmitClient(event, source, ...)
        end
    end
end

m.cb.Register('camera:createAlbum', function(_, number, title)
    title = m.sv.Str(title, 40)

    if not title or title == '' then
        return false
    end

    return albums:Insert({ phone_number = number, title = title, members = {}, shared = false }).id
end, { default = false })

m.cb.Register('camera:renameAlbum', function(_, number, id, title)
    local album, owner = albumOf(number, id)
    title = m.sv.Str(title, 40)

    if not album or not owner or not title or title == '' then
        return false
    end

    album.title = title
    albums:Save(album)
    emitToAlbum(album, number, 'phone:photos:updateAlbum', { id = album.id, title = album.title })

    return true
end, { default = false })

m.cb.Register('camera:deleteAlbum', function(_, number, id)
    local album, owner = albumOf(number, id)

    if not album or not owner then
        return false
    end

    local key = tostring(album.id)

    for _, row in ipairs(photos:Filter(function(r) return r.albums and r.albums[key] end)) do
        row.albums[key] = nil
        photos:Save(row)
    end

    albums:Delete(album.id)

    return true
end, { default = false })

m.cb.Register('camera:addToAlbum', function(_, number, id, ids)
    local album = albumOf(number, id)

    if not album or type(ids) ~= 'table' then
        return false
    end

    local key = tostring(album.id)

    for _, photoId in ipairs(ids) do
        local row = ownPhoto(number, photoId)

        if row then
            row.albums = type(row.albums) == 'table' and row.albums or {}
            row.albums[key] = true
            photos:Save(row)
        end
    end

    return true
end, { default = false })

m.cb.Register('camera:removeFromAlbum', function(_, number, id, ids)
    local album, owner = albumOf(number, id)

    if not album or type(ids) ~= 'table' then
        return false
    end

    local key = tostring(album.id)

    for _, photoId in ipairs(ids) do
        local row = photos:Get(tonumber(photoId))

        if row and row.albums and (owner or row.phone_number == number) then
            row.albums[key] = nil
            photos:Save(row)
        end
    end

    return true
end, { default = false })

m.cb.Register('camera:getAlbumMembers', function(_, number, id)
    local album = albumOf(number, id)

    if not album then
        return {}
    end

    local list = { { number = album.phone_number, isOwner = true } }

    for _, member in ipairs(album.members or {}) do
        list[#list + 1] = { number = member, isOwner = false }
    end

    return list
end, { default = {} })

local function removeMember(album, member)
    for i = #(album.members or {}), 1, -1 do
        if album.members[i] == member then
            table.remove(album.members, i)
        end
    end

    albums:Save(album)
    emitToAlbum(album, nil, 'phone:photos:removeMemberFromAlbum', album.id, member)

    local source = m.GetSourceFromNumber(member)

    if source then
        m:EmitClient('phone:photos:removeMemberFromAlbum', source, album.id, member)
    end
end

m.cb.Register('camera:removeMemberFromAlbum', function(_, number, member, id)
    local album, owner = albumOf(number, id)

    if not album or not owner or type(member) ~= 'string' then
        return false
    end

    removeMember(album, member)

    return true
end, { default = false })

m.cb.Register('camera:leaveSharedAlbum', function(_, number, id)
    local album, owner = albumOf(number, id)

    if not album or owner then
        return false
    end

    removeMember(album, number)

    return true
end, { default = false })

function m.sv.ShareAlbum(owner, id, member)
    local album, isOwner = albumOf(owner, id)

    if not album or not isOwner or member == owner then
        return false
    end

    album.members = album.members or {}

    for _, existing in ipairs(album.members) do
        if existing == member then
            return true
        end
    end

    album.members[#album.members + 1] = member
    album.shared = true
    albums:Save(album)

    emitToAlbum(album, member, 'phone:photos:addMemberToAlbum', album.id, member)

    local source = m.GetSourceFromNumber(member)

    if source then
        local data = homePageData(member)

        for _, entry in ipairs(data.albums) do
            if entry.id == album.id then
                m:EmitClient('phone:photos:addSharedAlbum', source, entry)
            end
        end
    end

    return true
end

m.sv.OnFactoryReset(function(number)
    photos:DeleteWhere(function(row)
        return row.phone_number == number
    end)

    albums:DeleteWhere(function(row)
        return row.phone_number == number
    end)
end)
