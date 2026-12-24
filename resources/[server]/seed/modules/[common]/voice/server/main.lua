--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('voice')

if not m then
    return
end

m.VoiceServer = true

local muted = {}

function m.SetMuted(playerId, state)
    state = state == true

    if muted[playerId] == state then
        return
    end

    muted[playerId] = state or nil

    local player = SEED.GetPlayer(playerId)

    if player then
        player:SetSession('voiceMuted', state)
        player:SetSession('voiceMutedAt', os.time())
    end

    m:EmitClient('set_mute_state', playerId, state)

    pcall(function()
        Player(playerId).state['voice:muted'] = state
    end)
end

function m.IsMuted(playerId)
    return muted[playerId] == true
end

function m.ToggleMuted(playerId)
    m.SetMuted(playerId, not m.IsMuted(playerId))
end

function m.GetMutedPlayers()
    return table.clone(muted)
end

local megaphones = {}

local megaphoneSequence = 0

local function nextMegaphoneSequence()
    megaphoneSequence = megaphoneSequence + 1
    return megaphoneSequence
end

function m.SetMegaphone(playerId, enabled)
    if enabled then
        local sequence = nextMegaphoneSequence()

        megaphones[playerId] = sequence

        pcall(function()
            Player(playerId).state['voice:megaphone'] = sequence
        end)

        local entry = { [playerId] = sequence }
        for _, player in pairs(SEED.GetPlayers()) do
            m:EmitClient('megaphone:sync', player.source, entry)
        end

        return sequence
    end

    local previous = megaphones[playerId]

    if not previous then
        return 0
    end

    megaphones[playerId] = nil

    pcall(function()
        Player(playerId).state['voice:megaphone'] = -previous
    end)

    for _, player in pairs(SEED.GetPlayers()) do
        m:EmitClient('megaphone:off', player.source, playerId, previous, false)
    end

    return previous
end

function m.HasMegaphone(playerId)
    return megaphones[playerId] ~= nil
end

function m.GetMegaphoneUsers()
    return table.clone(megaphones)
end

function m.SyncMegaphones(playerId)
    if not next(megaphones) then
        return
    end

    m:EmitClient('megaphone:sync', playerId, table.clone(megaphones))
end

SEED.On('player:positionReady', function(player)
    m.SyncMegaphones(player.source)
end)

AddEventHandler('playerDropped', function()
    local src = source

    muted[src] = nil
    megaphones[src] = nil

    pcall(function()
        Player(src).state['voice:muted'] = nil
        Player(src).state['voice:megaphone'] = nil
    end)

    if m.OnPlayerDropped then
        m.OnPlayerDropped(src)
    end

    if m.OnPhonePlayerDropped then
        m.OnPhonePlayerDropped(src)
    end
end)

m:OnStart(function()
    IO.Debug('voice: server ready')
end)

exports('setMuted', m.SetMuted)
exports('isMuted', m.IsMuted)
exports('setMegaphone', m.SetMegaphone)
exports('syncMegaphones', m.SyncMegaphones)
