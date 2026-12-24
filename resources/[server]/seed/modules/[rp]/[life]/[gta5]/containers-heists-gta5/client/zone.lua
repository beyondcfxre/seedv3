--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local inventory = Modules.Get('inventory')

local worldEditorMod = Modules.Get('world-editor')

local function syncNodeData(containerId, newState, propFull, propEmpty, rewardRetrieved)
    local nodeData = worldEditorMod.GetNodeData(containerId)
    if not nodeData then
        return
    end

    nodeData.state = newState

    if newState == 'cutting' or newState == 'finishing' then
        nodeData.propFull = propFull
        nodeData.propEmpty = propEmpty
        nodeData.rewardRetrieved = rewardRetrieved == true or nil
    elseif newState == 'opened' and (propFull ~= nil or propEmpty ~= nil or rewardRetrieved ~= nil) then
        nodeData.propFull = propFull
        nodeData.propEmpty = propEmpty
        if rewardRetrieved ~= nil then
            nodeData.rewardRetrieved = rewardRetrieved == true or nil
        else
            nodeData.rewardRetrieved = propFull == nil or nil
        end
    elseif newState == 'available' or newState == 'cooldown' then
        nodeData.propFull = nil
        nodeData.propEmpty = nil
        nodeData.rewardRetrieved = nil
    end
end

local function getRewardInventoryId(containerId)
    return ("containers_heist_reward_%s"):format(containerId)
end

local function hasRequiredItems()
    local inv = CPlayer.GetCharacterInventory()
    if not inv then return false end
    if not inv:HasItem('grinder') then return false end
    return true
end

local function ejectPlayerIfInsideContainer(containerId)
    local cd = m.containersZones[containerId]
    if not cd then return end
    local containerEntity = cd.entities.containerEntity
    if not containerEntity or not DoesEntityExist(containerEntity) then return end

    local ped = CPlayer().Ped
    local pedPos = GetEntityCoords(ped)
    local minVec, maxVec = GetModelDimensions(GetEntityModel(containerEntity))

    local localPedPos = GetOffsetFromEntityGivenWorldCoords(containerEntity, pedPos.x, pedPos.y, pedPos.z)
    local minY = minVec.y + 2.15

    if localPedPos.x < minVec.x or localPedPos.x > maxVec.x then return end
    if localPedPos.y < minY or localPedPos.y > maxVec.y then return end
    if localPedPos.z < minVec.z or localPedPos.z > maxVec.z then return end

    local off = CFG.EjectOffset
    local ejectPos = GetOffsetFromCoordAndHeadingInWorldCoords(
        cd.pos.x, cd.pos.y, cd.pos.z, cd.pos.w,
        off.x, off.y, off.z
    )
    SetEntityCoords(ped, ejectPos.x, ejectPos.y, ejectPos.z, false, false, false, false)
    SetEntityHeading(ped, cd.pos.w + 180.0)
end

local function initProp(model, pos, disableCollision)
    local prop = GAME.SpawnObject(model, pos, false, false, true, true)
    if not prop or prop == 0 then return end
    SetEntityHeading(prop, pos.w)
    FreezeEntityPosition(prop, true)
    if disableCollision then
        SetEntityCollision(prop, false, false)
    end
    return prop
end

local function isContainerDoorsOpen(state)
    return (state == 'opened' or state == 'finishing')
end

local function setContainerState(containerId)
    local cd = m.containersZones[containerId]
    if not cd or not cd.zone:IsIn() then return end

    local isDoorsOpen = isContainerDoorsOpen(cd.state)
    local containerEnt = cd.entities.containerEntity
    local lockEnt = cd.entities.lockEntity
    local collEnt = cd.entities.containerCollisionEntity

    if cd.state ~= 'finishing' then
        if containerEnt and DoesEntityExist(containerEnt) then
            SetEntityVisible(containerEnt, true, false)
            SetEntityCollision(containerEnt, not isDoorsOpen, false)
        end
        if lockEnt and DoesEntityExist(lockEnt) then
            SetEntityVisible(lockEnt, true, false)
        end
        if collEnt and DoesEntityExist(collEnt) then
            SetEntityCollision(collEnt, isDoorsOpen and cd.state == 'opened', false)
        end
    else
        if containerEnt and DoesEntityExist(containerEnt) then
            SetEntityVisible(containerEnt, false, false)
        end
        if lockEnt and DoesEntityExist(lockEnt) then
            SetEntityVisible(lockEnt, false, false)
        end
    end
end


local function openRewardInventory(containerId)
    inventory.OpenInventory({
        target = {
            id = getRewardInventoryId(containerId),
            name = i18n("containers_heists_loot_crate")
        },
        hooks = {
            ["removeTargetItem"] = function(data, cb)
                m:EmitServer('getContainerInventoryItem', containerId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ["dropTargetItem"] = function(data, cb)
                m:EmitServer('dropContainerInventoryItem', containerId, data.name, data.amount, data.uniqueId, data.fromSlot)
                cb()
            end,
            ["closed"] = function()
                m:EmitServer('closeContainerInventory', containerId)
            end
        }
    })
end

local function cancelLootProgress(cd)
    local bar = cd and cd.lootProgressBar
    if bar then
        cd.lootProgressBar = nil
        bar:Cancel()
        bar:emit('cancel')
    end
end

local function doLootAction(containerId)
    local cd = m.containersZones[containerId]
    if not cd or cd.isLooting then return end
    cd.isLooting = true
    m:Thread(function()
        local completed = false
        local ped = CPlayer().Ped
        local ok, err = pcall(function()
            local duration = tonumber(CFG.LootAnim and CFG.LootAnim.duration) or 0
            if duration <= 0 then
                completed = true
                return
            end

            local progressBar = SEED.Classes.ProgressBar(i18n('searching_spot'), duration, { cancelable = true })
            if not progressBar then
                return
            end
            cd.lootProgressBar = progressBar

            local freeAnim = GAME.RequestAnimDict(CFG.LootAnim.dict)
            if cd.lootProgressBar ~= progressBar then
                freeAnim()
                return
            end
            TaskPlayAnim(ped, CFG.LootAnim.dict, CFG.LootAnim.name, 8.0, -8.0, duration, 48, 0.0, false, false, false)
            freeAnim()

            m:Thread(function()
                Wait(duration + 2000)
                if cd.lootProgressBar == progressBar then
                    cancelLootProgress(cd)
                end
            end)

            completed = progressBar:Await() == true
            if cd.lootProgressBar == progressBar then
                cd.lootProgressBar = nil
            end
            ClearPedTasks(ped)
        end)

        cd.lootProgressBar = nil
        cd.isLooting = false

        if not ok then
            ClearPedTasks(ped)
            error(err)
        end

        if completed and cd.state == 'opened' and not cd.rewardRetrieved and cd.zone:IsIn() and #(CPlayer().Coords - cd.pos.xyz) <= 8.0 then
            m:EmitServer('lootContainer', containerId)
            openRewardInventory(containerId)
        end
    end)
end

local function updateRewardProp(containerId)
    local cd = m.containersZones[containerId]
    if not cd then return end

    cd.rewardGen = (cd.rewardGen or 0) + 1
    local rewardGen = cd.rewardGen

    local activeState = cd.state == 'cutting' or cd.state == 'finishing' or cd.state == 'opened'
    local desiredModel = nil
    if activeState and cd.zone:IsIn() then
        if cd.rewardRetrieved and cd.rewardPropEmpty then
            desiredModel = cd.rewardPropEmpty
        elseif not cd.rewardRetrieved and cd.rewardPropFull then
            desiredModel = cd.rewardPropFull
        end
    end

    local wantTarget = desiredModel ~= nil and not cd.rewardRetrieved and cd.state == 'opened'

    if desiredModel ~= nil
        and cd.entities.rewardEntity
        and DoesEntityExist(cd.entities.rewardEntity)
        and cd.entities.rewardModel == desiredModel
    then
        if wantTarget and not cd.rewardTarget then
            cd.rewardTarget = target.Entity(cd.entities.rewardEntity, { distance = 2.0, mode = 'prompt' })
            cd.rewardTarget:AddOption(i18n('containers_heists_search'), 'package-open')
                :SetDistance(2.0)
                :on('select', function() doLootAction(containerId) end)
        elseif not wantTarget and cd.rewardTarget then
            cd.rewardTarget:Destroy()
            cd.rewardTarget = nil
        end
        return
    end

    if cd.rewardTarget then
        cd.rewardTarget:Destroy()
        cd.rewardTarget = nil
    end
    if cd.entities.rewardEntity and DoesEntityExist(cd.entities.rewardEntity) then
        DeleteEntity(cd.entities.rewardEntity)
        cd.entities.rewardEntity = nil
        cd.entities.rewardModel = nil
    end
    if cd.rewardPromptZone then
        cd.rewardPromptZone:Destroy()
        cd.rewardPromptZone = nil
    end

    if not desiredModel then return end

    local gen = cd.enterGen
    local insideOff = CFG.InsidePropOffset
    local rewardPos = GetOffsetFromCoordAndHeadingInWorldCoords(
        cd.pos.x, cd.pos.y, cd.pos.z, cd.pos.w,
        insideOff.x, insideOff.y, insideOff.z
    )
    local spawned = initProp(desiredModel, vec4(rewardPos.x, rewardPos.y, rewardPos.z, cd.pos.w))
    if cd.enterGen ~= gen or cd.rewardGen ~= rewardGen or m.containersZones[containerId] ~= cd or not cd.zone:IsIn() then
        if spawned and DoesEntityExist(spawned) then
            DeleteEntity(spawned)
        end
        return
    end

    if cd.rewardTarget then
        cd.rewardTarget:Destroy()
        cd.rewardTarget = nil
    end
    if cd.entities.rewardEntity and DoesEntityExist(cd.entities.rewardEntity) then
        DeleteEntity(cd.entities.rewardEntity)
    end

    cd.entities.rewardEntity = spawned
    cd.entities.rewardModel = desiredModel

    if not cd.rewardRetrieved and cd.state == 'opened' and cd.entities.rewardEntity then
        cd.rewardTarget = target.Entity(cd.entities.rewardEntity, { distance = 2.0, mode = 'prompt' })
        cd.rewardTarget:AddOption(i18n('containers_heists_search'), 'package-open')
            :SetDistance(2.0)
            :on('select', function() doLootAction(containerId) end)
    end
end

function m.onEnterZone(containerId)
    local cd = m.containersZones[containerId]
    if not cd then return end

    cd.enterGen = (cd.enterGen or 0) + 1
    local gen = cd.enterGen

    local function aborted()
        return cd.enterGen ~= gen or m.containersZones[containerId] ~= cd or not cd.zone:IsIn()
    end

    local containerEntity = initProp(CFG.Objects.container, cd.pos)
    if aborted() then
        if containerEntity and DoesEntityExist(containerEntity) then DeleteEntity(containerEntity) end
        return
    end
    cd.entities.containerEntity = containerEntity

    local collisionEntity = initProp(CFG.Objects.containerCollision, cd.pos)
    if aborted() then
        if collisionEntity and DoesEntityExist(collisionEntity) then DeleteEntity(collisionEntity) end
        return
    end
    cd.entities.containerCollisionEntity = collisionEntity

    local lockPos = GetOffsetFromCoordAndHeadingInWorldCoords(cd.pos.x, cd.pos.y, cd.pos.z, cd.pos.w, 0.0, -1.8135, 1.1938)
    local lockEntity = initProp(CFG.Objects.lock, vec4(lockPos.x, lockPos.y, lockPos.z, cd.pos.w))
    if aborted() then
        if lockEntity and DoesEntityExist(lockEntity) then DeleteEntity(lockEntity) end
        return
    end
    cd.entities.lockEntity = lockEntity

    local rotation = GetEntityRotation(cd.entities.containerEntity, 2)
    local animDict = CFG.AnimDict.male
    local freeAnim = GAME.RequestAnimDict(animDict)
    if aborted() then
        freeAnim()
        return
    end

    local scene = CreateSynchronizedScene(cd.pos.x, cd.pos.y, cd.pos.z, rotation.x, rotation.y, rotation.z, 2)
    PlaySynchronizedEntityAnim(cd.entities.containerEntity, scene, CFG.Animations.container, animDict, 1.0, -1.0, 0, 0)
    ForceEntityAiAndAnimationUpdate(cd.entities.containerEntity)
    PlaySynchronizedEntityAnim(cd.entities.lockEntity, scene, CFG.Animations.lock, animDict, 1.0, -1.0, 0, 0)
    ForceEntityAiAndAnimationUpdate(cd.entities.lockEntity)
    cd._freeAnim = freeAnim

    m:Thread(function()
        while cd.enterGen == gen and m.containersZones[containerId] == cd and cd.zone:IsIn() do
            SetSynchronizedScenePhase(scene, isContainerDoorsOpen(cd.state) and 0.99 or 0.01)
            Wait(0)
        end
        DisposeSynchronizedScene(scene)
    end)

    local lockPromptZone = target.Circle({ coords = vec3(lockPos.x, lockPos.y, lockPos.z), radius = 2.0, z = { -2.0, 2.0 } }, {
        mode = 'prompt',
        promptOffset = vec3(0.0, 0.0, 0.0),
    })
    lockPromptZone:ShowWhen(function() return (cd.state == 'available' or cd.state == 'cooldown') and hasRequiredItems() end)
    lockPromptZone:AddOption(i18n('containers_heists_cut_lock')):on('select', function()
        if cd.state == 'available' then
            m:EmitServer('startRob', containerId)
        else
            GAME.Notification(i18n('containers_heists_already_robbed'), 'error')
        end
    end)
    cd.lockPromptZone = lockPromptZone

    setContainerState(containerId)
    updateRewardProp(containerId)
end

function m.onExitZone(containerId)
    local cd = m.containersZones[containerId]
    if not cd then return end

    cd.enterGen = (cd.enterGen or 0) + 1
    cancelLootProgress(cd)

    inventory.CloseInventory(getRewardInventoryId(containerId))
    m:EmitServer('closeContainerInventory', containerId)

    if cd._freeAnim then
        cd._freeAnim()
        cd._freeAnim = nil
    end
    if cd.lockPromptZone then
        cd.lockPromptZone:Destroy()
        cd.lockPromptZone = nil
    end
    if cd.rewardTarget then
        cd.rewardTarget:Destroy()
        cd.rewardTarget = nil
    end
    if cd.rewardPromptZone then
        cd.rewardPromptZone:Destroy()
        cd.rewardPromptZone = nil
    end
    for k, entity in pairs(cd.entities) do
        if k ~= 'rewardModel' and entity and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end
    cd.entities = {
        containerEntity = nil,
        containerCollisionEntity = nil,
        lockEntity = nil,
        rewardEntity = nil,
        rewardModel = nil,
    }
end

worldEditorMod.OnWorldNet(m, 'changeState', function(containerId, newState, propFull, propEmpty, rewardRetrieved)
    syncNodeData(containerId, newState, propFull, propEmpty, rewardRetrieved)

    local cd = m.containersZones[containerId]
    if not cd then return end

    cd.state = newState
    if newState == 'cutting' or newState == 'finishing' then
        cd.rewardPropFull = propFull
        cd.rewardPropEmpty = propEmpty
        cd.rewardRetrieved = rewardRetrieved == true
    elseif newState == 'opened' and (propFull ~= nil or propEmpty ~= nil or rewardRetrieved ~= nil) then
        cd.rewardPropFull = propFull
        cd.rewardPropEmpty = propEmpty
        if rewardRetrieved ~= nil then
            cd.rewardRetrieved = rewardRetrieved == true
        else
            cd.rewardRetrieved = propFull == nil
        end
    elseif newState == 'available' or newState == 'cooldown' then
        cancelLootProgress(cd)
        inventory.CloseInventory(getRewardInventoryId(containerId))
        cd.rewardPropFull = nil
        cd.rewardPropEmpty = nil
        cd.rewardRetrieved = false
        cd.minigameState = 'idle'
        cd.minigameOvheat = false
    end

    setContainerState(containerId)
    if newState == 'cooldown' then
        ejectPlayerIfInsideContainer(containerId)
    end
    updateRewardProp(containerId)
end)

worldEditorMod.OnWorldNet(m, 'rewardRetrieved', function(containerId)
    local nodeData = worldEditorMod.GetNodeData(containerId)
    if nodeData then
        nodeData.propFull = nil
        nodeData.rewardRetrieved = true
    end

    local cd = m.containersZones[containerId]
    if not cd then return end
    cancelLootProgress(cd)
    inventory.CloseInventory(getRewardInventoryId(containerId))
    cd.rewardPropFull = nil
    cd.rewardRetrieved = true
    updateRewardProp(containerId)
end)
