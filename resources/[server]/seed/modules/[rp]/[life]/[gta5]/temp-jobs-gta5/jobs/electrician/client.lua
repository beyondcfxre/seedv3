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

local worldEditorMod = Modules.Get('world-editor')

local REPAIR_LABEL <const> = 'Réparer'

local removedBoxesIds = {}

local isRepairing = false
local currentObject = nil
local currentPromise = nil
local isSearchActive = false
local lastSearch = 0

local frame = nil

local function ensureFrame()
    if frame then
        return
    end

    local p = promise.new()
    frame = SEED.AddFrame('temp-jobs-gta5', ("%s/jobs/electrician/ui/index.html"):format(m:GetCfxNuiPath()), false)

    frame:once('load', function()
        p:resolve()
    end)

    frame:on('message', function(data, cb)
        if data.action == 'minigameDone' then
            if currentPromise then
                currentPromise:resolve()
            end
        end

        cb({})
    end)

    Citizen.Await(p)
end

local function startObjectRoute(object)
    GAME.SetGpsMultiRoute({ GetEntityCoords(object) }, 9)
end

local function createBoxBlip(coords)
    local blip = GAME.RegisterBlip(coords)
    local blipCFG = CFG.BoxBlip

    blip:SetSprite(blipCFG.sprite)
    blip:SetScale(blipCFG.scale)
    blip:SetColour(blipCFG.colour)
    blip:SetName(blipCFG.name)
    blip:Init()

    return blip
end

local function clearMission()
    GAME.ClearGpsMultiRoute()

    if currentObject then
        currentObject.blip:Remove()

        if currentObject.target then
            currentObject.target:Destroy()
        end

        currentObject = nil
    end
end

local function showMinigame()
    GAME.HelpText(i18n('repair_electric_box'), 5000)

    currentPromise = promise.new()

    DisplayRadar(false)
    ensureFrame()
    frame:Show()
    frame:Focus(true, false)

    Citizen.Await(currentPromise)

    DisplayRadar(true)
    frame:Hide()
    frame:Unfocus()

    currentPromise = nil
end

local function repairElectricBox(object)
    if isRepairing then return end
    isRepairing = true

    currentObject.target:Destroy()

    local playerPed = CPlayer().Ped
    local dict <const> = 'amb@prop_human_bum_bin@base'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskTurnPedToFaceEntity(sequenceId, object, 0)
        TaskPlayAnim(sequenceId, dict, 'base', 8.0, -8.0, -1, 1)
    end, 1)

    freeAnimDict()
    showMinigame()

    ClearPedTasks(playerPed)

    local objectCoords = GetEntityCoords(object)
    m:EmitServer('electrician:repairElectricBox', Utils.CoordsToUniqueId(objectCoords.x, objectCoords.y, objectCoords.z))

    clearMission()
    isRepairing = false
end

local function setupBox(object)
    local blip = createBoxBlip(GetEntityCoords(object))
    startObjectRoute(object)

    return blip
end

local function getCurrentBoxObject()
    local c = currentObject.coords
    local object = GetClosestObjectOfType(c.x, c.y, c.z, 1.5, currentObject.model, false, false, false)
    return object ~= 0 and object or -1
end

local function getBoxPromptOffset(box)
    local min <const>, max <const> = GetModelDimensions(GetEntityModel(box))
    return (min + max) / 2
end

local function handleCurrentObjectTarget()
    SEED.Thread(function()
        while currentObject do
            local boxObject = getCurrentBoxObject()

            if boxObject ~= -1 and boxObject ~= currentObject.handle then
                local boxTarget = target.Entity(boxObject, { distance = 2.0, mode = 'prompt', promptOffset = getBoxPromptOffset })

                boxTarget:AddOption(REPAIR_LABEL, 'toolbox'):on('select', function(ctx)
                    repairElectricBox(ctx.entity)
                end)

                currentObject.handle = boxObject
                currentObject.target = boxTarget
            end

            Wait(2500)
        end
    end)
end

local function startElectricBoxSearch()
    if isSearchActive then
        return
    end

    isSearchActive = true
    GAME.LoadingPrompt(i18n('searching_for_electric_boxes'), rageE.LoadingIconSymbols.LOADING_ICON_STAR)

    m:ThreadNow(function()
        while isSearchActive do
            local timeNow = GetGameTimer()

            if timeNow - lastSearch > 5000 then
                lastSearch = timeNow

                local p = promise.new()

                m:TriggerServerCallback('electrician:getOccupiedBoxes', function(occupiedBoxes)
                    p:resolve(occupiedBoxes)
                end)

                local occupiedBoxes = Citizen.Await(p)
                local objects = SEED.GetStaticObjects(4000, CPlayer().Coords)

                for i = 1, #objects do
                    local object = objects[i]
                    local objectModel = GetEntityModel(object)

                    if m.IsValidElectricBoxModel(objectModel) then
                        local objectCoords = GetEntityCoords(object)
                        local boxUniqueId = Utils.CoordsToUniqueId(objectCoords.x, objectCoords.y, objectCoords.z)

                        if not occupiedBoxes[boxUniqueId] and not removedBoxesIds[boxUniqueId] then
                            GAME.Notification(i18n('found_available_electric_box'))
                            GAME.LoadingPromptHide()

                            currentObject = { model = objectModel, blip = setupBox(object), coords = objectCoords, uniqueId = boxUniqueId }
                            m:EmitServer('electrician:electricBoxSelected', boxUniqueId)

                            handleCurrentObjectTarget()

                            isSearchActive = false
                            return
                        end
                    end
                end
            end

            Wait(5000)
        end
    end)
end

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'electrician' then return end

    GAME.MissionText(i18n('press_to_search_for_electric_box', 'context_secondary'), 15000)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'electrician' then return end
    if not currentObject then return end

    clearMission()
end)

m:OnNet('electrician:tookTooLong', function()
    GAME.Notification(i18n('too_long_to_repair_elec_box'))
    clearMission()
end)

GAME.GetControl('context_secondary'):on('pressed', function()
    if m.GetActiveTempJobId() ~= 'electrician' then return end

    if currentObject then
        GAME.Notification(i18n('already_got_box_to_repair'))
        return
    end

    if not isSearchActive then
        startElectricBoxSearch()
    else
        isSearchActive = false
        GAME.LoadingPromptHide()
        GAME.Notification(i18n('electric_boxes_search_cancelled'))
    end
end)

local function indexRemovedBoxes()
    table.wipe(removedBoxesIds)

    for i = 1, #(CFG.RemovedBoxes or {}) do
        local coords = CFG.RemovedBoxes[i].coords
        removedBoxesIds[Utils.CoordsToUniqueId(coords.x, coords.y, coords.z)] = true
    end
end

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'RemovedBoxes') then
        indexRemovedBoxes()
    end
end)

m:On('settingsInit', function()
    indexRemovedBoxes()

    while true do
        local coords = CPlayer().Coords
        if SEED.ShouldRescanObjects('electricBoxes', coords, 5.0, 6000) then
            local objects = SEED.GetStaticObjects(4000, coords)
            for i = 1, #objects do
                local object = objects[i]
                local objectModel = GetEntityModel(object)

                if not m.IsValidElectricBoxModel(objectModel) then
                    goto skip
                end

                if not IsEntityPositionFrozen(object) then
                    FreezeEntityPosition(object, true)
                end

                ::skip::
            end
        end

        Wait(3000)
    end
end)
