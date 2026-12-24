--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local audio = Modules.Get('audio')

local SOUND_STATE <const> = 'fishingSound'

local SOUND_MAX_AGE <const> = 3

local MASTER_VOLUME <const> = 0.15

local SOUNDS <const> = {
    cast = { volume = 0.6, distance = 14.0 },
    splash = { volume = 0.55, distance = 18.0 },
    nibble = { volume = 0.35, distance = 10.0 },
    bite = { volume = 0.75, distance = 22.0 },
    hookset = { volume = 0.6, distance = 14.0 },
    snap = { volume = 0.8, distance = 22.0 },
    catch = { volume = 0.75, distance = 22.0 },
    escape = { volume = 0.55, distance = 16.0 },
    reel_in = { volume = 0.4, distance = 10.0 },
    unhook = { volume = 0.5, distance = 10.0 },
}

local emitted = 0

function m.PlaySoundAt(kind, coords)
    local sound <const> = SOUNDS[kind]

    if not sound or not audio then
        return
    end

    m:Thread(function()
        audio.PlaySound(nil, ('%s/sounds/%s.ogg'):format(m:GetCfxNuiPath(), kind), E.SoundTypes.EFFECT, coords, {
            volume = sound.volume * MASTER_VOLUME,
            distance = sound.distance,
            spatial = true,
        })
    end)
end

function m.EmitSound(kind)
    emitted = emitted + 1

    LocalPlayer.state:set(SOUND_STATE, { kind = kind, n = emitted, at = GetCloudTimeAsInt() }, true)
    m.PlaySoundAt(kind, GetEntityCoords(CPlayer().Ped))
end

AddStateBagChangeHandler(SOUND_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

    if serverId == 0 or serverId == CPlayer().ServerID then
        return
    end

    if type(value) ~= 'table' or not SOUNDS[value.kind] or GetCloudTimeAsInt() - (value.at or 0) > SOUND_MAX_AGE then
        return
    end

    local player <const> = GetPlayerFromServerId(serverId)

    if player == -1 then
        return
    end

    m.PlaySoundAt(value.kind, GetEntityCoords(GetPlayerPed(player)))
end)
