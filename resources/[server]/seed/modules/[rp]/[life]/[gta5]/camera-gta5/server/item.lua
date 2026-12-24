--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('camera-gta5')
local CFG = m:CFG()

local ITEM <const> = 'camera'
local PHOTOS <const> = 'camera_photos'
local PROP_SLOT <const> = 12
local PROP_GROUP <const> = joaat('cameraDevice')
local SHARE_RANGE <const> = 10.0
local TRIPOD_REACH <const> = 4.0
local FLASH_COOLDOWN_MS <const> = 400

local tripods = {}
local lastUpload, lastFlash = {}, {}

local function hasCamera(player, uniqueId)
    if not player or type(uniqueId) ~= 'string' then
        return false
    end

    for _, item in ipairs(player:GetInventoryItems() or {}) do
        if item.name == ITEM and item.uniqueId == uniqueId then
            return true
        end
    end

    return false
end

local function getPhotos(uniqueId)
    local photos = DB.Get(PHOTOS, uniqueId)
    return type(photos) == 'table' and photos or {}
end

local function setPhotos(uniqueId, photos)
    if #photos == 0 then
        DB.Delete(PHOTOS, uniqueId)
    else
        DB.Set(PHOTOS, uniqueId, photos)
    end
end

local function photoIndex(index)
    index = tonumber(index)
    return index and math.floor(index) + 1 or nil
end

local function setHandProp(playerId, on)
    local bag = Player(playerId).state
    local key = ('netAttachedEntity:%d'):format(PROP_SLOT)

    if not on then
        bag:set(key, nil, true)
        return
    end

    local hand = CFG.PropHand or {}

    bag:set(key, SEED.PackNetAttachedEntity({
        id = 0x4C000000 + playerId,
        type = 3,
        group = PROP_GROUP,
        model = CFG.PropModel,
        state = 0,
        attach = {
            boneTag = hand.Bone or 28422,
            offset = hand.Offset or vec3(0.0, 0.0, 0.0),
            rotation = hand.Rotation or vec3(0.0, 0.0, 0.0),
            rotOrder = 2,
            detachWhenDead = true
        }
    }), true)
end

m:OnNet('toggleProp', function(playerId, on, uniqueId)
    if on and not hasCamera(SEED.GetPlayer(playerId), uniqueId) then
        return
    end

    setHandProp(playerId, on == true)
end)

local function deleteEntity(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function removeTripod(playerId)
    local tripod = tripods[playerId]
    tripods[playerId] = nil

    if tripod then
        deleteEntity(tripod.camera)
        deleteEntity(tripod.stand)
    end
end

local function spawnObject(model, coords, heading)
    local entity = CreateObjectNoOffset(joaat(model), coords.x, coords.y, coords.z, true, true, false)
    local deadline = GetGameTimer() + 2000

    while not DoesEntityExist(entity) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not DoesEntityExist(entity) then
        return nil
    end

    SetEntityHeading(entity, heading)
    FreezeEntityPosition(entity, true)
    return entity
end

m:OnNetCb('placeTripod', function(playerId, reply, uniqueId, ground, heading)
    local player = SEED.GetPlayer(playerId)

    if tripods[playerId] or not hasCamera(player, uniqueId) or type(ground) ~= 'vector3' then
        return reply(nil)
    end

    local ped = GetPlayerPed(playerId)

    if ped == 0 or GetVehiclePedIsIn(ped, false) ~= 0 or not (#(GetEntityCoords(ped) - ground) <= TRIPOD_REACH) then
        return reply(nil)
    end

    heading = tonumber(heading) or 0.0

    local stand = spawnObject(CFG.TripodModel, ground, heading)
    local camera = stand and spawnObject(CFG.PropModel, ground + vector3(0.0, 0.0, (CFG.TripodLensHeight or 1.56) - 0.1), heading)

    if not camera or tripods[playerId] then
        deleteEntity(stand)
        deleteEntity(camera)
        return reply(nil)
    end

    tripods[playerId] = { uniqueId = uniqueId, camera = camera, stand = stand }
    setHandProp(playerId, false)
    reply(NetworkGetNetworkIdFromEntity(camera), NetworkGetNetworkIdFromEntity(stand))
end)

m:OnNet('removeTripod', function(playerId)
    removeTripod(playerId)
end)

local function canUse(playerId, uniqueId)
    local tripod = tripods[playerId]

    if tripod and tripod.uniqueId == uniqueId then
        return true
    end

    return hasCamera(SEED.GetPlayer(playerId), uniqueId)
end

m:OnNetCb('getPhotos', function(playerId, reply, uniqueId)
    if not canUse(playerId, uniqueId) then
        return reply(nil)
    end

    reply(getPhotos(uniqueId))
end)

local function uploadKey()
    local keys = {}

    for key in GetConvar('phone_upload_key_image', ''):gmatch('[^;%s]+') do
        keys[#keys + 1] = key
    end

    return #keys > 0 and keys[math.random(#keys)] or nil
end

m:OnNetCb('getUploadUrl', function(playerId, reply, uniqueId)
    local nowMs = GetGameTimer()

    if not canUse(playerId, uniqueId) or nowMs - (lastUpload[playerId] or -1e9) < (CFG.UploadCooldown or 1.5) * 1000 then
        return reply(nil)
    end

    if #getPhotos(uniqueId) >= (CFG.MaxPhotos or 60) then
        return reply(nil)
    end

    local key = uploadKey()

    if not key then
        IO.Warn('camera: no upload key (convar phone_upload_key_image)')
        return reply(nil)
    end

    lastUpload[playerId] = nowMs

    PerformHttpRequest('https://api.fivemanage.com/api/v3/file/presigned-url', function(status, body)
        local ok, decoded = pcall(json.decode, type(body) == 'string' and body or 'null')
        local url = status == 200 and ok and type(decoded) == 'table' and type(decoded.data) == 'table' and decoded.data.presignedUrl or nil

        if not url then
            IO.Warn(('camera: presigned url request failed (%s)'):format(tostring(status)))
        end

        reply(url)
    end, 'GET', '', { Authorization = key })
end)

m:OnNetCb('savePhoto', function(playerId, reply, uniqueId, link)
    if not canUse(playerId, uniqueId) or type(link) ~= 'string' or #link > 500 or not link:match('^https://') or link:find('[%s%c<>"\'`\\]') then
        return reply(nil)
    end

    local photos = getPhotos(uniqueId)

    if #photos >= (CFG.MaxPhotos or 60) then
        return reply(nil)
    end

    photos[#photos + 1] = { link = link, timestamp = os.time() }
    setPhotos(uniqueId, photos)
    reply(photos)
end)

m:OnNetCb('deletePhoto', function(playerId, reply, uniqueId, index)
    index = photoIndex(index)

    if not canUse(playerId, uniqueId) or not index then
        return reply(nil)
    end

    local photos = getPhotos(uniqueId)

    if not photos[index] then
        return reply(nil)
    end

    table.remove(photos, index)
    setPhotos(uniqueId, photos)
    reply(photos)
end)

m:OnNetCb('sharePhoto', function(playerId, reply, uniqueId, index, target)
    index, target = photoIndex(index), tonumber(target)

    if not canUse(playerId, uniqueId) or not index or not target or not GetPlayerName(target) then
        return reply(false)
    end

    local photo = getPhotos(uniqueId)[index]
    local phone = Modules.Get('phone-gta5')
    local a, b = GetPlayerPed(playerId), GetPlayerPed(target)

    if not photo or not phone or not phone.Store or not phone.GetEquippedNumber or a == 0 or b == 0
        or #(GetEntityCoords(a) - GetEntityCoords(b)) > SHARE_RANGE or not Player(target).state.phoneOpen then
        return reply(false)
    end

    local number = phone.GetEquippedNumber(target)

    if not number then
        return reply(false)
    end

    local ok = pcall(function()
        phone.Store('photos'):Insert({
            phone_number = number,
            link = photo.link,
            size = 0,
            is_video = false,
            metadata = 'import',
            is_favourite = false,
            albums = {},
            timestamp = os.time()
        })
    end)

    if ok then
        local receiver = SEED.GetPlayer(target)

        if receiver then
            receiver:Notify(i18n('camera_device_phone_saved'))
        end
    end

    reply(ok)
end)

m:OnNet('flash', function(playerId, uniqueId, coords)
    local nowMs = GetGameTimer()

    if type(coords) ~= 'vector3' or nowMs - (lastFlash[playerId] or -1e9) < FLASH_COOLDOWN_MS or not canUse(playerId, uniqueId) then
        return
    end

    local ped = GetPlayerPed(playerId)

    if ped == 0 or not (#(GetEntityCoords(ped) - coords) <= 6.0) then
        return
    end

    lastFlash[playerId] = nowMs
    Player(playerId).state:set('cameraFlash', { at = os.time(), coords = coords }, true)
end)

m:OnStart(function()
    local item = SEED.GetItem(ITEM)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(ITEM, 'Appareil photo', {
            category = 'misc',
            icon = ITEM,
            weight = 1.5,
            description = 'Un appareil photo reflex, avec son trépied.'
        })
    end

    if not item or not item.Action then
        return
    end

    item:Action('use', i18n('use'), nil, function(player, invItem)
        local uniqueId = invItem and invItem.uniqueId

        if player and player.source and uniqueId then
            m:EmitClient('use', player.source, uniqueId, getPhotos(uniqueId))
        end
    end)

    item:Action('tripod', 'Poser sur le trépied', nil, function(player, invItem)
        local uniqueId = invItem and invItem.uniqueId

        if player and player.source and uniqueId then
            m:EmitClient('placeOnTripod', player.source, uniqueId)
        end
    end)
end)

m:OnStop(function()
    for playerId in pairs(tripods) do
        removeTripod(playerId)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    removeTripod(playerId)
    lastUpload[playerId], lastFlash[playerId] = nil, nil
end)
