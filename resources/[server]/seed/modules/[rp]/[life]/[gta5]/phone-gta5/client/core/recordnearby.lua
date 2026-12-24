--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local RANGE <const> = 25.0

local voiceCfg <const> = m:CFG().Voice

m.UI.On('voice:getConfig', function(_, cb)
    cb({ recordNearbyVoices = voiceCfg.RecordNearby, rtc = m:CFG().RTCConfig })
end)

if not voiceCfg.RecordNearby then
    return
end

local listening = {}

local recorders = {}

local volumeInterval = m.interval.new(function()
    local coords = GetEntityCoords(PlayerPedId())

    for _, peer in pairs(listening) do
        local volume = m.bridge.GetVoiceVolume(#(coords - GetEntityCoords(peer.ped)))

        if volume ~= peer.volume then
            peer.volume = volume
            m.UI.Send('voice:setVolume', { channel = peer.channel, volume = volume })
        end
    end
end, 50, false)

local scan
scan = m.interval.new(function()
    local coords = GetEntityCoords(PlayerPedId())
    local myPlayerId = PlayerId()

    for src, channel in pairs(recorders) do
        local playerId = GetPlayerFromServerId(src)
        local ped = (playerId ~= -1 and playerId ~= myPlayerId) and GetPlayerPed(playerId) or 0
        local inRange = ped ~= 0 and DoesEntityExist(ped) and #(coords - GetEntityCoords(ped)) <= RANGE

        if inRange then
            local known = listening[src]
            if known then
                known.ped = ped
                if known.channel ~= channel then
                    m.UI.Send('voice:leaveChannel', known.channel)
                    known.channel = channel
                    known.volume = m.bridge.GetVoiceVolume(#(coords - GetEntityCoords(ped)))
                    m.UI.Send('voice:joinChannel', { channel = channel, volume = known.volume })
                end
            else
                local vol = m.bridge.GetVoiceVolume(#(coords - GetEntityCoords(ped)))
                listening[src] = { source = src, ped = ped, channel = channel, volume = vol }
                m.UI.Send('voice:joinChannel', { channel = channel, volume = vol })
            end
        elseif listening[src] then
            m.UI.Send('voice:leaveChannel', listening[src].channel)
            listening[src] = nil
        end
    end

    for src, peer in pairs(listening) do
        if not recorders[src] then
            m.UI.Send('voice:leaveChannel', peer.channel)
            listening[src] = nil
        end
    end

    volumeInterval:toggle(next(listening) ~= nil)
    if next(recorders) == nil and next(listening) == nil then
        scan:toggle(false)
    end
end, 1000, false)

AddStateBagChangeHandler('listeningPeerId', nil, function(bagName, _, value)
    local src = tonumber(bagName:match('^player:(%d+)$'))
    if not src or src == GetPlayerServerId(PlayerId()) then
        return
    end

    recorders[src] = value or nil
    if not value and listening[src] then
        m.UI.Send('voice:leaveChannel', listening[src].channel)
        listening[src] = nil
        volumeInterval:toggle(next(listening) ~= nil)
    end

    scan:toggle(next(recorders) ~= nil or next(listening) ~= nil)
end)

AddEventHandler('onPlayerDropped', function(src)
    recorders[src] = nil
    if listening[src] then
        m.UI.Send('voice:leaveChannel', listening[src].channel)
        listening[src] = nil
        volumeInterval:toggle(next(listening) ~= nil)
    end
    scan:toggle(next(recorders) ~= nil or next(listening) ~= nil)
end)

CreateThread(function()
    local myPlayerId = PlayerId()
    local players = GetActivePlayers()
    for i = 1, #players do
        local pid = players[i]
        if pid ~= myPlayerId then
            local src = GetPlayerServerId(pid)
            local ch = Player(src).state.listeningPeerId
            if ch then
                recorders[src] = ch
            end
        end
    end
    if next(recorders) ~= nil then
        scan:toggle(true)
    end
end)

m:OnNet('phone:startedListening', function(src, channel)
    local player = GetPlayerFromServerId(src)

    if not player or player == -1 or player == PlayerId() or listening[src] then
        return
    end

    local ped = GetPlayerPed(player)
    local myPed = PlayerPedId()
    local distance = #(GetEntityCoords(myPed) - GetEntityCoords(ped))

    if not DoesEntityExist(ped) or ped == myPed or distance > RANGE then
        return
    end

    recorders[src] = channel
    listening[src] = { source = src, ped = ped, channel = channel, volume = m.bridge.GetVoiceVolume(distance) }
    m.UI.Send('voice:joinChannel', { channel = channel, volume = listening[src].volume })
    volumeInterval:toggle(true)
    scan:toggle(true)
end)

m:OnNet('phone:stoppedListening', function(src, channel)
    if not listening[src] then
        return
    end

    m.UI.Send('voice:leaveChannel', channel)
    listening[src] = nil
    volumeInterval:toggle(next(listening) ~= nil)
end)

m.UI.On('setListeningPeerId', function(peerId, cb)
    m:EmitServer('phone:setListeningPeerId', peerId)
    cb('ok')
end)
