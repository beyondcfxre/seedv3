--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')
local CFG = s:Get('cfg')

local target = Modules.Get('target')

local inventoryMod = Modules.Get('inventory')

local netEvent = Modules.Get('net-event')

local polyZone = Modules.Get('polyzone')

local qteMod = Modules.Get('qte')

local bunsObjects = {}
local fryerTargets = {}
local cookTargets = {}
local steakZones = {}
local cookingSteaks = {}
local lastJobId = nil
local isAddingBurgerElement = false

local function getCookedSteak(societyId, steakId)
    m:TriggerServerCallback('restaurant:getCookedSteak', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end
    end, societyId, steakId)
end

local function addSteakTarget(steak, steakId)
    if not CPlayer.IsCharacterInSociety(steak.societyId) then
        return
    end

    steak.target = target.Entity(steak.object, {
        distance = 1.5,
        mode = 'prompt'
    })

    local pickup = steak.target:AddOption(i18n('restaurant_take_steak'), 'beef')

    pickup:on('select', function()
        getCookedSteak(steak.societyId, steakId)
    end)

    pickup:UnlockWhen(function()
        if not steak.done then
            return false, i18n('restaurant_cooking')
        end

        return m.currentCarriedMaterial == nil, i18n('restaurant_hands_busy')
    end)
end

local function spawnSteakObject(steak, steakId, coords)
    steak.object = GAME.SpawnObject(steak.done and `bzzz_prop_fastfood_meat_a` or `bzzz_prop_fastfood_meat_b`, coords, false, false, true)
    FreezeEntityPosition(steak.object, true)

    addSteakTarget(steak, steakId)
end

local function destroySteak(steak)
    if steak.target then
        steak.target:Destroy()
    end

    GAME.DeleteEntity(steak.object)
end

local function createSteak(mappingId, steakId, societyId, coords, isCooked)
    if not cookingSteaks[mappingId] then
        cookingSteaks[mappingId] = {}
    end

    local steak = { societyId = societyId, done = isCooked }

    cookingSteaks[mappingId][steakId] = steak

    spawnSteakObject(steak, steakId, coords)
end

local function addElementToBurger(societyId, bunId)
    if isAddingBurgerElement then return end
    isAddingBurgerElement = true

    m:TriggerServerCallback('restaurant:addElementToBurger', function(errorCode, removedCarriedMaterial, missingElementName)
        if errorCode then
            if missingElementName then
                GAME.Notification(i18n(s.Errors[errorCode], missingElementName))
            else
                GAME.Notification(i18n(s.Errors[errorCode]))
            end

            isAddingBurgerElement = false
            return
        end

        if removedCarriedMaterial then
            m.currentCarriedMaterial = nil
            ClearPedTasks(CPlayer().Ped)
        end

        local dict, anim <const> = 'anim@amb@business@weed@weed_inspecting_lo_med_hi@', 'weed_crouch_checkingleaves_idle_01_inspector'
        local freeAnimDict = GAME.RequestAnimDict(dict)

        TaskPlayAnim(CPlayer().Ped, dict, anim, 8.0, -8.0, -1, rageE.AF.UPPERBODY)
        freeAnimDict()

        SEED.SetTimeout(1500, function()
            StopAnimTask(CPlayer().Ped, dict, anim, 1.0)
            isAddingBurgerElement = false
        end)
    end, societyId, bunId)
end

local function startFriesCooking(societyId, fryerHeading)
    if SEED.Classes.ProgressBar.Current then
        return
    end

    target.Pause('restaurant_fries')

    lastJobId = societyId

    local playerPed = CPlayer().Ped

    if not GAME.TurnTo(playerPed, Utils.Math.GetOppositeHeading(fryerHeading), { timeout = 6000 }) then
        IO.Warn('startFriesCooking: Heading achievement timed out')
    end

    m:TriggerServerCallback('restaurant:startFriesCooking', function(errorCode, missingElementName)
        if errorCode then
            target.Resume('restaurant_fries')

            if missingElementName then
                GAME.Notification(i18n(s.Errors[errorCode], missingElementName))
            else
                GAME.Notification(i18n(s.Errors[errorCode]))
            end

            return
        end

        local dict, anim <const> = 'anim@amb@business@meth@meth_monitoring_cooking@cooking@', 'chemical_pour_short_cooker'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerCoords = CPlayer().Coords
        local completed = false
        local pourFriesText <const> = i18n('pour_fries')
        local lastQteTimer = nil

        TaskPlayAnimAdvanced(playerPed, dict, anim, playerCoords.x, playerCoords.y, playerCoords.z, 0.0, 0.0, GetEntityHeading(playerPed), 8.0, -8.0, -1, rageE.AF.UPPERBODY, 0.3)
        freeAnimDict()

        local pouringProgressBar = SEED.Classes.ProgressBar(i18n('pouring_fries'), CFG.MaxFriesPouringDuration)
        local qteEvent = nil

        pouringProgressBar:on('done', function()
            completed = true

            target.Resume('restaurant_fries')

            if qteEvent then
                qteEvent:Close()
            end

            m:TriggerServerCallback('restaurant:doneFriesCooking', function(errorCode, cookDuration)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                s:emit('cookingStarted', 'fries', cookDuration)

                StopAnimTask(CPlayer().Ped, dict, anim, 2.0)
                GAME.Notification(i18n('fries_poured'))
            end, lastJobId)
        end)

        m:Thread(function()
            while not completed do
                if GetEntityAnimCurrentTime(playerPed, dict, anim) > 0.4 then
                    TaskPlayAnimAdvanced(playerPed, dict, anim, playerCoords.x, playerCoords.y, playerCoords.z, 0.0, 0.0, GetEntityHeading(playerPed), 8.0, -8.0, -1, rageE.AF.UPPERBODY, 0.3)
                end

                GAME.HelpText(pourFriesText)

                local currentTimer = GetGameTimer()

                if not qteEvent and (not lastQteTimer or (currentTimer - lastQteTimer) > 2000) then
                    if math.random(1, 10) <= 2 then
                        qteEvent = qteMod.PrecisionQTE(1)

                        qteEvent:on('completed', function()
                            lastQteTimer = GetGameTimer()
                            qteEvent = nil

                            pouringProgressBar:AddProgress(10)
                        end)

                        qteEvent:on('failed', function()
                            lastQteTimer = GetGameTimer()
                            qteEvent = nil
                        end)
                    end
                end

                Wait(0)
            end
        end)
    end, societyId)
end

local function getBurgerElementCount(mappingId, bunId)
    local buns = bunsObjects[mappingId]
    if not buns then
        return 0
    end

    local bunObjects = buns[bunId]
    if not bunObjects then
        return 0
    end

    return #bunObjects
end

local function getPutLabel(element, societyId)
    local itemName = element.item ~= '' and element.item or nil
    local key = itemName and ('restaurant_put_%s'):format(itemName) or element.neededMaterialType == m.MaterialTypes.COOKED_STEAK and 'restaurant_put_cooked_steak' or nil

    if key and getLocaleKey(key) then
        return i18n(key)
    end

    return i18n('restaurant_add_ingredient', itemName and s.GetItemLabel(itemName, societyId) or element.label or '')
end

local function createBun(mappingId, societyId, bunId, coords)
    local object = GAME.SpawnObject(`bzzz_prop_fastfood_bun_b`, coords, false, false, true)
    FreezeEntityPosition(object, true)

    if not bunsObjects[mappingId] then
        bunsObjects[mappingId] = {}
    end

    bunsObjects[mappingId][bunId] = { object }

    if CPlayer.IsCharacterInSociety(societyId) then
        local zone = target.Box({ coords = coords, width = 0.2, length = 0.2, z = { 0.0, 0.2 } }, {
            distance = 1.5,
            mode = 'prompt',
            promptOffset = vector3(0.0, 0.0, 0.1)
        })

        local function getNextElement()
            return CFG.BurgerElements[getBurgerElementCount(mappingId, bunId)]
        end

        local add = zone:AddOption(function()
            local element = getNextElement()

            return element and getPutLabel(element, societyId) or ''
        end, 'plus')

        add:ShowWhen(function()
            return getNextElement() ~= nil
        end)

        add:UnlockWhen(function()
            local element = getNextElement()
            local neededMaterialType = element.neededMaterialType ~= '' and element.neededMaterialType or nil

            if neededMaterialType then
                local carried = m.currentCarriedMaterial and m.currentCarriedMaterial._type

                return carried == neededMaterialType, i18n('restaurant_hold_ingredient', element.label)
            end

            local reason = element.item and element.item ~= '' and s.GetMissingItemsReason({ { name = element.item, amount = 1 } }, societyId) or nil

            return reason == nil, reason
        end)

        add:on('select', function()
            addElementToBurger(societyId, bunId)
        end)

        local pickup = zone:AddOption(i18n('restaurant_take_burger'), 'hamburger')

        pickup:ShowWhen(function()
            return getNextElement() == nil
        end)

        pickup:on('select', function()
            m:TriggerServerCallback('restaurant:pickupBurger', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end
            end, societyId, bunId)
        end)

        bunsObjects[mappingId][bunId].zone = zone
    end
end

local function addBurgerElement(mappingId, bunId, elementIndex)
    local buns = bunsObjects[mappingId]
    if not buns then return end

    local bunObjects = buns[bunId]
    if not bunObjects then return end

    local previousObject = bunObjects[#bunObjects]

    local elementData = CFG.BurgerElements[elementIndex]
    if not elementData then return end

    local coords = GetOffsetFromEntityInWorldCoords(previousObject, 0.0, 0.0, elementData.offsetFromPreviousObject)
    local elementObject = GAME.SpawnObject(elementData.model, coords, false, false, true)
    FreezeEntityPosition(elementObject, true)

    bunObjects[#bunObjects + 1] = elementObject
    IO.Debug('Created element', elementObject)
end

local function startBurgerPlacement()
    inventoryMod.CloseInventory()
    s.StartObjectPlacement(`bzzz_prop_fastfood_bun_b`, nil, nil, function(coords)
        m.PickJob(function(job)
            if not job then return end

            m:TriggerServerCallback('restaurant:placeBurgerBottomBun', function(errorCode, bunId)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                GAME.Notification(i18n('add_cheese'))
                s:emit('burgerBunPlaced', coords, bunId)
            end, job.id, coords)
        end, s)
    end)
end

m:OnNet('restaurant:startBurgerPlacement', startBurgerPlacement)

local function startRawSteakPlacement()
    inventoryMod.CloseInventory()
    s.StartObjectPlacement(`bzzz_prop_fastfood_meat_b`, nil, nil, function(coords)
        m.PickJob(function(job)
            if not job then return end

            local steakZone = steakZones[job.id]

            if not steakZone or not steakZone:isPointInside(coords) then
                GAME.Notification(i18n('steak_needs_to_be_on_cooking_plate'))
                return
            end

            m:TriggerServerCallback('restaurant:startRawSteakCooking', function(errorCode, steakId, cookDuration)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                s:emit('cookingStarted', ('steak:%d'):format(steakId), cookDuration)
            end, job.id, coords)
        end, s)
    end)
end

m:OnNet('restaurant:startRawSteakPlacement', startRawSteakPlacement)

netEvent:OnNet('restaurant:createBurgerBottomBun', function(mappingId, bunId, societyId, coords)
    createBun(mappingId, societyId, bunId, coords)
end)

netEvent:OnNet('restaurant:startSteakCooking', function(mappingId, steakId, societyId, coords)
    createSteak(mappingId, steakId, societyId, coords, false)
end)

netEvent:OnNet('restaurant:setSteakAsCooked', function(mappingId, steakId)
    local steaks = cookingSteaks[mappingId]
    if not steaks then return end

    local steak = steaks[steakId]
    if not steak then return end

    local coords = GetEntityCoords(steak.object)

    destroySteak(steak)

    steak.done = true

    spawnSteakObject(steak, steakId, coords)

    s:emit('cookingDone', ('steak:%d'):format(steakId), coords)
end)

netEvent:OnNet('restaurant:removeCookedSteak', function(mappingId, steakId)
    local steaks = cookingSteaks[mappingId]
    if not steaks then return end

    local steak = steaks[steakId]
    if not steak then return end

    destroySteak(steak)

    steaks[steakId] = nil
end)

netEvent:OnNet('restaurant:addBurgerElement', function(mappingId, bunId, elementIndex)
    addBurgerElement(mappingId, bunId, elementIndex)

    s:emit('burgerElementAdded', bunId, elementIndex)
end)

netEvent:OnNet('restaurant:updateCookedFriesCount', function(mappingId, count)
    local mapping = s.GetMapping(mappingId)
    if not mapping then return end

    local added = count > mapping.netEvent.data.cookedFriesCount

    mapping.netEvent.data.cookedFriesCount = count

    if added then
        s:emit('cookingDone', 'fries', mapping.fryerZone.xyz)
    end
end)

netEvent:OnNet('restaurant:removeBurger', function(mappingId, bunId)
    local buns = bunsObjects[mappingId]
    if not buns then return end

    local bunObjects = buns[bunId]
    if not bunObjects then return end

    for i = 1, #bunObjects do
        GAME.DeleteEntity(bunObjects[i])
    end

    if bunObjects.zone then
        bunObjects.zone:Destroy()
    end

    buns[bunId] = nil
end)

local ui = Modules.Get('ui')

local FRYER_ACTIONS <const> = {
    COOK = 'cook',
    GET = 'get'
}

local COOK_PROMPT_OFFSET <const> = vec3(0.0, 0.0, 0.15)

local function addCookTarget(jobId, zone, itemName, label, icon, startPlacement)
    local cookTarget = target.Box(zone, { distance = 1.5, mode = 'prompt', promptOffset = COOK_PROMPT_OFFSET })

    cookTarget:ShowWhen(function()
        return CPlayer.IsCharacterInSociety(jobId)
    end)

    local cook = cookTarget:AddOption(label, icon)

    cook:UnlockWhen(function()
        local reason = s.GetMissingItemsReason({ { name = itemName, amount = 1 } }, jobId)

        return reason == nil, reason
    end)

    cook:on('select', function()
        m:TriggerServerCallback('restaurant:startCooking', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
                return
            end

            startPlacement()
        end, jobId, itemName)
    end)

    cookTargets[jobId][#cookTargets[jobId] + 1] = cookTarget
end

local function onJobRestaurantCreated(jobNode)
    local mappingData = jobNode
    local jobId = jobNode.societyId

    local fryerTarget = target.Box({ coords = mappingData.fryerZone.xyz, width = 1.8, length = 1.0, heading = mappingData.fryerZone.w, z = { 0.0, 1.5 } }, {
        distance = 2.0,
        mode = 'prompt'
    })
    fryerTargets[jobId] = fryerTarget

    fryerTarget:ShowWhen(function()
        return CPlayer.IsCharacterInSociety(jobId)
    end)

    local function getCookedFriesCount()
        local currentMapping = s.GetMapping(mappingData.id)

        return currentMapping and currentMapping.netEvent.data.cookedFriesCount or 0
    end

    local function getCookReason()
        return s.GetMissingItemsReason({ { name = 'cs_fries_bag', amount = 1 } }, jobId)
    end

    local cook = fryerTarget:AddOption(i18n('cook_fries'), 'flame')

    cook:ShowWhen(function()
        return getCookedFriesCount() == 0
    end)

    cook:UnlockWhen(function()
        local reason = getCookReason()

        return reason == nil, reason
    end)

    cook:on('select', function()
        startFriesCooking(jobId, mappingData.fryerZone.w)
    end)

    local fryer = fryerTarget:AddOption(function()
        return i18n('restaurant_fryer_ready', getCookedFriesCount())
    end, 'flame')

    fryer:ShowWhen(function()
        return getCookedFriesCount() > 0
    end)

    fryer:on('select', function()
        local cookReason = getCookReason()

        ui.OpenRadial({
            { id = FRYER_ACTIONS.COOK, label = i18n('cook_fries'), icon = 'flame', disabled = cookReason ~= nil, reason = cookReason },
            { id = FRYER_ACTIONS.GET, label = i18n('get_fries'), icon = 'hand', disabled = m.currentCarriedMaterial ~= nil, reason = i18n('restaurant_hands_busy') }
        }, function(action)
            if action == FRYER_ACTIONS.COOK then
                startFriesCooking(jobId, mappingData.fryerZone.w)

                return
            end

            m:TriggerServerCallback('restaurant:getFriesFromFryer', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                end
            end, jobId)
        end)
    end)

    steakZones[jobId] = polyZone.BoxZone:Create(mappingData.steakZone.xyz, 1.5, 1.5, {
        heading = mappingData.steakZone.w,
        minZ = mappingData.steakZone.z - 0.01,
        maxZ = mappingData.steakZone.z + 0.2,
        debugPoly = false
    })

    cookTargets[jobId] = {}

    addCookTarget(jobId, { coords = mappingData.steakZone.xyz, width = 1.5, length = 1.5, heading = mappingData.steakZone.w, z = { 0.0, 0.2 } }, 'raw_steak', i18n('restaurant_cook_steak'), 'beef', startRawSteakPlacement)

    if mappingData.burgerCoords then
        addCookTarget(jobId, { coords = mappingData.burgerCoords, width = 0.6, length = 0.6, z = { 0.0, 0.3 } }, 'cs_bread', i18n('restaurant_make_burger'), 'hamburger', startBurgerPlacement)
    end
end

local function onJobRestaurantDestroyed(jobNode)
    local fryerTarget = fryerTargets[jobNode.societyId]

    if fryerTarget then
        fryerTarget:Destroy()
        fryerTargets[jobNode.societyId] = nil
    end

    if steakZones[jobNode.societyId] then
        steakZones[jobNode.societyId]:destroy()
        steakZones[jobNode.societyId] = nil
    end

    for _, cookTarget in ipairs(cookTargets[jobNode.societyId] or {}) do
        cookTarget:Destroy()
    end

    cookTargets[jobNode.societyId] = nil
end

local function setupMapping(mapping)
    local mappingNetEvent = mapping.netEvent
    if mappingNetEvent.burgerListenersAttached then
        return
    end

    mappingNetEvent.burgerListenersAttached = true
    local mappingId = mapping.id

    mappingNetEvent:on('subscribed', function()
        local steaks = mappingNetEvent.data.cookingSteaks

        for steakId, steak in pairs(steaks) do
            createSteak(mappingId, steakId, steak.societyId, steak.coords, steak.done)
        end

        local buns = mappingNetEvent.data.buns

        for bunId, bunData in pairs(buns) do
            createBun(mappingId, bunData.societyId, bunId, bunData.coords)

            if bunData.elementCount > 0 then
                for i = 1, bunData.elementCount do
                    addBurgerElement(mappingId, bunId, i)
                end
            end
        end
    end)

    mappingNetEvent:on('unsubscribed', function()
        local buns = bunsObjects[mappingId]
        if buns then
            for bunId, objects in pairs(buns) do
                for i = 1, #objects do
                    GAME.DeleteEntity(objects[i])
                end

                if objects.zone then
                    objects.zone:Destroy()
                end
            end

            bunsObjects[mappingId] = nil
        end

        local mappingSteaks = cookingSteaks[mappingId]
        if mappingSteaks then
            for _, steakData in pairs(mappingSteaks) do
                destroySteak(steakData)
            end

            cookingSteaks[mappingId] = nil
        end
    end)
end

m:OnStart(function()
    s.SetupMappingLifecycle(setupMapping, onJobRestaurantCreated, onJobRestaurantDestroyed)
end)