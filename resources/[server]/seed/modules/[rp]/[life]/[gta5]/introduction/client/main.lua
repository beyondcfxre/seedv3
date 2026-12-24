--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    return
end

local m = iAm('introduction')
local CFG = m:CFG()

local target = Modules.Get('target')
local ui = Modules.Get('ui')
local guidePath = Modules.Get('guide-paths')

local SPAWN_TOLERANCE <const> = 50.0

m.VOICE_DELAY_MS = 800

function m.VoiceEndMs(scene)
    return m.VOICE_DELAY_MS + math.floor((scene.voiceLength or 0.0) * 1000)
end

local function showGuideHints(guide)
    GAME.HelpText("N'hésitez pas à ~b~louer~s~ un véhicule ~BLIP_810~\n\nVous pourrez ensuite passer au pôle emploi pour trouver un ~b~travail~s~ ~BLIP_407~", 7000, true)

    SetNewWaypoint(guide.jobCenterCoords.x, guide.jobCenterCoords.y)
end

local function startGuide(pob)
    local guide = CFG.Guides[pob]
    if not guide then
        return
    end

    if not guidePath or not guidePath.HasGuidePath(guide.path) then
        showGuideHints(guide)
        return
    end

    guidePath.RenderGuidePath(guide.path, function()
        showGuideHints(guide)
    end, true)
end

local function getSpawn(pob)
    local spawnPoints = SEED.GetCurrentMapInfo().SpawnPoints
    local spawnPoint = spawnPoints and spawnPoints[pob]
    if not spawnPoint then
        return nil
    end

    return vec4(spawnPoint.coords, spawnPoint.heading or 0.0)
end

local function getScene(character)
    local scene = CFG.Scenes[character.pob]
    local spawn = getSpawn(character.pob)
    if not scene or not spawn then
        return nil, nil
    end

    local lastPosition = character.lastPosition
    if lastPosition and #(vec3(lastPosition.x, lastPosition.y, lastPosition.z) - spawn.xyz) > SPAWN_TOLERANCE then
        return nil, nil
    end

    return scene, spawn
end

local function playVoice(scene)
    if not scene.voice or not (CHECK_SERVER_ID("unity_legacy") or CHECK_SERVER_ID("unity")) then
        return
    end

    m:Thread(function()
        Wait(m.VOICE_DELAY_MS)
        SEED.PlaySoundFile(scene.voice, E.SoundTypes.EFFECT, 0.8)
    end)
end

local function playTour(playerPed)
    local tour = m.NewCinematic()

    FreezeEntityPosition(playerPed, true)
    SetEntityVisible(playerPed, false, false)

    local ok, err = pcall(m.PlayTour, tour)
    if not ok then
        IO.Warn(('introduction: the tour failed: %s'):format(err))
    end

    tour:FadeOut(ok and 0 or 300)
    tour:Cleanup()

    SetEntityVisible(playerPed, true, false)
end

local function playScene(cinematic, scene, spawn)
    local playerPed = CPlayer().Ped

    FreezeEntityPosition(playerPed, false)

    cinematic.onStart = function()
        playVoice(scene)
    end

    local ok, err = pcall(function()
        if scene.kind == 'plane' then
            m.PlayPlaneScene(cinematic, scene , spawn)
        elseif scene.kind == 'train' then
            m.PlayTrainScene(cinematic, scene , spawn)
        end
    end)

    if not ok then
        IO.Warn(('introduction: the %s scene failed: %s'):format(scene.kind, err))
    end

    cinematic:FadeOut(ok and 0 or 300)

    playerPed = CPlayer().Ped
    DetachEntity(playerPed, true, false)
    ClearPedTasksImmediately(playerPed)
    SetEntityVisible(playerPed, true, false)
    GAME.Teleport(playerPed, spawn.xyz, { heading = spawn.w })
end

local function playIntroduction(scene, spawn, withTour)
    local cinematic = m.NewCinematic()

    target.Pause('introduction')
    ui.SetHudHiddenBy('introduction', true)

    cinematic:FadeOut(300)
    GAME.LoadingPromptHide()
    DisplayRadar(false)

    if withTour then
        playTour(CPlayer().Ped)
    end

    if scene and spawn then
        playScene(cinematic, scene, spawn)
    end

    cinematic:Cleanup()

    ui.SetHudHiddenBy('introduction', false)
    target.Resume('introduction')
end

local tourPending = false

m:OnNet('playTour', function()
    tourPending = true
end)

local function onCharacterCreate(hookSpawn, character)
    local scene, spawn = getScene(character)
    local withTour = tourPending
    if not scene and not withTour then
        return
    end

    local p = promise.new()

    hookSpawn(p)

    if scene then
        local bucket = promise.new()

        m:EmitServerCb("requestBucketIntro", function(errCode)
            bucket:resolve(not errCode)
        end)

        if not Citizen.Await(bucket) then
            p:resolve()
            return
        end
    end

    tourPending = false

    playIntroduction(scene, spawn, withTour)

    p:resolve()

    if not scene then
        return
    end

    while not SEED.Global.SwitchFinished do
        Wait(100)
    end

    startGuide(character.pob)
end

SEED.On("spawningCreatedCharacter", onCharacterCreate)

SEED.On("spawningSelectedCharacter", function(hookSpawn)
    if not tourPending then
        return
    end

    local p = promise.new()

    hookSpawn(p)

    tourPending = false

    playIntroduction(nil, nil, true)

    p:resolve()
end)
