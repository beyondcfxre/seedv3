--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local voiceConfig <const> = m:CFG().Voice
local nearbyCalls <const> = voiceConfig.NearbyCalls == true
local hearLives <const> = voiceConfig.HearNearby == true

if not (nearbyCalls or hearLives) then
    return
end

local RANGE <const> = 10.0
local WATCHED_BAGS <const> = { 'speakerphone', 'openMic', 'instapicIsLive' }
local CACHED_BAGS <const> = { 'speakerphone', 'openMic', 'instapicIsLive', 'onCallWith', 'callAnswered' }

local nearLives = {}

local nearSpeakers = {}

local watched = {}

local playerBags = {}

local activeHostLive = {}

local function enterLive(live)
    if nearLives[live] then
        return
    end

    nearLives[live] = true
    m:EmitServer('phone:instagram:enteredLiveProximity', live)
end

local function leaveLive(live)
    if not nearLives[live] then
        return
    end

    nearLives[live] = nil
    m:EmitServer('phone:instagram:leftLiveProximity', live)
end

local function enterSpeaker(speaker)
    if m.util.contains(nearSpeakers, speaker) then
        return
    end

    m:EmitServer('phone:phone:enteredCallProximity', speaker)

    nearSpeakers[#nearSpeakers + 1] = speaker
end

local function syncSpeakerSubmix(speaker)
    if not voiceConfig.SpatialAudio then
        return
    end

    local bags = playerBags[speaker]
    if bags and bags.speakerphone then
        m.bridge.SetSpatialAudioSubmixForSource(speaker)
    else
        m.bridge.ResetSpatialAudioSubmixForSource(speaker)
    end
end

local function leaveSpeaker(speaker)
    local found, index = m.util.contains(nearSpeakers, speaker)

    if not found then
        return
    end

    m:EmitServer('phone:phone:leftCallProximity', speaker)

    if voiceConfig.SpatialAudio then
        m.bridge.ResetSpatialAudioSubmixForSource(speaker)
    end

    table.remove(nearSpeakers, index)
end

local scan
scan = m.interval.new(function()
    local coords = GetEntityCoords(PlayerPedId())
    local myPlayerId = PlayerId()

    for src in pairs(watched) do
        local bags = playerBags[src]
        local live = hearLives and bags and bags.instapicIsLive or nil
        local onPhone = nearbyCalls and bags and bags.onCallWith and bags.callAnswered and (bags.speakerphone or bags.openMic) or false

        local playerId = GetPlayerFromServerId(src)
        local ped = (playerId ~= -1 and playerId ~= myPlayerId) and GetPlayerPed(playerId) or 0
        local inRange = ped ~= 0 and DoesEntityExist(ped) and #(coords - GetEntityCoords(ped)) <= RANGE

        if inRange then
            if live then
                activeHostLive[src] = live
                enterLive(live)
            else
                if activeHostLive[src] then
                    leaveLive(activeHostLive[src])
                    activeHostLive[src] = nil
                end

                if onPhone then
                    enterSpeaker(src)
                else
                    leaveSpeaker(src)
                end
            end
        else
            if live or activeHostLive[src] then
                leaveLive(live or activeHostLive[src])
                activeHostLive[src] = nil
            end
            leaveSpeaker(src)
        end
    end

    for i = #nearSpeakers, 1, -1 do
        local speaker = nearSpeakers[i]
        local bags = playerBags[speaker]
        local playerId = GetPlayerFromServerId(speaker)
        local ped = (playerId ~= -1 and playerId ~= myPlayerId) and GetPlayerPed(playerId) or 0
        local stillValid = ped ~= 0 and DoesEntityExist(ped)
            and bags and bags.onCallWith and bags.callAnswered and (bags.speakerphone or bags.openMic)
            and #(coords - GetEntityCoords(ped)) <= RANGE

        if not stillValid then
            leaveSpeaker(speaker)
        else
            syncSpeakerSubmix(speaker)
        end
    end

    if next(watched) == nil and #nearSpeakers == 0 then
        scan:toggle(false)
    end
end, 250, false)

function scan.onStop()
    for i = #nearSpeakers, 1, -1 do
        leaveSpeaker(nearSpeakers[i])
    end

    for live in pairs(nearLives) do
        leaveLive(live)
    end

    table.wipe(activeHostLive)
end

local IS_WATCHED_BAG <const> = {}
for i = 1, #WATCHED_BAGS do
    IS_WATCHED_BAG[WATCHED_BAGS[i]] = true
end

local function onBagChange(src, bag, value)
    local isSet = value ~= nil and value ~= false

    if isSet then
        playerBags[src] = playerBags[src] or {}
        playerBags[src][bag] = value
    elseif playerBags[src] then
        playerBags[src][bag] = nil
        if next(playerBags[src]) == nil then
            playerBags[src] = nil
        end
    end

    if IS_WATCHED_BAG[bag] then
        if isSet then
            watched[src] = watched[src] or {}
            watched[src][bag] = true
        elseif watched[src] then
            watched[src][bag] = nil

            if next(watched[src]) == nil then
                watched[src] = nil
                leaveSpeaker(src)
            end
        end

        if bag == 'instapicIsLive' and not isSet and activeHostLive[src] then
            leaveLive(activeHostLive[src])
            activeHostLive[src] = nil
        end

        scan:toggle(next(watched) ~= nil or #nearSpeakers > 0)
    elseif not isSet and (bag == 'onCallWith' or bag == 'callAnswered') then
        leaveSpeaker(src)
        if next(watched) == nil and #nearSpeakers == 0 then
            scan:toggle(false)
        end
    end
end

for i = 1, #CACHED_BAGS do
    AddStateBagChangeHandler(CACHED_BAGS[i], nil, function(bagName, key, value)
        local src = tonumber(bagName:match('^player:(%d+)$'))

        if not src or src == GetPlayerServerId(PlayerId()) then
            return
        end

        onBagChange(src, key, value)
    end)
end

AddEventHandler('onPlayerDropped', function(src)
    watched[src] = nil
    playerBags[src] = nil
    if activeHostLive[src] then
        leaveLive(activeHostLive[src])
        activeHostLive[src] = nil
    end
    leaveSpeaker(src)
    scan:toggle(next(watched) ~= nil or #nearSpeakers > 0)
end)

CreateThread(function()
    local myPlayerId = PlayerId()
    local players = GetActivePlayers()
    for i = 1, #players do
        local pid = players[i]
        if pid ~= myPlayerId then
            local src = GetPlayerServerId(pid)
            local st = Player(src).state
            for j = 1, #CACHED_BAGS do
                local key = CACHED_BAGS[j]
                local val = st[key]
                if val ~= nil and val ~= false then
                    onBagChange(src, key, val)
                end
            end
        end
    end
end)

m:OnNet('phone:instagram:endLive', function(live, participantOf)
    if not participantOf then
        nearLives[live] = nil
        return
    end

    if nearLives[live] then
        nearLives[live] = nil
        m:EmitServer('phone:instagram:leftLiveProximity', participantOf, true)
    end
end)
