--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local target = Modules.Get("target")
local properties = Modules.Get("properties-gta5")
local polyZone = Modules.Get('polyzone')
local worldEditorMod = Modules.Get('world-editor')

m.labPlantDeadZones = {}

local function getPackingBagByEntity(entityId)
    local furnitures = m.GetPropertySeeds().furnitures

    for i = #furnitures, 1, -1 do
        local furnitureData = furnitures[i]
        local furnitureCfg = CFG.Furnitures[furnitureData.itemName]

        if furnitureCfg and furnitureCfg.type == m.FurnitureType.COCA_PACKING_BAG and furnitureData.entityId == entityId then
            return furnitureData
        end
    end

    return nil
end

properties:On("propertyEntered", function(currentProperty)
    local seedPlants = currentProperty.data.seedPlants
    if not seedPlants then
        seedPlants = {
            plants = {},
            furnitures = {}
        }

        currentProperty.data.seedPlants = seedPlants
    end

    local plants = seedPlants.plants
    seedPlants.plants = {}

    for i = 1, #plants do
        local plant = plants[i]
        local plantModel = m.GetPlantModel(plant.type, plant.progress)
        m.PlantSeed(plant, plantModel)
    end

    for i = 1, #seedPlants.furnitures do
        m.PlaceDrugFurniture(seedPlants.furnitures[i])
    end

    m.RenderPlantsInfos()
    m.StartFurnituresRenderTick()
    m.AnalysePlantsGrowth()
end)

properties:On("propertyLeft", function(currentProperty)
    local seedPlants = currentProperty?.data?.seedPlants
    if not seedPlants then
        return
    end

    local plants = seedPlants.plants
    if plants then
        for i = #plants, 1, -1 do
            GAME.DeleteEntity(plants[i].entityId)
            plants[i].prompt:Remove()
        end
    end

    local furnitures = seedPlants.furnitures
    if furnitures then
        for i = #furnitures, 1, -1 do
            GAME.DeleteEntity(furnitures[i].entityId)
        end
    end
end)

m:OnNet("testDrugQuality", function(quality)
    local duration <const> = 5000
    local freeAnimDict = m.PlayDrugAnimation(CPlayer().Ped, "anim@scripted@npc@freemode@ig1_cook_lab@acid_sheets@", "idle_04", duration, 1)
    freeAnimDict()

    Wait(duration)
    GAME.Notification(i18n("drugs_quality", quality), nil, nil, nil, true)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `seedplant_watering_can` then return end

    local ptfx = GAME.StartParticleFx('core', 'ent_sht_water', true, netAttachedEntity.handle, vec3(0.35, 0.0, 0.25), vec3(0.0, 0.0, 0.0), 2.0)
    SetParticleFxLoopedEvolution(ptfx, 'power', 1.0, false)
end)

local registeredTargets = {}

local function addTargetModels(models, distance)
    local modelTarget = target.Model(models, { distance = distance })
    registeredTargets[#registeredTargets + 1] = modelTarget

    return modelTarget
end

local function addEventOption(modelTarget, label, icon, eventName)
    return modelTarget:AddOption(label, icon):on("select", function(ctx)
        TriggerEvent(m:EventFormatter(eventName), { entity = ctx.entity, hitCoords = ctx.coords })
    end)
end

local function refreshTargetModels()
    for i = #registeredTargets, 1, -1 do
        registeredTargets[i]:Destroy()
    end

    table.wipe(registeredTargets)

    for _, plantData in pairs(CFG.Plants or {}) do
        local modelsLength = #plantData.model

        for i = 1, modelsLength - 1 do
            local plantTarget = addTargetModels(plantData.model[i], 1.5)

            addEventOption(plantTarget, i18n("destroy"), "trash-2", "destroyPlant")
        end

        local lastPlantTarget = addTargetModels(plantData.model[modelsLength], 1.5)

        addEventOption(lastPlantTarget, i18n("harvest"), "sprout", "harvestPlant")
        addEventOption(lastPlantTarget, i18n("destroy"), "trash-2", "destroyPlant")
    end

    for _, furnitureCfg in pairs(CFG.Furnitures or {}) do
        local furnitureModels = { furnitureCfg.model }
        if furnitureCfg.secondaryModel then
            furnitureModels[2] = furnitureCfg.secondaryModel
        end

        local furnitureTarget = addTargetModels(furnitureModels, 1.5)

        addEventOption(furnitureTarget, i18n("store"), "package", "tidyUpSeedFurniture")

        if furnitureCfg.type == m.FurnitureType.COCA_PACKING_BAG then
            addEventOption(furnitureTarget, i18n("drugs_add_coca_leaves"), "leaf", "addBagCocaLeafs")
                :ShowWhen(function(ctx)
                    local packingBag = getPackingBagByEntity(ctx.entity)
                    if packingBag and packingBag.extra.leafAmount and packingBag.extra.leafAmount >= CFG.CocaLeafLimitPerBag then
                        return false
                    end

                    return true
                end)

            addEventOption(furnitureTarget, i18n("drugs_pack_coca_leaves"), "leaf", "transformBagCocaLeafs")
                :ShowWhen(function(ctx)
                    local packingBag = getPackingBagByEntity(ctx.entity)
                    if not packingBag or not packingBag.extra.leafAmount or packingBag.extra.leafAmount < CFG.CocaLeafLimitPerBag then
                        return false
                    end

                    return true
                end)
        end
    end
end

local function refreshLabPlantDeadZones()
    for i = #m.labPlantDeadZones, 1, -1 do
        m.labPlantDeadZones[i]:destroy()
        m.labPlantDeadZones[i] = nil
    end

    for _, deadZone in ipairs(CFG.LabPlantInteriorDeadZonesCoords or {}) do
        local points = deadZone.points or deadZone
        if #points >= 3 then
            m.labPlantDeadZones[#m.labPlantDeadZones + 1] = polyZone.PolyZone:Create(points, {})
        end
    end
end

m:On('settingsInit', function()
    refreshTargetModels()
    refreshLabPlantDeadZones()
end)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Plants', 'Furnitures') then
        refreshTargetModels()
    end

    if worldEditorMod.HasSettingChanged(changed, 'LabPlantInteriorDeadZonesCoords') then
        refreshLabPlantDeadZones()
    end
end)