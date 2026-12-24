--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('dj-gta5')
local CFG = m:CFG()

local ERR <const> = {
    GENERIC = 0x1,
    NAME = 0x2,
    PERMISSION = 0x3,
    VOLUME = 0x4,
    PLAYLIST_FULL = 0x5,
    NO_SPACE = 0x7,
    TOO_MANY_BOOMBOXES = 0x8,
    TOO_FAST = 0x9,
    TRACK_UNAVAILABLE = 0xB,
    TOO_FAR = 0xC,
    NO_CO2 = 0xD,
    CONFETTI_RUNNING = 0xE,
    NO_CONFETTI_ZONE = 0xF
}

local TURNTABLE, BOOMBOX, VEHICLE_RADIO = 'TURNTABLE', 'BOOMBOX', 'VEHICLE_RADIO'
local DEFAULT_DISTANCE <const> = 30
local CO2, CONFETTI = CFG.Co2Cannon, CFG.Confetti

local devices = {}
local boomboxes = {}
local nextBoomboxId = 0
local lastPlacement = {}
local barFx = {}

local function audio()
    return Modules.Get('audio')
end

local function music()
    return Modules.Get('music-gta5')
end

local function pedCoords(playerId)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and GetEntityCoords(ped) or nil
end

local function toVec3(v)
    if type(v) == 'vector3' or type(v) == 'vector4' then
        return vector3(v.x, v.y, v.z)
    elseif type(v) == 'table' and v.x then
        return vector3(v.x + 0.0, v.y + 0.0, (v.z or 0.0) + 0.0)
    end

    return nil
end

local function approvedTrack(trackId)
    local mod = music()
    local track = mod and mod.GetTrackById and mod.GetTrackById(trackId)

    return track and track.status == 'approved' and type(track.url) == 'string' and track or nil
end

local function barNode(societyId)
    local editor = Modules.Get('world-editor')

    for _, node in ipairs(editor and editor.GetNodesOfType and editor.GetNodesOfType('bar') or {}) do
        if not node.nodeDisabled and tostring(node.societyId) == tostring(societyId) then
            return node
        end
    end

    return nil
end

local function canUseBar(player, societyId)
    if player:IsOwner() then
        return true
    end

    local jobs = Modules.Get('jobsbuilder')
    return jobs and jobs.GetMembership and jobs.GetMembership(player, societyId) ~= nil or false
end

local function fxOf(societyId)
    local fx = barFx[societyId]

    if not fx then
        fx = {
            co2 = { durationS = CO2.DurationS.Default, intensity = CO2.Intensity.Default, readyAt = 0 },
            confetti = { durationS = CONFETTI.DurationS.Default, colour = CONFETTI.DefaultColour, endsAt = 0 }
        }
        barFx[societyId] = fx
    end

    return fx
end

local function co2Machines(center)
    local editor = Modules.Get('world-editor')
    local models, machines = {}, {}

    for _, model in ipairs(CO2.Models) do
        models[model] = true
    end

    for _, node in ipairs(editor and editor.GetNodesOfType and editor.GetNodesOfType('objects') or {}) do
        local c = node.coords

        if not node.nodeDisabled and models[node.model] and c and #(toVec3(c) - center) <= CO2.Range then
            machines[#machines + 1] = vector4(c.x + 0.0, c.y + 0.0, c.z + 0.0, (c.w or 0.0) + 0.0)
        end
    end

    return machines
end

local function confettiZone(node)
    local zone = {}

    for _, point in ipairs(type(node.confettiZone) == 'table' and node.confettiZone or {}) do
        local p = toVec3(point)

        if p then
            zone[#zone + 1] = p
        end
    end

    return #zone >= 3 and zone or nil
end

local function audienceAround(coords, range)
    local list = {}

    for _, id in ipairs(GetPlayers()) do
        local c = pedCoords(tonumber(id))

        if c and #(c - coords) <= range then
            list[#list + 1] = tonumber(id)
        end
    end

    return list
end

local function deviceKey(_type, id)
    return ('%s:%s'):format(_type, tostring(id))
end

local function getDevice(playerId, _type, id)
    local player = SEED.GetPlayer(playerId)
    local coords = pedCoords(playerId)

    if not player or not coords then
        return nil, ERR.GENERIC
    end

    local key = deviceKey(_type, id)
    local device = devices[key]

    if _type == TURNTABLE then
        local node = barNode(id)
        local decks = node and toVec3(node.djMenu)

        if not decks then
            return nil, ERR.GENERIC
        end

        if not canUseBar(player, id) then
            return nil, ERR.PERMISSION
        end

        if #(coords - decks) > m.TurntableControlRange + 2.0 then
            return nil, ERR.TOO_FAR
        end

        if not device then
            device = { key = key, type = _type, id = tostring(id), sounds = {}, distance = DEFAULT_DISTANCE, random = false, coords = decks, bucket = GetPlayerRoutingBucket(playerId) }
            devices[key] = device
        end

        device.coords = decks
        return device
    elseif _type == BOOMBOX then
        local numId = tonumber(tostring(id):match('^boombox_(%d+)$'))
        local boombox = numId and boomboxes[numId]

        if not boombox then
            return nil, ERR.GENERIC
        end

        if #(coords - boombox.coords) > m.BoomboxControlRange + 2.0 then
            return nil, ERR.TOO_FAR
        end

        if not device then
            device = { key = key, type = _type, id = tostring(id), sounds = {}, distance = DEFAULT_DISTANCE, random = false, coords = boombox.coords, bucket = boombox.bucket }
            devices[key] = device
        end

        return device
    end

    return nil, ERR.GENERIC
end

local function soundKey(device)
    return ('dj:%s'):format(device.key)
end

local function markPlaying(device, soundId)
    for _, sound in ipairs(device.sounds) do
        sound.playing = sound.id == soundId or nil
    end
end

local function stopDevice(device)
    local a = audio()

    if device.soundId and a and a.StopSound then
        a.StopSound(device.soundId)
    end

    device.soundId = nil
    device.random = false
    markPlaying(device, nil)
end

local function playOnDevice(device, track, volume, playerId, offset)
    local a = audio()

    if not a or not a.PlaySound then
        return false
    end

    device.soundId = soundKey(device)
    device.initiator = playerId ~= 0 and playerId or device.initiator
    a.PlaySound(device.soundId, track.url, E.SoundTypes.MUSIC, device.coords, {
        volume = volume or 1.0,
        distance = device.distance,
        persistent = true,
        initiatorId = playerId,
        bucket = device.bucket
    })

    offset = tonumber(offset)

    if offset and offset > 0 then
        local rec = a.GetSound(device.soundId)

        if rec then
            rec.startTimestamp = rec.startTimestamp - math.floor(offset)
        end
    end

    return true
end

local function findSound(device, soundId)
    for index, sound in ipairs(device.sounds) do
        if sound.id == soundId then
            return sound, index
        end
    end

    return nil
end

local function playEntry(device, sound, playerId)
    local track = approvedTrack(sound.trackId)

    if not track then
        return ERR.TRACK_UNAVAILABLE
    end

    if not playOnDevice(device, track, sound.volume, playerId) then
        return ERR.GENERIC
    end

    markPlaying(device, sound.id)
    return nil
end

local function playRandom(device, playerId)
    local pool = {}

    for _, sound in ipairs(device.sounds) do
        if approvedTrack(sound.trackId) and not sound.playing then
            pool[#pool + 1] = sound
        end
    end

    if #pool == 0 then
        for _, sound in ipairs(device.sounds) do
            if approvedTrack(sound.trackId) then
                pool[#pool + 1] = sound
            end
        end
    end

    if #pool == 0 then
        return ERR.TRACK_UNAVAILABLE
    end

    return playEntry(device, pool[math.random(#pool)], playerId)
end

local function newSoundId()
    return ('dj_%s'):format(DB.GenerateId())
end

local function notifyError(playerId, err)
    if err then
        m:EmitClient('notifyError', playerId, err)
    end
end

m:OnNetCb('getTurntable', function(playerId, reply, _type, id)
    local device = getDevice(playerId, _type, id)

    if not device then
        return reply(nil)
    end

    local data = { sounds = device.sounds, distance = device.distance }

    if _type == TURNTABLE then
        local node = barNode(id)
        local fx = fxOf(device.id)
        local nowMs = GetGameTimer()

        if #co2Machines(device.coords) > 0 then
            data.co2 = {
                machines = #co2Machines(device.coords),
                durationS = fx.co2.durationS,
                intensity = fx.co2.intensity,
                remainingMs = math.max(0, fx.co2.readyAt - nowMs)
            }
        end

        if node and confettiZone(node) then
            data.confetti = {
                durationS = fx.confetti.durationS,
                colour = fx.confetti.colour,
                remainingMs = math.max(0, fx.confetti.endsAt - nowMs)
            }
        end
    end

    reply(data)
end)

m:OnNetCb('addSound', function(playerId, reply, _type, id, trackId, volume)
    local device, err = getDevice(playerId, _type, id)

    if not device then
        return reply(err)
    end

    local track = approvedTrack(trackId)

    if not track then
        return reply(ERR.TRACK_UNAVAILABLE)
    end

    for _, sound in ipairs(device.sounds) do
        if sound.trackId == track.id then
            return reply(nil, sound.id, device.sounds)
        end
    end

    if #device.sounds >= CFG.PlayListMaxSize then
        return reply(ERR.PLAYLIST_FULL)
    end

    volume = tonumber(volume) or 1.0

    local sound = { id = newSoundId(), label = tostring(track.title or 'Son'):sub(1, 30), trackId = track.id, volume = math.max(0.0, math.min(1.0, volume)) }
    device.sounds[#device.sounds + 1] = sound
    reply(nil, sound.id, device.sounds)
end)

m:OnNet('loadSounds', function(playerId, _type, id, playlist)
    if _type ~= BOOMBOX or type(playlist) ~= 'table' then
        return
    end

    local device = getDevice(playerId, _type, id)

    if not device or #device.sounds > 0 then
        return
    end

    for soundId, entry in pairs(playlist) do
        if #device.sounds >= CFG.PlayListMaxSize then
            break
        end

        if type(entry) == 'table' and approvedTrack(entry.trackId) then
            device.sounds[#device.sounds + 1] = {
                id = type(soundId) == 'string' and soundId:sub(1, 40) or newSoundId(),
                label = tostring(entry.label or 'Son'):sub(1, 30),
                trackId = entry.trackId,
                volume = math.max(0.0, math.min(1.0, tonumber(entry.volume) or 1.0))
            }
        end
    end
end)

m:OnNetCb('editSoundLabel', function(playerId, reply, _type, id, soundId, label)
    local device, err = getDevice(playerId, _type, id)

    if not device then
        return reply(err)
    end

    local sound = findSound(device, soundId)

    if not sound then
        return reply(ERR.GENERIC)
    end

    if type(label) ~= 'string' or #label < 4 or #label > 30 then
        return reply(ERR.NAME)
    end

    sound.label = label
    reply(nil)
end)

local function radioVehicle(playerId, netId)
    netId = tonumber(netId)
    local vehicle = netId and NetworkGetEntityFromNetworkId(netId) or 0
    local coords = pedCoords(playerId)

    if vehicle == 0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 or not coords then
        return nil
    end

    if #(GetEntityCoords(vehicle) - coords) > m.VehicleRadioLinkRange then
        return nil
    end

    return vehicle
end

m:OnNetCb('editSoundVolume', function(playerId, reply, _type, id, soundRef, volume)
    volume = tonumber(volume)

    if not volume or volume < 0 or volume > 1 then
        return reply(ERR.VOLUME)
    end

    if _type == VEHICLE_RADIO then
        local vehicle = radioVehicle(playerId, id)
        local state = vehicle and Entity(vehicle).state.radioSound

        if state and state.trackId == soundRef then
            state.volume = volume
            Entity(vehicle).state:set('radioSound', state, true)
        end

        return reply(nil)
    end

    local device, err = getDevice(playerId, _type, id)

    if not device then
        return reply(err)
    end

    local sound = findSound(device, soundRef)

    if not sound then
        return reply(ERR.GENERIC)
    end

    sound.volume = volume

    if sound.playing and device.soundId then
        audio().SetSoundVolume(device.soundId, volume)
    end

    reply(nil)
end)

m:OnNetCb('deleteSound', function(playerId, reply, _type, id, soundRef)
    if _type == VEHICLE_RADIO then
        local vehicle = radioVehicle(playerId, id)
        local state = vehicle and Entity(vehicle).state.radioSound

        if state and state.trackId == soundRef then
            Entity(vehicle).state:set('radioSound', nil, true)
        end

        return reply(nil)
    end

    local device, err = getDevice(playerId, _type, id)

    if not device then
        return reply(err)
    end

    local sound, index = findSound(device, soundRef)

    if not sound then
        return reply(ERR.GENERIC)
    end

    if sound.playing then
        stopDevice(device)
    end

    table.remove(device.sounds, index)
    reply(nil, device.sounds)
end)

m:OnNet('playSound', function(playerId, _type, id, soundId)
    local device, err = getDevice(playerId, _type, id)

    if not device then
        return notifyError(playerId, err)
    end

    local sound = findSound(device, soundId)

    if not sound then
        return notifyError(playerId, ERR.GENERIC)
    end

    device.random = false
    notifyError(playerId, playEntry(device, sound, playerId))
end)

m:OnNet('launchRandom', function(playerId, _type, id)
    local device, err = getDevice(playerId, _type, id)

    if not device then
        return notifyError(playerId, err)
    end

    err = playRandom(device, playerId)
    device.random = err == nil
    notifyError(playerId, err)
end)

m:OnNet('pauseMusic', function(playerId, _type, id)
    local device = getDevice(playerId, _type, id)

    if device and device.soundId then
        audio().PauseSound(device.soundId)
    end
end)

m:OnNet('resumeMusic', function(playerId, _type, id)
    local device = getDevice(playerId, _type, id)

    if device and device.soundId then
        audio().ResumeSound(device.soundId)
    end
end)

m:OnNet('setDistance', function(playerId, _type, id, distance)
    local device = getDevice(playerId, _type, id)
    distance = math.tointeger(tonumber(distance))

    if not device or _type ~= TURNTABLE or not distance or distance < 6 or distance > 60 then
        return
    end

    device.distance = distance

    if device.soundId then
        audio().SetSoundDistance(device.soundId, distance)
    end
end)

local function setVehicleRadio(playerId, netId, track, volume, offset)
    local vehicle = radioVehicle(playerId, netId)

    if not vehicle then
        return ERR.TOO_FAR
    end

    Entity(vehicle).state:set('radioSound', {
        id = ('radio_%d_%d'):format(tonumber(netId), GetGameTimer()),
        url = track.url,
        trackId = track.id,
        volume = math.max(0.0, math.min(1.0, tonumber(volume) or 1.0)),
        initiatorId = playerId,
        startTimestamp = SEED.GetSvTime() - math.floor(tonumber(offset) or 0)
    }, true)

    return nil
end

m:OnNet('playVehicleRadioSound', function(playerId, netId, data)
    local track = type(data) == 'table' and approvedTrack(data.trackId)

    if not track then
        return notifyError(playerId, ERR.TRACK_UNAVAILABLE)
    end

    notifyError(playerId, setVehicleRadio(playerId, netId, track, data.volume))
end)

m:OnNet('stopVehicleRadio', function(playerId, netId)
    local vehicle = radioVehicle(playerId, netId)

    if vehicle then
        Entity(vehicle).state:set('radioSound', nil, true)
    end
end)

m:OnNetCb('castTrack', function(playerId, reply, kind, targetId, trackId, offset)
    local track = approvedTrack(trackId)

    if not track then
        return reply(ERR.TRACK_UNAVAILABLE)
    end

    if kind == VEHICLE_RADIO then
        return reply(setVehicleRadio(playerId, targetId, track, 1.0, offset))
    end

    local device, err = getDevice(playerId, kind, targetId)

    if not device then
        return reply(err)
    end

    device.random = false

    if not playOnDevice(device, track, 1.0, playerId, offset) then
        return reply(ERR.GENERIC)
    end

    local entry = nil

    for _, sound in ipairs(device.sounds) do
        if sound.trackId == track.id then
            entry = sound
        end
    end

    markPlaying(device, entry and entry.id)
    reply(nil)
end)

local function turntableFx(playerId, id)
    local device, err = getDevice(playerId, TURNTABLE, id)

    if not device then
        return nil, err
    end

    return device, nil, fxOf(device.id), barNode(id)
end

m:OnNetCb('fireCo2', function(playerId, reply, id)
    local device, err, fx, node = turntableFx(playerId, id)

    if not device then
        return reply(err)
    end

    local nowMs = GetGameTimer()

    if nowMs < fx.co2.readyAt then
        return reply(ERR.TOO_FAST, fx.co2.readyAt - nowMs)
    end

    local machines = co2Machines(device.coords)

    if #machines == 0 then
        return reply(ERR.NO_CO2)
    end

    local intervalMs = math.floor((tonumber(node and node.co2Interval) or (DEV and 5 or 300)) * 1000)
    fx.co2.readyAt = nowMs + intervalMs

    m:EmitClients('co2Jets', audienceAround(device.coords, CO2.AudienceRange), device.id, machines, fx.co2.durationS, fx.co2.intensity, intervalMs)
    reply(nil, intervalMs)
end)

m:OnNetCb('setCo2Setting', function(playerId, reply, id, key, value)
    local device, err, fx = turntableFx(playerId, id)
    value = math.tointeger(tonumber(value))

    if not device then
        return reply(err)
    end

    local bounds = key == 'durationS' and CO2.DurationS or key == 'intensity' and CO2.Intensity or nil

    if not bounds or not value or value < bounds.Min or value > bounds.Max then
        return reply(ERR.GENERIC)
    end

    fx.co2[key] = value
    reply(nil, { durationS = fx.co2.durationS, intensity = fx.co2.intensity, remainingMs = math.max(0, fx.co2.readyAt - GetGameTimer()) })
end)

m:OnNetCb('startConfetti', function(playerId, reply, id)
    local device, err, fx, node = turntableFx(playerId, id)

    if not device then
        return reply(err)
    end

    local nowMs = GetGameTimer()

    if nowMs < fx.confetti.endsAt then
        return reply(ERR.CONFETTI_RUNNING, fx.confetti.endsAt - nowMs)
    end

    local zone = node and confettiZone(node)

    if not zone then
        return reply(ERR.NO_CONFETTI_ZONE)
    end

    local durationMs = fx.confetti.durationS * 1000
    fx.confetti.endsAt = nowMs + durationMs

    m:EmitClients('confetti', audienceAround(device.coords, CONFETTI.AudienceRange), device.id, zone, durationMs, fx.confetti.colour)
    reply(nil, durationMs)
end)

m:OnNetCb('setConfettiSetting', function(playerId, reply, id, key, value)
    local device, err, fx = turntableFx(playerId, id)

    if not device then
        return reply(err)
    end

    if key == 'durationS' then
        value = math.tointeger(tonumber(value))
        local b = CONFETTI.DurationS

        if not value or value < b.Min or value > b.Max or (value - b.Min) % (b.Step or 1) ~= 0 then
            return reply(ERR.GENERIC)
        end
    elseif key == 'colour' then
        local known = value == CONFETTI.MULTICOLOUR

        for _, colour in ipairs(CONFETTI.Colours) do
            known = known or colour == value
        end

        if not known then
            return reply(ERR.GENERIC)
        end
    else
        return reply(ERR.GENERIC)
    end

    fx.confetti[key] = value
    reply(nil, { durationS = fx.confetti.durationS, colour = fx.confetti.colour })
end)

local function boomboxCount(playerId)
    local count = 0

    for _, boombox in pairs(boomboxes) do
        if boombox.ownerId == playerId then
            count = count + 1
        end
    end

    return count
end

local function removeBoombox(numId)
    local key = deviceKey(BOOMBOX, ('boombox_%u'):format(numId))
    local device = devices[key]

    if device then
        stopDevice(device)
        devices[key] = nil
    end

    boomboxes[numId] = nil
    m.BoomboxSync:Remove(numId)
end

m:OnNetCb('placeBoombox', function(playerId, reply, forward, groundZ, heading)
    local player = SEED.GetPlayer(playerId)
    local coords = pedCoords(playerId)
    local nowMs = GetGameTimer()

    if not player or not coords or type(forward) ~= 'vector3' or not tonumber(groundZ) then
        return reply(ERR.GENERIC)
    end

    if nowMs - (lastPlacement[playerId] or -1e9) < CFG.BoomboxPlacementDelay then
        return reply(ERR.TOO_FAST)
    end

    if boomboxCount(playerId) >= CFG.BoomboxLimit then
        return reply(ERR.TOO_MANY_BOOMBOXES)
    end

    local spot = coords + vector3(forward.x, forward.y, 0.0) * 0.5
    groundZ = tonumber(groundZ)

    if math.abs(groundZ - coords.z) > 3.0 then
        return reply(ERR.GENERIC)
    end

    if (player:GetItemCount(m.BoomboxItemName) or 0) < 1 or not player:RemoveItem(m.BoomboxItemName, 1) then
        return reply(ERR.GENERIC)
    end

    lastPlacement[playerId] = nowMs
    nextBoomboxId = nextBoomboxId + 1

    local boombox = {
        coords = vector3(spot.x, spot.y, groundZ),
        heading = (tonumber(heading) or 0.0) % 360.0,
        ownerId = playerId,
        bucket = GetPlayerRoutingBucket(playerId)
    }

    boomboxes[nextBoomboxId] = boombox
    m.BoomboxSync:Upsert(nextBoomboxId, { coords = boombox.coords, heading = boombox.heading, ownerId = playerId }, boombox.bucket)
    reply(nil)
end)

m:OnNetCb('removeBoombox', function(playerId, reply, id)
    local numId = tonumber(tostring(id):match('^boombox_(%d+)$'))
    local boombox = numId and boomboxes[numId]
    local player = SEED.GetPlayer(playerId)
    local coords = pedCoords(playerId)

    if not boombox or not player or not coords then
        return reply(ERR.GENERIC)
    end

    if boombox.ownerId ~= playerId then
        return reply(ERR.PERMISSION)
    end

    if #(coords - boombox.coords) > CFG.BoomboxServerReach then
        return reply(ERR.TOO_FAR)
    end

    if not player:AddItem(m.BoomboxItemName, 1) then
        return reply(ERR.NO_SPACE)
    end

    removeBoombox(numId)
    reply(nil)
end)

m:OnStart(function()
    local item = SEED.GetItem(m.BoomboxItemName)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(m.BoomboxItemName, 'Enceinte portable', {
            category = 'misc',
            icon = m.BoomboxItemName,
            weight = 2.0,
            description = 'Une enceinte à poser par terre pour mettre de la musique.'
        })
    end

    if item and item.Action then
        item:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                m:EmitClient('tryPlaceBoombox', player.source)
            end
        end)
    end

    m:Thread(function()
        while true do
            Wait(2000)

            local a = audio()

            for _, device in pairs(devices) do
                if device.random and device.soundId and a and a.IsSoundFinished and a.IsSoundFinished(device.soundId) then
                    local initiator = device.initiator and GetPlayerName(device.initiator) and device.initiator or 0

                    if playRandom(device, initiator) then
                        device.random = false
                    end
                end
            end
        end
    end)
end)

m:OnStop(function()
    for _, device in pairs(devices) do
        stopDevice(device)
    end

    for numId in pairs(boomboxes) do
        m.BoomboxSync:Remove(numId)
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local player = SEED.GetPlayer(playerId)

    for numId, boombox in pairs(boomboxes) do
        if boombox.ownerId == playerId then
            if player then
                pcall(player.AddItem, player, m.BoomboxItemName, 1)
            end

            removeBoombox(numId)
        end
    end

    lastPlacement[playerId] = nil
end)
