--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = m:CFG()

local audio = Modules.Get('audio')

local rageMenu = Modules.Get('rage-menu')

local FIREWORK_PARTICLE_LIFETIME <const> = 4000
local isFireworkActive = false

local PLAY_MUSIC_CONTROL = 58
local isMusicPlaying = false

local FIREWORK_BUDGET <const> = {
    SMALL = 1,
    MEDIUM = 2,
    LARGE = 3
}

local FIREWORK_MAX_COUNT_BY_BUDGET <const> = {
    [FIREWORK_BUDGET.SMALL] = 8,
    [FIREWORK_BUDGET.MEDIUM] = 16,
    [FIREWORK_BUDGET.LARGE] = 24
}

local FIREWORK_CLIP_DIST_BY_BUDGET <const> = {
    [FIREWORK_BUDGET.SMALL] = 1000.0,
    [FIREWORK_BUDGET.MEDIUM] = 2000.0,
    [FIREWORK_BUDGET.LARGE] = 4000.0
}

local fireworkSpawners = {}
for i = 1, #CFG.FireworkCoords do
    fireworkSpawners[i] = { coords = CFG.FireworkCoords[i], nextSpawn = 0 }
end

local lastFireworkSpawnersRefresh = 0

local fireworkPresets = {
    { 'scr_indep_fireworks', 'scr_indep_firework_starburst' },
    { 'scr_indep_fireworks', 'scr_indep_firework_trailburst' },

    { 'proj_indep_firework', 'scr_indep_firework_grd_burst' },
    { 'proj_indep_firework', 'scr_indep_firework_air_burst' },

    { 'proj_indep_firework_v2', 'scr_firework_indep_burst_rwb' },
    { 'proj_indep_firework_v2', 'scr_firework_indep_spiral_burst_rwb' },
    { 'proj_indep_firework_v2', 'scr_firework_indep_repeat_burst_rwb' },

    { 'proj_xmas_firework', 'scr_firework_xmas_ring_burst_rgw' },
}

local minMs, maxMs = 1100, 1600

local function getFireworkBudget()
    local frameTime = GetFrameTime()

    if frameTime >= (1 / 30) then
        return FIREWORK_BUDGET.SMALL
    elseif frameTime >= (1 / 60) then
        return FIREWORK_BUDGET.MEDIUM
    end

    return FIREWORK_BUDGET.LARGE
end

local function getRandomCoords(coords)
    local randomX = coords.x + math.random(-100, 100)
    local randomY = coords.y + math.random(-100, 100)
    local randomZ = coords.z + math.random(-40, 80)

    return vec3(randomX, randomY, randomZ)
end

local function refreshFireworkSpawners(fromCoords)
    local timeNow = GetGameTimer()
    if timeNow > lastFireworkSpawnersRefresh + 2000 then
        lastFireworkSpawnersRefresh = timeNow
        table.sort(fireworkSpawners, function(a, b)
            return #(fromCoords - a.coords) < #(fromCoords - b.coords)
        end)
    end
end

local function getRandomPreset()
    return fireworkPresets[math.random(1, #fireworkPresets)]
end

local function startFirework()
    local activeFireworks = {}
    isFireworkActive = true

    local fireworkDuration = GetGameTimer() + CFG.FireworkDuration
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add("Mettre en pause la musique", PLAY_MUSIC_CONTROL)
    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    local MUSIC_URL = CHECK_SERVER_ID("unity_legacy") and "https://cdn.slanting.io/global/unityrp/sounds/fireworks_legacy.mp3" or "https://www.youtube.com/watch?v=1CNFx8aqCAI"
    audio.CPlayUrlPos("firework_ost", MUSIC_URL, E.SoundTypes.EFFECT, 0.8, nil, false)

    m:ThreadNow(function()
        while true do
            local timeNow = GetGameTimer()
            if timeNow >= fireworkDuration then
                break
            end

            instructionalButtonsMgr:Draw()

            if IsControlJustPressed(0, PLAY_MUSIC_CONTROL) then
               if not isMusicPlaying then
                   isMusicPlaying = true
                   audio.SetVolume("firework_ost", 0.0)
                   instructionalButtonsMgr.items[1].name = "Activer la musique"
               else
                   isMusicPlaying = false
                   audio.SetVolume("firework_ost", 0.8)
                   instructionalButtonsMgr.items[1].name = "Désactiver la musique"
               end

                instructionalButtonsMgr:Refresh()
            end

            local fireworkBudget = getFireworkBudget()
            local maxFireworks = FIREWORK_MAX_COUNT_BY_BUDGET[fireworkBudget]
            local fireworkClipDist = FIREWORK_CLIP_DIST_BY_BUDGET[fireworkBudget]

            refreshFireworkSpawners(CPlayer().Coords)

            local maxFireworksSpawn = math.ceil(maxFireworks / 3)

            for i = 1, maxFireworksSpawn do
                if #activeFireworks < maxFireworks then
                    local fireworkSpawner = fireworkSpawners[i]

                    if timeNow >= fireworkSpawner.nextSpawn then
                        local spawnCoords = getRandomCoords(fireworkSpawner.coords)
                        local preset = getRandomPreset()
                        local scale = 3.5 + math.random(0, 1)

                        local ptfx = GAME.StartParticleFx(preset[1], preset[2], true, spawnCoords, nil, nil, scale, nil)
                        activeFireworks[#activeFireworks + 1] = { ptfx = ptfx, spawnedAt = timeNow, deleteAt = timeNow + FIREWORK_PARTICLE_LIFETIME }
                        SetParticleFxLoopedFarClipDist(ptfx, fireworkClipDist)

                        fireworkSpawner.nextSpawn = timeNow + math.random(minMs, maxMs)
                    end
                end
            end

            for i = #activeFireworks, 1, -1 do
                local activeFirework = activeFireworks[i]

                if timeNow >= activeFirework.deleteAt then
                    table.remove(activeFireworks, i)
                    StopParticleFxLooped(activeFirework.ptfx, false)
                end
            end

            Wait(0)
        end

        audio.Destroy("firework_ost")
        for i = 1, 3 do
            local soundName = ("firework%d"):format(i)
            audio.Destroy(soundName)
        end

        isFireworkActive = false
        instructionalButtonsMgr:Destroy()

        for i = #activeFireworks, 1, -1 do
            local activeFirework = activeFireworks[i]
            StopParticleFxLooped(activeFirework.ptfx, false)
        end

        table.wipe(activeFireworks)
    end)

    m:Thread(function()
        while isFireworkActive do
            local fireworkName = ("firework%d"):format(math.random(1, 3))
            audio.CPlayUrlPos(fireworkName, ('%s/ui/sounds/%s.mp3'):format(m:GetCfxNuiPath(), fireworkName), E.SoundTypes.EFFECT, 1, nil, false, nil, 1.0)
            Wait(2000)
        end
    end)
end

m:OnNet('startFirework', startFirework)