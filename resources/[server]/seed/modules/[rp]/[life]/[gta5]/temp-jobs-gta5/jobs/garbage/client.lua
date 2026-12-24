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

local TAKE_TRASH_LABEL <const> = 'Attraper le sac poubelle'
local PUT_TRASH_LABEL <const> = 'Déposer le sac poubelle'

local cachedTrashObjects = {}
local binTargets = {}
local vehicleTarget = nil
local binBagObject = nil
local currentVehicle = nil
local currentIndex = -1
local isPuttingBagInTruck = false

local function grabTrash(index)
    local trashObject = cachedTrashObjects[index]
    if not trashObject then return end

    if binBagObject then
        GAME.Notification(i18n('garbage_already_have_bag'))
        return
    end

    if trashObject.state then
        GAME.Notification(i18n('garbage_empty'))
        return
    end

    currentIndex = index
    m:EmitServer('garbage:trashPickup', index)
end 

local function binBagCreated()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local dict <const> = 'anim@heists@narcotics@trash'
    local anim <const> = 'walk'
    local function startAnim()
        TaskPlayAnim(CPlayer().Ped, dict, anim, 8.0, 8.0, -1, rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.NOT_INTERRUPTABLE, 0.0, false, false, false)
    end

    local freeAnimDict = GAME.RequestAnimDict(dict)
    startAnim()

    m:Thread(function()
        while binBagObject do
            m.EnsureCarryControlsMode()

            if not IsEntityPlayingAnim(CPlayer().Ped, dict, anim, 3) then
                startAnim()
            end

            Wait(0)
        end

        freeAnimDict()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    end)

    binBagObject = true
end

local function removeBinBag()
    if not binBagObject then
        return
    end

    local dict <const> = 'anim@heists@narcotics@trash'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(CPlayer().Ped, dict, 'throw_b', 8.0, 8.0, 1000, rageE.AF.SECONDARY | rageE.AF.UPPERBODY, 0.0, false, false, false)
    freeAnimDict()

    binBagObject = nil
end

local function waitForPlayerTask(taskHash)
    local playerPed = CPlayer().Ped

    while GetScriptTaskStatus(playerPed, taskHash) == 7 do Wait(0) end

    local failTimer = GetGameTimer() + (10 * 1000)
    while GetScriptTaskStatus(playerPed, taskHash) ~= 7 do
        if failTimer <= GetGameTimer() then
            break
        end

        Wait(0)
    end
end

local function putInTruck()
    if isPuttingBagInTruck then
        return
    end

    if not binBagObject then
        GAME.Notification(i18n('garbage_no_bag'))
        return
    end

    isPuttingBagInTruck = true

    local player = CPlayer()
    local trunkCoords = GetOffsetFromEntityInWorldCoords(currentVehicle, 0.0, -6.0, 0.0)
    TaskGoToCoordAnyMeans(player.Ped, trunkCoords.x, trunkCoords.y, trunkCoords.z, 2.0, 0, false, 0, 0.0)
    waitForPlayerTask(`SCRIPT_TASK_GO_TO_COORD_ANY_MEANS`)

    TaskTurnPedToFaceEntity(player.Ped, currentVehicle, 2000)
    waitForPlayerTask(`SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`)

    removeBinBag()
    m:EmitServer('garbage:trashDone', currentIndex)
    currentIndex = -1
    isPuttingBagInTruck = false
end

local function createTargetBin(object, id)
    local state = false
    if cachedTrashObjects[id] and cachedTrashObjects[id].state then
        state = cachedTrashObjects[id].state
    end

    cachedTrashObjects[id] = {object = object, state = state, target = true}
end

local function removeTargetBin(id)
    cachedTrashObjects[id].state = true
    cachedTrashObjects[id].target = false
end

local function removeTargetBins()
    for id, object in pairs(cachedTrashObjects) do
        removeTargetBin(id)
    end

    for i = 1, #binTargets do
        binTargets[i]:Destroy()
    end

    table.wipe(binTargets)

    if vehicleTarget then
        vehicleTarget:Destroy()
        vehicleTarget = nil
    end

    if binBagObject then
        removeBinBag()
        m:EmitServer('garbage:cancelTrash', currentIndex)
        currentIndex = -1
    end

    table.wipe(cachedTrashObjects)
end

local function initTrash()
    for model in pairs(m.GetBinModels()) do
        local binTarget = target.Model(model, { distance = 1.5 })

        binTarget:AddOption(TAKE_TRASH_LABEL, 'trash')
            :UnlockWhen(function(ctx)
                local objectCoords = GetEntityCoords(ctx.entity)
                local id = Utils.CoordsToUniqueId(objectCoords.x, objectCoords.y, objectCoords.z)

                if cachedTrashObjects[id] and cachedTrashObjects[id].state then
                    return false, 'Poubelle déjà vidée'
                end

                return true
            end)
            :on('select', function(ctx)
                local objectCoords = GetEntityCoords(ctx.entity)
                local id = Utils.CoordsToUniqueId(objectCoords.x, objectCoords.y, objectCoords.z)
                if not cachedTrashObjects[id] then
                    createTargetBin(ctx.entity, id)
                end
                grabTrash(id)
            end)

        binTargets[#binTargets + 1] = binTarget
    end
end

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'garbage' then return end

    m:TriggerServerCallback('garbage:getState', function(trashState)
        cachedTrashObjects = trashState
        GAME.HelpText(i18n('garbage_help_text'))
        initTrash()
    end)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'garbage' then return end
    removeTargetBins()
end)

m:On('vehicleSpawned', function(jobId, vehicle)
    if jobId ~= 'garbage' then return end

    vehicleTarget = target.Entity(vehicle, { distance = 4.0, mode = 'prompt' })

    vehicleTarget:AddOption(PUT_TRASH_LABEL, 'box')
        :UnlockWhen(function()
            if isPuttingBagInTruck then
                return false, 'Déjà en cours'
            end

            return true
        end)
        :on('select', putInTruck)

    currentVehicle = vehicle
end)

m:OnNet('garbage:refreshTrashArray', function(index, state)
    local previousState = cachedTrashObjects[index] and cachedTrashObjects[index].state or false
    if previousState == state then return end

    if state then
        removeTargetBin(index)
        return
    end

    if cachedTrashObjects[index] then
        cachedTrashObjects[index].state = state
        if DoesEntityExist(cachedTrashObjects[index].object) then
            createTargetBin(cachedTrashObjects[index].object, index)
        end
    else
        cachedTrashObjects[index] = { state = state }
    end
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `garbage_binbag` then return end
    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then return end
    binBagCreated()
end)