--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local PTFX_FLAME_ASSET <const> = 'scr_trevor3'
local PTFX_FLAME_EFFECT <const> = 'scr_trev3_trailer_plume'
local FIRE_SOUND <const> = 'LAMAR1_WAREHOUSE_FIRE'
local SPAWN_INTERVAL <const> = 1500
local FLAME_SCALE <const> = 0.48

local activeFireEffects = {}

local function loadAssets()
    GAME.RequestNamedPtfxAsset(PTFX_FLAME_ASSET)
end

local function applyFireRatios(point, health)
    local t = math.max(0.0, health / 100.0)

    if point.flame then
        local flameRatio = t ^ 1.3
        SetParticleFxLoopedScale(point.flame, math.max(0.05, flameRatio * FLAME_SCALE))
        SetParticleFxLoopedAlpha(point.flame, math.max(0.05, flameRatio))
    end

    if point.smoke then
        m.UpdateFireSmoke(point.smoke, health)
    end
end

local function spawnPoint(state, pointIndex, coords)
    local fireHandle = StartScriptFire(coords.x, coords.y, coords.z, 0, false)
    if not fireHandle then
        return
    end

    local soundId = GetSoundId()
    PlaySoundFromCoord(soundId, FIRE_SOUND, coords.x, coords.y, coords.z, '', false, 0, false)

    SetPtfxAssetNextCall(PTFX_FLAME_ASSET)
    local flame = StartParticleFxLoopedAtCoord(PTFX_FLAME_EFFECT, coords.x, coords.y, coords.z + 0.1, 0.0, 0.0, 0.0, FLAME_SCALE, false, false, false, false)

    local health = state.currentHealths[pointIndex] or 100
    local smoke = m.SpawnFireSmoke(coords, health)

    local point = {
        scriptFire = fireHandle,
        flame = flame,
        smoke = smoke,
        sound = soundId
    }
    state.points[pointIndex] = point
    applyFireRatios(point, health)
end

local function releasePoint(state, pointIndex)
    state.extinguished[pointIndex] = true

    local point = state.points[pointIndex]
    if not point then
        return
    end

    if point.sound then 
        StopSound(point.sound)
        ReleaseSoundId(point.sound)
    end

    if point.flame then
        StopParticleFxLooped(point.flame, false)

        if point.scriptFire then
            RemoveScriptFire(point.scriptFire)
        end

        RemoveParticleFx(point.flame, true)
    elseif point.scriptFire then
        RemoveScriptFire(point.scriptFire)
    end

    if point.smoke then
        m.RemoveFireSmoke(point.smoke)
    end

    state.points[pointIndex] = nil
end

function m.StartFireEffects(eventId, fires)
    local state = {
        points = {},
        flameCoords = {},
        currentHealths = {},
        extinguished = {},
        running = false
    }

    activeFireEffects[eventId] = state

    for i = 1, #fires do
        local fire = fires[i]
        state.flameCoords[fire.id] = fire.coords
        state.currentHealths[fire.id] = fire.health

        if fire.health <= 0 then
            state.extinguished[fire.id] = true
        end
    end

    m:Thread(function()
        loadAssets()
        state.running = true

        while state.running do
            for i, coords in pairs(state.flameCoords) do
                if not state.points[i] and not state.extinguished[i] then
                    spawnPoint(state, i, coords)
                end
            end

            Wait(SPAWN_INTERVAL)
        end
    end)
end

function m.UpdateFireEffectHealth(eventId, pointIndex, newHealth, authoritative)
    local state = activeFireEffects[eventId]
    if not state then
        return
    end

    state.currentHealths[pointIndex] = newHealth

    if newHealth <= 0 then
        if authoritative then
            releasePoint(state, pointIndex)
        else
            applyFireRatios(state.points[pointIndex] or {}, 0.5)
        end
        return
    end

    local point = state.points[pointIndex]
    if not point then
        return
    end

    applyFireRatios(point, newHealth)
end

function m.StopFireEffects(eventId)
    local state = activeFireEffects[eventId]
    if not state then
        return
    end

    state.running = false

    for i in pairs(state.points) do
        releasePoint(state, i)
    end

    activeFireEffects[eventId] = nil

    if not next(activeFireEffects) then
        RemoveNamedPtfxAsset(PTFX_FLAME_ASSET)
    end
end
