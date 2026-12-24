--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')
local entityStreamer = Modules.Get('entity-streamer')

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local CHOP_LABEL <const> = i18n('cut')
local isChopping, isCarryingWoodLog = false, false
local treesStatuses = {}

local function startChopAnim(entity)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local dict <const> = 'melee@hatchet@streamed_core'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    local playerPed = CPlayer().Ped
    local blockAddonControls = true

    m:ThreadNow(function()
        while blockAddonControls do
            GAME.DisableAllAddonControlActions()
            Wait(0)
        end
    end)

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        local coords = GetOffsetFromEntityInWorldCoords(entity, 0.0, 0.5, 0.0)
        TaskGoToCoordAnyMeans(sequenceId, coords.x, coords.y, coords.z, 1.0, 0, 0, 786603)
        TaskTurnPedToFaceEntity(sequenceId, entity, 0)
        TaskPlayAnim(sequenceId, dict, 'plyr_rear_takedown_b', 3.0, 3.0, -1, rageE.AF.UPPERBODY | rageE.AF.LOOPING)
    end, 2)

    freeAnimDict()

    SEED.Classes.ProgressBar(i18n('chopping_wood'), CFG.TreeChoppingDuration):on('done', function()
        blockAddonControls = false
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

        ClearPedTasks(CPlayer().Ped)
        m:EmitServer('lumberjack:finishedChopping')
        isChopping = false
    end)
end

local function startChop(treeIndex, entity)
    if isChopping or isCarryingWoodLog then return end

    local treeStatus = treesStatuses[treeIndex]
    if treeStatus == m.LumberjackTreesStates.OCCUPIED then
        GAME.Notification(i18n('tree_occupied'))
        return
    end

    isChopping = true
    m:EmitServer('lumberjack:startedChopping', treeIndex)
    startChopAnim(entity)
end

local function setupTreeTarget(treeIndex, entity)
    local treeTarget = target.Entity(entity, { distance = 1.5, mode = 'prompt' })

    treeTarget:AddOption(CHOP_LABEL, 'axe'):on('select', function() startChop(treeIndex, entity)  end)

    return treeTarget
end

local function setupTree(index)
    local tree = CFG.Trees[index]
    if not tree then
        return
    end

    local blipData = CFG.TreesBlip

    local blip = GAME.RegisterBlip(tree.coords)

    blip:SetSprite(blipData.sprite)
    blip:SetName(blipData.name)
    blip:SetScale(blipData.scale)
    blip:SetColour(blipData.colour)
    blip:Init()

    tree.blip = blip

    if tree.entity then
        if tree.target then
            tree.target:Destroy()
        end

        tree.target = setupTreeTarget(index, tree.entity)
        tree.targettable = true
    end
end

local function setupTrees()
    for i = 1, #CFG.Trees do
        setupTree(i)
    end

    while m.GetActiveTempJobId() == 'lumberjack' do
        Wait(0)

        for i = 1, #CFG.Trees do
            local tree = CFG.Trees[i]
            if treesStatuses[i] == m.LumberjackTreesStates.CHOPPED or not tree.entity then
                goto skip
            end

            local coords = tree.markerCoords
            local rot = tree.markerRot
            DrawMarker(1, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, rot.x, rot.y, rot.z, 1.0, 1.0, 0.3, 255, 255, 255, 100)
            ::skip::
        end
    end
end

local function unsetupTree(index)
    local tree = CFG.Trees[index]
    if not tree then
        return
    end

    if tree.blip then
        tree.blip:Remove()
        tree.blip = nil
    end

    if tree.target then
        tree.target:Destroy()
        tree.target = nil
    end
end

local function unsetupTrees()
    for i = 1, #CFG.Trees do
        unsetupTree(i)
    end
end

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'lumberjack' then return end

    m:TriggerServerCallback('lumberjack:getTreesStatuses', function(_treesStatuses)
        if not _treesStatuses then
            return
        end

        IO.Debug('Received trees statuses', Utils.StringSerializer(_treesStatuses))
        treesStatuses = _treesStatuses
        setupTrees()
    end)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'lumberjack' then return end
    unsetupTrees()
    table.wipe(treesStatuses)
end)

m:OnNet('lumberjack:startWoodLogCarry', function()
    isCarryingWoodLog = true

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local dict = 'anim@heists@box_carry@'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    local playerPed = CPlayer().Ped
    TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)

    GAME.HelpText(i18n('go_sell_wood_log'))

    while isCarryingWoodLog do
        m.EnsureCarryControlsMode()
        SetPedMaxMoveBlendRatio(playerPed, 0.2)

        if not IsEntityPlayingAnim(playerPed, dict, 'idle', 3) then
            TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)
        end

        Wait(0)
    end

    freeAnimDict()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
end)

m:OnNet('lumberjack:sellWoodLog:result', function(success)
    isCarryingWoodLog = false
    ClearPedTasks(CPlayer().Ped)

    if not success then return end
    GAME.Notification(i18n('sold_wood_log', eco.SLA(CFG.WoodLogReward, eco.AT.LEGAL_EARNINGS, 'cash', true)))
end)

m:OnNet('lumberjack:cacheTreeStatus', function(index, status)
    if m.GetActiveTempJobId() ~= 'lumberjack' then
        return
    end

    local previousTreeStatus = treesStatuses[index]
    if previousTreeStatus == status then
        return
    end

    if status == m.LumberjackTreesStates.CHOPPED then
        unsetupTree(index)
    elseif status == m.LumberjackTreesStates.AVAILABLE then
        setupTree(index)
    end

    treesStatuses[index] = status
    IO.Debug(('Cached tree status %s: %d'):format(index, status))
end)

m:On('jobMenuCreating', function(jobMenu, jobId)
    if jobId ~= 'lumberjack' then return end

    jobMenu:AddButton(i18n('sell_wood_log')):SetIcon('banknote'):on('buttonPress', function()
        m:EmitServer('lumberjack:sellWoodLog')
    end)
end)

local treeStreamables = {}

local function spawnTrees()
    for i, streamable in pairs(treeStreamables) do
        streamable:Delete()
        treeStreamables[i] = nil
    end

    local treesModels = m.GetTreesModels()
    if #treesModels == 0 then
        return
    end

    for i = 1, #CFG.Trees do
        local tree = CFG.Trees[i]
        local randomModel = treesModels[math.random(#treesModels)]
        local streamableTree = entityStreamer.StreamableEntity(rageE.EntityType.Object, randomModel, tree.coords)

        streamableTree:on('streamedIn', function(treeEntity)
            PlaceObjectOnGroundProperly(treeEntity)
            FreezeEntityPosition(treeEntity, true)

            tree.entity = treeEntity
            tree.markerCoords = GetEntityCoords(treeEntity) - vec3(0.0, 0.0, 0.1)
            tree.markerRot = GetEntityRotation(treeEntity, 2)

            if m.GetActiveTempJobId() == 'lumberjack' then
                local treeStatus = treesStatuses[i]
                local isChopped = treeStatus == m.LumberjackTreesStates.CHOPPED

                if not tree.targettable and not isChopped then
                    tree.target = setupTreeTarget(i, treeEntity)
                    tree.targettable = true
                end
            end
        end)

        streamableTree:on('streamedOut', function()
            if tree.target then
                tree.target:Destroy()
                tree.target = nil
            end

            tree.entity = nil
            tree.markerCoords = nil
            tree.markerRot = nil
            tree.targettable = nil
        end)

        treeStreamables[i] = streamableTree
    end
end

m:On('settingsInit', spawnTrees)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Trees', 'TreesModels') then
        spawnTrees()
    end
end)