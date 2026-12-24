--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')
local CFG = m:CFG()

local rageMenu = Modules.Get('rage-menu')

local pauseMenu = Modules.Get('pausemenu')

local inventory = Modules.Get('inventory')

local CANCEL_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE
local BAG_COMPONENT <const> = rageE.PedComponent.Bag

local MINIGAME_PHASE <const> = 0.345
local HOLD_PHASE <const> = 0.35
local HOLD_LIMIT_PHASE <const> = 0.36
local LAST_CANCEL_PHASE <const> = 0.55
local GRINDER_HIDDEN_PHASE <const> = 0.55
local END_PHASE <const> = 0.99

local MAX_WALK_HEIGHT_DELTA <const> = 1.5

local ENTITIES_TIMEOUT_MS <const> = 10000
local WALK_TIMEOUT_MS <const> = 10000
local ARM_TIMEOUT_MS <const> = 5000
local LOCAL_SCENE_TIMEOUT_MS <const> = 1000
local STATE_BAG_ENTITY_TIMEOUT_MS <const> = 2000

local function headingDelta(a, b)
    local delta = math.abs(a - b) % 360.0
    return delta > 180.0 and 360.0 - delta or delta
end

local function goToCoords(coords, heading, maxDistance, maxHeightDelta, shouldAbort)
    local ped = CPlayer().Ped
    TaskGoStraightToCoord(ped, coords.x, coords.y, coords.z, 1.0, 20000, heading, 0.1)
    local timeout = GetGameTimer() + WALK_TIMEOUT_MS

    while GetGameTimer() < timeout do
        if shouldAbort and shouldAbort() then
            ClearPedTasks(ped)
            return false
        end
        local pos = GetEntityCoords(ped)
        local distance = #(vector2(pos.x, pos.y) - vector2(coords.x, coords.y))

        if distance < maxDistance and math.abs(pos.z - coords.z) < maxHeightDelta and headingDelta(GetEntityHeading(ped), heading) < 10 then
            return true
        end

        Wait(0)
    end

    return false
end

local function waitForEntities(netIds, shouldAbort)
    local timeout = GetGameTimer() + ENTITIES_TIMEOUT_MS

    while GetGameTimer() < timeout do
        if shouldAbort() then
            return false
        end

        local allExist = true
        for _, netId in pairs(netIds) do
            if not NetworkDoesEntityExistWithNetworkId(netId) then
                allExist = false
                break
            end
        end

        if allExist then
            return true
        end

        Wait(0)
    end

    return false
end

local function waitForLocalScene(netScene)
    local timeout = GetGameTimer() + LOCAL_SCENE_TIMEOUT_MS
    local localScene = NetworkGetLocalSceneFromNetworkId(netScene)

    while localScene == -1 and GetGameTimer() < timeout do
        Wait(0)
        localScene = NetworkGetLocalSceneFromNetworkId(netScene)
    end

    return localScene
end

local function armCuttingScene(containerId)
    local armed = promise.new()

    m:EmitServerCb('armCuttingScene', function(success)
        armed:resolve(success == true)
    end, containerId)

    SEED.SetTimeout(ARM_TIMEOUT_MS, function()
        armed:resolve(false)
    end)

    return Citizen.Await(armed)
end

local function hideWornBag()
    local worn = CPlayer.GetPedComponentVariation(BAG_COMPONENT)
    if not worn or (worn.drawable or 0) <= 0 then
        return nil
    end

    local saved = { drawable = worn.drawable, texture = worn.texture or 0, palette = worn.palette }
    if not CPlayer.SetPedComponentVariation(BAG_COMPONENT, 0, 0, 0) then
        return nil
    end

    return saved
end

local function restoreWornBag(saved)
    local worn = CPlayer.GetPedComponentVariation(BAG_COMPONENT)
    if not worn or (worn.drawable or 0) ~= 0 then return end

    CPlayer.SetPedComponentVariation(BAG_COMPONENT, saved.drawable, saved.texture, saved.palette)
end

m:OnNet("beginCutting", function(containerId, netIds)
    local containerData = m.containersZones[containerId]
    if not containerData then return end

    local cancelRequested = false
    local cancelAllowed = true
    m:Thread(function()
        local instructionalBtn = rageMenu.InstructionalButton.New()
        instructionalBtn:Add(i18nU("cancel"), CANCEL_CONTROL)
        instructionalBtn:Refresh()
        instructionalBtn:Visible(true)
        while cancelAllowed do
            pauseMenu.CaptureEscape()

            if IsDisabledControlJustReleased(0, CANCEL_CONTROL) then
                cancelRequested = true
                cancelAllowed = false
            end
            instructionalBtn:Draw()
            Wait(0)
        end
        instructionalBtn:Destroy()
    end)

    local inventoryWasOpenable = inventory.isOpenable ~= false
    inventory.SetInventoryOpenable(false)
    inventory.ClearHand()

    local hiddenBag = nil
    local released = false
    local function release()
        if released then return end
        released = true

        cancelAllowed = false
        stopGrinderMinigame()
        if hiddenBag then
            restoreWornBag(hiddenBag)
        end
        inventory.SetInventoryOpenable(inventoryWasOpenable)
    end

    local function abort()
        release()
        m:EmitServer('minigameFailed', containerId)
    end

    local function isCancelRequested()
        return cancelRequested
    end

    if not waitForEntities(netIds, isCancelRequested) then
        if not cancelRequested then
            print('[containers-heists-gta5] Timed out waiting for cutting entities to exist for container', containerId)
        end
        abort()
        return
    end

    local rotation = GetEntityRotation(containerData.entities.containerEntity, 2)
    local animDict = CFG.AnimDict.male
    local freeAnim = GAME.RequestAnimDict(animDict)

    local heading = GetEntityHeading(containerData.entities.containerEntity)
    local startPos = GetAnimInitialOffsetPosition(animDict, CFG.Animations.ped, containerData.pos.x, containerData.pos.y, containerData.pos.z, rotation.x, rotation.y, rotation.z, 0, 0)
    goToCoords(startPos, heading, 0.5, MAX_WALK_HEIGHT_DELTA, isCancelRequested)

    local armed = not cancelRequested and armCuttingScene(containerId)
    if not armed or cancelRequested then
        freeAnim()
        abort()
        return
    end

    local netEnts = {
        containerEntity = NetworkGetEntityFromNetworkId(netIds.container),
        lockEntity = NetworkGetEntityFromNetworkId(netIds.lock),
        bagEntity = CFG.UseBagInAnim and NetworkGetEntityFromNetworkId(netIds.bag) or nil,
        grinderEntity = NetworkGetEntityFromNetworkId(netIds.grinder),
    }

    if CFG.UseBagInAnim then
        SetEntityCollision(netEnts.bagEntity, false, false)
        hiddenBag = hideWornBag()
    end
    SetEntityCollision(netEnts.grinderEntity, false, false)

    local ped = CPlayer().Ped
    local scene = NetworkCreateSynchronisedScene(containerData.pos.x, containerData.pos.y, containerData.pos.z, rotation.x, rotation.y, rotation.z, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(ped, scene, animDict, CFG.Animations.ped, 4.0, -4.0, 1033, 0, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(netEnts.containerEntity, scene, animDict, CFG.Animations.container, 2.0, -4.0, 134149)
    NetworkAddEntityToSynchronisedScene(netEnts.lockEntity, scene, animDict, CFG.Animations.lock, 2.0, -4.0, 134149)
    if CFG.UseBagInAnim then
        NetworkAddEntityToSynchronisedScene(netEnts.bagEntity, scene, animDict, CFG.Animations.bag, 2.0, -4.0, 134149)
    end
    NetworkAddEntityToSynchronisedScene(netEnts.grinderEntity, scene, animDict, CFG.Animations.grinder, 2.0, -4.0, 134149)
    NetworkStartSynchronisedScene(scene)
    m:EmitServer('sceneStarted', containerId, scene)

    local sparks = false
    local function setSparks(active)
        if sparks == active then return end
        sparks = active
        m:EmitServer('grinderSparks', containerId, active)
    end

    m:Thread(function()
        local localScene = waitForLocalScene(scene)
        local finishingSignalled = false
        local cuttingStateEntered = false
        local outcomeReported = false

        while localScene ~= -1 and DoesEntityExist(netEnts.grinderEntity) do
            if containerData.state == 'cutting' or containerData.state == 'finishing' then
                cuttingStateEntered = true
            end

            local minigameHasProgressed = containerData.minigameState ~= 'idle' or finishingSignalled
            if cuttingStateEntered and minigameHasProgressed and containerData.state ~= 'cutting' and containerData.state ~= 'finishing' then
                break
            end

            if not IsSynchronizedSceneRunning(localScene) then break end

            if HasAnimEventFired(ped, CFG.AnimEvents.ptfxStart) then
                setSparks(true)
            elseif HasAnimEventFired(ped, CFG.AnimEvents.ptfxStop) then
                setSparks(false)
            end

            local currentPhase = GetSynchronizedScenePhase(localScene)

            if cancelRequested and currentPhase <= LAST_CANCEL_PHASE then
                containerData.minigameState = 'fail'
            end

            if containerData.minigameState == 'fail' then
                m:EmitServer('minigameFailed', containerId, containerData.minigameOvheat == true)
                outcomeReported = true
                break
            end

            if currentPhase >= MINIGAME_PHASE then
                if containerData.minigameState == 'idle' then
                    containerData.minigameState = 'running'
                    cancelAllowed = false

                    m:Thread(function()
                        runGrinderMinigame(
                            function() containerData.minigameState = 'success' end,
                            function(reason)
                                containerData.minigameState = 'fail'; containerData.minigameOvheat = reason == 'overheat'
                            end
                        )
                    end)
                elseif containerData.minigameState == 'success' and not finishingSignalled then
                    finishingSignalled = true
                    m:EmitServer('cuttingAnimStarted', containerId)
                end
            end

            if currentPhase > END_PHASE then
                if finishingSignalled then
                    m:EmitServer('cuttingFinished', containerId)
                    outcomeReported = true
                end
                break
            end

            Wait(0)
        end

        setSparks(false)

        if not outcomeReported and not finishingSignalled then
            m:EmitServer('minigameFailed', containerId)
        end

        NetworkStopSynchronisedScene(scene)
        release()
    end)
    freeAnim()
end)

local function getEntityFromStateBag(bagName)
    local entity = GetEntityFromStateBagName(bagName)
    local timeout = GetGameTimer() + STATE_BAG_ENTITY_TIMEOUT_MS

    while entity == 0 and GetGameTimer() < timeout do
        Wait(0)
        entity = GetEntityFromStateBagName(bagName)
    end

    return entity
end

local sceneStates = {}
local followedScenes = {}

AddStateBagChangeHandler("container_cuttingScene", "", function(bagName, _key, value, _reserved, replicated)
    if replicated then return end

    sceneStates[bagName] = type(value) == 'table' and value or nil
    if not sceneStates[bagName] or followedScenes[bagName] then return end
    followedScenes[bagName] = true

    local grinder = getEntityFromStateBag(bagName)
    local grinderHidden = false
    if grinder ~= 0 then
        SetEntityCollision(grinder, false, false)
    end

    while grinder ~= 0 and DoesEntityExist(grinder) do
        local sceneState = sceneStates[bagName]
        if not sceneState then break end

        local localScene = NetworkGetLocalSceneFromNetworkId(sceneState.scene)
        if localScene ~= -1 and IsSynchronizedSceneRunning(localScene) then
            local phase = GetSynchronizedScenePhase(localScene)
            if sceneState.hold then
                grinderHidden = false
                if phase > HOLD_LIMIT_PHASE then
                    SetSynchronizedScenePhase(localScene, HOLD_PHASE)
                end
            elseif phase > GRINDER_HIDDEN_PHASE then
                grinderHidden = true
            end
        end

        if grinderHidden then
            SetEntityLocallyInvisible(grinder)
        end

        Wait(0)
    end

    sceneStates[bagName] = nil
    followedScenes[bagName] = nil
end)

local sparkingGrinders = {}

AddStateBagChangeHandler("container_playPtfxAndSounds", "", function(bagName, _key, active, _reserved, replicated)
    if replicated then return end

    if sparkingGrinders[bagName] ~= nil then
        sparkingGrinders[bagName] = active == true
        return
    end
    if not active then return end
    sparkingGrinders[bagName] = true

    local entity = getEntityFromStateBag(bagName)
    if entity == 0 then
        sparkingGrinders[bagName] = nil
        return
    end

    local freePtfx = GAME.RequestNamedPtfxAsset(CFG.Ptfx.dict)
    local freeAudio1 = SEED.RequestAudioBank("DLC_MPHEIST\\HEIST_FLEECA_DRILL")
    local freeAudio2 = SEED.RequestAudioBank("DLC_MPHEIST\\HEIST_FLEECA_DRILL_2")

    if DoesEntityExist(entity) and sparkingGrinders[bagName] then
        UseParticleFxAsset(CFG.Ptfx.dict)
        local ptfx = StartParticleFxLoopedOnEntity(CFG.Ptfx.effect, entity, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
        local soundId = GetSoundId()
        PlaySoundFromEntity(soundId, "Drill", entity, "DLC_HEIST_FLEECA_SOUNDSET", false, 0)

        while DoesEntityExist(entity) and sparkingGrinders[bagName] do
            Wait(0)
        end

        StopSound(soundId)
        ReleaseSoundId(soundId)
        StopParticleFxLooped(ptfx, false)
    end

    freePtfx()
    freeAudio1()
    freeAudio2()
    sparkingGrinders[bagName] = nil
end)
