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

local inventoryMod = Modules.Get('inventory')

local target = Modules.Get('target')

local netEvent = Modules.Get('net-event')

local audio = Modules.Get('audio')

local sitProps = Modules.Get('sitprops')

local rageMenu = Modules.Get('rage-menu')

local worldEditorMod = Modules.Get('world-editor')

local lastJob = nil
local isDoingFillingAnim = false
local spawnedCups, spawnedPlacedMaterial = {}, {}
local isObjectPlacementActive = false

m.currentCarriedMaterial = nil

local function getRaycastCoordsAndMaterialHash(object)
    local coords, normal = GetWorldCoordFromScreenCoord(0.5, 0.5)
    local destination = coords + normal * 10
    local shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y, destination.z, 1, object, 0)
    local result, hit, endCoords, surfaceNormal, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)

    while result == 1 do
        result, hit, endCoords, surfaceNormal, materialHash, entityHit = GetShapeTestResultIncludingMaterial(shapeTestHandle)
        Wait(0)
    end

    return (result == 2 and hit) and endCoords or nil, materialHash
end

function s.StartObjectPlacement(model, offset, headingOffset, cb, allowedMaterialHashes, allowHeadingAdjustment)
    if isObjectPlacementActive then
        return
    end

    isObjectPlacementActive = true

    local coords, heading = CPlayer().Coords, 0.0
    local previewObject = GAME.SpawnObject(model, coords, false, false, true)
    local canPlace = false

    SetEntityDrawOutline(previewObject, true)
    FreezeEntityPosition(previewObject, true)
    SetEntityCollision(previewObject, false, true)

    m:Thread(function()
        while isObjectPlacementActive do
            local raycastCoords, _materialHash = getRaycastCoordsAndMaterialHash(previewObject)
            local camRot = GetFinalRenderedCamRot(2)

            if allowedMaterialHashes then
                if allowedMaterialHashes[_materialHash] then
                    canPlace = true
                    SetEntityDrawOutlineColor(0, 255, 0, 255)
                else
                    canPlace = false
                    SetEntityDrawOutlineColor(255, 0, 0, 255)
                end
            else
                canPlace = true
                SetEntityDrawOutlineColor(0, 255, 0, 255)
            end

            if raycastCoords then
                coords = raycastCoords

                if offset then
                    coords = GetOffsetFromCoordAndHeadingInWorldCoords(coords.x, coords.y, coords.z, camRot.z, offset.x, offset.y, offset.z)
                end

                SetEntityCoords(previewObject, coords.x, coords.y, coords.z)
            end

            Wait(0)
        end

        SetEntityDrawOutlineColor(255, 0, 255, 255)
    end)

    m:Thread(function()
        local hints = rageMenu.InstructionalButton.New()

        hints:Add(i18nU('place'), rageE.Controls.INPUT_ATTACK)

        if allowHeadingAdjustment then
            hints:Add(i18n('rotate'), { rageE.Controls.INPUT_WEAPON_WHEEL_NEXT, rageE.Controls.INPUT_WEAPON_WHEEL_PREV })
        end

        hints:Add(i18n('cancel'), rageE.Controls.INPUT_AIM)
        hints:Refresh()
        hints:Visible(true)

        while isObjectPlacementActive do
            if allowHeadingAdjustment then
                heading = GetEntityHeading(previewObject)

                if IsControlPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_NEXT) then
                    heading -= 5.0
                elseif IsControlPressed(0, rageE.Controls.INPUT_WEAPON_WHEEL_PREV) then
                    heading += 5.0
                end
            else
                local camRot = GetFinalRenderedCamRot(2)
                heading = camRot.z + 90.0 + (headingOffset or 0.0)
            end

            SetEntityHeading(previewObject, heading)

            DisablePlayerFiring(CPlayer().ID, true)
            DisableControlAction(0, rageE.Controls.INPUT_AIM, true)

            if IsDisabledControlJustReleased(0, rageE.Controls.INPUT_AIM) then
                GAME.DeleteEntity(previewObject)
                isObjectPlacementActive = false
            elseif IsDisabledControlJustReleased(0, rageE.Controls.INPUT_ATTACK) then
                GAME.DeleteEntity(previewObject)
                isObjectPlacementActive = false

                if canPlace then
                    cb(coords, heading)
                end
            end

            hints:Draw()

            Wait(0)
        end

        hints:Destroy()
    end)
end

local function putDownMaterial(model)
    local materialType = m.currentCarriedMaterial._type
    local zOffset = s.MaterialsObjects[materialType].placementZOffset or 0.0

    s.StartObjectPlacement(model, vec3(0.0, 0.0, zOffset), nil, function(coords, heading)
        m:TriggerServerCallback('restaurant:putDownMaterial', function(errorCode, addedToTray)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
                return
            end

            m.currentCarriedMaterial = nil
            ClearPedTasks(CPlayer().Ped)

            if addedToTray then
                s:emit('trayProductAdded', materialType)
                return
            end

            s:emit('materialPutDown', materialType, coords)
        end, coords, heading)
    end, nil, true)
end

local function getMaterialAsItem()
    m:TriggerServerCallback('restaurant:getMaterialAsItem', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        m.currentCarriedMaterial = nil
        ClearPedTasks(CPlayer().Ped)
    end)
end

local function startMaterialCarrying(materialType)
    local data = s.MaterialsObjects[materialType]
    if not data then return end

    local freeAnimDict = GAME.RequestAnimDict(data.dict)

    local playerPed = CPlayer().Ped
    TaskPlayAnim(playerPed, data.dict, data.anim, 8.0, 8.0, -1, 50, 0.0, false, false, false)

    m:Thread(function()
        local instructionalButtonsMgr = rageMenu.InstructionalButton.New()
        local depositKey <const> = 'context_primary'

        instructionalButtonsMgr:Add(i18n('deposit'), depositKey)

        local isFood = s.IsMaterialTypeFood(materialType)
        if isFood then
            instructionalButtonsMgr:Add(i18nU('put_in_inventory'), 'context_secondary')
        end

        instructionalButtonsMgr:Refresh()
        instructionalButtonsMgr:Visible(true)

        local promptShown = false
        local pressedOnPrompt = false

        local depositControl <const> = GAME.GetControl('context_primary')
        local takeControl <const> = GAME.GetControl('context_secondary')

        depositControl:Flush()
        takeControl:Flush()

        while m.currentCarriedMaterial and m.currentCarriedMaterial._type == materialType do
            DisableControlAction(0, 22, true)
            DisableControlAction(0, 23, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 140, true)

            playerPed = CPlayer().Ped

            if not IsEntityPlayingAnim(playerPed, data.dict, data.anim, 3) and not isDoingFillingAnim then
                TaskPlayAnim(playerPed, data.dict, data.anim, 8.0, 8.0, -1, 50, 0.0, false, false, false)
            end

            local hasPrompt = target.HasPrompt()

            if hasPrompt ~= promptShown then
                promptShown = hasPrompt

                if hasPrompt then
                    instructionalButtonsMgr:Remove(i18n('deposit'), depositKey)
                else
                    instructionalButtonsMgr:Add(i18n('deposit'), depositKey, 1)
                end
            end

            if not isObjectPlacementActive then
                instructionalButtonsMgr:Draw()
            end

            Wait(0)

            if depositControl:JustPressed() then
                pressedOnPrompt = promptShown
            end

            if depositControl:JustReleased() and not pressedOnPrompt and not isObjectPlacementActive then
                putDownMaterial(data.model)
            end

            if takeControl:JustReleased() and isFood and not isObjectPlacementActive then
                getMaterialAsItem()
            end
        end

        instructionalButtonsMgr:Destroy()

        freeAnimDict()
    end)
end

local function openFridge()
    m:TriggerServerCallback('restaurant:openedFridge', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        inventoryMod.OpenInventory({
            target = {
                id = lastJob.fridgeInventoryId,
                name = ('%s - %s'):format(i18nU('fridge'), lastJob.name)
            },
            hooks = {
                ['removeTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:getFridgeItem', lastJob.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['addTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:putFridgeItem', lastJob.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['dropTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:dropFridgeItem', lastJob.id, data.name, data.amount, data.uniqueId, data.fromSlot)
                    cb()
                end,
                ['pickupToTarget'] = function(data, cb)
                    m:EmitServer('restaurant:putFridgeLoot', lastJob.id, data.lootId, data.toSlot)
                    cb()
                end,
                ['closed'] = function()
                    m:EmitServer('restaurant:closedFridge', lastJob.id)
                end
            }
        })
    end, lastJob.id)
end

function s.TakeMaterial(societyId, materialType)
    m:TriggerServerCallback('restaurant:getMaterial', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
        end
    end, societyId, materialType)
end

local function fillCup(mapping, recipeId)
    m:TriggerServerCallback('restaurant:startCupFilling', function(errorCode, coordsIndex, missingItemName, fillDuration)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode], missingItemName))
            return
        end

        m.currentCarriedMaterial = nil

        s:emit('cookingStarted', ('cup:%s:%d'):format(mapping.id, coordsIndex), fillDuration)

        local playerPed = CPlayer().Ped
        local controlFlags <const> = rageE.PlayerControlFlags.LEAVE_CAMERA_CONTROL_ON | rageE.PlayerControlFlags.ALLOW_PLAYER_DAMAGE

        isDoingFillingAnim = true

        SetPlayerControl(CPlayer().ID, false, controlFlags)

        local coords = mapping.cupCoords[coordsIndex]
        local frontCoords = GetOffsetFromCoordAndHeadingInWorldCoords(coords.x, coords.y, coords.z, mapping.drinkMachineCoords.w, 0.0, 0.5, 0.0)

        GAME.WalkTo(playerPed, frontCoords, Utils.Math.GetOppositeHeading(mapping.drinkMachineCoords.w), { timeout = 2000 })

        local dict, anim <const> = 'mp_common', 'givetake1_a'
        local freeAnimDict = GAME.RequestAnimDict(dict)

        ClearPedTasks(playerPed)
        TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, 0)
        freeAnimDict()

        while GetEntityAnimCurrentTime(playerPed, dict, anim) < 0.3 do
            Wait(0)
        end

        StopAnimTask(playerPed, dict, anim, 1.0)
        SetPlayerControl(CPlayer().ID, true, controlFlags)

        isDoingFillingAnim = false
    end, mapping.societyId, recipeId)
end

local function addCupTarget(mappingId, cup, recipeName, societyId)
    if not CPlayer.IsCharacterInSociety(societyId) then
        return
    end

    cup.target = target.Entity(cup.object, {
        distance = 1.0,
        mode = 'prompt'
    })

    local pickup = cup.target:AddOption(i18n('restaurant_take_drink', recipeName), 'cup-soda')

    pickup:on('select', function()
        m:TriggerServerCallback('restaurant:takeCup', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
            end
        end, societyId, mappingId, cup.coordsIndex)
    end)

    pickup:UnlockWhen(function()
        if not cup.full then
            return false, i18n('restaurant_cup_filling')
        end

        return m.currentCarriedMaterial == nil, i18n('restaurant_hands_busy')
    end)
end

local function spawnCup(mappingId, coordsIndex, isFull, recipeId, societyId)
    local mapping = s.GetMapping(mappingId)
    if not mapping then return end

    local preset = s.GetPreset(mapping.preset)
    local recipe = preset and preset:GetRecipe(recipeId)
    if not recipe then return end

    local cupCoords = mapping.cupCoords[coordsIndex]
    local object = GAME.SpawnObject(s.MaterialsObjects[m.MaterialTypes.EMPTY_CUP].model, cupCoords, false, false, true)
    FreezeEntityPosition(object, true)
    SetEntityHeading(object, mapping.drinkMachineCoords.w)

    local ptfxHandle = nil

    if not isFull then
        ptfxHandle = GAME.StartParticleFx('scr_ba_club', 'scr_ba_club_drink_pour', true, GetOffsetFromEntityInWorldCoords(object, 0.0, 0.0, 0.3), nil, vec3(0.0, 0.0, 0.0), 1.0)
        audio.CPlayUrlPos(('cup_pouring_%s_%d'):format(mappingId, coordsIndex), ('%s/client/sounds/pouring.ogg'):format(s:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.1, cupCoords, true)
    end

    if not spawnedCups[mappingId] then
        spawnedCups[mappingId] = {}
    end

    local cup = {
        coordsIndex = coordsIndex,
        object = object,
        ptfx = ptfxHandle,
        full = isFull
    }

    spawnedCups[mappingId][coordsIndex] = cup

    addCupTarget(mappingId, cup, recipe.name, societyId)
end

local function destroyFillingCup(mappingId, cup)
    if cup.target then
        cup.target:Destroy()
    end

    if cup.ptfx then
        StopParticleFxLooped(cup.ptfx)
        audio.Destroy(('cup_pouring_%s_%d'):format(mappingId, cup.coordsIndex))
    end

    GAME.DeleteEntity(cup.object)
end

local function startAndWaitForThrowAnim()
    local playerPed = CPlayer().Ped
    local dict, anim <const> = 'anim@heists@narcotics@trash', 'throw_a'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, 48)
    freeAnimDict()

    while not IsEntityPlayingAnim(playerPed, dict, anim, 3) do Wait(0) end
    while IsEntityPlayingAnim(playerPed, dict, anim, 3) do Wait(0) end
end

local function throwCarriedMaterial(jobId)
    local playerPed = CPlayer().Ped

    m:TriggerServerCallback('restaurant:throwCarriedMaterial', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        m.currentCarriedMaterial = nil
        startAndWaitForThrowAnim()
        ClearPedTasks(playerPed)
    end, jobId)
end

local function spawnTrayProduct(trayObject, productType)
    local productData = s.MaterialsObjects[productType]
    if not productData.trayOffset then return end

    local object = GAME.SpawnObject(productData.model, GetEntityCoords(trayObject), false, false, true)

    AttachEntityToEntity(object, trayObject, 0, productData.trayOffset.x, productData.trayOffset.y, productData.trayOffset.z, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
    IO.Debug('Tray product object', object)

    return object
end

local function spawnAllTrayProducts(trayObject, products)
    local productsObjects = {}

    for i = 1, #products do
        local productType = products[i]
        productsObjects[#productsObjects + 1] = spawnTrayProduct(trayObject, productType)
    end

    GAME.TrackEntityDeletion(trayObject, function()
        for i = 1, #productsObjects do
            GAME.DeleteEntity(productsObjects[i])
        end
    end)
end

local function addTrayProduct(societyId, materialId)
    local productType = m.currentCarriedMaterial._type

    m:TriggerServerCallback('restaurant:addTrayProduct', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        m.currentCarriedMaterial = nil
        ClearPedTasks(CPlayer().Ped)

        s:emit('trayProductAdded', productType)
    end, societyId, materialId)
end

local function pickupPlacedMaterial(societyId, materialId)
    m:TriggerServerCallback('restaurant:pickupPlacedMaterial', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end
    end, societyId, materialId)
end

local function consumeTray(mappingId, materialId)
    m:TriggerServerCallback('restaurant:consumeTray', function(errorCode, isEatAnim)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        local dict, anim = 'mp_player_inteat@burger', 'mp_player_int_eat_burger'
        if not isEatAnim then
            dict, anim = 'mp_player_intdrink', 'loop_bottle'
        end

        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerPed = CPlayer().Ped
        local done = false

        TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.LOOPING)
        freeAnimDict()

        m:Thread(function()
            while not done do
                sitProps.DisableStandUpNextFrame()
                Wait(0)
            end
        end)

        SEED.Classes.ProgressBar(i18n('eating_meal'), CFG.TrayEatingDuration)

        SEED.SetTimeout(CFG.TrayEatingDuration, function()
            done = true
            StopAnimTask(playerPed, dict, anim, 2.0)
            GAME.Notification(i18n('you_ate_your_meal'))
        end)
    end, mappingId, materialId)
end

local function openTakeAwayBag(societyId, materialId)
    m:TriggerServerCallback('restaurant:toggleTakeAwayBag', function(errorCode, bagId)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        inventoryMod.OpenInventory({
            target = {
                id = ('restaurant_bag_%d'):format(bagId),
                name = i18n('bag')
            },
            hooks = {
                ['removeTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:getBagItem', societyId, data.name, data.amount, data.uniqueId, bagId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['addTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:putBagItem', societyId, data.name, data.amount, data.uniqueId, bagId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ['dropTargetItem'] = function(data, cb)
                    m:EmitServer('restaurant:dropBagItem', societyId, data.name, data.amount, data.uniqueId, bagId, data.fromSlot)
                    cb()
                end,
                ['pickupToTarget'] = function(data, cb)
                    m:EmitServer('restaurant:putBagLoot', societyId, data.lootId, bagId, data.toSlot)
                    cb()
                end,
                ['closed'] = function()
                    m:TriggerServerCallback('restaurant:toggleTakeAwayBag', function() end, societyId, materialId, false)
                end
            }
        })
    end, societyId, materialId, true)
end

local function getBagContent(mappingId, materialId)
    m:TriggerServerCallback('restaurant:getBagContent', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end
    end, mappingId, materialId)
end

local function keepInInterior(object)
    local coords = GetEntityCoords(object)
    local interior = GetInteriorAtCoords(coords.x, coords.y, coords.z)

    if interior == 0 or GetInteriorFromEntity(object) ~= 0 then
        return
    end

    local originX, originY, originZ = GetInteriorPosition(interior)
    local _, _, rotationZ, rotationW = GetInteriorRotation(interior)
    local angle = -2 * math.atan(rotationZ, rotationW)
    local dx, dy = coords.x - originX, coords.y - originY
    local x = dx * math.cos(angle) - dy * math.sin(angle)
    local y = dx * math.sin(angle) + dy * math.cos(angle)
    local z = coords.z - originZ

    for room = 1, GetInteriorRoomCount(interior) - 1 do
        local minX, minY, minZ, maxX, maxY, maxZ = GetInteriorRoomExtents(interior, room)

        if x >= minX and x <= maxX and y >= minY and y <= maxY and z >= minZ and z <= maxZ then
            ForceRoomForEntity(object, interior, GetHashKey(GetInteriorRoomName(interior, room)))
            return
        end
    end
end

local function spawnPlacedMaterial(materialId, mappingId, societyId, coords, heading, materialType, extra)
    if not spawnedPlacedMaterial[mappingId] then
        spawnedPlacedMaterial[mappingId] = {}
    else
        if spawnedPlacedMaterial[mappingId][materialId] then
            return
        end
    end

    local materialData = s.MaterialsObjects[materialType]
    local object = GAME.SpawnObject(materialData.model, coords, false, false, true)
    SetEntityHeading(object, heading)
    FreezeEntityPosition(object, true)
    keepInInterior(object)

    if extra.products then
        spawnAllTrayProducts(object, extra.products)
    end

    local placed = { handle = object, targets = {} }

    spawnedPlacedMaterial[mappingId][materialId] = placed

    local materialTarget = nil

    local function addMaterialOption(label, icon)
        if not materialTarget then
            materialTarget = target.Entity(object, { distance = 1.5 })
            placed.targets[#placed.targets + 1] = materialTarget
        end

        return materialTarget:AddOption(label, icon)
    end

    if materialType == m.MaterialTypes.TRAY then
        local consume = addMaterialOption(i18nU('consume'), 'utensils')

        consume:on('select', function()
            consumeTray(mappingId, materialId)
        end)

        consume:UnlockWhen(function()
            if m.currentCarriedMaterial ~= nil then
                return false, i18n('restaurant_hands_busy')
            end

            return true
        end)
    end

    if CPlayer.IsCharacterInSociety(societyId) then
        local pickup = addMaterialOption(i18nU('pickup'), 'hand')

        pickup:on('select', function()
            pickupPlacedMaterial(societyId, materialId)
        end)

        pickup:ShowWhen(function()
            return not sitProps.IsInUse()
        end)

        pickup:UnlockWhen(function()
            if m.currentCarriedMaterial ~= nil then
                return false, i18n('restaurant_hands_busy')
            end

            return true
        end)

        if materialType == m.MaterialTypes.TRAY then
            local addProduct = addMaterialOption(i18nU('add_product'), 'plus')

            addProduct:on('select', function()
                addTrayProduct(societyId, materialId)
            end)

            addProduct:ShowWhen(function()
                return not sitProps.IsInUse()
            end)

            addProduct:UnlockWhen(function()
                if m.currentCarriedMaterial == nil then
                    return false, i18n('restaurant_product_in_hand_required')
                end

                if not s.IsMaterialTypeFood(m.currentCarriedMaterial._type) then
                    return false, i18n('restaurant_food_required')
                end

                return true
            end)
        elseif materialType == m.MaterialTypes.TAKE_AWAY_BAG then
            local openBag = addMaterialOption(i18nU('open_take_away_bag'), 'search')

            openBag:on('select', function()
                openTakeAwayBag(societyId, materialId)
            end)
        end
    end

    if materialType == m.MaterialTypes.TAKE_AWAY_BAG then
        local buyTarget = target.Entity(object, { distance = 5.0, mode = 'prompt' })

        placed.targets[#placed.targets + 1] = buyTarget

        local buy = buyTarget:AddOption(i18nU('buy'), 'dollar-sign')

        buy:on('select', function()
            getBagContent(mappingId, materialId)
        end)
    end
end

netEvent:OnNet('restaurant:createFillingCup', function(mappingId, cupCoordsIndex, recipeId, societyId)
    spawnCup(mappingId, cupCoordsIndex, false, recipeId, societyId)
end)

netEvent:OnNet('restaurant:setCupAsFilled', function(mappingId, cupCoordsIndex)
    local cups = spawnedCups[mappingId]
    local cup = cups and cups[cupCoordsIndex]
    if not cup then return end

    cup.full = true

    StopParticleFxLooped(cup.ptfx)
    audio.Destroy(('cup_pouring_%s_%d'):format(mappingId, cupCoordsIndex))

    cup.ptfx = nil

    s:emit('cookingDone', ('cup:%s:%d'):format(mappingId, cupCoordsIndex), GetEntityCoords(cup.object))
end)

netEvent:OnNet('restaurant:deleteFillingCup', function(mappingId, cupCoordsIndex)
    local cups = spawnedCups[mappingId]
    if not cups then return end

    local cup = cups[cupCoordsIndex]
    if not cup then return end

    destroyFillingCup(mappingId, cup)
    spawnedCups[mappingId][cupCoordsIndex] = nil
end)

netEvent:OnNet('restaurant:addPlacedMaterial', function(id, mappingId, societyId, coords, heading, materialType, extra)
    spawnPlacedMaterial(id, mappingId, societyId, coords, heading, materialType, extra)
end)

local function destroyPlacedMaterial(placed)
    for i = 1, #placed.targets do
        placed.targets[i]:Destroy()
    end

    for i = 1, #(placed.products or {}) do
        GAME.DeleteEntity(placed.products[i])
    end

    GAME.DeleteEntity(placed.handle)
end

netEvent:OnNet('restaurant:removePlacedMaterial', function(mappingId, materialId)
    local placedMaterialList = spawnedPlacedMaterial[mappingId]
    if not placedMaterialList then return end

    local targetMaterial = placedMaterialList[materialId]
    if not targetMaterial then return end

    destroyPlacedMaterial(targetMaterial)
    placedMaterialList[materialId] = nil
end)

netEvent:OnNet('restaurant:attachTrayProduct', function(mappingId, trayId, productType)
    local placedMaterialList = spawnedPlacedMaterial[mappingId]
    if not placedMaterialList then return end

    local trayObject = placedMaterialList[trayId]
    if not trayObject then return end

    if not trayObject.products then
        trayObject.products = {}
    end

    trayObject.products[#trayObject.products + 1] = spawnTrayProduct(trayObject.handle, productType)
end)

netEvent:OnNet('restaurant:deleteTrayWithProducts', function(mappingId, trayId)
    local placedMaterialList = spawnedPlacedMaterial[mappingId]
    if not placedMaterialList then return end

    local trayObject = placedMaterialList[trayId]
    if not trayObject then return end

    destroyPlacedMaterial(trayObject)
    placedMaterialList[trayId] = nil
end)

netEvent:OnNet('restaurant:deleteTrayProduct', function(mappingId, trayId, productType)
    local placedMaterialList = spawnedPlacedMaterial[mappingId]
    if not placedMaterialList then return end

    local trayObject = placedMaterialList[trayId]
    if not trayObject then return end

    if trayObject.products then
        local productData = s.MaterialsObjects[productType]

        for i = 1, #trayObject.products do
            local object = trayObject.products[i]

            if GetEntityModel(object) == productData.model then
                GAME.DeleteEntity(object)
                table.remove(trayObject.products, i)
                break
            end
        end
    end
end)

local function getMaterialTypeFromNetAttachedEntity(netAttachedEntity)
    local materialType = nil

    for _, id in pairs(m.MaterialTypes) do
        if netAttachedEntity.group == GetHashKey(('restaurant_material_%s'):format(id)) then
            materialType = id
            break
        end
    end

    return materialType
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    local materialType = getMaterialTypeFromNetAttachedEntity(netAttachedEntity)
    if materialType == nil then return end

    local isCarried = m.currentCarriedMaterial and m.currentCarriedMaterial._type == materialType

    if netAttachedEntity.toPlayerServerId == CPlayer().ServerID and not isCarried then
        m.currentCarriedMaterial = { _type = materialType }

        startMaterialCarrying(materialType)

        if materialType == m.MaterialTypes.EMPTY_CUP then
            GAME.Notification(i18n('fill_cup_at_the_machine'))
        end

        s:emit('materialCarried', materialType)
    end

    if materialType == m.MaterialTypes.TRAY then
        if type(netAttachedEntity.state) ~= 'string' then
            return
        end

        local products = json.decode(netAttachedEntity.state)
        spawnAllTrayProducts(netAttachedEntity.handle, products)
    end
end)

s:on('promptControlReleasedZone', function(job, zone, zoneId)
    lastJob = job

    if zoneId == 'Fridge' then
        openFridge()
    end
end)

local jobTargets = {}

local ui = Modules.Get('ui')

netEvent:OnNet('restaurant:fridgeStockUpdated', function(mappingId, stock)
    local mapping = s.GetMapping(mappingId)
    if not mapping then return end

    mapping.netEvent.data.fridgeStock = stock

    s:emit('fridgeStockUpdated')
end)

function s.CountItem(itemName, societyId)
    local count = 0

    for _, invItem in ipairs(CPlayer.GetCharacterInventory():GetItems(itemName)) do
        count += invItem.amount
    end

    local mapping = societyId and m.HasPermission(m.GetCurrentJob(societyId), E.SGPermissions.ACCESS_ITEMS) and s.GetSocietyMapping(societyId)

    if mapping then
        count += mapping.netEvent.data.fridgeStock[itemName] or 0
    end

    return count
end

function s.GetItemLabel(itemName, societyId)
    local job = s:GetWorldNodeFromSocietyId(societyId)
    local preset = job and s.GetPreset(job.preset)

    return preset and preset.itemLabels[itemName] or itemName
end

function s.GetMissingItemsReason(items, societyId)
    for _, needed in ipairs(items) do
        if s.CountItem(needed.name, societyId) < needed.amount then
            return i18n('restaurant_requires_item', s.GetItemLabel(needed.name, societyId))
        end
    end
end

local function openDrinkRadial(mappingData)
    local preset = s.GetPreset(mappingData.preset)
    local drinks = {}

    for _, recipe in ipairs(preset and preset.recipes or {}) do
        if recipe.recipeType == m.RecipesTypes.DRINK then
            local reason = s.GetMissingItemsReason(recipe.neededItems, mappingData.societyId)

            drinks[#drinks + 1] = { id = recipe.producedItem, label = recipe.name, icon = 'cup-soda', disabled = reason ~= nil, reason = reason }
        end
    end

    ui.OpenRadial(drinks, function(producedItem)
        fillCup(mappingData, producedItem)
    end)
end

local function onJobRestaurantCreated(jobNode)
    local mappingData = jobNode
    local jobId = jobNode.societyId

    local drinkMachine = target.Box({ coords = mappingData.drinkMachineCoords.xyz, width = 1.0, length = 1.0, heading = mappingData.drinkMachineCoords.w }, { distance = 1.5, mode = 'prompt' })

    drinkMachine:ShowWhen(function()
        return CPlayer.IsCharacterInSociety(jobId)
    end)

    local fill = drinkMachine:AddOption(i18n('fill_cup'), 'cup-soda')

    fill:on('select', function()
        openDrinkRadial(mappingData)
    end)

    fill:UnlockWhen(function()
        if isDoingFillingAnim or not (m.currentCarriedMaterial and m.currentCarriedMaterial._type == m.MaterialTypes.EMPTY_CUP) then
            return false, i18n('restaurant_empty_cup_required')
        end

        local preset = s.GetPreset(mappingData.preset)
        local reason = nil

        for _, recipe in ipairs(preset and preset.recipes or {}) do
            if recipe.recipeType == m.RecipesTypes.DRINK then
                reason = s.GetMissingItemsReason(recipe.neededItems, jobId)

                if not reason then
                    return true
                end
            end
        end

        return false, reason
    end)

    local trash = target.Box({ coords = mappingData.trashCoords.xyz, width = 0.5, length = 0.5, heading = mappingData.trashCoords.w, z = { 0.0, 1.0 } }, { distance = 1.5, mode = 'prompt' })

    trash:ShowWhen(function()
        return CPlayer.IsCharacterInSociety(jobId)
    end)

    local drop = trash:AddOption(i18n('drop'), 'trash')

    drop:on('select', function()
        throwCarriedMaterial(jobId)
    end)

    drop:UnlockWhen(function()
        if m.currentCarriedMaterial == nil then
            return false, i18n('restaurant_nothing_to_throw')
        end

        return true
    end)

    jobTargets[jobId] = { drinkMachine = drinkMachine, trash = trash }
end

local function onJobRestaurantDestroyed(jobNode)
    local targets = jobTargets[jobNode.societyId]

    if targets then
        targets.drinkMachine:Destroy()
        targets.trash:Destroy()
        jobTargets[jobNode.societyId] = nil
    end
end

if DEV then
    RegisterCommand('material', function(source, args)
        local materialType = tonumber(args[1])

        m.PickJob(function(job)
            if not job then return end
            s.TakeMaterial(job.id, materialType)
        end, s)
    end)

    RegisterCommand('debug_mapping', function()
        SetFocusPosAndVel(0.0, 0.0, 0.0)
        Wait(1000)
        ClearFocus()
    end)
end

function s.SetupMappingLifecycle(setupMapping, onJobCreated, onJobDestroyed)
    local jobsManager = worldEditorMod.GetNodeManager('restaurant')
    if not jobsManager then
        return
    end

    local function onJobNode(jobNode)
        setupMapping(jobNode)
        onJobCreated(jobNode)
    end

    for _, jobNode in pairs(jobsManager:GetAllNodes()) do
        onJobNode(jobNode)
    end

    jobsManager:on('created', onJobNode)
    jobsManager:on('destroyed', onJobDestroyed)
end

m:OnStart(function()
    local function setupMapping(mapping)
        local mappingNetEvent = mapping.netEvent
        if mappingNetEvent.mainListenersAttached then
            return
        end
        mappingNetEvent.mainListenersAttached = true

        local mappingId = mapping.id

        mappingNetEvent:on('subscribed', function()
            local data = mappingNetEvent.data

            for i = 1, #data.fillingCups do
                local cup = data.fillingCups[i]
                spawnCup(mappingId, cup.coordsIndex, cup.full, cup.recipeId, cup.societyId)
            end

            for id, material in pairs(data.placedMaterial) do
                spawnPlacedMaterial(id, mappingId, material.societyId, material.coords, material.heading, material.type, material.extra)
            end
        end)

        mappingNetEvent:on('unsubscribed', function()
            local cups = spawnedCups[mappingId]

            if cups then
                for _, cup in pairs(cups) do
                    destroyFillingCup(mappingId, cup)
                end

                spawnedCups[mappingId] = nil
            end

            local placedMaterial = spawnedPlacedMaterial[mappingId]
            if placedMaterial then
                for _, placedMaterialData in pairs(placedMaterial) do
                    destroyPlacedMaterial(placedMaterialData)
                end

                spawnedPlacedMaterial[mappingId] = nil
            end
        end)
    end

    s.SetupMappingLifecycle(setupMapping, onJobRestaurantCreated, onJobRestaurantDestroyed)
end)
