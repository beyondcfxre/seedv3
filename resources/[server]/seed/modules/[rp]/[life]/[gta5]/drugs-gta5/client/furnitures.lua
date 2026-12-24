--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local properties = Modules.Get("properties-gta5")

local audio = Modules.Get('audio')

local function playNeonLightSound(coords)
    audio.CPlayUrlPos("furniture_neon_light", ('%s/client/sounds/neon.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, coords, false)
end

local function handleError(err)
    if err then
        local errorLabel = m.GetErrorMessage(err)
        if errorLabel then
            GAME.Notification(errorLabel)
        end

        return false
    end

    return true
end

function m.PlaceDrugFurniture(furniture, fromClient)
    local furnitureCfg = CFG.Furnitures[furniture.itemName]
    if not furnitureCfg then
        return
    end

    local furnitureModel = furnitureCfg.model

    if furnitureCfg.type == m.FurnitureType.COCA_PACKING_BAG then
        local leafAmount = furniture.extra.leafAmount or 0

        if leafAmount >= CFG.CocaLeafLimitPerBag then
            furnitureModel = furnitureCfg.secondaryModel
        end
    end

    local furnitureCoords = furniture.coords
    local plantedSeeds = m.GetPropertyPlantedSeeds()
    local seedsPlantsFurnitures = m.GetPropertySeeds().furnitures

    IO.Debug(("Placing seed furniture model %s at coords %s"):format(furnitureModel, furnitureCoords))
    local furnitureObject = GAME.SpawnObject(furnitureModel, furnitureCoords)
    SetEntityHeading(furnitureObject, CPlayer().Heading)
    FreezeEntityPosition(furnitureObject, true)
    furniture.entityId = furnitureObject

    plantedSeeds.furnitures[furnitureObject] = furniture
    if fromClient then
        seedsPlantsFurnitures[#seedsPlantsFurnitures + 1] = furniture
    end
end

function m.StartFurnituresRenderTick()
    m:Thread(function()
        local cocaLeafLimit <const> = CFG.CocaLeafLimitPerBag
        local textColor <const> = { 255, 255, 255, 255 }

        while properties.currentProperty do
            local furnitures = m.GetPropertySeeds().furnitures

            for i = #furnitures, 1, -1 do
                local furnitureData = furnitures[i]
                local furnitureCfg = CFG.Furnitures[furnitureData.itemName]
                if not furnitureCfg then
                    goto continue
                end

                if furnitureCfg.type == m.FurnitureType.LIGHT then
                    local furnitureCoords = furnitureData.coords
                    DrawSpotLight(furnitureCoords.x, furnitureCoords.y, furnitureCoords.z + 1.0, 0.0, 0.0, furnitureCoords.z, 20, 0, 255, 50.0, 300.0, 1.0, furnitureCfg.radius * 1.5, 0.0)
                elseif furnitureCfg.type == m.FurnitureType.COCA_PACKING_BAG then
                    local leafAmount <const> = furnitureData.extra.leafAmount or 0
                    local text <const> = i18n(leafAmount < cocaLeafLimit and 'drugs_leaves_count_ok' or 'drugs_leaves_count_full', leafAmount, cocaLeafLimit)

                    GAME.DrawText3D(text, furnitureData.coords, 0.7, 4,  textColor, true, false)
                end

                :: continue ::
            end

            Wait(0)
        end
    end)
end

m:OnNet("tryPlaceDrugFurniture", function(itemName, itemId)
    if not properties.currentProperty then
        GAME.Notification(i18n("drugs_must_be_in_property"))
        return
    end

    local furnitureCfg = CFG.Furnitures[itemName]
    local furnitureModel = furnitureCfg.model

    local playerPed = CPlayer().Ped
    local furnitureCoords, forwardVector = m.GetFutureSeedCoords(playerPed)

    local haveGround, groundZ = GetGroundZFor_3dCoord(furnitureCoords.x, furnitureCoords.y, furnitureCoords.z, false)

    if not haveGround or not m.CanPlaceObjectInProperty(furnitureCoords, properties.currentProperty) then
        GAME.RequestAnimDict("anim_heist@hs3f@ig1_hack_keypad@male@")
        TaskPlayAnim(playerPed, "anim_heist@hs3f@ig1_hack_keypad@male@", "fail_react", 8.0, 8.0, -1, 1.0, false, false, false)
        Wait(2000)
        ClearPedTasks(playerPed)
        GAME.Notification(i18n("drugs_cant_place_here"))
        return
    end

    m:TriggerServerCallback("placeFurniture", function(data)
        if not handleError(data.err) then
            return
        end

        local freeAnimDict = m.PlayDrugAnimation(playerPed, "anim@gangops@facility@servers@bodysearch@", "player_search", CFG.FurnitureAnimationDuration, rageE.AF.LOOPING | rageE.AF.TURN_OFF_COLLISION)
        freeAnimDict()
        Wait(CFG.FurnitureAnimationDuration)
        ClearPedTasks(playerPed)

        local furniture = data.furniture

        if furnitureCfg.type == m.FurnitureType.LIGHT then
            playNeonLightSound(furniture.coords)
            m.SetIlluminatedForPlantsId(data.plantsAffected, true)
        end

        m.PlaceDrugFurniture(furniture, true)
    end, itemName, itemId, forwardVector, groundZ)
end)

m:OnNet("drugFurniturePlaced", function(furniture, plantsAffected)
    Wait(CFG.FurnitureAnimationDuration)
    playNeonLightSound(furniture.coords)
    m.PlaceDrugFurniture(furniture, true)
    m.SetIlluminatedForPlantsId(plantsAffected, true)
end)

m:OnNet("removeSeedFurniture", function(furnitureId, plantsAffected)
    local furnitures = m.GetPropertySeeds().furnitures
    local furnituresMap = m.GetPropertyPlantedSeeds().furnitures

    for i = #furnitures, 1, -1 do
        local furnitureData = furnitures[i]

        if furnitureData.id == furnitureId then
            local entityId = furnitureData.entityId

            GAME.DeleteEntity(entityId)

            furnituresMap[entityId] = nil
            table.remove(furnitures, i)

            m.SetIlluminatedForPlantsId(plantsAffected, false)

            break
        end
    end
end)

m:OnNet("updateSeedFurnitureExtra", function(furnitureId, key, value)
    local furnitures = m.GetPropertySeeds().furnitures

    for i = #furnitures, 1, -1 do
        local furnitureData = furnitures[i]

        if furnitureData.id == furnitureId then
            furnitureData.extra[key] = value
            m:Emit('furnitureExtraUpdated', furnitureData, key, value)
            break
        end
    end
end)

m:On('furnitureExtraUpdated', function(furnitureData, key, value)
    if key ~= 'leafAmount' then
        return
    end

    local furnitureCfg = CFG.Furnitures[furnitureData.itemName]
    if not furnitureCfg then
        return
    end

    local oldFurnitureObject = furnitureData.entityId
    local bagHeading = GetEntityHeading(oldFurnitureObject)
    GAME.DeleteEntity(oldFurnitureObject)

    local model <const> = value >= CFG.CocaLeafLimitPerBag and furnitureCfg.secondaryModel or furnitureCfg.model
    local furnitureObject = GAME.SpawnObject(model, furnitureData.coords)
    SetEntityHeading(furnitureObject, bagHeading)
    FreezeEntityPosition(furnitureObject, true)

    furnitureData.entityId = furnitureObject

    local plantedSeeds = m.GetPropertyPlantedSeeds()
    local oldFurnitureObjectData = plantedSeeds.furnitures[oldFurnitureObject]
    plantedSeeds.furnitures[oldFurnitureObject] = nil
    plantedSeeds.furnitures[furnitureObject] = oldFurnitureObjectData
end)

AddEventHandler(m:EventFormatter("tidyUpSeedFurniture"), function(data)
    local entityId = data.entity
    local furniture = m.GetPropertyPlantedSeeds().furnitures[entityId]
    if not furniture then
        IO.Debug(("Tried to access a non-existing furniture. Action: TIDYUP, entityId: %s"):format(entityId))
        return
    end

    m:TriggerServerCallback("tryToTidyUpDrugFurniture", function(cbData)
        if not handleError(cbData.err) then
            return
        end

        local playerPed = CPlayer().Ped
        local freeAnimDict = m.PlayDrugAnimation(playerPed, "anim@gangops@facility@servers@bodysearch@", "player_search", CFG.WateringAnimationDuration, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
        freeAnimDict()
        Wait(CFG.WateringAnimationDuration)
        ClearPedTasks(playerPed)

        GAME.DeleteEntity(entityId)
        m.SetIlluminatedForPlantsId(cbData.plantsAffected, false)
        m.GetPropertyPlantedSeeds().furnitures[entityId] = nil

        local furnitures = m.GetPropertySeeds().furnitures
        for i = #furnitures, 1, -1 do
            if furnitures[i].entityId == entityId then
                table.remove(furnitures, i)
                break
            end
        end
    end, furniture.itemName, furniture.coords)
end)

AddEventHandler(m:EventFormatter("addBagCocaLeafs"), function(data)
    local entityId = data.entity
    local furniture = m.GetPropertyPlantedSeeds().furnitures[entityId]
    if not furniture then
        IO.Debug(("Tried to access a non-existing furniture. Action: ADD_COCA_LEAFS, entityId: %s"):format(entityId))
        return
    end

    m:TriggerServerCallback("addBagCocaLeafs", function(cbData)
        if not handleError(cbData.err) then
            return
        end

        local playerPed = CPlayer().Ped
        local animDuration <const> = cbData.leafAmount * CFG.CocaLeafAdditionAnimDuration

        SEED.Classes.ProgressBar(i18n('drugs_adding_leaves'), animDuration):on('done', function()
            ClearPedTasks(playerPed)
            GAME.Notification(i18n('drugs_leaves_added', cbData.leafAmount))
        end)

        local freeAnimDict = m.PlayDrugAnimation(playerPed, 'anim@heists@money_grab@duffel', 'loop', -1, rageE.AF.LOOPING | rageE.AF.HIDE_WEAPON)
        freeAnimDict()
    end, furniture.itemName, furniture.coords)
end)

AddEventHandler(m:EventFormatter("transformBagCocaLeafs"), function(data)
    local entityId = data.entity
    local furniture = m.GetPropertyPlantedSeeds().furnitures[entityId]
    if not furniture then
        IO.Debug(("Tried to access a non-existing furniture. Action: TRANSFORM_COCA_LEAFS, entityId: %s"):format(entityId))
        return
    end

    m:TriggerServerCallback("transformBagCocaLeafs", function(cbData)
        if not handleError(cbData.err) then
            return
        end

        local playerPed = CPlayer().Ped
        local animDuration <const> = CFG.CocaLeafsTransformAnimDuration

        SEED.Classes.ProgressBar(i18n('drugs_packing_leaves'), animDuration):on('done', function()
            ClearPedTasks(playerPed)
            GAME.Notification(i18n('drugs_got_coca_paste'))
        end)

        local freeAnimDict = m.PlayDrugAnimation(playerPed, 'anim@heists@money_grab@duffel', 'loop', -1, rageE.AF.LOOPING | rageE.AF.HIDE_WEAPON)
        freeAnimDict()
    end, furniture.itemName, furniture.coords)
end)