--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local qteMod = Modules.Get('qte')

local target = Modules.Get('target')

local properties = Modules.Get('properties-gta5')

local rageMenu = Modules.Get('rage-menu')

local createdTargets = {}
local simmeringParticle = nil
local isAddingIngredient = false

m.StopMethTrayCarryAnim = nil
m.IsCarryingMethTray = false

local function startIngredientPouring(tankSpotCfg, ingredientId)
    local playerPed = CPlayer().Ped
    local dict, anim <const> = 'anim@amb@business@meth@meth_monitoring_cooking@cooking@', 'chemical_pour_short_cooker'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnimAdvanced(playerPed, dict, anim, tankSpotCfg.animCoords.x, tankSpotCfg.animCoords.y, tankSpotCfg.animCoords.z + 1.0, 0.0, 0.0, tankSpotCfg.animCoords.w, 8.0, -8.0, -1, rageE.AF.HIDE_WEAPON, 0.3, false, false, false)

    local pouredLitters = 0
    local lastLitterRemoval = 0
    local qteEvent = nil
    local litterRemovalInterval = 50

    local currentTimer = GetGameTimer()
    local nextQteEvent = nil

    local function setNextQteEvent()
        nextQteEvent = currentTimer + math.random(3450, 8050)
    end
    setNextQteEvent()

    m:Thread(function()
        local ingredientCapacity <const> = m.GetMethIngredientCapacity(ingredientId)
        local ingredientName <const> = m.MethIngredientsNames[ingredientId]
        local use <const> = GAME.GetControl('context_primary')

        use:Flush()

        while isAddingIngredient do
            GAME.DisableAllAddonControlActions()
            GAME.EnableAddonControlAction('context_primary')

            if not IsEntityPlayingAnim(playerPed, dict, anim, 3) or GetEntityAnimCurrentTime(playerPed, dict, anim) > 0.4 then
                TaskPlayAnimAdvanced(playerPed, dict, anim, tankSpotCfg.animCoords.x, tankSpotCfg.animCoords.y, tankSpotCfg.animCoords.z + 1.0, 0.0, 0.0, tankSpotCfg.animCoords.w, 8.0, -8.0, -1, rageE.AF.HIDE_WEAPON | rageE.AF.NOT_INTERRUPTABLE, 0.3, false, false, false)
            end

            GAME.MissionText(i18n('drugs_meth_pouring', ingredientName, pouredLitters, ingredientCapacity))

            currentTimer = GetGameTimer()
            if (currentTimer - lastLitterRemoval) >= litterRemovalInterval then
                pouredLitters = Utils.Math.LimitWithinRange(pouredLitters + 0.01, 0, ingredientCapacity)
                lastLitterRemoval = currentTimer

                if pouredLitters >= ingredientCapacity then
                    break
                end
            end

            if not qteEvent and currentTimer >= nextQteEvent then
                qteEvent = qteMod.PrecisionQTE(1, 3450, 1.2)

                qteEvent:on('completed', function()
                    setNextQteEvent()
                    qteEvent = nil
                end)

                qteEvent:on('failed', function()
                    setNextQteEvent()
                    qteEvent = nil

                    if (litterRemovalInterval / 2) <= 0 then
                        litterRemovalInterval = 0
                    else
                        litterRemovalInterval = (litterRemovalInterval / 2)
                    end
                end)
            end

            Wait(0)

            if use:JustReleased() then
                break
            end
        end

        if qteEvent then
            qteEvent:Close()
            qteEvent = nil
        end

        freeAnimDict()
        isAddingIngredient = false
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        StopAnimTask(playerPed, dict, anim, 2.0)

        m:TriggerServerCallback('meth:stopIngredientPouring', function(errorCode)
            if errorCode then
                GAME.Notification(m.GetErrorMessage(errorCode))
                return
            end

            GAME.Notification(i18n('drugs_meth_added', m.MethIngredientsNames[ingredientId], pouredLitters))
        end, pouredLitters)
    end)
end

local function addLargeTankIngredient(tankSpotCfg, ingredientId)
    if isAddingIngredient then
        return
    end

    isAddingIngredient = true

    local playerPed = CPlayer().Ped
    local startedTimer = GetGameTimer()

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    TaskGoToCoordAnyMeans(playerPed, tankSpotCfg.animCoords.x, tankSpotCfg.animCoords.y, tankSpotCfg.animCoords.z, 1.0, 0, false, 0, 0.0)
    while GetScriptTaskStatus(playerPed, `SCRIPT_TASK_GO_TO_COORD_ANY_MEANS`) ~= 7 and (GetGameTimer() - startedTimer) < 5000 do
        IO.Debug('Waiting for SCRIPT_TASK_GO_TO_COORD_ANY_MEANS...')
        Wait(100)
    end

    m:TriggerServerCallback('meth:startIngredientPouring', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            isAddingIngredient = false
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
            return
        end

        startIngredientPouring(tankSpotCfg, ingredientId)
    end, ingredientId)
end

local function isLargeTankNotEmpty(propertyLargeTank)
    for _, litters in pairs(propertyLargeTank) do
        if litters > 0.0 then
            return true
        end
    end

    return false
end

local function startSimmering()
    m:TriggerServerCallback('meth:startSimmering', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        GAME.Notification(i18n('drugs_meth_simmer_started'))
    end)
end

local function startCarryAnim()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local dict, anim <const> = 'anim@heists@box_carry@', 'idle'
    local function startAnim()
        TaskPlayAnim(CPlayer().Ped, dict, anim, 8.0, 8.0, -1, rageE.AF.UPPERBODY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.LOOPING | rageE.AF.SECONDARY, 0.0, false, false, false)
    end

    local freeAnimDict = GAME.RequestAnimDict(dict)
    startAnim()

    m:Thread(function()
        while m.IsCarryingMethTray do
            DisableControlAction(0, 22, true)
            DisableControlAction(0, 23, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 140, true)

            if not IsEntityPlayingAnim(CPlayer().Ped, dict, anim, 3) then
                startAnim()
            end

            Wait(0)
        end

        freeAnimDict()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    end)

    return function()
        StopAnimTask(CPlayer().Ped, dict, anim, 3.0)
    end
end

local function pickupMixture()
    m:TriggerServerCallback('meth:pickupMixture', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        GAME.Notification(i18n('drugs_meth_mix_collected'))
    end)
end

local function createTankSpot(currentProperty, tankSpotCfg)
    local tankTarget = target.Box({
        coords = tankSpotCfg.coords.xyz,
        width = 1.8,
        length = 1.5,
        z = { 0.0, 2.5 }
    }, { distance = 1.5 })

    tankTarget:AddOption(i18n('drugs_meth_add_methylamine'), 'plus')
        :on('select', function()
            addLargeTankIngredient(tankSpotCfg, m.MethIngredients.METHYLAMINE)
        end)
        :ShowWhen(function()
            return not currentProperty.data.isSimmeringActive and not m.IsCarryingMethTray
        end)

    tankTarget:AddOption(i18n('drugs_meth_add_red_phosphorus'), 'plus')
        :on('select', function()
            addLargeTankIngredient(tankSpotCfg, m.MethIngredients.RED_PHOSPHORUS)
        end)
        :ShowWhen(function()
            return not currentProperty.data.isSimmeringActive and not m.IsCarryingMethTray
        end)

    tankTarget:AddOption(i18n('drugs_meth_add_solvent'), 'plus')
        :on('select', function()
            addLargeTankIngredient(tankSpotCfg, m.MethIngredients.SOLVENT)
        end)
        :ShowWhen(function()
            return not currentProperty.data.isSimmeringActive and not m.IsCarryingMethTray
        end)

    tankTarget:AddOption(i18n('drugs_meth_collect_mix'), 'flask-round')
        :on('select', function()
            pickupMixture()
        end)
        :ShowWhen(function()
            return currentProperty.data.isSimmeringActive and currentProperty.data.simmeringDuration >= CFG.MethMinTimeToPickupMixture and not m.IsCarryingMethTray
        end)

    return tankTarget
end

local function releasePressure()
    m:TriggerServerCallback('meth:releaseTankPressure', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        GAME.Notification(i18n('drugs_meth_pressure_released'))
    end)
end

local function createTankMachineSpot(currentProperty, tankSpotCfg)
    local machineTarget = target.Box({
        coords = tankSpotCfg.machineCoords.xyz,
        width = 1.8,
        length = 1.0,
        z = { 0.0, 2.5 }
    }, { distance = 1.5 })

    machineTarget:AddOption(i18n('drugs_meth_simmer'), 'flask-round')
        :on('select', function()
            startSimmering()
        end)
        :ShowWhen(function()
            return not currentProperty.data.isSimmeringActive and not m.IsCarryingMethTray
        end)
        :UnlockWhen(function()
            return isLargeTankNotEmpty(currentProperty.data.largeTank), i18n('drugs_meth_tank_empty')
        end)

    machineTarget:AddOption(i18n('drugs_meth_release_pressure'), 'mountain')
        :on('select', function()
            releasePressure()
        end)
        :ShowWhen(function()
            return currentProperty.data.isSimmeringActive and currentProperty.data.needsPressureRelease
        end)

    return machineTarget
end

local function renderLargeTankInfos(renderRect, renderText, coords)
    SetDrawOrigin(coords.x, coords.y, coords.z + 1.5, 0)

    local propertyData <const> = properties.currentProperty.data

    local rectHeight <const> = not propertyData.isSimmeringActive and 100 or 120
    local rectWidth <const> = not propertyData.isSimmeringActive and 220 or 350

    renderRect(0, 0, rectWidth, rectHeight, 0, 0, 0, 170)

    local textX <const> = 10
    local baseYOffset, yOffset <const> = 13, 25

    local propertyLargeTank <const> = propertyData.largeTank
    local ingredientIdx = 0

    for _, ingredientId in pairs(m.MethIngredients) do
        local quantity <const> = propertyLargeTank[tostring(ingredientId)]
        local text <const> = ('%s : ~y~%.2fL'):format(m.MethIngredientsNames[ingredientId], quantity ~= nil and quantity or 0.0)
        local r, g, b, a <const> = 255, 255, 255, not propertyData.isSimmeringActive and 255 or 100
        renderText(('%s'):format(text), textX, baseYOffset + (yOffset * ingredientIdx), 4, 0.3, r, g, b, a, nil, true, true)
        ingredientIdx += 1
    end

    if propertyData.isSimmeringActive then
        local simmeringText <const> = i18n('drugs_meth_simmering_since', SEED.SecondsToLocalizedString(propertyData.simmeringDuration / 1000))
        renderText(('%s'):format(simmeringText), textX, baseYOffset + (yOffset * ingredientIdx), 4, 0.3, 255, 255, 255, 255, nil, true, true)
    end

    ClearDrawOrigin()
end

local function renderInfos(methSpotsCfg)
    m:Thread(function()
        local renderRect <const> = rageMenu.RenderRectangle
        local renderText <const> = rageMenu.RenderText

        while properties.currentProperty do
            do
                if isAddingIngredient then
                    goto continue
                end

                local largeTankCoords = methSpotsCfg['large_tank'].coords.xyz
                local distanceFromLargeTank = #(CPlayer().Coords - largeTankCoords)
                if distanceFromLargeTank <= 3.0 then
                    renderLargeTankInfos(renderRect, renderText, largeTankCoords)
                end

                local fridgeCoords = methSpotsCfg['fridge'].coords.xyz
                local distanceFromFridge = #(CPlayer().Coords - fridgeCoords)
                if distanceFromFridge <= 2.0 then
                    m.RenderMethFridgeInfos(renderText, fridgeCoords)
                end
            end

            ::continue::
            Wait(0)
        end
    end)
end

local function startLargeTankSmoke(tankSpotCfg)
    local particle = GAME.StartParticleFx('core', 'ent_amb_steam_pipe_hvy', true, tankSpotCfg.particleCoords, nil, nil, 2.0)

    SetParticleFxLoopedColour(particle, 255.0, 255.0, 255.0, true)
    simmeringParticle = particle
end

local function startLabInterval()
    m:Thread(function()
        while properties.currentProperty do
            local currentProperty = properties.currentProperty
            local propertyData = currentProperty.data

            if propertyData.isSimmeringActive then
                propertyData.simmeringDuration += 1000
            end

            Wait(1000)
        end
    end)
end

local function stopSimmeringParticle()
    if not simmeringParticle then
        return
    end

    StopParticleFxLooped(simmeringParticle, false)
    simmeringParticle = nil
end

local function isPlayerWearingMethOutfit()
    local playerInventory = CPlayer.GetCharacterInventory()
    if not playerInventory then
        return false
    end

    local invItems = playerInventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]

        if invItem.name == 'outfit' and invItem.extra['isChemist'] and invItem.extra.e then
            return true
        end
    end

    return false
end

local function wipeLargeTank(currentProperty)
    currentProperty.data.simmeringDuration = 0
    currentProperty.data.isSimmeringActive = false
    table.wipe(currentProperty.data.largeTank)

    stopSimmeringParticle()
end

function m.StoreMethCreatedTarget(zoneTarget)
    createdTargets[#createdTargets + 1] = zoneTarget
end

properties:On('propertyEntered', function(currentProperty)
    local interiorId = currentProperty.interiorCfg.interiorId
    local cfgMethSpots = m.GetMethLabSpots(interiorId)
    if not cfgMethSpots then return end

    createdTargets[#createdTargets + 1] = createTankSpot(currentProperty, cfgMethSpots['large_tank'])
    createdTargets[#createdTargets + 1] = createTankMachineSpot(currentProperty, cfgMethSpots['large_tank'])
    createdTargets[#createdTargets + 1] = m.CreateMethFridgeSpot(currentProperty, cfgMethSpots['fridge'])

    renderInfos(cfgMethSpots)
    startLabInterval()

    if currentProperty.data.isSimmeringActive then
        startLargeTankSmoke(cfgMethSpots['large_tank'])
    end

    m.CreateMethFridgeTrays(currentProperty, cfgMethSpots['fridge'])
    m:Emit('meth:enteredLab', currentProperty, cfgMethSpots)
end)

properties:On('propertyLeft', function(currentProperty)
    local interiorId = currentProperty.interiorCfg.interiorId
    local cfgMethSpots = m.GetMethLabSpots(interiorId)
    if not cfgMethSpots then return end

    for i = 1, #createdTargets do
        createdTargets[i]:Destroy()
    end

    table.wipe(createdTargets)

    stopSimmeringParticle()

    m:Emit('meth:leftLab', cfgMethSpots)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `meth_tray` then
        return
    end

    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    if m.IsCarryingMethTray then
        return
    end

    m.IsCarryingMethTray = true
    m.StopMethTrayCarryAnim = startCarryAnim()
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= `meth_tray` then
        return
    end

    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    if not m.IsCarryingMethTray then
        return
    end

    m.IsCarryingMethTray = false

    if m.StopMethTrayCarryAnim then
        m.StopMethTrayCarryAnim()
        m.StopMethTrayCarryAnim = nil
    end
end)

m:OnNet('meth:refreshLargeTankIngredient', function(ingredientId, litters)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local propertyLargeTank = currentProperty.data.largeTank
    propertyLargeTank[tostring(ingredientId)] = litters
end)

m:OnNet('meth:startMethSimmering', function()
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    currentProperty.data.simmeringDuration = 0
    currentProperty.data.isSimmeringActive = true
    startLargeTankSmoke(cfgSpots['large_tank'])
end)

m:OnNet('meth:wipeLargeTank', function()
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    wipeLargeTank(currentProperty)
end)

m:OnNet('meth:tankExplosionAlert', function()
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    currentProperty.data.needsPressureRelease = true
    GAME.Notification(i18n('drugs_meth_tank_will_explode'))
end)

m:OnNet('meth:triggerTankExplosion', function()
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local largeTankCoords <const> = cfgSpots['large_tank'].coords

    wipeLargeTank(currentProperty)
    AddExplosion(largeTankCoords.x, largeTankCoords.y, largeTankCoords.z, 28, 1.0, true, false, 1.0)
    GAME.Notification(i18n('drugs_meth_tank_exploded'))
end)

m:OnNet('meth:tankPressureReleased', function()
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    currentProperty.data.needsPressureRelease = nil
end)

m:On('meth:enteredLab', function(currentProperty, cfgMethSpots)
    local dict <const> = 'timetable@gardener@smoking_joint'
    local freeAnimDict <const> = GAME.RequestAnimDict(dict)
    local nextCough = nil
    local helpTextShown = false

    while properties.currentProperty and properties.currentProperty.data.id == currentProperty.data.id do
        if not properties.currentProperty.data.isSimmeringActive then
            goto continue
        end

        do
            local distanceFromLargeTank <const> = #(CPlayer().Coords - cfgMethSpots['large_tank'].coords.xyz)
            local currentTimer <const> = GetGameTimer()

            if distanceFromLargeTank > 3.0 or (nextCough and GetGameTimer() < nextCough) or isPlayerWearingMethOutfit() then
                goto skip
            end

            nextCough = currentTimer + math.random(6000, 10000)

            local playerPed = CPlayer().Ped
            TaskPlayAnim(playerPed, dict, 'idle_cough', 8.0, 2.0, 3000, rageE.AF.HIDE_WEAPON | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.SECONDARY | rageE.AF.UPPERBODY, 0.0, false, false, false)
            SetEntityHealth(playerPed, GetEntityHealth(playerPed) - CFG.MethPoisoningHealthRemoval)

            if not helpTextShown then
                helpTextShown = true
                GAME.HelpText(i18n('drugs_meth_tank_toxic'), 5000)
            end

            ::skip::
        end

        ::continue::
        Wait(2500)
    end

    freeAnimDict()
end)
