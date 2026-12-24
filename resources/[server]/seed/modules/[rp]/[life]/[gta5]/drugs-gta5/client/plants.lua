--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RegisterFontFile("BlenderProHeavy")
RegisterFontId("BlenderProHeavy")

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local properties = Modules.Get("properties-gta5")

local audio = Modules.Get('audio')

local rageMenu = Modules.Get('rage-menu')

local function playHarvestSound(coords)
    audio.CPlayUrlPos("plantHarvestSound", ('%s/client/sounds/leafs.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, coords, false)
end

local INFOS_BARS_WIDTH <const> = 350
local INFOS_BARS_HEIGHT <const> = 10
local INFOS_PANEL_WIDTH <const> = INFOS_BARS_WIDTH + 40
local LINE_HEIGHT <const> = 30

local currentTime = SEED.GetSvTime()
local closestPlant = nil
local isWateringPlant = false

local function canWaterPlant(plant)
    local plantModels = CFG.Plants[plant.type].model

    return not isWateringPlant
        and plant.model ~= plantModels[#plantModels]
        and currentTime - plant.lastWateredTime >= CFG.WateringCooldown
end

local function getPropertyPlant(plantId)
    local plants = m.GetPropertySeeds().plants
    for i = #plants, 1, -1 do
        local plant = plants[i]
        if plant.id == plantId then
            return plant
        end
    end
end

local function getPlantByEntityId(entityId)
    return m.GetPropertyPlantedSeeds().plants[entityId]
end

local function detectClosestPlant()
    m:Thread(function()
        local plants = m.GetPropertySeeds()?.plants
        if not plants then return end

        local closestCandidate = { plant = false, offAim = 0.0 }

        while properties.currentProperty do
            local newClosestPlant = nil
            local playerCoords = GetEntityCoords(CPlayer().Ped)
            local camCoords = GetGameplayCamCoord()
            local camDirection = Utils.Math.RotationToDirection(GetGameplayCamRot(2))

            for i = #plants, 1, -1 do
                local plant = plants[i]
                local distance = #(playerCoords - plant.coords)

                if distance < CFG.PlantRenderDistance then
                    local toPlant = plant.coords + vec3(0.0, 0.0, 0.5) - camCoords
                    local alongView = toPlant.x * camDirection.x + toPlant.y * camDirection.y + toPlant.z * camDirection.z
                    local offAim = #(toPlant - camDirection * alongView)

                    if alongView > 0 and (not newClosestPlant or offAim < newClosestPlant.offAim) then
                        closestCandidate.plant = plant
                        closestCandidate.offAim = offAim
                        newClosestPlant = closestCandidate
                    end
                end
            end

            closestPlant = newClosestPlant?.plant
            Wait(100)
        end

        closestPlant = nil
    end)
end

local function refreshCurrentTime()
    m:Thread(function()
        while properties.currentProperty do
            currentTime = SEED.GetSvTime()
            Wait(1000)
        end
    end)
end

function m.RenderPlantsInfos()
    refreshCurrentTime()
    detectClosestPlant()

    m:Thread(function()
        local centerOffsetX <const> = -INFOS_PANEL_WIDTH / 2
        local renderRect = function(x, ...) rageMenu.RenderRectangle(x + centerOffsetX, ...) end
        local renderText = function(text, x, ...) rageMenu.RenderText(text, x + centerOffsetX, ...) end

        local defaultProgressColorGreen = 200
        local defaultProgressColorRed = 0
        local lerpStep <const> = 0.005
        local step = 0.0
        local shouldLerpBackward = false

        local lerp = Utils.Math.Lerp


        local currentProperty = properties.currentProperty
        local bonus = 0
        if currentProperty.data.seedPlants.isCartel then
            bonus = CFG.PlantGrowthCartelBonus
        end

        while properties.currentProperty do
            if not closestPlant then
                goto continue
            end

            if not closestPlant.waterDecreaseProportion then
                local plantCfg = CFG.Plants[closestPlant.type]
                closestPlant:CalculateDecreases(plantCfg, currentTime)
                closestPlant:CalculateProgressPercentage(plantCfg)
            end

            do
                local progressWidth = INFOS_BARS_WIDTH * math.min(closestPlant.progressPercentage, 1)

                local waterWidth = INFOS_BARS_WIDTH - INFOS_BARS_WIDTH * closestPlant.waterDecreaseProportion
                local waterDecreaseInBonus = closestPlant.waterDecreaseInBonus

                local isIlluminated = closestPlant.illuminatedAmount > 0
                local lightWidth = isIlluminated and 350 or 0
                local lightDecreaseInBonus = closestPlant.lightDecreaseInBonus

                local progressionIsLocked = (waterDecreaseInBonus + lightDecreaseInBonus) <= -100

                local drawCoords = closestPlant.coords
                SetDrawOrigin(drawCoords.x, drawCoords.y, drawCoords.z + 1.5, 0)

                renderRect(0, 0, INFOS_PANEL_WIDTH, 200, 0, 0, 0, 170)

                local startProgressHeight = 20
                renderText(('%s'):format(i18n('progress')), 20, startProgressHeight, 4, 0.33, 255, 255, 255, 255, nil, true, true)

                local startProgressIconWidth = INFOS_BARS_WIDTH
                if waterDecreaseInBonus <= -50 then
                    renderText('💧', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                    renderText('❌', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                else
                    startProgressIconWidth -= 30
                    renderText(('+ %d%%'):format(waterDecreaseInBonus), startProgressIconWidth, startProgressHeight, 4, 0.3, 255, 255, 255, 255, nil, true, true)
                    startProgressIconWidth -= 20
                    renderText('💧', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                end

                startProgressIconWidth -= 15
                renderText(('/'), startProgressIconWidth, startProgressHeight, 4, 0.3, 255, 255, 255, 255, nil, true, true)
                startProgressIconWidth -= 25

                if lightDecreaseInBonus <= -50 then
                    renderText('🔆', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                    renderText('❌', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                else
                    renderText('🔆', startProgressIconWidth, startProgressHeight + 1, 21, 0.2, 255, 255, 255, 255, nil, true, true)
                end

                if bonus > 0 then
                    startProgressIconWidth -= 100
                    renderText(('+ %d%% (Cartel)'):format(bonus), startProgressIconWidth, startProgressHeight + 3.2, 4, 0.2, 255, 255, 255, 255, nil, true, true)
                end

                local progressColorGreen
                local progressColorRed
                if progressionIsLocked then
                    progressColorGreen = math.floor(lerp(defaultProgressColorGreen, 0, step))
                    progressColorRed = math.floor(lerp(defaultProgressColorRed, 200, step))
                    if step > 1 or step < 0 then
                        shouldLerpBackward = not shouldLerpBackward
                    end
                    step += lerpStep * (shouldLerpBackward and -1 or 1)
                else
                    progressColorGreen = 200
                    progressColorRed = 0
                    step = 0.0
                end

                startProgressHeight += LINE_HEIGHT
                renderRect(20, startProgressHeight, INFOS_BARS_WIDTH, INFOS_BARS_HEIGHT, 0, 70, 0, 200)
                renderRect(20, startProgressHeight, progressWidth, INFOS_BARS_HEIGHT, progressColorRed, progressColorGreen, 0, 200)

                startProgressHeight += INFOS_BARS_HEIGHT + 20
                renderText(('%s'):format(i18n('drugs_water')), 20, startProgressHeight, 4, 0.33, 255, 255, 255, 255, nil, true, true)
                startProgressHeight += LINE_HEIGHT
                renderRect(20, startProgressHeight, INFOS_BARS_WIDTH, INFOS_BARS_HEIGHT, 0, 70, 70, 200)
                renderRect(20, startProgressHeight, waterWidth, INFOS_BARS_HEIGHT, 0, 200, 200, 200)

                startProgressHeight += INFOS_BARS_HEIGHT + 20
                renderText(('%s'):format(i18n('light')), 20, startProgressHeight, 4, 0.33, 255, 255, 255, 255, nil, true, true)
                startProgressHeight += LINE_HEIGHT
                renderRect(20, startProgressHeight, INFOS_BARS_WIDTH, INFOS_BARS_HEIGHT, 70, 70, 0, 200)
                renderRect(20, startProgressHeight, lightWidth, INFOS_BARS_HEIGHT, 200, 200, 0, 200)

                ClearDrawOrigin()
            end

            :: continue ::
            Wait(0)
        end
    end)
end

function m.GetPlantModel(plantType, elapsedTime)
    local plantCfg = CFG.Plants[plantType]
    if not plantCfg then
        return nil
    end

    local models = plantCfg.model
    local duration = plantCfg.duration
    local plantStep = duration / #models

    for i = #models, 1, -1 do
        local plantModel = models[i]
        if elapsedTime >= plantStep * i then
            return plantModel
        end
    end

    return models[1]
end

function m.PlantSeed(plant, plantModel)
    local currentProperty = properties.currentProperty
    IO.Debug(("Planting seed model %s at coords %s"):format(plantModel, plant.coords))

    local plantObject = GAME.SpawnObject(plantModel, plant.coords)
    FreezeEntityPosition(plantObject, true)

    if not currentProperty.plantedSeeds then
        currentProperty.plantedSeeds = {
            plants = {},
            furnitures = {}
        }
    end

    local plantClass = SEED.Classes.DrugPlantClient(plant.id, plant.type, plantObject, plantModel, plant.coords,
            plant.startTime, plant.progress, plant.lastWateredTime, plant.illuminatedAmount)
    m.GetPropertyPlantedSeeds().plants[plantObject] = plantClass

    plantClass.prompt = GAME.AddPrompt3D({
        text = i18n("drugs_water_plant"),
        entity = plantObject,
        offset = vec3(0.0, 0.0, 0.5),
        distance = CFG.PlantRenderDistance,
        enabled = function()
            return canWaterPlant(plantClass)
        end,
        onInteract = function()
            TriggerEvent(m:EventFormatter("waterPlant"), { entity = plantClass.entityId })
        end
    })

    local plantsList = m.GetPropertySeeds().plants

    plantsList[#plantsList + 1] = plantClass

    return plantClass
end

function m.SetIlluminatedForPlantsId(plantsId, state)
    local amount = state and 1 or -1
    local plants = m.GetPropertySeeds().plants

    for i = #plants, 1, -1 do
        local plant = plants[i]
        if plantsId[plant.id] then
            plant.illuminatedAmount += amount

            local plantCfg = CFG.Plants[plant.type]
            if not plantCfg then
                goto continue
            end

            plant:CalculateDecreases(plantCfg, currentTime)

            :: continue ::
        end
    end
end

m:OnNet("tryPlantSeed", function(itemName, itemId)
    local currentProperty = properties.currentProperty
    if not currentProperty then
        GAME.Notification(i18n("drugs_must_be_in_property"))
        return
    end

    local seedPlantCfg = m.GetSeedPlant(itemName)
    if not seedPlantCfg then
        return
    end

    local plantType = seedPlantCfg.plant

    local plantCfg = CFG.Plants[plantType]
    local plantModel = plantCfg.model[1]

    local playerPed = CPlayer().Ped
    local plantCoords, forwardVector = m.GetFutureSeedCoords(playerPed)
    local playerCoords = CPlayer().Coords

    if currentProperty.data.extra.interiorId == "lab_plant" then
        for i = 1, #m.labPlantDeadZones do
            local deadZone = m.labPlantDeadZones[i]
            if deadZone:isPointInside(plantCoords) then
                GAME.Notification(i18n("drugs_cant_plant_here"))
                return
            end
        end
    end

    local haveGround, groundZ = GetGroundZFor_3dCoord(plantCoords.x, plantCoords.y, plantCoords.z, false)

    if
        not haveGround
        or not m.CanPlaceObjectInProperty(plantCoords, properties.currentProperty)
        or (playerCoords.z - groundZ) > 3
    then
        GAME.RequestAnimDict("anim_heist@hs3f@ig1_hack_keypad@male@")
        TaskPlayAnim(playerPed, "anim_heist@hs3f@ig1_hack_keypad@male@", "fail_react", 8.0, 8.0, -1, 1.0, false, false, false)
        Wait(2000)
        ClearPedTasks(playerPed)
        GAME.Notification(i18n("drugs_cant_plant_here"))
        return
    end

    m:TriggerServerCallback("plantSeed", function(data)
        local err = data.err
        if err then
            local errorLabel = m.GetErrorMessage(err)
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        TaskStartScenarioInPlace(playerPed, "WORLD_HUMAN_GARDENER_PLANT", -1, false)
        Wait(CFG.PlantAnimationDuration)
        ClearPedTasks(playerPed)

        m.PlantSeed(data.plant, plantModel)
    end, itemName, itemId, forwardVector, groundZ)
end)

m:OnNet("seedPlanted", function(plant, plantModel)
    m.PlantSeed(plant, plantModel)
end)

m:OnNet("wateringPlant", function(plantId)
    local plant = getPropertyPlant(plantId)
    if not plant then
        IO.Debug(("Tried to access a non-existing plant. Action: GET WATERING, entityId: %s"):format(plantId))
        return
    end

    plant.lastWateredTime = currentTime
    plant:CalculateDecreases(CFG.Plants[plant.type], currentTime)
end)

AddEventHandler(m:EventFormatter("waterPlant"), function(data)
    local entityId = data.entity
    local plant = getPlantByEntityId(entityId)
    if not plant then
        IO.Debug(("Tried to access a non-existing plant. Action: WATERING, entityId: %s"):format(entityId))
        return
    end

    isWateringPlant = true
    m:TriggerServerCallback("tryToWaterPlant",function(err)
        if err then
            isWateringPlant = false
            local errorLabel = m.GetErrorMessage(err)
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        local playerPed = CPlayer().Ped
        local wasPlayerFrozen = IsEntityPositionFrozen(playerPed)
        local wereAnimationsBlocked = CPlayer.GetFlag(E.PlayerFlags.BlockAnimations)

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
        FreezeEntityPosition(playerPed, true)

        local freeAnimDict = m.PlayDrugAnimation(playerPed, "bz@watercan@animation", "bz_watercan", CFG.WateringAnimationDuration, rageE.AF.LOOPING | rageE.AF.UPPERBODY)
        freeAnimDict()

        Wait(CFG.WateringAnimationDuration)

        ClearPedTasks(playerPed)
        if not wasPlayerFrozen then
            FreezeEntityPosition(playerPed, false)
        end
        if not wereAnimationsBlocked then
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        end

        plant.lastWateredTime = currentTime
        plant:CalculateDecreases(CFG.Plants[plant.type], currentTime)
        isWateringPlant = false
    end, plant.id)
end)

m:OnNet("harvestingPlant", function(plantId)
    local plant = getPropertyPlant(plantId)
    if not plant then
        IO.Debug(("Tried to access a non-existing plant. Action: GET REMOVING, entityId: %s"):format(plantId))
        return
    end

    local plantEntity = plant.entityId
    m.GetPropertyPlantedSeeds().plants[plantEntity] = nil
    local plants = m.GetPropertySeeds().plants
    for i = #plants, 1, -1 do
        if plants[i].id == plantId then
            playHarvestSound(plant.coords)
            plant:Destroy()
            table.remove(plants, i)
            break
        end
    end
end)

m:OnNet("removeAllDrugPlants", function()
    m.GetPropertyPlantedSeeds().plants = {}
    local plants = m.GetPropertySeeds().plants
    local plantsAmount = #plants
    for i = #plants, 1, -1 do
        local plant = plants[i]
        plant:Destroy()
    end

    m.GetPropertySeeds().plants = {}

    GAME.Notification(i18nU("success_remove_all_drug_plants", plantsAmount))
end)

AddEventHandler(m:EventFormatter("harvestPlant"), function(data)
    local entityId = data.entity
    local plant = getPlantByEntityId(entityId)
    if not plant then
        IO.Debug(("Tried to access a non-existing plant. Action: HARVEST, entityId: %s"):format(entityId))
        return
    end

    m:TriggerServerCallback("tryToHarvestPlant", function(err)
        if err then
            local errorLabel = m.GetErrorMessage(err)
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        local playerPed = CPlayer().Ped
        playHarvestSound(plant.coords)

        local freeAnimDict = m.PlayDrugAnimation(playerPed, "anim@gangops@facility@servers@bodysearch@", "player_search", CFG.WateringAnimationDuration, rageE.AF.LOOPING | rageE.AF.TURN_OFF_COLLISION)
        freeAnimDict()
        Wait(5000)
        ClearPedTasks(playerPed)

        m.GetPropertyPlantedSeeds().plants[entityId] = nil
        local plants = m.GetPropertySeeds().plants
        for i = #plants, 1, -1 do
            if plants[i].entityId == entityId then
                table.remove(plants, i)
                break
            end
        end

        plant:Destroy()
    end, plant.id)
end)

AddEventHandler(m:EventFormatter("destroyPlant"), function(data)
    local entityId = data.entity
    local plant = getPlantByEntityId(entityId)
    if not plant then
        IO.Debug(("Tried to access a non-existing plant. Action: DESTROY, entityId: %s"):format(entityId))
        return
    end

    m:TriggerServerCallback("tryToDestroyPlant", function(err)
        if err then
            local errorLabel = m.GetErrorMessage(err)
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        local playerPed = CPlayer().Ped
        playHarvestSound(plant.coords)

        local freeAnimDict = m.PlayDrugAnimation(playerPed, "anim@gangops@facility@servers@bodysearch@", "player_search", CFG.WateringAnimationDuration, 1)
        freeAnimDict()
        Wait(5000)
        ClearPedTasks(playerPed)

        m.GetPropertyPlantedSeeds().plants[entityId] = nil
        local plants = m.GetPropertySeeds().plants
        for i = #plants, 1, -1 do
            if plants[i].entityId == entityId then
                table.remove(plants, i)
                break
            end
        end

        plant:Destroy()
    end, plant.id)
end)

function m.AnalysePlantsGrowth()
    m:Thread(function()
        local synchronisationWait = m.GetPropertySeeds()?.nextCheckTimeleft or 0
        Wait(synchronisationWait)

        local plants =  m.GetPropertySeeds()?.plants
        if not plants then return end

        local currentProperty = properties.currentProperty
        local bonus = 0
        if currentProperty.data.seedPlants.isCartel then
            bonus = CFG.PlantGrowthCartelBonus
        end

        while properties.currentProperty do
            if properties.currentProperty ~= currentProperty then
                break
            end

            for i = #plants, 1, -1 do
                local plant = plants[i]
                local plantCfg = CFG.Plants[plant.type]
                if not plantCfg then
                    IO.Debug(("Plant type [%s] not found for plant %s on property %s"):format(plant.type, plant.id, plant.propertyId))
                    goto continue
                end

                if plant.progress >= plantCfg.duration then
                    goto continue
                end

                plant:Tick(plantCfg, currentTime, bonus)
                local model = m.GetPlantModel(plant.type, plant.progress)
                if plant.model ~= model then
                    plant.model = model

                    GAME.DeleteEntity(plant.entityId)
                    m.GetPropertyPlantedSeeds().plants[plant.entityId] = nil

                    local plantObject = GAME.SpawnObject(model, plant.coords)
                    plant.entityId = plantObject
                    plant.prompt.entity = plantObject
                    m.GetPropertyPlantedSeeds().plants[plantObject] = plant

                    FreezeEntityPosition(plantObject, true)
                end

                :: continue ::
            end

            Wait(m.CHECK_INTERVAL)
        end
    end)
end
