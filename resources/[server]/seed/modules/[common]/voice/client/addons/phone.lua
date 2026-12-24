--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_RDR3 then
    return
end

local m = iAm("voice")
local CFG = m:CFG()

local PHONE_MODULE_ID <const> = 0x2

local phoneEffectId <const> = CreateAudioSubmix('Phone')
SetAudioSubmixEffectRadioFx(phoneEffectId, 1)
SetAudioSubmixEffectParamInt(phoneEffectId, 1, `default`, 1)
SetAudioSubmixEffectParamFloat(phoneEffectId, 1, `freq_low`, 300.0)
SetAudioSubmixEffectParamFloat(phoneEffectId, 1, `freq_hi`, 6000.0)
AddAudioSubmixOutput(phoneEffectId, 1)

local phoneData = {}
local phoneChannel = 0

local phoneThreadActive = false
local lastIsActive = false

function m.IsPhoneTargetsActive()
    return not m.isSelfMuted and MumbleIsPlayerTalking(CPlayer().ID)
end

local function createPhoneThread()
    if not phoneThreadActive then
        phoneThreadActive = true

        m:Thread(function()
            lastIsActive = false

            while phoneChannel ~= 0 do
                local isActive = m.IsPhoneTargetsActive()

                if lastIsActive ~= isActive then
                    lastIsActive = isActive

                    if isActive then
                        m.AddVoiceTargetPlayers(PHONE_MODULE_ID, phoneData)
                    else
                        m.ClearVoiceTargetPlayers(PHONE_MODULE_ID)
                    end

                    m:EmitServer('phone:talking', isActive)
                end

                Wait(0)
            end

            phoneThreadActive = false
        end)
    end
end

local function clearPhone(_phoneData)
    local PlayerServerId = CPlayer().ServerID
    local targetsToRemove = {}

    for targetId, enabled in pairs(_phoneData) do
        if targetId ~= PlayerServerId then
            targetsToRemove[#targetsToRemove + 1] = targetId
        end
    end

    m.ToggleVoice(targetsToRemove, false, PHONE_MODULE_ID)

    if lastIsActive or m.IsPhoneTargetsActive() then
        m.ClearVoiceTargetPlayers(PHONE_MODULE_ID)
    end

    lastIsActive = false
end

m:OnNet('phone:sync', function(_phoneData)
    phoneData = _phoneData

    if lastIsActive then
        m.AddVoiceTargetPlayers(PHONE_MODULE_ID, phoneData)
    end

    local PlayerServerId = CPlayer().ServerID
    for targetId, enabled in pairs(_phoneData) do
        if targetId ~= PlayerServerId and enabled then
            m.ToggleVoice(targetId, enabled, PHONE_MODULE_ID, phoneEffectId, nil)
        end
    end
end)

m:OnNet('phone:talking', function(playerId, enabled)
    phoneData[playerId] = enabled
    m.ToggleVoice(playerId, enabled, PHONE_MODULE_ID, phoneEffectId, nil)
end)

m:OnNet('phone:addPlayer', function(playerId)
    phoneData[playerId] = false

    if m.IsPhoneTargetsActive() then
        m.AddVoiceTargetPlayer(PHONE_MODULE_ID, playerId)
    end
end)

m:OnNet('phone:removePlayer', function(playerId)
    phoneData[playerId] = nil
    m.ToggleVoice(playerId, false, PHONE_MODULE_ID)

    if m.IsPhoneTargetsActive() then
        m.RemoveVoiceTargetPlayer(PHONE_MODULE_ID, playerId)
    end
end)

m:OnNet('phone:markChannel', function(channel)
    channel = tonumber(channel) or 0
    phoneChannel = channel

    clearPhone(phoneData)
    phoneData = {}

    if channel > 0 then
        createPhoneThread()
    end
end)