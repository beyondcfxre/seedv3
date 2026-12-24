--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

local guardian = Modules.Get('guardian')
local REMOTE_ATTACHMENT_TIMEOUT <const> = 5 * 1000
local APPROACH_TIMEOUT <const> = 10 * 1000
local APPROACH_SPEED <const> = 1.0
local TURN_DURATION <const> = 800
local MEET_TIMEOUT <const> = APPROACH_TIMEOUT + 3000

local targetServerId = nil

local knownPlayersIdentifiers = {}
local startedWith = {}

m.lastPlayedSaluteEmotes = {}
m.lastPlayedCarryEmotes = {}

local function checkOtherPlayerValidity(otherPlayerServerId)
    local otherPlayer = GetPlayerFromServerId(otherPlayerServerId)
    if otherPlayer == CPlayer().ID or otherPlayer == -1 then
        return false, nil, nil
    end

    local otherPlayerPed = GetPlayerPed(otherPlayer)
    return #(GetEntityCoords(otherPlayerPed) - CPlayer().Coords) <= 10.0, otherPlayer, otherPlayerPed
end

local function getLastPlayedEmoteWithPlayer(listToCheck, targetPlayerServerId)
    local knownPlayerCharIdentifier = knownPlayersIdentifiers[targetPlayerServerId]
    if knownPlayerCharIdentifier then
        if knownPlayerCharIdentifier.ttl < GetGameTimer() then
            knownPlayersIdentifiers[targetPlayerServerId] = nil
            goto skip
        end
        return listToCheck[knownPlayerCharIdentifier.charIdentifier]?.emoteId
    end

    :: skip ::
    local p = promise.new()
    m:EmitServerCb('getTargetPlayerCharIdentifier', function(targetCharIdentifier)
        if not targetCharIdentifier then
            p:resolve(nil)
            IO.Error("Failed to get target player char identifier")
        end

        knownPlayersIdentifiers[targetPlayerServerId] = { charIdentifier = targetCharIdentifier, ttl = GetGameTimer() + ((1000 * 60) * 5) }
        p:resolve(listToCheck[targetCharIdentifier]?.emoteId)
    end, targetPlayerServerId)

    return Citizen.Await(p)
end

local function getOldestLastPlayedEmoteCharIdentifier(listToCheck)
    local oldestTimestampCharIdentifier = nil
    local oldestTimestamp = math.huge
    for charIdentifier, lastPlayedEmote in pairs(listToCheck) do
        if lastPlayedEmote.timestamp < oldestTimestamp then
            oldestTimestamp = lastPlayedEmote.timestamp
            oldestTimestampCharIdentifier = charIdentifier
        end
    end
    return oldestTimestampCharIdentifier
end

local function addLastPlayedEmote(lastPlayedEmoteList, targetCharIdentifier, emoteId, timestamp)
    if lastPlayedEmoteList[targetCharIdentifier]?.emoteId == emoteId then
        return
    end

    if Utils.Table.Length(lastPlayedEmoteList) >= CFG.LastPlayerEmotesMaxEntries then
        local oldestLastPlayerEmoteCharIdentifier = getOldestLastPlayedEmoteCharIdentifier(m.lastPlayedSaluteEmotes)
        m.lastPlayedSaluteEmotes[oldestLastPlayerEmoteCharIdentifier] = nil
        IO.Debug("Removed oldest last played emote", oldestLastPlayerEmoteCharIdentifier)
    end

    lastPlayedEmoteList[targetCharIdentifier] = {
        emoteId = emoteId,
        timestamp = timestamp
    }
end

function m.CancelSharedEmote()
    if not targetServerId then
        return
    end

    m:EmitServer("cancelSharedEmote", targetServerId)
    CPlayer.Set('movingSharedEmote', nil)
    targetServerId = nil
    m:EmitServer('syncEmote')
end

local function getSyncOffset(animOptions)
    local offset = vec3(0.0, 1.0, 0.0)
    local heading = 180.0

    if animOptions then
        if animOptions.syncOffsetSide then
            offset = vec3(animOptions.syncOffsetSide + 0.0, offset.y, offset.z)
        end

        if animOptions.syncOffsetFront then
            offset = vec3(offset.x, animOptions.syncOffsetFront + 0.0, offset.z)
        end

        if animOptions.syncOffsetHeight then
            offset = vec3(offset.x, offset.y, animOptions.syncOffsetHeight + 0.0)
        end

        if animOptions.syncOffsetHeading then
            heading = animOptions.syncOffsetHeading + 0.0
        end
    end

    return offset, heading
end

function m.StartSharedEmote(ped, emoteId, targetPed, isPlayer, targetHeading)
    local emote = m.GetEmote(emoteId)
    local animOptions = emote.options
    local syncOffsetCoords, syncOffsetHeading = getSyncOffset(animOptions)

    if animOptions then
        if animOptions.attachTo then
            local bone = animOptions.bone or -1
            local pos = vec3(animOptions.xPos or 0.0, animOptions.yPos or 0.0, animOptions.zPos or 0.0)
            local rot = vec3(animOptions.xRot or 0.0, animOptions.yRot or 0.0, animOptions.zRot or 0.0)
            AttachEntityToEntity(ped, targetPed, GetPedBoneIndex(targetPed, bone), pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, false, false, false, true, rageE.EulerRotOrder.XZY, true)
        end

        if animOptions.moving and isPlayer then
            CPlayer.Set('movingSharedEmote', emoteId)
        end
    end

    local heading = targetHeading or GetEntityHeading(targetPed)
    local coords = nil
    if targetHeading then
        local targetCoords = GetEntityCoords(targetPed)
        coords = GetOffsetFromCoordAndHeadingInWorldCoords(targetCoords.x, targetCoords.y, targetCoords.z, targetHeading, syncOffsetCoords.x, syncOffsetCoords.y, syncOffsetCoords.z)
    else
        coords = GetOffsetFromEntityInWorldCoords(targetPed, syncOffsetCoords.x, syncOffsetCoords.y, syncOffsetCoords.z)
    end

    SetEntityHeading(ped, heading - syncOffsetHeading)
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)

    m.PlayEmote(ped, emote, emoteId)
end

function m.StartSharedOtherEmote(ped, emoteId, targetPed)
    local otherEmoteId = emoteId

    local sharedEmote = m.GetSharedEmote(emoteId)
    local isOtherEmoteFromShared = false
    if sharedEmote then
        local _, _, _, _otherEmoteId = table.unpack(sharedEmote)

        if type(_otherEmoteId) == 'string' then
            otherEmoteId = _otherEmoteId
            isOtherEmoteFromShared = true
        end
    end

    local otherEmote = m.GetEmote(otherEmoteId)

    local animOptions = otherEmote.options
    if animOptions?.attachTo then
        local alreadyAttached = isOtherEmoteFromShared and sharedEmote?.options?.attachTo

        if not alreadyAttached then
            local bone = animOptions.bone or -1
            local pos = vec3(animOptions.xPos or 0.0, animOptions.yPos or 0.0, animOptions.zPos or 0.0)
            local rot = vec3(animOptions.xRot or 0.0, animOptions.yRot or 0.0, animOptions.zRot or 0.0)
            AttachEntityToEntity(ped, targetPed, GetPedBoneIndex(targetPed, bone), pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, false, false, false, true, rageE.EulerRotOrder.XZY, true)
        end
    end

    m.PlayEmote(ped, otherEmote, otherEmoteId)
    return otherEmote
end

function m.GetLastCarryAnim(targetPlayerServerId)
    return getLastPlayedEmoteWithPlayer(m.lastPlayedCarryEmotes, targetPlayerServerId) or CFG.DefaultCarryEmote
end

function m.PlayLastSaluteEmote(targetPlayerServerId)
    if targetPlayerServerId == CPlayer().ServerID then
        return
    end

    local lastSaluteEmoteId = getLastPlayedEmoteWithPlayer(m.lastPlayedSaluteEmotes, targetPlayerServerId) or CFG.DefaultSaluteEmote
    m:EmitServer("sharedEmoteRequest", targetPlayerServerId, lastSaluteEmoteId, nil)
end

function m.AddLastPlayedSaluteEmote(targetCharIdentifier, emoteId, timestamp)
    addLastPlayedEmote(m.lastPlayedSaluteEmotes, targetCharIdentifier, emoteId, timestamp)
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('last_played_salute_emotes'), json.encode(m.lastPlayedSaluteEmotes))
end

function m.AddLastPlayedCarryEmote(targetCharIdentifier, emoteId, timestamp)
    addLastPlayedEmote(m.lastPlayedCarryEmotes, targetCharIdentifier, emoteId, timestamp)
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('last_played_carry_emotes'), json.encode(m.lastPlayedCarryEmotes))
end

m:OnNet('sharedEmoteRequestReceived', function(requesterServerId, emoteId, emoteType)
    local _, _, emoteLabel = table.unpack(CFG[emoteType or 'SharedEmotes'][emoteId])

    PlaySound(-1, "NAV", "HUD_AMMO_SHOP_SOUNDSET", false, 0, true)

    GAME.ChoiceNotification(nil, i18n("animations"), i18n("emotes_shared_request", emoteLabel), nil, nil, function()
        if not (checkOtherPlayerValidity(requesterServerId)) then
            GAME.Notification(i18n("emotes_player_too_far"))
            return
        end

        m:EmitServer("sharedEmoteRequestAccepted", requesterServerId, emoteId)
    end, function(expired)
        if expired then
            return
        end

        m:EmitServer("sharedEmoteRequestDenied", requesterServerId, emoteId)
    end)
end)

local function getOtherEmoteIdFromShared(emoteId)
    local sharedEmote = m.GetSharedEmote(emoteId)
    if sharedEmote then
        local _, _, _, otherEmoteId = table.unpack(sharedEmote)
        if type(otherEmoteId) == 'string' then
            return otherEmoteId
        end
    end
    return nil
end

local function waitForStart(serverId)
    local timeout = GetGameTimer() + MEET_TIMEOUT
    while targetServerId == serverId and not startedWith[serverId] and GetGameTimer() < timeout do
        Wait(0)
    end

    local hasStarted = targetServerId == serverId and startedWith[serverId] == true
    startedWith[serverId] = nil

    return hasStarted
end

local function meetTarget(emoteId, targetPed, serverId)
    local ped = CPlayer().Ped
    local pedCoords = GetEntityCoords(ped)
    local targetCoords = GetEntityCoords(targetPed)
    local targetHeading = GetHeadingFromVector_2d(pedCoords.x - targetCoords.x, pedCoords.y - targetCoords.y)
    local offset, offsetHeading = getSyncOffset(m.GetEmote(emoteId).options)
    local spot = GetOffsetFromCoordAndHeadingInWorldCoords(targetCoords.x, targetCoords.y, targetCoords.z, targetHeading, offset.x, offset.y, offset.z)
    local timeout = GetGameTimer() + APPROACH_TIMEOUT

    TaskGoStraightToCoord(ped, spot.x, spot.y, spot.z, APPROACH_SPEED, APPROACH_TIMEOUT, (targetHeading - offsetHeading) % 360.0, 0.0)
    Wait(0)

    local freeAnimDict = GAME.RequestAnimDict(m.GetEmote(emoteId)[1])
    while targetServerId == serverId and GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and GetGameTimer() < timeout do
        Wait(0)
    end

    if targetServerId == serverId then
        m:EmitServer('sharedEmoteReady', serverId)
    end

    if not waitForStart(serverId) then
        ClearPedTasks(ped)
        freeAnimDict()

        return nil
    end

    return targetHeading
end

local function meetRequester(emoteId, requesterPed, serverId)
    local ped = CPlayer().Ped
    local timeout = GetGameTimer() + TURN_DURATION * 2

    TaskTurnPedToFaceEntity(ped, requesterPed, TURN_DURATION)
    Wait(0)

    local freeAnimDict = GAME.RequestAnimDict(m.GetEmote(getOtherEmoteIdFromShared(emoteId))[1])
    while targetServerId == serverId and GetScriptTaskStatus(ped, `SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and GetGameTimer() < timeout do
        Wait(0)
    end

    if targetServerId == serverId then
        m:EmitServer('sharedEmoteReady', serverId)
    end

    if not waitForStart(serverId) then
        freeAnimDict()

        return false
    end

    return true
end

m:OnNet('sharedEmotePlay', function(emoteId, _targetServerId, targetCharIdentifier, timestamp)
    startedWith[_targetServerId] = nil
    CPlayer.Set('sharedEmote', emoteId)
    local valid, targetPlayer, targetPed = checkOtherPlayerValidity(_targetServerId)
    if not valid then
        GAME.Notification(i18n("emotes_player_too_far"))
        return
    end

    local emote = m.GetSharedEmote(emoteId)
    local isSalute = emote?.isSalute
    if emote then
        if isSalute then
            m.AddLastPlayedSaluteEmote(targetCharIdentifier, emoteId, timestamp)
        elseif emote.isCarry then
            m.AddLastPlayedCarryEmote(targetCharIdentifier, emoteId, timestamp)
        end
    end

    m.CancelEmote()
    Wait(300)

    targetServerId = _targetServerId

    local otherEmoteId = getOtherEmoteIdFromShared(emoteId)
    local emote = m.GetSharedEmote(otherEmoteId)
    local enableRemoteAttachment = (emote?.options?.attachTo or emote?.options?.isCarry)

    if guardian and guardian.AllowRemoteAttachment and enableRemoteAttachment then
        CreateThread(function()
            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(targetPed) ~= CPlayer().Ped do
                if GetGameTimer() > deadTime then
                    return
                end
                
                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    local approachHeading = nil
    if isSalute then
        approachHeading = meetTarget(emoteId, targetPed, _targetServerId)
        if not approachHeading then
            return
        end
    end

    m.StartSharedEmote(CPlayer().Ped, emoteId, targetPed, true, approachHeading)
end)

m:OnNet('sharedEmotePlayOther', function(emoteId, _targetServerId)
    startedWith[_targetServerId] = nil

    local valid, targetPlayer, targetPed = checkOtherPlayerValidity(_targetServerId)
    if not valid then
        GAME.Notification(i18n("emotes_player_too_far"))
        return
    end

    m.CancelEmote()
    Wait(300)

    targetServerId = _targetServerId

    local emote = m.GetSharedEmote(emoteId)
    local enableRemoteAttachment = (emote?.options?.attachTo or emote?.options?.isCarry)

    if guardian and guardian.AllowRemoteAttachment and enableRemoteAttachment then
        CreateThread(function()
            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(targetPed) ~= CPlayer().Ped do
                if GetGameTimer() > deadTime then
                    return
                end

                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    if emote?.isSalute and not meetRequester(emoteId, targetPed, _targetServerId) then
        return
    end

    m.StartSharedOtherEmote(CPlayer().Ped, emoteId, targetPed)
end)

m:OnNet('sharedEmoteStart', function(partnerServerId)
    startedWith[partnerServerId] = true
end)

m:OnNet("cancelPlayerSharedEmote", function(_targetServerId)
    if not targetServerId or targetServerId ~= _targetServerId then
        return
    end

    m.CancelEmote()
    targetServerId = nil
end)