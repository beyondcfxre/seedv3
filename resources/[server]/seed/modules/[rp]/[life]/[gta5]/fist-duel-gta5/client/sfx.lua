--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fist-duel-gta5")
local CFG = m:CFG()

local audio = Modules.Get('audio')

local CUES <const> = {
    hit_face = { files = { 'hit_face_1', 'hit_face_2', 'hit_face_3', 'hit_face_4' }, volume = 0.35, pitch = 0.08 },
    hit_body = { files = { 'hit_body_1', 'hit_body_2', 'hit_body_3' }, volume = 0.35, pitch = 0.08 },
    hit_heavy = { files = { 'hit_heavy_1', 'hit_heavy_2', 'hit_heavy_3' }, volume = 0.45, pitch = 0.06 },
    hit_leg = { files = { 'hit_leg_1', 'hit_leg_2' }, volume = 0.35, pitch = 0.08 },
    block = { files = { 'block_1', 'block_2', 'block_3' }, volume = 0.25, pitch = 0.08 },
    guard_break = { files = { 'guard_break' }, volume = 0.45, pitch = 0.05 },
    parry = { files = { 'parry' }, volume = 0.35, pitch = 0.06 },
    whoosh_light = { files = { 'whoosh_light_1', 'whoosh_light_2', 'whoosh_light_3' }, volume = 0.25, pitch = 0.1, peakMs = 90 },
    whoosh_heavy = { files = { 'whoosh_heavy_1', 'whoosh_heavy_2' }, volume = 0.3, pitch = 0.08, peakMs = 160 },
    whoosh_kick = { files = { 'whoosh_kick_1', 'whoosh_kick_2' }, volume = 0.3, pitch = 0.08, peakMs = 165 },
    dodge = { files = { 'dodge_1', 'dodge_2' }, volume = 0.25, pitch = 0.08 },
    body_fall = { files = { 'body_fall_1', 'body_fall_2' }, volume = 0.4, pitch = 0.05 },
    ko_ring = { files = { 'ko_ring' }, volume = 0.12, pitch = 0.0 },
}

local moveCues = {}

for id, move in pairs(m.Moves) do
    local heavy = move.opener or move.tier == 3
    local whoosh, impact

    if move.kind == 'low' then
        whoosh, impact = 'whoosh_kick', 'hit_leg'
    elseif move.kind == 'kick' or move.kind == 'knee' then
        whoosh = 'whoosh_kick'
        impact = move.clip:find('teep') and 'hit_body' or 'hit_heavy'
    else
        whoosh = heavy and 'whoosh_heavy' or 'whoosh_light'

        if move.kind == 'elbow' or heavy then
            impact = 'hit_heavy'
        else
            impact = move.clip:find('body') and 'hit_body' or 'hit_face'
        end
    end

    moveCues[id] = { whoosh = whoosh, impact = impact }
end

local soundSerial = 0

local function playCue(cue, ped)
    local def = CUES[cue]
    local coords = nil

    if ped and ped ~= CPlayer().Ped then
        if not DoesEntityExist(ped) then
            return
        end

        coords = GetEntityCoords(ped)
    end

    soundSerial += 1

    local file = def.files[math.random(#def.files)]
    local rate = 1.0 + (math.random() * 2.0 - 1.0) * def.pitch

    audio.PlaySound(('fist_duel_%d'):format(soundSerial), ('%s/sounds/%s.ogg'):format(m:GetCfxNuiPath(), file),
        E.SoundTypes.EFFECT, coords, {
            volume = def.volume * CFG.SfxVolume,
            rate = rate,
            distance = CFG.SfxDistance,
            spatial = coords ~= nil,
        })
end

m.PlaySfx = playCue

function m.ReleaseSfx()
    audio.ReleaseDecoded(('%s/sounds/'):format(m:GetCfxNuiPath()))
end

function m.PreloadSfx()
    local prefix = m:GetCfxNuiPath()
    for _, def in pairs(CUES) do
        for i = 1, #def.files do
            audio.PreloadDecoded(('%s/sounds/%s.ogg'):format(prefix, def.files[i]))
        end
    end
end

function m.PlayStrikeWhoosh(ped, move, isLocal)
    local cue = moveCues[move.id].whoosh
    local delayMs = math.max(0, m.GetStrikeDurationMs(move) * move.impact - CUES[cue].peakMs)

    SEED.SetTimeout(delayMs, function()
        if isLocal and not m.IsPlayingStrike(ped, move) then
            return
        end

        playCue(cue, ped)
    end)
end

function m.PlayStrikeSfx(move, hitType, victimPed)
    if hitType == 'normal' then
        playCue(moveCues[move.id].impact, victimPed)
    elseif hitType == 'blocked' then
        playCue('block', victimPed)
    elseif hitType == 'guardBreak' then
        playCue('guard_break', victimPed)
    end
end

function m.PlaySceneSfx(kind, index, attackerPed, victimPed)
    local scene = m.Scenes[kind]
    local durationMs = m.GetSceneClipMs(kind, index)
    local hits = scene.hits[index]

    if kind == 'counter' then
        playCue('parry', attackerPed)
    end

    local endsAt = scene.ends and scene.ends[index] or 1.0

    for i = 1, #hits do
        local cue = i == #hits and 'hit_heavy' or 'hit_face'

        if hits[i] < endsAt then
            SEED.SetTimeout(hits[i] * durationMs, function()
                playCue(cue, victimPed)
            end)
        end
    end

    local fall = scene.falls and scene.falls[index]
    if fall then
        SEED.SetTimeout(fall * durationMs, function()
            playCue('body_fall', victimPed)
        end)
    end
end

local function getPlayerPedFromServerId(serverId)
    if serverId == CPlayer().ServerID then
        return CPlayer().Ped
    end

    local playerId = GetPlayerFromServerId(serverId)
    if playerId == -1 then
        return nil
    end

    local ped = GetPlayerPed(playerId)
    return DoesEntityExist(ped) and ped or nil
end

m:OnNet("sfx", function(kind, ...)
    if kind == 'throw' then
        local moveId, attackerServerId = ...
        local move = m.Moves[moveId]
        local ped = move and getPlayerPedFromServerId(attackerServerId)

        if ped then
            m.PlayStrikeWhoosh(ped, move, false)
        end
    elseif kind == 'strike' then
        local moveId, hitType, victimServerId = ...
        local move = m.Moves[moveId]
        local ped = move and getPlayerPedFromServerId(victimServerId)

        if ped then
            m.PlayStrikeSfx(move, hitType, ped)
        end
    elseif kind == 'slip' then
        local ped = getPlayerPedFromServerId(...)

        if ped then
            playCue('dodge', ped)
        end
    elseif kind == 'parry' then
        local ped = getPlayerPedFromServerId(...)

        if ped then
            playCue('parry', ped)
        end
    elseif kind == 'scene' then
        local sceneKind, index, attackerServerId, victimServerId = ...
        local attackerPed = getPlayerPedFromServerId(attackerServerId)
        local victimPed = getPlayerPedFromServerId(victimServerId)

        if attackerPed and victimPed and m.Scenes[sceneKind] then
            m.PlaySceneSfx(sceneKind, index, attackerPed, victimPed)
        end
    end
end)
