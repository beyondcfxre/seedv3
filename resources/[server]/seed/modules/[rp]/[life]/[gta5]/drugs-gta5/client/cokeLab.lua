--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local properties = Modules.Get('properties-gta5')

local rageMenu = Modules.Get('rage-menu')

local cokeLabSpotsLen = 0
local closestCokeSpotIndex, closestCokeSpotIndexStr = nil, nil
local isAddingIngredient = false

local spotObjects = {}
local labSpotTargets = {}

local function deleteSpotObject(spotIndex)
    local object = spotObjects[spotIndex]

    if object then
        GAME.DeleteEntity(object)
        spotObjects[spotIndex] = nil
    end
end

local function transformCocaPaste(labSpot, spotIndex)
    local playerPed = CPlayer().Ped

    GAME.TurnTo(playerPed, labSpot.coords, { timeout = 5000 })

    m:TriggerServerCallback('coke:transformPaste', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        local dict <const> = 'anim@gangops@morgue@table@'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'player_search', 8.0, -8.0, CFG.InitCokeSpotDuration, rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
        freeAnimDict()
    end, spotIndex)
end

local function getModelByProgress(progress)
    local steps = {}

    for key, entry in pairs(CFG.CokeModelsPerProgress or {}) do
        if type(entry) == 'table' and entry.model then
            steps[#steps + 1] = { progress = tonumber(entry.progress) or 0, model = entry.model }
        elseif tonumber(key) then
            steps[#steps + 1] = { progress = tonumber(key), model = entry }
        end
    end

    table.sort(steps, function(a, b)
        return a.progress < b.progress
    end)

    local lastModel = steps[1] and steps[1].model or `prop_coke_block_half_b`

    for i = 1, #steps do
        if progress >= steps[i].progress then
            lastModel = steps[i].model
        end
    end

    return lastModel
end

local function spawnSpotObject(spotIndex, cfgCokeSpot, progress)
    local object = GAME.SpawnObject(getModelByProgress(progress), cfgCokeSpot.coords)

    FreezeEntityPosition(object, true)
    SetEntityCollision(object, false, false)

    spotObjects[spotIndex] = object
end

local function initCokeSpot(interiorId, spotIndex, spot)
    local cfgCokeSpots = m.GetCokeLabSpots(interiorId)
    if not cfgCokeSpots then return end

    local cfgCokeSpot = cfgCokeSpots[spotIndex]
    if not cfgCokeSpot then return end

    spawnSpotObject(spotIndex, cfgCokeSpot, spot.progress)
end

local function resetClosestCokeSpot()
    closestCokeSpotIndex = nil
    closestCokeSpotIndexStr = nil
end

local function detectClosestCokeSpot(cokeSpots)
    m:Thread(function()
        local minRadius <const> = 1.0

        while properties.currentProperty do
            local playerCoords = CPlayer().Coords

            for spotIndex in pairs(properties.currentProperty.data.cokeSpots) do
                local spotIndexNbr = tonumber(spotIndex)
                local distance = #(cokeSpots[spotIndexNbr].coords - playerCoords)

                if distance < minRadius then
                    closestCokeSpotIndex = spotIndexNbr
                    closestCokeSpotIndexStr = spotIndex
                end
            end

            if closestCokeSpotIndex then
                if #(playerCoords - cokeSpots[closestCokeSpotIndex].coords) > minRadius then
                    resetClosestCokeSpot()
                end
            end

            Wait(500)
        end

        closestCokeSpotIndex = nil
    end)
end

local function renderCokeSpotsInfos()
    local cfgCokeSpots = m.GetCokeLabSpots(properties.currentProperty.interiorCfg.interiorId)
    detectClosestCokeSpot(cfgCokeSpots)

    m:Thread(function()
        local renderRect <const> = rageMenu.RenderRectangle
        local renderText <const> = rageMenu.RenderText

        local rectHeight <const> = 127
        local rectWidth <const> = 270

        local barHeight <const> = 10
        local barWidth <const> = (rectWidth * 85) / 100

        local progressBgColor <const> = { 150, 150, 150 }
        local progressColor <const> = { 255, 255, 255 }
        local etherBgColor <const> = { 0, 98, 170 }
        local etherColor <const> = { 28, 159, 255 }
        local acidBgColor <const> = { 184, 171, 0 }
        local acidColor <const> = { 233, 218, 19 }

        local lastY = 0

        local function renderBarInfo(name, width, bgColor, contentColor)
            local x = (rectWidth - barWidth) / 2
            local barY = barHeight + lastY

            renderText(('%s'):format(name), x, barY, 4, 0.25, 255, 255, 255, 255, nil, true, true)

            local rectY = barY + 20
            renderRect(x, rectY, barWidth, barHeight, bgColor[1], bgColor[2], bgColor[3], 255)
            renderRect(x, rectY, width, barHeight, contentColor[1], contentColor[2], contentColor[3], 255)

            lastY = rectY + 5
        end

        while properties.currentProperty do
            if not closestCokeSpotIndex then
                goto continue
            end

            do
                local coords = cfgCokeSpots[closestCokeSpotIndex].coords
                SetDrawOrigin(coords.x, coords.y, coords.z + 0.6, 0)

                lastY = 0

                renderRect(0, 0, rectWidth, rectHeight, 0, 0, 0, 170)

                local propertyCokeSpots <const> = properties.currentProperty.data.cokeSpots
                local cokeSpot <const> = propertyCokeSpots[closestCokeSpotIndexStr]

                renderBarInfo(cokeSpot.progress < 100 and i18n('progress') or i18n('drugs_progress_done'), (barWidth * cokeSpot.progress) / 100, progressBgColor, progressColor)

                local bonusText <const> = i18n('drugs_bonus', CFG.HighIngredientBonus)

                local enoughEther <const> = cokeSpot.etherAmount >= CFG.EtherPerBottle
                local etherBarName = ('%s' .. i18n('ether') .. ' %s'):format(enoughEther and '' or '~r~', cokeSpot.etherAmount >= CFG.MinIngredientForBonus and bonusText or '')
                renderBarInfo(etherBarName, (barWidth * cokeSpot.etherAmount) / 100, etherBgColor, etherColor)

                local enoughAcid <const> = cokeSpot.acidAmount >= CFG.AcidPerBottle
                local acidBarName = ('%s' .. i18n('drugs_sulfuric_acid') .. ' %s'):format(enoughAcid and '' or '~r~', cokeSpot.acidAmount >= CFG.MinIngredientForBonus and bonusText or '')
                renderBarInfo(acidBarName, (barWidth * cokeSpot.acidAmount) / 100, acidBgColor, acidColor)

                ClearDrawOrigin()
            end

            :: continue ::
            Wait(0)
        end
    end)
end

local function addCokeIngredient(labSpot, spotIndex, ingredientId)
    if isAddingIngredient then
        return
    end

    local playerPed = CPlayer().Ped

    isAddingIngredient = true
    GAME.TurnTo(playerPed, labSpot.coords, { timeout = 5000 })

    m:TriggerServerCallback('coke:addIngredient', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            isAddingIngredient = false
            return
        end

        local dict <const> = 'anim@amb@nightclub@mini@drinking@drinking_shots@ped_c@normal'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'pour_multi', 8.0, -8.0, CFG.AddCokeIngredientDuration, rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
        freeAnimDict()

        SEED.SetTimeout(CFG.AddCokeIngredientDuration, function()
            isAddingIngredient = false
        end)
    end, spotIndex, ingredientId)
end

local function analyseCokeTransformations()
    m:Thread(function()
        local currentProperty = properties.currentProperty
        local cfgCokeSpots <const> = m.GetCokeLabSpots(currentProperty.interiorCfg.interiorId)

        Wait(currentProperty.data.nextCheckTimeLeft or 0)

        while properties.currentProperty do
            for spotIndex, spot in pairs(currentProperty.data.cokeSpots) do
                m.TickCokeSpot(spot, function(newProgress)
                    local spotIndexNbr <const> = tonumber(spotIndex)

                    deleteSpotObject(spotIndexNbr)
                    spawnSpotObject(spotIndexNbr, cfgCokeSpots[spotIndexNbr], newProgress)
                end)
            end

            Wait(m.COKE_CHECK_INTERVAL)
        end
    end)
end

local function getPouches(labSpot, spotIndex)
    local playerPed = CPlayer().Ped

    GAME.TurnTo(playerPed, labSpot.coords, { timeout = 5000 })

    m:TriggerServerCallback('coke:getPouches', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        local dict <const> = 'anim@gangops@morgue@table@'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'player_search', 8.0, -8.0, CFG.GetPouchesDuration, rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
        freeAnimDict()
    end, spotIndex)
end

m:OnNet('coke:initSpot', function(spotIndex)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local spot <const> = {
        progress = 0,
        etherAmount = 0,
        acidAmount = 0
    }

    initCokeSpot(currentProperty.interiorCfg.interiorId, spotIndex, spot)
    currentProperty.data.cokeSpots[tostring(spotIndex)] = spot
end)

m:OnNet('coke:refreshIngredient', function(spotIndex, ingredientId, ingredientAmount)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local spotIndexStr = tostring(spotIndex)
    local spot = currentProperty.data.cokeSpots[spotIndexStr]
    if not spot then return end

    if ingredientId == 1 then
        spot.etherAmount = ingredientAmount
    else
        spot.acidAmount = ingredientAmount
    end
end)

m:OnNet('coke:removeSpot', function(spotIndex)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgCokeSpots = m.GetCokeLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgCokeSpots then return end

    local cfgCokeSpot = cfgCokeSpots[spotIndex]
    if not cfgCokeSpot then return end

    local spotIndexStr = tostring(spotIndex)
    local propertyCokeSpots = currentProperty.data.cokeSpots
    if propertyCokeSpots[spotIndexStr] then
        propertyCokeSpots[spotIndexStr] = nil
    end

    resetClosestCokeSpot()
    deleteSpotObject(spotIndex)
end)

properties:On('propertyEntered', function(currentProperty)
    local interiorId = currentProperty.interiorCfg.interiorId
    local cfgCokeSpots = m.GetCokeLabSpots(interiorId)
    if not cfgCokeSpots then return end

    cokeLabSpotsLen = #cfgCokeSpots

    for i = 1, cokeLabSpotsLen do
        local labSpot = cfgCokeSpots[i]
        local indexStr = tostring(i)

        local labSpotTarget = target.Box({
            coords = labSpot.coords,
            width = 0.6,
            length = 0.3,
            z = { 0.0, 0.2 }
        }, { distance = 1.5 })

        labSpotTarget:AddOption(i18n('drugs_process_coca_paste'), 'plus')
            :on('select', function()
                transformCocaPaste(labSpot, i)
            end)
            :ShowWhen(function()
                return currentProperty.data.cokeSpots[indexStr] == nil
            end)

        labSpotTarget:AddOption(i18n('drugs_add_ether'), 'atom')
            :on('select', function()
                addCokeIngredient(labSpot, i, 1)
            end)
            :ShowWhen(function()
                local cokeSpot = currentProperty.data.cokeSpots[indexStr]
                return cokeSpot ~= nil and cokeSpot.etherAmount < 100 and cokeSpot.progress < 100 and not isAddingIngredient
            end)

        labSpotTarget:AddOption(i18n('drugs_add_sulfuric_acid'), 'flask-conical')
            :on('select', function()
                addCokeIngredient(labSpot, i, 2)
            end)
            :ShowWhen(function()
                local cokeSpot = currentProperty.data.cokeSpots[indexStr]
                return cokeSpot ~= nil and cokeSpot.acidAmount < 100 and cokeSpot.progress < 100 and not isAddingIngredient
            end)

        labSpotTarget:AddOption(i18n('drugs_make_pouches'), 'tag')
            :on('select', function()
                getPouches(labSpot, i)
            end)
            :ShowWhen(function()
                local cokeSpot = currentProperty.data.cokeSpots[indexStr]
                return cokeSpot ~= nil and cokeSpot.progress >= 100 and not isAddingIngredient
            end)

        labSpotTargets[i] = labSpotTarget
    end

    for spotIndex, spot in pairs(currentProperty.data.cokeSpots) do
        initCokeSpot(currentProperty.interiorCfg.interiorId, tonumber(spotIndex), spot)
    end

    renderCokeSpotsInfos()
    analyseCokeTransformations()
end)

properties:On('propertyLeft', function(currentProperty)
    local interiorId = currentProperty.interiorCfg.interiorId
    local cfgCokeSpots = m.GetCokeLabSpots(interiorId)
    if not cfgCokeSpots then return end

    for i = 1, cokeLabSpotsLen do
        deleteSpotObject(i)
        labSpotTargets[i]:Destroy()
        labSpotTargets[i] = nil
    end

    cokeLabSpotsLen = 0
end)