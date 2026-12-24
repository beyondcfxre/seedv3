--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RegisterFontFile("BlenderProHeavy")
RegisterFontId("BlenderProHeavy")

local m = iAm("voice")
local CFG = m:CFG()

local govTerritories = Modules.Get('gov-territories')

local VOICE_TARGET = 1

local currentTargetsPlayers = {}
local currentTargetsChannels = {}
local currentChannelListeneds = {}
local safeVoiceMutedPlayers = {}

m.isMuted = false
m.isSelfMuted = false
m.voiceModeIdx = 2

m.forcedVoiceMode = nil

m.safeVoice = GetResourceKvpInt('voice:safe_voice') ~= 0
m.showRangePreview = false

local defaultChunks = {
    ['base'] = {}
}

if MAP == 'gta5' then
    defaultChunks['bc'] = {}
    defaultChunks['cayo'] = {}
end

local chunks = {}

local currentChunkId = nil
local lastChunkUpdate = 0
if DEV and not DEV_RC then
    currentChunkId = 'base'
end

local forcedChunkId = false

local function getMumbleServerAddress(chunk)
    local svEndpoint = GetCurrentServerEndpoint()
    local portStartPos = svEndpoint:find(':')

    local svIp = svEndpoint
    local svPort = 30120

    if portStartPos then
        svIp = svEndpoint:sub(1, portStartPos - 1)
        svPort = tonumber(svEndpoint:sub(portStartPos + 1))
    end

    return chunk.ip or svIp, chunk.port or svPort
end

local function getPlayerChunkId()
    if MAP == 'gta5' then
        local currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
        if currentTerritory == nil then
            while currentTerritory == nil do
                currentTerritory = govTerritories.GetGovTerritoryFromPlayer()
                Wait(100)
            end
        end

        if currentTerritory == govTerritories.GovTerritory.CAYO_PERICO then
            return 'cayo'
        end

        if currentTerritory == govTerritories.GovTerritory.BLAINE_COUNTY then
            return 'bc'
        end
    end

    return 'base'
end

local function setCurrentChunkId(chunkId, forced)
    if not forced and currentChunkId == chunkId then
        return
    end

    IO.Debug(('Switching to chunk %s'):format(chunkId))

    currentChunkId = chunkId
    lastChunkUpdate = GetGameTimer()

    if not DEV or DEV_RC then
        local chunk = chunks[chunkId]
        local ip, port = getMumbleServerAddress(chunk)
        MumbleSetServerAddress(ip, port)
    end
end

local function refreshCurrentChunk(forced)
    if forcedChunkId then
        if forced then
            setCurrentChunkId(forcedChunkId, true)
        end

        return
    end

    setCurrentChunkId(getPlayerChunkId(), forced)
end

local function updateVoiceChunksOverrides()
    chunks = table.clone(defaultChunks)

    local voiceChunksOverrides = GetConvar('voice_chunks', '')
    if voiceChunksOverrides == '' then
        return
    end

    local voiceChunksRawParts <const> = Utils.String.Split(voiceChunksOverrides, ',')
    for i = 1, #voiceChunksRawParts do
        local voiceChunksRawPart <const> = voiceChunksRawParts[i]
        local startPos <const> = string.find(voiceChunksRawPart, '=')

        if startPos then
            local chunkId <const> = voiceChunksRawPart:sub(1, startPos - 1)
            local chunkAddress = voiceChunksRawPart:sub(startPos + 1)

            local chunk = { ip = nil, port = nil }

            local portStartPos = string.find(chunkAddress, ':')

            if portStartPos then
                chunk.ip = chunkAddress:sub(1, portStartPos - 1)
                chunk.port = tonumber(chunkAddress:sub(portStartPos + 1))
            else
                if tonumber(chunkAddress) then
                    chunk.port = tonumber(chunkAddress)
                else
                    chunk.ip = chunkAddress
                end
            end

            local ipValid = chunk.ip == nil or Utils.GetIpType(chunk.ip) ~= Utils.IpTypes.Invalid
            local portValid = chunk.port == nil or (math.type(chunk.port) == 'integer' and chunk.port >= 0 and chunk.port <= 65535)

            if ipValid and portValid then
                if chunk.ip == '0.0.0.0' then
                    chunk.ip = nil
                end

                if chunk.port == 0 then
                    chunk.port = nil
                end

                chunks[chunkId] = chunk
            else
                chunk.ip = nil
                chunk.port = nil
                IO.Warn(('[%s] Invalid voice_chunks address "%s" for chunk "%s"'):format(m:GetName(), chunkAddress, chunkId))
            end
        else
            local chunkId <const> = voiceChunksRawParts[i]
            chunks[chunkId] = { ip = nil, port = nil }
        end
    end
end

updateVoiceChunksOverrides()

AddConvarChangeListener('voice_chunks', function(conVarName, reserved)
    updateVoiceChunksOverrides()
    refreshCurrentChunk(true)
end)

local function safeSetVolumeOverrideByServerId(serverId, volume)
    if not safeVoiceMutedPlayers[serverId] then
        MumbleSetVolumeOverrideByServerId(serverId, volume)
    end
end

function m.GetVoiceDistance()
    local voiceMode = m.forcedVoiceMode or CFG.VoiceModes[m.voiceModeIdx]
    return voiceMode[1] + 0.0
end

local voiceActivePlayers = {}

local playerTrustFactors = {}

AddStateBagChangeHandler('tf', nil, function(bagName, _, value)
    local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))
    if serverId then
        playerTrustFactors[serverId] = value == nil and false or value
    end
end)

AddEventHandler('onPlayerDropped', function(serverId)
    playerTrustFactors[serverId] = nil
end)

local function getPlayerTrustFactor(serverId)
    local cached = playerTrustFactors[serverId]
    if cached == nil then
        local val = SEED.GetPlayerState(serverId).tf
        cached = val == nil and false or val
        playerTrustFactors[serverId] = cached
    end
    return cached or nil
end

local function updateZone()
    local isSpectating = NetworkIsInSpectatorMode()
    local coords = isSpectating and GetFinalRenderedCamCoord() or CPlayer().Coords
    if #(coords - vec3(0.0, 0.0, 0.0)) < 5.0 then
        return
    end

    local maxDistance = m.GetVoiceDistance() * (m.forcedVoiceMode and 1.2 or 3)

    local PlayerId = CPlayer().ID
    local activePlayers = SEED.GetPlayers()

    table.wipe(voiceActivePlayers)
    MumbleClearVoiceTargetPlayers(VOICE_TARGET)

    for i = 1, #activePlayers do
        local target = activePlayers[i]

        if target ~= PlayerId then
            local targetServerId = GetPlayerServerId(target)
            local targetPed = GetPlayerPed(target)

            local distance = #(coords - GetEntityCoords(targetPed))

            if distance < maxDistance then
                if isSpectating and not currentChannelListeneds[targetServerId] then
                    currentChannelListeneds[targetServerId] = true
                    MumbleAddVoiceChannelListen(targetServerId)
                end

                currentTargetsPlayers[targetServerId] = distance

                MumbleAddVoiceTargetPlayerByServerId(VOICE_TARGET, targetServerId)
                voiceActivePlayers[targetServerId] = true

                if m.safeVoice then
                    local tf = getPlayerTrustFactor(targetServerId)
                    local isNoSV = tf and tf < CFG.MinSafeVoiceTrust
                    if isNoSV then
                        MumbleSetVolumeOverrideByServerId(targetServerId, 0.0)
                        safeVoiceMutedPlayers[targetServerId] = true
                    else
                        if safeVoiceMutedPlayers[targetServerId] then
                            MumbleSetVolumeOverrideByServerId(targetServerId, -1.0)
                            safeVoiceMutedPlayers[targetServerId] = nil
                        end
                    end
                end
            end
        end
    end

    for targetServerId in pairs(currentChannelListeneds) do
        if not voiceActivePlayers[targetServerId] then
            currentChannelListeneds[targetServerId] = nil
            MumbleRemoveVoiceChannelListen(targetServerId)
        end
    end

    for targetServerId in pairs(currentTargetsPlayers) do
        if not voiceActivePlayers[targetServerId] then
            currentTargetsPlayers[targetServerId] = nil
        end
    end
end

function m.ToggleSafeVoice(toggle)
    m.safeVoice = toggle
    SetResourceKvpInt('voice:safe_voice', toggle and 1 or 0)

    if not toggle then
        for targetServerId in pairs(safeVoiceMutedPlayers) do
            MumbleSetVolumeOverrideByServerId(targetServerId, -1.0)
            safeVoiceMutedPlayers[targetServerId] = nil
        end
    end
end

function m.SetRangePreview(enabled)
    m.showRangePreview = enabled
end

function m.ForceChunk(chunkId)
    if not chunkId then
        forcedChunkId = false
        return
    end

    forcedChunkId = true
    setCurrentChunkId(chunkId)
end

local toggledVoices = Collection.New()

function m.UpdateToggledVoicesVolume(scriptId, volume)
    for i = toggledVoices.size, 1, -1 do
        local playerId = toggledVoices:keyAt(i)
        local toggledVoice = toggledVoices:at(i)
        local voiceScript = toggledVoice.scripts[scriptId]

        if voiceScript then
            voiceScript.volume = volume

            if toggledVoice.ownerScriptId == scriptId then
                if not voiceScript.alwaysApply then
                    m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
                else
                    safeSetVolumeOverrideByServerId(playerId, volume or CFG.DefaultVolume)
                end
            end
        end
    end
end

function m.UpdateToggledVoiceVolume(playerId, scriptId, volume)
    local toggledVoice = m.GetToggledVoice(playerId)
    if not toggledVoice then
        return false
    end

    local voiceScript = toggledVoice.scripts[scriptId]
    if not voiceScript then
        return false
    end

    voiceScript.volume = volume
    if toggledVoice.ownerScriptId == scriptId then
        if not voiceScript.alwaysApply then
            m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
        else
            safeSetVolumeOverrideByServerId(playerId, volume or CFG.DefaultVolume)
        end
    end
    return true
end

function m.RegisterOrUpdateToggledVoice(playerId, scriptId, submixId, volume, alwaysApply)
    if playerId == CPlayer().ServerID then
        return false
    end

    local toggledVoice = m.GetToggledVoice(playerId)
    if not toggledVoice then
        toggledVoice = {
            playerId = playerId,
            scripts = {},
            ownerScriptId = nil,
        }
        toggledVoices:set(playerId, toggledVoice)
    end

    local existing = toggledVoice.scripts[scriptId]
    if existing then
        local changedMeta = existing.submixId ~= submixId or existing.alwaysApply ~= alwaysApply
        existing.submixId = submixId
        existing.volume = volume
        existing.alwaysApply = alwaysApply
        if toggledVoice.ownerScriptId == scriptId then
            if changedMeta or not existing.alwaysApply then
                m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
            else
                safeSetVolumeOverrideByServerId(playerId, volume or CFG.DefaultVolume)
            end
        end
        return true
    end

    toggledVoice.scripts[scriptId] = {
        submixId = submixId,
        volume = volume,
        alwaysApply = alwaysApply,
        lastUpdate = 0
    }

    if not toggledVoice.ownerScriptId or toggledVoice.ownerScriptId == scriptId then
        m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
    end

    return true
end

function m.GetToggledVoice(playerId)
    return toggledVoices:get(playerId)
end

function m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
    local voiceScript = toggledVoice.scripts[scriptId]
    if not voiceScript then
        return false
    end

    toggledVoice.ownerScriptId = scriptId

    if voiceScript.alwaysApply or not currentTargetsPlayers[playerId] or currentTargetsPlayers[playerId] > 4.0 then
        if IS_GTA5 then
            if voiceScript.submixId then
                MumbleSetSubmixForServerId(playerId, voiceScript.submixId)
            else
                MumbleSetSubmixForServerId(playerId, -1)
            end
        end

        safeSetVolumeOverrideByServerId(playerId, voiceScript.volume or CFG.DefaultVolume)
    else
        if IS_GTA5 then
            MumbleSetSubmixForServerId(playerId, -1)
        end

        safeSetVolumeOverrideByServerId(playerId, -1.0)
    end

    return true
end

function m.ToggleVoice(playerId, enabled, scriptId, submixId, volume, alwaysApply, _manualDeletion)
    if type(playerId) == 'table' then
        local emptied = {}

        for i = 1, #playerId do
            local _playerId = playerId[i]
            m.ToggleVoice(_playerId, enabled, scriptId, submixId, volume, alwaysApply, true)

            local toggledVoice = m.GetToggledVoice(_playerId)
            if toggledVoice and not next(toggledVoice.scripts) then
                emptied[#emptied + 1] = _playerId
            end
        end

        toggledVoices:deleteMany(emptied)

        return true
    end

    if playerId == CPlayer().ServerID then
        return false
    end

    if enabled then
        local toggledVoice = m.GetToggledVoice(playerId)
        if not toggledVoice then
            toggledVoice = {
                playerId = playerId,
                scripts = {},
                ownerScriptId = nil,
            }

            toggledVoices:set(playerId, toggledVoice)
        end

        toggledVoice.scripts[scriptId] = {
            submixId = submixId,
            volume = volume,
            alwaysApply = alwaysApply,
            lastUpdate = GetGameTimer()
        }

        m.SetToggledVoiceScriptOwner(playerId, toggledVoice, scriptId)
    else
        local toggledVoice = m.GetToggledVoice(playerId)
        if not toggledVoice then
            return false
        end

        local voiceScript = toggledVoice.scripts[scriptId]
        toggledVoice.scripts[scriptId] = nil

        if toggledVoice.ownerScriptId ~= scriptId then
            return false
        end

        local newOwnerScriptId = nil
        local newOwnerScriptLastUpdate = 0

        for _scriptId, _voiceScript in pairs(toggledVoice.scripts) do
            if newOwnerScriptId == nil or _voiceScript.lastUpdate > newOwnerScriptLastUpdate then
                newOwnerScriptId = _scriptId
                newOwnerScriptLastUpdate = _voiceScript.lastUpdate
            end
        end

        if newOwnerScriptId then
            m.SetToggledVoiceScriptOwner(playerId, toggledVoice, newOwnerScriptId)
        else
            if not _manualDeletion then
                toggledVoices:delete(playerId)
            end

            if voiceScript.submixId then
                if IS_GTA5 then
                    MumbleSetSubmixForServerId(playerId, -1)
                end
            end

            safeSetVolumeOverrideByServerId(playerId, -1.0)
        end
    end

    return true
end

function m.AddVoiceTargetPlayer(id, playerId)
    if currentTargetsChannels[id] == nil then
        currentTargetsChannels[id] = {}
    end
    local targetPlayers = currentTargetsChannels[id]

    if playerId ~= CPlayer().ServerID and not targetPlayers[playerId] then
        targetPlayers[playerId] = true
        MumbleAddVoiceTargetChannel(VOICE_TARGET, playerId)
    end
end

function m.AddVoiceTargetPlayers(id, toAddTargetPlayers)
    if currentTargetsChannels[id] == nil then
        currentTargetsChannels[id] = {}
    end
    local targetPlayers = currentTargetsChannels[id]
    local PlayerServerId = CPlayer().ServerID

    for playerId in pairs(toAddTargetPlayers) do
        if playerId ~= PlayerServerId and not targetPlayers[playerId] then
            targetPlayers[playerId] = true
            MumbleAddVoiceTargetChannel(VOICE_TARGET, playerId)
        end
    end
end

function m.RemoveVoiceTargetPlayer(id, playerId)
    if currentTargetsChannels[id] then
        local targetPlayers = currentTargetsChannels[id]

        if playerId ~= CPlayer().ServerID and targetPlayers[playerId] then
            local canRemove = true

            for otherId, otherTargetPlayers in pairs(currentTargetsChannels) do
                if otherId ~= id then
                    for otherPlayerId in pairs(otherTargetPlayers) do
                        if playerId == otherPlayerId then
                            canRemove = false
                            break
                        end
                    end
                end

                if not canRemove then
                    break
                end
            end

            if canRemove then
                targetPlayers[playerId] = nil
                MumbleRemoveVoiceTargetChannel(VOICE_TARGET, playerId)
            end
        end
    end
end

function m.RemoveVoiceTargetPlayers(id, toRemoveTargetPlayers)
    if currentTargetsChannels[id] then
        local targetPlayers = currentTargetsChannels[id]
        local PlayerServerId = CPlayer().ServerID

        for playerId in pairs(toRemoveTargetPlayers) do
            if playerId ~= PlayerServerId and targetPlayers[playerId] then
                local canRemove = true

                for otherId, otherTargetPlayers in pairs(currentTargetsChannels) do
                    if otherId ~= id then
                        for otherPlayerId in pairs(otherTargetPlayers) do
                            if playerId == otherPlayerId then
                                canRemove = false
                                break
                            end
                        end
                    end

                    if not canRemove then
                        break
                    end
                end

                if canRemove then
                    targetPlayers[playerId] = nil
                    MumbleRemoveVoiceTargetChannel(VOICE_TARGET, playerId)
                end
            end
        end
    end
end

function m.ClearVoiceTargetPlayers(id)
    if currentTargetsChannels[id] then
        local targetPlayers = currentTargetsChannels[id]
        local PlayerServerId = CPlayer().ServerID

        for playerId in pairs(targetPlayers) do
            if playerId ~= PlayerServerId then
                local canRemove = true

                for otherId, otherTargetPlayers in pairs(currentTargetsChannels) do
                    if otherId ~= id then
                        for otherPlayerId in pairs(otherTargetPlayers) do
                            if playerId == otherPlayerId then
                                canRemove = false
                                break
                            end
                        end
                    end

                    if not canRemove then
                        break
                    end
                end

                if canRemove then
                    targetPlayers[playerId] = false
                    MumbleRemoveVoiceTargetChannel(VOICE_TARGET, playerId)
                end
            end
        end
    end
end

AddEventHandler('mumbleConnected', function(address, shouldReconnect)
    IO.Debug(('Connected to mumble server with address of %s, should reconnect on disconnect is set to %s'):format(address, shouldReconnect))

    if not m.isMuted and not m.isSelfMuted then
        MumbleSetAudioInputDistance(m.GetVoiceDistance())
    end

    MumbleSetAudioOutputDistance(CFG.VoiceModes[m.voiceModeIdx][1] + 0.0)

    MumbleSetVoiceTarget(VOICE_TARGET)

    local PlayerServerId = GetPlayerServerId(PlayerId())
    MumbleSetVoiceChannel(PlayerServerId)
    while MumbleGetVoiceChannelFromServerId(PlayerServerId) ~= PlayerServerId do
        Wait(250)
    end

    MumbleAddVoiceTargetChannel(VOICE_TARGET, PlayerServerId)

    local currentChannelListenedsRe = table.clone(currentChannelListeneds)
    for currentChannelListened in pairs(currentChannelListenedsRe) do
        MumbleRemoveVoiceChannelListen(currentChannelListened)
        currentChannelListeneds[currentChannelListened] = nil
    end

    updateZone()
end)

AddEventHandler('mumbleDisconnected', function(address)
    IO.Debug(('Disconnected from mumble server with address of %s'):format(address))
end)

local function startVoiceThread()
    local lastMumbleDisabled = 0
    local texDict = nil
    local texName = nil

    if IS_RDR3 then
        texDict = 'feeds'
        texName = 'help_text_bg'
    end

    local drawWarning = nil

    if IS_RDR3 then
        local warnTextColor <const> = { 0, 0, 0, 255 }

        drawWarning = function()
            local width, height = 0.5, 0.12
            local offsetX = 0.88

            if texDict and texName then
                DrawSprite(texDict, texName, 0.5, offsetX, width, height, 0.0, 200, 20, 20, 255, false)
            end

            GAME.DrawText('Votre chat vocal n\'est pas activé', vec2(0.5, offsetX - 0.05), 0.55, 1, warnTextColor, true)
            GAME.DrawText('Allez dans les paramètres audio du jeu pour l\'activer', vec2(0.5, offsetX), 0.55, 1, warnTextColor, true)
        end
    end

    local isMumbleDisabled = nil

    if IS_GTA5 then
        isMumbleDisabled = function(timeNow)
            return GetConvarInt('profile_voiceEnable', 1) == 0
        end
    else
        isMumbleDisabled = function(timeNow)
            return timeNow - lastChunkUpdate > 5000 and not MumbleIsConnected()
        end
    end

    local freeDict = nil

    while true do
        refreshCurrentChunk()

        local timeNow = GetGameTimer()

        while isMumbleDisabled(timeNow) do
            lastMumbleDisabled = timeNow

            if SEED.Global.SwitchFinished then
                if not freeDict and texDict then
                    freeDict = GAME.RequestStreamedTextureDict(texDict, false)
                end

                if drawWarning then
                    drawWarning()
                end
            end

            Wait(0)

            refreshCurrentChunk()
        end

        if timeNow - lastMumbleDisabled > 5000 then
            if freeDict then
                freeDict()
            end
        end

        updateZone()

        Wait(GetConvarInt('voice_zoneRefreshRate', 250))
    end
end

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    SEED.RemoveListener('playerSpawned', onPlayerSpawned)
    startVoiceThread()
end

SEED.On('playerSpawned', onPlayerSpawned)

m:OnNet('mute', function()
    m.SetMuted(not m.isMuted)
end)

m:OnNet('set_mute_state', function(state)
    m.SetMuted(state)
end)

function m.GetVoiceRangeIndex()
    return m.forcedVoiceMode and #CFG.VoiceModes or m.voiceModeIdx
end

function m.SetVoiceMode(_voiceModeIdx)
    if m.isMuted or m.forcedVoiceMode then
        return
    end

    m.voiceModeIdx = _voiceModeIdx

    if not m.isSelfMuted then
        MumbleSetAudioInputDistance(CFG.VoiceModes[_voiceModeIdx][1] + 0.0)
    end

    m:Emit('talkingMode', _voiceModeIdx)
end

function m.SetForcedVoiceMode(voiceMode)
    m.forcedVoiceMode = voiceMode

    if not m.isMuted and not m.isSelfMuted then
        MumbleSetAudioInputDistance(m.GetVoiceDistance())
    end

    m:Emit('talkingMode', m.GetVoiceRangeIndex())
end

function m.SetMuted(state)
    m.isMuted = state
    MumbleSetAudioInputDistance((state or m.isSelfMuted) and 0.1 or m.GetVoiceDistance())
end

function m.SetSelfMuted(state)
    if m.isSelfMuted == state then
        return
    end

    m.isSelfMuted = state
    MumbleSetAudioInputDistance((state or m.isMuted) and 0.1 or m.GetVoiceDistance())

    m:Emit('selfMuted', state)
end

if IS_GTA5 then
    GAME.RegisterPadShortcut('a', function()
        return i18n(m.isSelfMuted and 'voice_control_unmute' or 'voice_control_mute')
    end, function()
        m.SetSelfMuted(not m.isSelfMuted)
    end)
end

SEED.On('ambulanceDeathStarted', function()
    m.SetMuted(true)
end)

SEED.On('ambulanceDeathEnded', function()
    m.SetMuted(false)
end)

local function rotateByEuler(v, rot)
    local rx, ry, rz = math.rad(rot.x), math.rad(rot.y), math.rad(rot.z)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)

    local x = v.x * cz - v.y * sz
    local y = v.x * sz + v.y * cz
    local z = v.z

    local y2 = y * cx - z * sx
    local z2 = y * sx + z * cx

    return vector3(x * cy + z2 * sy, y2, -x * sy + z2 * cy)
end

function m.CalculateSpatialAudio(camCoords, camRot, sourceCoords, maxDistance, volume)
    volume = math.min(math.max(volume or 1, 0), 1)

    local offset = sourceCoords - camCoords
    local distance = #offset

    if distance >= maxDistance then
        return { frontLeft = 0, frontRight = 0, rearLeft = 0, rearRight = 0 }
    end

    local relative = rotateByEuler(offset, vector3(-camRot.x, -camRot.y, -camRot.z))
    local planar = vector2(relative.x, relative.y)
    local length = #planar
    local direction = length > 0 and planar / length or vector2(0.0, 0.0)

    local right = (direction.x + 1) * 0.5
    local front = (direction.y + 1) * 0.5
    local left, rear = 1 - right, 1 - front

    local fl, fr, rl, rr = front * left, front * right, rear * left, rear * right
    local norm = math.sqrt(fl ^ 2 + fr ^ 2 + rl ^ 2 + rr ^ 2)

    if norm > 0 then
        fl, fr, rl, rr = fl / norm, fr / norm, rl / norm, rr / norm
    end

    local gain = math.min(math.max((1 - distance / maxDistance) ^ 2, 0), 1) * volume

    return { frontLeft = fl * gain, frontRight = fr * gain, rearLeft = rl * gain, rearRight = rr * gain }
end

if IS_GTA5 then
    local isPressing = false

    local function getNextVoiceMode()
        return m.voiceModeIdx < #CFG.VoiceModes and m.voiceModeIdx + 1 or 1
    end

    RegisterCommand('+cycleproximity', function()
        if not m.showRangePreview then
            m.SetVoiceMode(getNextVoiceMode())
            return
        end

        if m.forcedVoiceMode then
            return
        end

        isPressing = true

        m:ThreadNow(function()
            local theme = SEED.GetTheme()

            while isPressing do
                local playerCoords = CPlayer().Coords
                local distance = CFG.VoiceModes[getNextVoiceMode()][1] + 0.0

                DrawGlowSphere(playerCoords.x, playerCoords.y, playerCoords.z, distance * 2, theme['primary-r'], theme['primary-g'], theme['primary-b'], 0.3, true, false)
                Wait(0)
            end
        end)
    end, false)

    RegisterCommand('-cycleproximity', function()
        if not isPressing then
            return
        end

        isPressing = false
        m.SetVoiceMode(getNextVoiceMode())
    end, false)

    RegisterKeyMapping('+cycleproximity', i18n("voice_control_cycle_range"), 'KEYBOARD', GetConvar('voice_defaultCycle', 'F3'))
    TriggerEvent('chat:removeSuggestion', '/+cycleproximity')
    TriggerEvent('chat:removeSuggestion', '/-cycleproximity')
end
