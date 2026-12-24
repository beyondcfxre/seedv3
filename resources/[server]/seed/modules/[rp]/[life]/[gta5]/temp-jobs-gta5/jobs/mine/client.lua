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

local MINE_LABEL <const> = i18n('mine_action')
local STONES_COUNT_DRAW_DISTANCE <const> = 10.0
local COLOR_FULL <const> = { 255, 0, 0, 255 }
local COLOR_COUNT <const> = { 255, 255, 255, 255 }

local isMining, isCarryingStone, isCarryingWheelBarrow = false, false, false
local currentStones = {}
local pendingMinedStones = {}
local mineJobGen = 0
local stoneCarryGen = 0
local wheelBarrowGen = 0
local wheelBarrowStonesCount, fakeWheelBarrowCoords = nil, nil

local fakeWheelBarrowStreamableEntity = nil
local groundStonesStreamableEntities, groundStonesStreamableEntitiesPerHandle = {}, {}

local function startMiningAnim(object, gen)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    m:ThreadNow(function()
        while isMining and mineJobGen == gen do
            GAME.DisableAllAddonControlActions()
            Wait(0)
        end
    end)

    local playerPed = CPlayer().Ped
    local dict <const> = 'melee@large_wpn@streamed_core'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    if mineJobGen ~= gen or not isMining or not DoesEntityExist(object) then
        freeAnimDict()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        return
    end

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskTurnPedToFaceEntity(sequenceId, object, 0)
        TaskPlayAnim(sequenceId, dict, 'ground_attack_on_spot', 8.0, 8.0, -1, 1)
    end, 1)

    freeAnimDict()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
end

local miningProgressBar = nil
local stonesCountThreadRunning = false

local function mineStone(id)
    if isMining or isCarryingStone or isCarryingWheelBarrow then
        return
    end

    local stone = currentStones[id]
    if not stone or not stone.entity then
        return
    end

    if miningProgressBar then
        miningProgressBar:Cancel()
        miningProgressBar = nil
    end

    local bar = SEED.Classes.ProgressBar(i18n('mining_stone'), CFG.MiningDuration)
    if not bar then
        return
    end

    local gen = mineJobGen
    isMining = true
    miningProgressBar = bar
    m:EmitServer('mine:startedMining', id)
    m:Thread(function()
        startMiningAnim(stone.entity, gen)
    end)

    bar:on('done', function()
        if miningProgressBar == bar then
            miningProgressBar = nil
        end
        if gen ~= mineJobGen or not isMining then
            return
        end
        ClearPedTasks(CPlayer().Ped)
        m:EmitServer('mine:finishedMining')
        isMining = false
    end)
end

local function removeStoneTarget(stone)
    if stone.target then
        stone.target:Destroy()
        stone.target = nil
    end
end

local function addStoneTarget(id, entity)
    local stone = currentStones[id]
    if not stone or not entity then
        return
    end
    removeStoneTarget(stone)

    stone.target = target.Entity(entity, { distance = 3.0, mode = 'prompt' })

    stone.target:AddOption(MINE_LABEL, 'pickaxe'):on('select', function()
        mineStone(id)
    end)
end

local function setupStones(gen)
    for id, stone in pairs(currentStones) do
        if stone.entity and not stone.mined then
            addStoneTarget(id, stone.entity)
        end
    end

    m:Thread(function()
        local r, g, b = m.GetStoneMarkerColor()

        while mineJobGen == gen and m.GetActiveTempJobId() == 'mine' do
            Wait(0)

            for _, stone in pairs(currentStones) do
                if stone.mined then
                    goto skip
                end

                local coords = stone.markerCoords
                if coords then
                    DrawMarker(2, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 1.0, 1.0, 1.0, r, g, b, 255, true, true)
                end
                ::skip::
            end
        end
    end)
end

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'mine' then return end

    mineJobGen = mineJobGen + 1
    local gen = mineJobGen

    m:TriggerServerCallback('mine:getMinedStones', function(minedStones)
        if gen ~= mineJobGen or m.GetActiveTempJobId() ~= 'mine' then
            return
        end

        table.wipe(pendingMinedStones)
        for id, isMined in pairs(minedStones or {}) do
            if currentStones[id] then
                currentStones[id].mined = isMined or nil
            else
                pendingMinedStones[id] = isMined or nil
            end
        end

        setupStones(gen)
    end)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'mine' then return end

    mineJobGen = mineJobGen + 1
    stoneCarryGen = stoneCarryGen + 1
    wheelBarrowGen = wheelBarrowGen + 1
    table.wipe(pendingMinedStones)

    if miningProgressBar then
        miningProgressBar:Cancel()
        miningProgressBar = nil
    end

    for _, stone in pairs(currentStones) do
        removeStoneTarget(stone)
    end

    if isCarryingWheelBarrow or isCarryingStone or isMining then
        isCarryingWheelBarrow = false
        isCarryingStone = false
        isMining = false
        ClearPedTasks(CPlayer().Ped)
    end

    if fakeWheelBarrowCoords then
        fakeWheelBarrowCoords = nil
    end

    if fakeWheelBarrowStreamableEntity then
        fakeWheelBarrowStreamableEntity:Delete()
        fakeWheelBarrowStreamableEntity = nil
    end

    for i = 1, #groundStonesStreamableEntities do
        groundStonesStreamableEntities[i]:Delete()
    end
    table.wipe(groundStonesStreamableEntities)
end)

local function isRayPhysicallyObstructed(startCoords, destCoords, ignoredEntity)
    local shapeTestHandle = StartShapeTestLosProbe(startCoords.x, startCoords.y, startCoords.z, destCoords.x, destCoords.y, destCoords.z, 1 | 2 | 4 | 8 | 16, ignoredEntity, 4)

    local shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
    while shapeTestStatus ~= 0 and shapeTestStatus ~= 2 do
        Wait(0)
        shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    return shapeTestStatus ~= 2 or hit
end

m:OnNet('startStoneCarrying', function(typeLabel)
    stoneCarryGen = stoneCarryGen + 1
    local carryGen = stoneCarryGen
    isCarryingStone = true

    local dict = 'anim@heists@box_carry@'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    if stoneCarryGen ~= carryGen or not isCarryingStone then
        freeAnimDict()
        return
    end

    local playerPed = CPlayer().Ped
    TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)

    GAME.HelpText(i18n('put_stone_in_wheel_barrow'))
    GAME.Notification(i18n('mined_stone', typeLabel))

    local secondaryControl <const> = GAME.GetControl('context_secondary')
    local helpText <const> = i18n('press_to_drop_stone')

    while isCarryingStone and stoneCarryGen == carryGen do
        GAME.HelpText(helpText)
        m.EnsureCarryControlsMode()

        playerPed = CPlayer().Ped

        if not IsEntityPlayingAnim(playerPed, dict, 'idle', 3) then
            TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)
        end

        if secondaryControl:JustPressed() then
            local destCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 1.0, 0.0)
            local obstructed = isRayPhysicallyObstructed(CPlayer().Coords, destCoords, playerPed)
            if stoneCarryGen ~= carryGen or not isCarryingStone then
                break
            end

            if not obstructed then
                stoneCarryGen = stoneCarryGen + 1
                m:EmitServer('mine:putCarriedStoneDown')
                isCarryingStone = false
                ClearPedTasks(CPlayer().Ped)
                break
            else
                GAME.Notification(i18n('cannot_drop_stone_here'))
            end
        end

        Wait(0)
    end

    freeAnimDict()
end)

local function startWheelBarrowPush()
    wheelBarrowGen = wheelBarrowGen + 1
    local pushGen = wheelBarrowGen
    isCarryingWheelBarrow = true

    if fakeWheelBarrowCoords then
        fakeWheelBarrowCoords = nil
        wheelBarrowStonesCount = nil
    end

    local dict = 'anim@heists@box_carry@'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    if wheelBarrowGen ~= pushGen or not isCarryingWheelBarrow then
        freeAnimDict()
        return
    end

    local playerPed = CPlayer().Ped
    TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)

    local secondaryControl <const> = GAME.GetControl('context_secondary')
    local helpText <const> = i18n('press_to_drop_wheel_barrow')

    while isCarryingWheelBarrow and wheelBarrowGen == pushGen do
        GAME.HelpText(helpText)
        m.EnsureCarryControlsMode()

        playerPed = CPlayer().Ped

        if not IsEntityPlayingAnim(playerPed, dict, 'idle', 3) then
            TaskPlayAnim(playerPed, dict, 'idle', 8.0, 8.0, -1, 50, 0.0, false, false, false)
        end

        if secondaryControl:JustPressed() then
            local destCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 1.0, 0.0)
            local obstructed = isRayPhysicallyObstructed(CPlayer().Coords, destCoords, playerPed)
            if wheelBarrowGen ~= pushGen or not isCarryingWheelBarrow then
                break
            end

            if not obstructed then
                wheelBarrowGen = wheelBarrowGen + 1
                m:EmitServer('mine:putWheelBarrowDown')
                isCarryingWheelBarrow = false
                ClearPedTasks(CPlayer().Ped)
                break
            else
                GAME.Notification(i18n('cannot_drop_wheel_barrow_here'))
            end
        end

        Wait(0)
    end

    freeAnimDict()
end

m:OnNet('startWheelBarrowPush', startWheelBarrowPush)

local function takeBackWheelBarrow()
    if isCarryingStone or isMining then
        return
    end

    if fakeWheelBarrowStreamableEntity then
        fakeWheelBarrowStreamableEntity:Delete()
        fakeWheelBarrowStreamableEntity = nil
    end

    m:EmitServer('mine:takeBackWheelBarrow')
end

local function putStoneInWheelBarrow()
    if not isCarryingStone then
        GAME.Notification(i18n('not_carrying_stone'))
        return
    end

    m:EmitServer('mine:putStoneInWheelBarrow')
end

m:OnNet('putStoneInWheelBarrow:success', function(newStonesCount)
    stoneCarryGen = stoneCarryGen + 1
    isCarryingStone = false
    wheelBarrowStonesCount = newStonesCount

    ClearPedTasks(CPlayer().Ped)
    GAME.Notification(i18n('stone_put_in_wheel_barrow'))

    if newStonesCount == CFG.WheelBarrowStonesLimit then
        GAME.Notification(i18n('wheel_barrow_now_full'))
    end
end)

local function setupBlip(entity, blipData)
    local blip = GAME.RegisterBlip(entity)

    blip:SetSprite(blipData.sprite)
    blip:SetName(blipData.name)
    blip:SetColour(blipData.colour)
    blip:SetScale(blipData.scale)
    blip:Init()

    return blip
end

local function startStonesCountDrawText()
    if stonesCountThreadRunning then
        return
    end
    stonesCountThreadRunning = true

    SEED.Thread(function()
        local stonesLimit = CFG.WheelBarrowStonesLimit

        while fakeWheelBarrowCoords do
            local distance = #(CPlayer().Coords - fakeWheelBarrowCoords)

            if distance <= STONES_COUNT_DRAW_DISTANCE then
                local textCoords = fakeWheelBarrowCoords + vec3(0.0, 0.0, 0.5)
                local color = (wheelBarrowStonesCount or 0) >= stonesLimit and COLOR_FULL or COLOR_COUNT
                GAME.DrawText3D(('%d/%d'):format(wheelBarrowStonesCount or 0, stonesLimit), textCoords, 1.0, 0, color)
            end

            Wait(0)
        end

        stonesCountThreadRunning = false
    end)
end

m:OnNet('setupFakeWheelBarrow', function(stonesCount)
    if m.GetActiveTempJobId() ~= 'mine' then
        return
    end

    if fakeWheelBarrowStreamableEntity then
        fakeWheelBarrowStreamableEntity:Delete()
        fakeWheelBarrowStreamableEntity = nil
        fakeWheelBarrowCoords = nil
    end

    local coords = GetOffsetFromEntityInWorldCoords(CPlayer().Ped, 0.0, 1.0, 0.0)
    local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_wheelbarrow02a`, coords)
    local wbTarget, wbBlip = nil, nil

    wheelBarrowStonesCount = stonesCount
    fakeWheelBarrowStreamableEntity = streamableEntity

    streamableEntity:on('streamedIn', function(handle)
        if fakeWheelBarrowStreamableEntity ~= streamableEntity then
            return
        end

        PlaceObjectOnGroundProperly(handle, false)
        FreezeEntityPosition(handle, true)
        SetEntityHeading(handle, CPlayer().Heading + 90.0)

        if wbTarget then wbTarget:Destroy() end
        wbTarget = target.Entity(handle, { distance = 1.5 })
        wbTarget:AddOption(i18n('pick_up'), 'hand'):on('select', takeBackWheelBarrow)
        wbTarget:AddOption(i18n('put_stone'), 'plus'):on('select', putStoneInWheelBarrow)

        fakeWheelBarrowCoords = GetEntityCoords(handle)
        startStonesCountDrawText()
        if wbBlip then wbBlip:Destroy() end
        wbBlip = setupBlip(handle, CFG.FakeWheelBarrowBlip)
    end)

    streamableEntity:on('streamedOut', function()
        if fakeWheelBarrowStreamableEntity == streamableEntity then
            fakeWheelBarrowCoords = nil
        end
        if wbTarget then
            wbTarget:Destroy()
            wbTarget = nil
        end
        if wbBlip then
            wbBlip:Destroy()
            wbBlip = nil
        end
    end)

    streamableEntity:Spawn()
end)

m:On('jobMenuCreating', function(jobMenu, jobId)
    if jobId ~= 'mine' then return end

    jobMenu:AddButton(i18n('sell_stones')):SetIcon('hand-coins'):on('buttonPress', function()
        m:EmitServer('mine:sellStones')
    end)
end)

local function takeBackGroundStone(entity)
    if isCarryingStone or isCarryingWheelBarrow or isMining then
        return
    end

    local streamableEntity = groundStonesStreamableEntitiesPerHandle[entity]
    if not streamableEntity then
        return
    end

    streamableEntity:Delete()
    groundStonesStreamableEntitiesPerHandle[entity] = nil
    for i = #groundStonesStreamableEntities, 1, -1 do
        if groundStonesStreamableEntities[i] == streamableEntity then
            local last = #groundStonesStreamableEntities
            groundStonesStreamableEntities[i] = groundStonesStreamableEntities[last]
            groundStonesStreamableEntities[last] = nil
            break
        end
    end

    m:EmitServer('mine:takeBackGroundStone', streamableEntity.coords)
end

m:OnNet('setupGroundStone', function(coords)
    local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_ld_rubble_02`, coords)
    groundStonesStreamableEntities[#groundStonesStreamableEntities + 1] = streamableEntity
    local stoneTarget, stoneBlip = nil, nil

    streamableEntity:on('streamedIn', function(handle)
        PlaceObjectOnGroundProperly(handle, false)
        FreezeEntityPosition(handle, true)

        if stoneBlip then stoneBlip:Destroy() end
        stoneBlip = setupBlip(handle, CFG.GroundStoneBlip)
        groundStonesStreamableEntitiesPerHandle[handle] = streamableEntity

        if stoneTarget then stoneTarget:Destroy() end
        stoneTarget = target.Entity(handle, { distance = 1.5, mode = 'prompt' })

        stoneTarget:AddOption(i18n('pick_up'), 'hand'):on('select', function(ctx)
            takeBackGroundStone(ctx.entity)
        end)
    end)

    streamableEntity:on('streamedOut', function(previousHandle)
        groundStonesStreamableEntitiesPerHandle[previousHandle] = nil
        if stoneTarget then
            stoneTarget:Destroy()
            stoneTarget = nil
        end
        if stoneBlip then
            stoneBlip:Destroy()
            stoneBlip = nil
        end
    end)

    streamableEntity:Spawn()
end)

local function clearCurrentStones()
    for stoneId, stone in pairs(currentStones) do
        removeStoneTarget(stone)
        if stone.streamableEntity then
            stone.streamableEntity:Delete()
            stone.streamableEntity = nil
        end
        currentStones[stoneId] = nil
    end
end

m:OnNet('sendStonesData', function(stonesData)
    if type(stonesData) ~= 'table' then
        return
    end

    local activeMine = m.GetActiveTempJobId() == 'mine'

    for stoneId, existing in pairs(currentStones) do
        if not stonesData[stoneId] then
            removeStoneTarget(existing)
            if existing.streamableEntity then
                existing.streamableEntity:Delete()
                existing.streamableEntity = nil
            end
            currentStones[stoneId] = nil
        end
    end

    for stoneId, stone in pairs(stonesData) do
        local isMined
        if stone.mined ~= nil then
            isMined = stone.mined == true
        else
            isMined = pendingMinedStones[stoneId] == true
        end
        pendingMinedStones[stoneId] = nil

        local existing = currentStones[stoneId]
        local sameSpec = existing
            and existing.model == stone.model
            and existing.coords
            and stone.coords
            and #(existing.coords - stone.coords) < 0.05

        if sameSpec then
            existing.mined = isMined or nil
            if activeMine and existing.entity then
                if isMined then
                    removeStoneTarget(existing)
                elseif not existing.target then
                    addStoneTarget(stoneId, existing.entity)
                end
            end
        else
            if existing then
                removeStoneTarget(existing)
                if existing.streamableEntity then
                    existing.streamableEntity:Delete()
                    existing.streamableEntity = nil
                end
            end

            local streamableStone = entityStreamer.StreamableEntity(rageE.EntityType.Object, stone.model, stone.coords)
            local entry = {
                model = stone.model,
                coords = stone.coords,
                mined = isMined or nil,
                streamableEntity = streamableStone,
            }
            currentStones[stoneId] = entry

            streamableStone:on('streamedIn', function(object)
                local currentStone = currentStones[stoneId]
                if currentStone ~= entry then
                    return
                end

                PlaceObjectOnGroundProperly(object, false)
                FreezeEntityPosition(object, true)

                currentStone.entity = object
                currentStone.markerCoords = GetEntityCoords(object) + vec3(0.0, 0.0, 2.0)

                if m.GetActiveTempJobId() == 'mine' and not currentStone.mined then
                    addStoneTarget(stoneId, object)
                end
            end)

            streamableStone:on('streamedOut', function()
                local currentStone = currentStones[stoneId]
                if currentStone ~= entry then
                    return
                end

                removeStoneTarget(currentStone)
                currentStone.entity = nil
                currentStone.markerCoords = nil
            end)
        end
    end
end)

m:OnStop(function()
    mineJobGen = mineJobGen + 1
    stoneCarryGen = stoneCarryGen + 1
    wheelBarrowGen = wheelBarrowGen + 1
    if miningProgressBar then
        miningProgressBar:Cancel()
        miningProgressBar = nil
    end
    local wasBusy = isCarryingWheelBarrow or isCarryingStone or isMining
    isCarryingWheelBarrow = false
    isCarryingStone = false
    isMining = false
    if wasBusy then
        ClearPedTasks(CPlayer().Ped)
    end
    fakeWheelBarrowCoords = nil
    if fakeWheelBarrowStreamableEntity then
        fakeWheelBarrowStreamableEntity:Delete()
        fakeWheelBarrowStreamableEntity = nil
    end
    for i = 1, #groundStonesStreamableEntities do
        groundStonesStreamableEntities[i]:Delete()
    end
    table.wipe(groundStonesStreamableEntities)
    table.wipe(groundStonesStreamableEntitiesPerHandle)
    clearCurrentStones()
    table.wipe(pendingMinedStones)
end)

m:OnNet('mine:setStoneMinedStatus', function(stoneId, status)
    local stone = currentStones[stoneId]
    if not stone then
        pendingMinedStones[stoneId] = status or nil
        return
    end

    if status then
        removeStoneTarget(stone)
        stone.mined = true
    else
        stone.mined = nil
        if m.GetActiveTempJobId() == 'mine' and stone.entity then
            addStoneTarget(stoneId, stone.entity)
        end
    end
end)