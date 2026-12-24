--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('mystery-case')
local CFG = m:CFG()

local environment = Modules.Get('environment')

local npcs = Modules.Get("npcs")

local audio = Modules.Get('audio')

local runningAnimation = false
local centerCoords = CFG.ScanCaseCoords
local camCoords = CFG.ScanCaseCamCoords

local casePrizes = nil
local casePrizesHalfIndex = 0
local chosenPrizeId = 0
local gap = 4.0
local pedsGap = 3.0
local scrollDuration = 10 * 1000

local soundIID = IID.NewFactory(1, 5)

local cam = nil
local entityList = {}
local npcsList = {}
local ptfxList = {}
local spotLightList = {}
local platformsList = {}
local decorationsList = {}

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

local function addDropLight(coords, rgb, distance, brightness, roundness, radius, falloff)
    spotLightList[#spotLightList + 1] = { coords.x, coords.y, coords.z + (distance / 2), 0.0, 0.0, -1.0, rgb[1], rgb[2], rgb[3], distance, brightness, roundness, radius, falloff }
end

local function drawEntitiesLabel()
    m:ThreadNow(function()
        while runningAnimation do
            for i = 1, #entityList do
                local entityData = entityList[i]
                local entity = entityData.entity

                local isVehicle = IsEntityAVehicle(entity)
                local coords = GetEntityCoords(entity)

                local minDim, maxDim = GetModelDimensions(GetEntityModel(entity))
                local entityHeight = maxDim.z - minDim.z

                local textCoords = vec3(coords.x, coords.y, coords.z + entityHeight + (isVehicle and 0.0 or 0.5))

                GAME.DrawText3D(entityData.label, textCoords, 2.0, 0)
            end

            Wait(0)
        end
    end)
end

local function scrollEntities()
    local startTime = GetGameTimer()
    local isChosenPrizeCentered = false
    local startSlowDown = false
    local progressSlowDown = 0.0
    local speed = 0.0
    local maxSpeed = 0.1
    local minSpeed = 0.02
    local currentEntityInCenter = nil

    while runningAnimation and not isChosenPrizeCentered do
        local elapsedTime = GetGameTimer() - startTime
        local progress = math.min(1.0, (elapsedTime / scrollDuration))

        if not startSlowDown then
            speed = maxSpeed * (progress / 1.0)
        else
            speed = math.max(minSpeed, maxSpeed * progressSlowDown)
        end

        for i = 1, #entityList do
            local entityData = entityList[i]
            local newOffset = entityData.xOffset + speed

            if newOffset > (casePrizesHalfIndex * gap) then
                newOffset = newOffset - (#casePrizes * gap)
            elseif newOffset < -(casePrizesHalfIndex * gap) then
                newOffset = newOffset + (#casePrizes * gap)
            end

            entityData.xOffset = newOffset

            local currentCoords = GetEntityCoords(entityData.entity)
            local newCoords = vec3(centerCoords.x + entityData.xOffset, centerCoords.y, currentCoords.z)
            SetEntityCoordsNoOffset(entityData.entity, newCoords.x, newCoords.y, newCoords.z, false, false, false)

            if entityData.id ~= currentEntityInCenter and math.abs(newCoords.x - centerCoords.x) < 0.1 then
                currentEntityInCenter = entityData.id

                local soundId = ('wheel-spin:%u'):format(soundIID:NextId())
                audio.CPlayUrlPos(soundId, ('%s/sounds/wheel-spin.mp3'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.4, nil, false, nil, 8.0)
            end

            if entityData.id == chosenPrizeId and progress >= 1.0 then
                if startSlowDown and math.abs(newCoords.x - centerCoords.x) < 0.1 then
                    isChosenPrizeCentered = true
                    break
                end

                local distanceFromCenter = math.abs(newCoords.x - centerCoords.x)
                progressSlowDown = distanceFromCenter / (casePrizesHalfIndex * gap)

                if progressSlowDown > 0.9 and not startSlowDown then
                    startSlowDown = true
                end
            end
        end

        if isChosenPrizeCentered then
            break
        end

        Wait(0)
    end
end

local function createCam()
    cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(cam, centerCoords.x, centerCoords.y, centerCoords.z)
    SetCamFov(cam, 55.0)
    SetFocusPosAndVel(centerCoords.x, centerCoords.y, centerCoords.z, 0.0, 0.0, 0.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, false, false)
end

local function animateChosenPrize()
    local prize = casePrizes[chosenPrizeId]
    if not prize then
        return
    end

    local targetFov = 35
    local chosenEntity = nil

    for i = 1, #entityList do
        local entityData = entityList[i]

        if entityData.id == chosenPrizeId then
            chosenEntity = entityData.entity
        end
    end

    if not chosenEntity then
        return
    end

    Wait(1000)

    audio.CPlayUrlPos('item-catch', ('%s/sounds/item-catch.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.4, nil, false, nil, 8.0)

    local targetZOffset = 2.0
    local rotationSpeed = 1.0
    local currentZOffset = 0.0

    local currentFov = GetCamFov(cam)

    while runningAnimation and (currentZOffset <= targetZOffset or currentFov >= targetFov) do
        if currentZOffset <= targetZOffset then
            currentZOffset = currentZOffset + 0.05

            local currentCoords = GetEntityCoords(chosenEntity)
            local newCoords = vec3(currentCoords.x, currentCoords.y, currentCoords.z + 0.05)
            SetEntityCoordsNoOffset(chosenEntity, newCoords.x, newCoords.y, newCoords.z, false, false, false)

            PointCamAtCoord(cam, centerCoords.x, centerCoords.y, centerCoords.z + currentZOffset)
        end

        if currentFov >= targetFov then
            currentFov = currentFov - 0.25
            SetCamFov(cam, currentFov)
        end

        Wait(20)
    end

    m:ThreadNow(function()
        while runningAnimation do
            local currentHeading = GetEntityHeading(chosenEntity)
            local newHeading = currentHeading + rotationSpeed
            SetEntityHeading(chosenEntity, newHeading)

            Wait(0)
        end
    end)
end

local function initEnvironment()
    m:ThreadNow(function()
        while runningAnimation do
            SetWeatherTypeOvertimePersist('EXTRASUNNY', 0.0)
            environment.OverrideClockTimeNextFrame()
            NetworkOverrideClockTime(14, 0, 0)

            Wait(0)
        end

        environment.SyncWeather()
        environment.SyncClockTime()
    end)
end

local function initSpotLights()
    m:ThreadNow(function()
        while runningAnimation do
            for i = 1, #spotLightList do
                local light = spotLightList[i]
                DrawSpotLight(light[1], light[2], light[3], light[4], light[5], light[6], light[7], light[8], light[9], light[10], light[11], light[12], light[13], light[14])
            end

            Wait(0)
        end
    end)
end

local function initNpcs()
    local numNpcs = #CFG.AnimationNPCs
    local numNpcsHalf = math.floor(numNpcs / 2)

    for i = 1, numNpcs do
        local animationNpcCfg = CFG.AnimationNPCs[i]

        local xOffset = i <= numNpcsHalf and -((numNpcsHalf - i) * pedsGap) or ((i - numNpcsHalf) * pedsGap)
        local yOffset = 10.0 + (math.random(1, 100) / 10)

        local pedCoords = centerCoords + vec3(xOffset + 1.0, -yOffset, 0.0)
        RequestCollisionAtCoord(pedCoords.x, pedCoords.y, pedCoords.z)
        local foundGround, groundZ = GetGroundZFor_3dCoord(pedCoords.x, pedCoords.y, pedCoords.z, false)

        if foundGround then
            pedCoords = vec3(pedCoords.x, pedCoords.y, groundZ - 0.03)
        end

        local ped = GAME.SpawnPed(animationNpcCfg.model, pedCoords, 0.0)

        SetPedDefaultComponentVariation(ped)
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetEntityInvincible(ped, true)
        FreezeEntityPosition(ped, true)
        SetPedCanBeTargetted(ped, false)

        local freeAnimDict = GAME.RequestAnimDict(animationNpcCfg.animDict)
        TaskPlayAnim(ped, animationNpcCfg.animDict, animationNpcCfg.animName, 8.0, 8.0, -1, rageE.AnimationFlags.LOOPING, 0.0, false, false, false)
        freeAnimDict()

        npcsList[#npcsList + 1] = ped
    end
end

local function startFireworks()
    m:ThreadNow(function()
        local numParticles = 10
        local numParticlesHalf = numParticles / 2

        while runningAnimation do
            for i = 1, numParticles do
                if not runningAnimation then
                    break
                end

                local posIndex = math.random(1, numParticles)

                local xOffset = posIndex <= numParticlesHalf and -((numParticlesHalf - posIndex) * gap) or ((posIndex - numParticlesHalf) * gap)
                local yOffset = 50.0 + (math.random(1, 100) / 10)

                local particleCoords = centerCoords + vec3(xOffset, -yOffset, 0.0)

                local preset = fireworkPresets[math.random(1, #fireworkPresets)]
                local ptfx = GAME.StartParticleFx(preset[1], preset[2], false, particleCoords, nil, nil, 1.0, nil)
                SetParticleFxLoopedFarClipDist(ptfx, 1000.0)
                ptfxList[#ptfxList + 1] = ptfx

                Wait(500)
            end
        end
    end)
end

local function initDecorations()
    local decorations = {
        { model = `ex_prop_crate_clothing_sc`, coords = vector3(4673.603, -4641.461, 3.301), heading = 180.0 },
        { model = `prop_container_01d`, coords = vector3(4686.119, -4654.581, 2.018), heading = 0.0 },
        { model = `prop_container_01b`, coords = vector3(4647.667, -4663.714, 1.202), heading = 45.0 },
    }

    for i = 1, #decorations do
        local decorationCfg = decorations[i]

        local object = GAME.SpawnObject(decorationCfg.model, decorationCfg.coords, false, false, true)
        SetEntityCollision(object, false, false)
        FreezeEntityPosition(object, true)
        SetEntityRotation(object, 0.0, 0.0, decorationCfg.heading)
        RequestCollisionAtCoord(decorationCfg.coords.x, decorationCfg.coords.y, decorationCfg.coords.z)
        PlaceObjectOnGroundProperly(object)

        decorationsList[#decorationsList + 1] = object
    end
end

local function initPlatforms()
    local model = `prop_fncwood_07a`
    local freeModel = GAME.RequestModel(model)
    local minDim, maxDim = GetModelDimensions(model)
    local modelWidth = maxDim.x - minDim.x

    local rows = 3
    local cols = math.floor((#casePrizes * gap) / modelWidth) + 1

    for i = 0, rows - 1 do
        for j = 0, cols - 1 do
            local offsetX = (j - (cols - 1) / 2) * modelWidth
            local offsetY = (i - (rows - 1) / 2) * modelWidth
            local platformCoords = centerCoords + vec3(offsetX, offsetY + 1.0, -0.2)

            local platformObject = CreateObjectNoOffset(model, platformCoords.x, platformCoords.y, platformCoords.z, false, false, false)
            SetEntityAsMissionEntity(platformObject, false, false)
            SetEntityCollision(platformObject, true, true)
            FreezeEntityPosition(platformObject, true)
            SetEntityRotation(platformObject, 90.0, 0.0, 0.0, 1, false)

            platformsList[#platformsList + 1] = platformObject
        end
    end

    freeModel()

    Wait(100)
end

local function initEntities()
    for i = 1, #casePrizes do
        local prize = casePrizes[i]

        local xOffset = i <= casePrizesHalfIndex and -((casePrizesHalfIndex - i) * gap) or ((i - casePrizesHalfIndex) * gap)
        local entityCoords = centerCoords + vec3(xOffset, 0.0, 1.0)

        local entity = m.SpawnEntityModel(prize.type, prize.modelHash, prize.extra, entityCoords)
        if prize.type == 'vehicle' then
            SetVehicleLights(entity, 2)
        end

        SetEntityRotation(entity, 0.0, 0.0, prize.type == 'vehicle' and 0.0 or 180.0)

        entityList[#entityList + 1] = { id = prize.id, entity = entity, label = prize.label, xOffset = xOffset }
    end
end

function m.IsRunningAnimation()
    return runningAnimation
end

function m.StartAnimation(caseType, prizeWin)
    if runningAnimation then
        return
    end

    casePrizes = m.GetCasePrizes(caseType)

    if not casePrizes or #casePrizes == 0 then
        IO.Debug(('%s: No case prize %s'):format(m:GetName(), caseType))
        return
    end

    runningAnimation = true

    Utils.Table.Shuffle(CFG.AnimationNPCs)
    Utils.Table.Shuffle(casePrizes)

    chosenPrizeId = prizeWin?.id or math.random(1, #casePrizes)
    casePrizesHalfIndex = math.ceil(#casePrizes / 2)

    SEED.DoScreenFadeOut(750)
    Wait(750)

    createCam()

    Wait(0)
    GAME.RequestCollisionAtCoords(centerCoords)

    initPlatforms()
    initEnvironment()
    initDecorations()
    initNpcs()
    initEntities()

    SEED.DoScreenFadeIn(750)
    Wait(750)

    drawEntitiesLabel()
    scrollEntities()
    animateChosenPrize()
    startFireworks()
end

function m.StopAnimation()
    if not runningAnimation then
        return
    end

    runningAnimation = false

    SEED.DoScreenFadeOut(750)
    Wait(750)

    for i = 1, #npcsList do
        GAME.DeleteEntity(npcsList[i])
    end
    npcsList = {}

    for i = 1, #entityList do
        local entity = entityList[i].entity
        GAME.DeleteEntity(entity)
    end
    entityList = {}

    for i = 1, #platformsList do
        local entity = platformsList[i]
        GAME.DeleteEntity(entity)
    end
    platformsList = {}

    for i = 1, #decorationsList do
        local entity = decorationsList[i]
        GAME.DeleteEntity(entity)
    end
    decorationsList = {}

    for i = #ptfxList, 1, -1 do
        local ptfx = ptfxList[i]
        StopParticleFxLooped(ptfx, false)
    end
    ptfxList = {}

    audio.Destroy("mysterycase_ost")

    GAME.DestroyCam(cam)
    RenderScriptCams(false, false, 1, false, false)
    ClearFocus()

    cam = nil

    SEED.DoScreenFadeIn(750)
    Wait(750)
end