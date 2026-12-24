--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("voice")
local CFG = m:CFG()

if IS_RDR3 then
    return
end

local MEGAPHONE_MODULE_ID <const> = 0x3

local VOLUME_EPSILON <const> = 0.02

local megaphoneEffectId <const> = CreateAudioSubmix('Megaphone')
SetAudioSubmixEffectRadioFx(megaphoneEffectId, 2)
SetAudioSubmixEffectParamInt(megaphoneEffectId, 2, `default`, 1)
SetAudioSubmixEffectParamFloat(megaphoneEffectId, 2, `freq_low`, 500.0)
SetAudioSubmixEffectParamFloat(megaphoneEffectId, 2, `freq_hi`, 4000.0)
SetAudioSubmixEffectParamFloat(megaphoneEffectId, 2, `fudge`, 0.8)
AddAudioSubmixOutput(megaphoneEffectId, 0)

local megaphoneVoiceMode <const> = {
    CFG.VoiceModes[#CFG.VoiceModes][1] * CFG.MegaphoneRangeMultiplier,
    i18n("megaphone")
}

local megaphoneUsers = {}
local megaphoneLastSeq = {}

local appliedVolumes = {}

local volumeThreadRunning = false

function m.GetMegaphoneDistance()
    return megaphoneVoiceMode[1] + 0.0
end

local function getMegaphoneVolume(distance)
    local full <const> = CFG.MegaphoneFullVolumeDistance
    if distance <= full then
        return 1.0
    end

    local range <const> = m.GetMegaphoneDistance()
    if distance >= range then
        return 0.0
    end

    return 1.0 - (distance - full) / (range - full)
end

local function applyMegaphoneVolume(playerId, distance)
    local volume <const> = getMegaphoneVolume(distance)
    local applied <const> = appliedVolumes[playerId]

    if applied and (applied == 0.0) == (volume == 0.0) and math.abs(applied - volume) < VOLUME_EPSILON then
        return
    end

    appliedVolumes[playerId] = volume

    if volume == 0.0 then
        m.ToggleVoice(playerId, false, MEGAPHONE_MODULE_ID)
        return
    end

    m.RegisterOrUpdateToggledVoice(playerId, MEGAPHONE_MODULE_ID, megaphoneEffectId, volume, true)
end

local setPlayerMegaphone

local function startVolumeThread()
    if volumeThreadRunning then
        return
    end

    volumeThreadRunning = true

    m:Thread(function()
        while next(megaphoneUsers) do
            local coords <const> = CPlayer().Coords

            for playerId in pairs(megaphoneUsers) do
                local playerIdx <const> = GetPlayerFromServerId(playerId)
                local ped <const> = playerIdx ~= -1 and GetPlayerPed(playerIdx) or 0

                if ped ~= 0 then
                    applyMegaphoneVolume(playerId, #(coords - GetEntityCoords(ped)))
                elseif appliedVolumes[playerId] and appliedVolumes[playerId] > 0.0 then
                    appliedVolumes[playerId] = 0.0
                    m.ToggleVoice(playerId, false, MEGAPHONE_MODULE_ID)
                end
            end

            Wait(CFG.MegaphoneVolumeRefreshRate)
        end

        volumeThreadRunning = false
    end)
end

function setPlayerMegaphone(playerId, enabled)
    if enabled then
        megaphoneUsers[playerId] = true
        startVolumeThread()

        return
    end

    megaphoneUsers[playerId] = nil
    appliedVolumes[playerId] = nil
    m.ToggleVoice(playerId, false, MEGAPHONE_MODULE_ID)
end

local megaphoneBagHandler = nil

local function applyMegaphoneState(playerId, enabled, seq)
    local numSeq = type(seq) == 'number' and seq or nil
    if numSeq then
        local lastSeq = megaphoneLastSeq[playerId] or 0
        if numSeq < lastSeq then
            return
        end
        megaphoneLastSeq[playerId] = numSeq
    end

    if playerId == CPlayer().ServerID then
        m.SetForcedVoiceMode(enabled and megaphoneVoiceMode or nil)
        return
    end

    setPlayerMegaphone(playerId, enabled)
end

local function registerMegaphoneBagHandler()
    if megaphoneBagHandler then
        RemoveStateBagChangeHandler(megaphoneBagHandler)
    end

    megaphoneBagHandler = AddStateBagChangeHandler('voice:megaphone', nil, function(bagName, _, value)
        local playerId = tonumber(bagName:match('^player:(%d+)$'))
        if not playerId then
            return
        end

        if type(value) == 'number' then
            applyMegaphoneState(playerId, value > 0, math.abs(value))
        elseif value == true then
            applyMegaphoneState(playerId, true, nil)
        elseif value == nil or value == false then
            if (megaphoneLastSeq[playerId] or 0) == 0 then
                applyMegaphoneState(playerId, false, nil)
            end
        end
    end)
end

m:OnStart(function()
    registerMegaphoneBagHandler()

    local players <const> = GetActivePlayers()

    for i = 1, #players do
        local serverId = GetPlayerServerId(players[i])
        local stateVal = serverId > 0 and Player(serverId).state['voice:megaphone'] or nil
        if type(stateVal) == 'number' then
            if stateVal > 0 then
                applyMegaphoneState(serverId, true, stateVal)
            elseif stateVal < 0 then
                local absSeq = math.abs(stateVal)
                if absSeq > (megaphoneLastSeq[serverId] or 0) then
                    megaphoneLastSeq[serverId] = absSeq
                end
            end
        elseif stateVal == true then
            applyMegaphoneState(serverId, true, nil)
        end
    end
end)

m:OnNet('megaphone:sync', function(users)
    if type(users) ~= 'table' then
        return
    end

    for playerId, seqOrEnabled in pairs(users) do
        local sid = tonumber(playerId)
        if sid and seqOrEnabled then
            local numSeq = type(seqOrEnabled) == 'number' and seqOrEnabled > 0 and seqOrEnabled or nil
            if numSeq or seqOrEnabled == true then
                applyMegaphoneState(sid, true, numSeq)
            end
        end
    end
end)

m:OnNet('megaphone:off', function(playerId, seq, isDropped)
    local sid = tonumber(playerId)
    if not sid then
        return
    end

    local numSeq = type(seq) == 'number' and seq or nil
    if numSeq then
        local lastSeq = megaphoneLastSeq[sid] or 0
        if numSeq < lastSeq then
            return
        end
        local effectiveSeq = numSeq
        local bagVal = Player(sid).state['voice:megaphone']
        if type(bagVal) == 'number' and math.abs(bagVal) > effectiveSeq then
            effectiveSeq = math.abs(bagVal)
            megaphoneLastSeq[sid] = effectiveSeq
            if bagVal > 0 then
                return
            end
        else
            megaphoneLastSeq[sid] = effectiveSeq
        end
        if isDropped then
            SEED.SetTimeout(10000, function()
                if megaphoneLastSeq[sid] == effectiveSeq and not megaphoneUsers[sid] then
                    megaphoneLastSeq[sid] = nil
                end
            end)
        end
    elseif isDropped then
        megaphoneLastSeq[sid] = nil
    end

    if sid == CPlayer().ServerID then
        m.SetForcedVoiceMode(nil)
    else
        setPlayerMegaphone(sid, false)
    end
end)

m:OnNet('megaphone:reset', function()
    for playerId in pairs(megaphoneUsers) do
        m.ToggleVoice(playerId, false, MEGAPHONE_MODULE_ID)
    end
    table.wipe(megaphoneUsers)
    table.wipe(appliedVolumes)
    table.wipe(megaphoneLastSeq)
    m.SetForcedVoiceMode(nil)
end)

m:OnStop(function()
    if megaphoneBagHandler then
        RemoveStateBagChangeHandler(megaphoneBagHandler)
        megaphoneBagHandler = nil
    end

    for playerId in pairs(megaphoneUsers) do
        m.ToggleVoice(playerId, false, MEGAPHONE_MODULE_ID)
    end
    table.wipe(megaphoneUsers)
    table.wipe(appliedVolumes)
    table.wipe(megaphoneLastSeq)
    m.SetForcedVoiceMode(nil)
end)
