--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local emotes = Modules.Get('emotes-gta5')

local vehicleMod = Modules.Get('vehicle')

local spawnedPeds = {}

local followedPeds = {}
local isFollowThreadRunning = false

local isPreviewing = false
local previewInfo = nil

function m.DisablePreview()
    if not isPreviewing then
        return
    end

    isPreviewing = false
end

function m.SetPreviewEntity(entityType, model)
    previewInfo = {
        type = entityType,
        model = model,
        entity = nil
    }

    if isPreviewing then
        return
    end

    isPreviewing = true

    m:ThreadNow(function()
        local activePreviewInfo = {}

        local function removePreviewEntity()
            if activePreviewInfo.entity then
                GAME.DeleteEntity(activePreviewInfo.entity)
                activePreviewInfo.entity = nil
            else
                SetModelAsNoLongerNeeded(activePreviewInfo.model)
            end
        end

        local function calculateEntityCoords(_model)
            local minDim, maxDim = GetModelDimensions(_model)
            local dim = maxDim - minDim
            local maxDimAxis = math.max(dim.x, dim.y, dim.z)

            local worldVector, normalVector = GetWorldCoordFromScreenCoord(0.5, 0.5)
            return worldVector + normalVector * (6 + (maxDimAxis / 2))
        end

        while true do
            if not isPreviewing then
                removePreviewEntity()
                break
            end

            if activePreviewInfo ~= previewInfo then
                removePreviewEntity()
                activePreviewInfo = previewInfo
            end

            if not activePreviewInfo.entity then
                if not HasModelLoaded(activePreviewInfo.model) then
                    RequestModel(activePreviewInfo.model)
                    goto continue
                end

                local coords = calculateEntityCoords(activePreviewInfo.model)
                local camRot = GetGameplayCamRot(rageE.EulerRotOrder.YXZ)

                if activePreviewInfo.type == rageE.EntityType.Ped then
                    local heading = (camRot.z + 180.0) % 360
                    activePreviewInfo.entity = GAME.SpawnPed(activePreviewInfo.model, coords, heading, false, true)
                    SetPedDefaultComponentVariation(activePreviewInfo.entity)
                    SetBlockingOfNonTemporaryEvents(activePreviewInfo.entity, true)
                elseif activePreviewInfo.type == rageE.EntityType.Vehicle then
                    local heading = (camRot.z + 270.0) % 360
                    activePreviewInfo.entity = GAME.SpawnVehicle(activePreviewInfo.model, coords, heading, false, true)
                elseif activePreviewInfo.type == rageE.EntityType.Object then
                    activePreviewInfo.entity = GAME.SpawnObject(activePreviewInfo.model, coords, false, false, true, true)
                end

                SetEntityCoordsNoOffset(activePreviewInfo.entity, coords.x, coords.y, coords.z, false , false , true )
                SetEntityAlpha(activePreviewInfo.entity, 200, false)
                SetEntityCollision(activePreviewInfo.entity, false, false)
                SetEntityInvincible(activePreviewInfo.entity, true)
                FreezeEntityPosition(activePreviewInfo.entity, true)
            else
                local coords = calculateEntityCoords(activePreviewInfo.model)
                SetEntityCoordsNoOffset(activePreviewInfo.entity, coords.x, coords.y, coords.z, false , false , true )

                local headingSpeed = 40.0
                local newHeading = GetEntityHeading(activePreviewInfo.entity) + (headingSpeed * GetFrameTime())
                SetEntityHeading(activePreviewInfo.entity, newHeading)
            end

            :: continue ::
            Wait(0)
        end
    end)
end

function m.CreateSpawnMenu()
    m.spawnMenu = SEED.Classes.xMenu('admin_spawn_menu', i18n("spawns"), i18n("category"))

    m.adminMenu:AddButton(i18n("spawns")):SetRightText("➤"):on('buttonPress', function()
        if not CPlayer.HasPermission('spawn_entities') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenToNextMenu(m.spawnMenu, true)
    end):SetIcon('wand-sparkles')

    m.CreatePersistentPropsMenu()
    if not MATCH_PROJECT('rp:ninja') then
        m.CreateSpawnVehicleMenu()
        m.CreateSpawnPedMenu()
    end
    m.CreateSpawnObjectMenu()
    m.CreateSpawnParticleMenu()
end

local VEHICLE_CLASS_CATEGORIES <const> = {
    [rageE.VehicleClass.COMPACT] = 'compacts',
    [rageE.VehicleClass.SEDAN] = 'sedans',
    [rageE.VehicleClass.SUV] = 'suvs',
    [rageE.VehicleClass.COUPE] = 'coupes',
    [rageE.VehicleClass.MUSCLE] = 'muscle',
    [rageE.VehicleClass.SPORT_CLASSIC] = 'sportsclassics',
    [rageE.VehicleClass.SPORT] = 'sports',
    [rageE.VehicleClass.SUPER] = 'super',
    [rageE.VehicleClass.MOTORCYCLE] = 'motorcycles',
    [rageE.VehicleClass.OFF_ROAD] = 'offroad',
    [rageE.VehicleClass.INDUSTRIAL] = 'industrial',
    [rageE.VehicleClass.UTILITY] = 'utility',
    [rageE.VehicleClass.VAN] = 'vans',
    [rageE.VehicleClass.CYCLE] = 'cycles',
    [rageE.VehicleClass.BOAT] = 'boats',
    [rageE.VehicleClass.HELICOPTER] = 'helicopters',
    [rageE.VehicleClass.PLANE] = 'planes',
    [rageE.VehicleClass.SERVICE] = 'service',
    [rageE.VehicleClass.EMERGENCY] = 'emergency',
    [rageE.VehicleClass.MILITARY] = 'military',
    [rageE.VehicleClass.COMMERCIAL] = 'commercials'
}

local vehicleCategoriesList = nil
local activeVehicleCategory = nil

local function compareVehicleNames(a, b)
    return a.name < b.name
end

local function getVehicleCategories()
    if vehicleCategoriesList then
        return vehicleCategoriesList
    end

    local vehiclesByCategory <const> = { other = {} }
    local vehicles <const> = m.GetVehicles()

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local categoryId <const> = VEHICLE_CLASS_CATEGORIES[vehicle.class] or 'other'
        local categoryVehicles = vehiclesByCategory[categoryId]

        if not categoryVehicles then
            categoryVehicles = {}
            vehiclesByCategory[categoryId] = categoryVehicles
        end

        categoryVehicles[#categoryVehicles + 1] = vehicle
    end

    local otherVehicles <const> = vehiclesByCategory.other

    for categoryId, categoryVehicles in pairs(vehiclesByCategory) do
        if categoryId ~= 'other' and #categoryVehicles <= 2 then
            vehiclesByCategory[categoryId] = nil
            table.move(categoryVehicles, 1, #categoryVehicles, #otherVehicles + 1, otherVehicles)
        end
    end

    local categories <const> = {}

    for categoryId, categoryVehicles in pairs(vehiclesByCategory) do
        if #categoryVehicles > 0 then
            table.sort(categoryVehicles, compareVehicleNames)

            categories[#categories + 1] = {
                label = categoryId == 'other' and i18n("others") or vehicleMod.VehicleCategories[categoryId].label,
                vehicles = categoryVehicles
            }
        end
    end

    table.sort(categories, function(a, b)
        return a.label < b.label
    end)

    vehicleCategoriesList = categories

    return categories
end

local function searchVehicles(search)
    local matches <const> = {}
    local searchLowered <const> = search:lower()
    local vehicles <const> = m.GetVehicles()

    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        if vehicle.name:lower():find(searchLowered, 1, true) or vehicle.modelKey:lower():find(searchLowered, 1, true) then
            matches[#matches + 1] = vehicle
        end
    end

    table.sort(matches, compareVehicleNames)

    return matches
end

local function addVehicleButtons(menu, vehicles)
    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        local btn = menu:AddButton(('%s (%s)'):format(vehicle.name, vehicle.modelKey), i18n('vehicle_spawn_admin_hint')):SetIcon('car'):on('buttonPress', function()
            local keepOldVeh = IsControlPressed(0, m.KeepVehSpawnKey) or IsDisabledControlPressed(0, m.KeepVehSpawnKey)

            m:EmitServer('spawnVehicle', vehicle.model, GetEntityHeading(CPlayer().Ped), keepOldVeh)
        end)

        btn:on('hovered', function()
            m.SetPreviewEntity(rageE.EntityType.Vehicle, vehicle.model)
        end)
    end
end

function m.CreateSpawnVehicleMenu()
    m.spawnVehicleMenu = SEED.Classes.xMenu('admin_spawn_vehicle_menu', i18nU("vehicles"), i18n("category"))

    m.spawnVehicleCategoryMenu = SEED.Classes.xMenu('admin_spawn_vehicle_category_menu', i18nU("vehicles"), i18n("vehicle_list"))
    m.spawnVehicleCategoryMenu:SetSearchable(true, i18n("search_a_vehicle"))

    m.spawnVehicleMenu:on('close', function()
        m.DisablePreview()
    end)

    m.spawnVehicleCategoryMenu:on('close', function()
        m.DisablePreview()
    end)

    m.spawnVehicleCategoryMenu:on('beforeOpening', function()
        m.spawnVehicleCategoryMenu:Reset()
        addVehicleButtons(m.spawnVehicleCategoryMenu, activeVehicleCategory.vehicles)
        m.spawnVehicleCategoryMenu:Refresh()
    end)

    m.spawnMenu:AddSubmenu(m.spawnVehicleMenu):SetIcon('car'):on('buttonPress', function()
        m.RefreshVehicleMenu()
    end)
end

function m.RefreshVehicleMenu(foundVehicles)
    local menu <const> = m.spawnVehicleMenu

    menu:Reset()

    if foundVehicles then
        menu:AddButton(i18n("reset")):SetIcon('rotate-ccw'):on('buttonPress', function()
            m.RefreshVehicleMenu()
        end)

        addVehicleButtons(menu, foundVehicles)
    else
        local searchInput <const> = menu:AddInput(i18n("search_a_vehicle"), nil, i18n("model")):SetIcon('search'):SetMaxLength(40):SetMinLength(1)

        searchInput:on('inputChange', function(value)
            m.RefreshVehicleMenu(searchVehicles(value))
        end)

        local categories <const> = getVehicleCategories()

        for i = 1, #categories do
            local category <const> = categories[i]

            menu:AddButton(category.label):SetIcon('folder'):SetRightText('➤'):on('buttonPress', function()
                activeVehicleCategory = category
                m.spawnVehicleCategoryMenu.label = category.label
                menu:SwitchTo(m.spawnVehicleCategoryMenu)
            end)
        end
    end

    menu:Refresh()
end

do
    local pedPickerMenu = nil
    local pedCategoryMenu = nil
    local pedPickerCb = nil
    local pedPickerCloseCb = nil
    local pedPickerChoices = nil
    local pedPickerCategories = nil
    local defaultPedCategories = nil
    local activePedCategory = nil

    local function finishPedPicker()
        m.DisablePreview()

        if pedPickerCloseCb then
            pedPickerCloseCb()
            pedPickerCloseCb = nil
        end
    end

    local function buildPedCategories(modelKeys)
        local groups <const> = {}
        local others <const> = {}

        for i = 1, #modelKeys do
            local modelKey <const> = modelKeys[i]
            local category <const> = m.GetPedCategory(modelKey)

            if not category then
                others[#others + 1] = modelKey
            else
                local group = groups[category.id]

                if not group then
                    group = { label = i18n(category.label), peds = {} }
                    groups[category.id] = group
                end

                group.peds[#group.peds + 1] = modelKey
            end
        end

        local list <const> = {}

        for _, group in pairs(groups) do
            table.sort(group.peds)
            list[#list + 1] = group
        end

        table.sort(list, function(a, b)
            return a.label < b.label
        end)

        if #others > 0 then
            table.sort(others)
            list[#list + 1] = { label = i18n("others"), peds = others }
        end

        return list
    end

    local function searchPeds(search)
        local matches <const> = {}
        local searchLowered <const> = search:lower()

        for i = 1, #pedPickerChoices do
            local modelKey <const> = pedPickerChoices[i]

            if modelKey:lower():find(searchLowered, 1, true) then
                matches[#matches + 1] = modelKey
            end
        end

        return matches
    end

    local function addPedButtons(menu, modelKeys)
        for i = 1, #modelKeys do
            local pedModelKey <const> = modelKeys[i]

            local btn = menu:AddButton(pedModelKey):SetIcon('user'):on('buttonPress', function()
                pedPickerCb(pedModelKey)
            end)

            btn:on('hovered', function()
                m.SetPreviewEntity(rageE.EntityType.Ped, GetHashKey(pedModelKey))
            end)
        end
    end

    local function refreshPedPickerMenu(foundPeds)
        pedPickerMenu:Reset()

        local writePedInput = pedPickerMenu:AddInput(i18n("admin_write_ped"), nil, i18n("model_name")):SetMinLength(1)
        writePedInput:SetIcon('keyboard')
        writePedInput:on('inputChange', function(value)
            local pedModel <const> = GetHashKey(value)

            if not IsModelInCdimage(pedModel) or not IsModelAPed(pedModel) then
                GAME.Notification(i18n("admin_invalid_ped"))
                writePedInput:SetValue(nil)
                return
            end

            pedPickerCb(value)
        end)

        if foundPeds then
            pedPickerMenu:AddButton(i18n("reset")):SetIcon('rotate-ccw'):on('buttonPress', function()
                refreshPedPickerMenu()
            end)

            addPedButtons(pedPickerMenu, foundPeds)
        else
            local searchInput <const> = pedPickerMenu:AddInput(i18n("admin_search_ped"), nil, i18n("model")):SetIcon('search'):SetMaxLength(40):SetMinLength(1)

            searchInput:on('inputChange', function(value)
                refreshPedPickerMenu(searchPeds(value))
            end)

            for i = 1, #pedPickerCategories do
                local category <const> = pedPickerCategories[i]

                pedPickerMenu:AddButton(category.label):SetIcon('folder'):SetRightText('➤'):on('buttonPress', function()
                    activePedCategory = category
                    pedCategoryMenu.label = category.label
                    pedPickerMenu:SwitchTo(pedCategoryMenu)
                end)
            end
        end

        pedPickerMenu:Refresh()
    end

    m:OnStart(function()
        pedPickerMenu = SEED.Classes.xMenu('ped_picker_menu', i18n("peds"), i18n("category"))
        pedCategoryMenu = SEED.Classes.xMenu('ped_picker_category_menu', i18n("peds"), i18n("admin_peds_list"))
        pedCategoryMenu:SetSearchable(true, i18n("admin_search_ped"))

        pedCategoryMenu:on('beforeOpening', function()
            pedCategoryMenu:Reset()
            addPedButtons(pedCategoryMenu, activePedCategory.peds)
            pedCategoryMenu:Refresh()
        end)

        pedPickerMenu:on('close', function(_, nextMenu)
            if nextMenu == pedCategoryMenu then
                m.DisablePreview()
                return
            end

            finishPedPicker()
        end)

        pedCategoryMenu:on('close', function(_, nextMenu)
            if nextMenu == pedPickerMenu then
                m.DisablePreview()
                return
            end

            finishPedPicker()
        end)
    end)

    function m.OpenPedPickerMenu(cb, fromMenu, pedsChoices, closeCb)
        pedPickerCb = cb

        if closeCb then
            pedPickerCloseCb = closeCb
        end

        if pedsChoices then
            pedPickerChoices = pedsChoices
            pedPickerCategories = buildPedCategories(pedsChoices)
        else
            pedPickerChoices = m.GetPedsOrdered()
            defaultPedCategories = defaultPedCategories or buildPedCategories(pedPickerChoices)
            pedPickerCategories = defaultPedCategories
        end

        refreshPedPickerMenu()

        if fromMenu then
            fromMenu:SwitchTo(pedPickerMenu)
        else
            pedPickerMenu:Show(true)
        end
    end
end

function m.CreateSpawnPedMenu()
    m.spawnMenu:AddButton(i18n("peds")):SetIcon('user'):SetRightText("➤"):on('buttonPress', function()
        m.OpenPedPickerMenu(function(chosenPedModelKey)
            if not chosenPedModelKey then
                GAME.Notification(i18n("admin_no_ped_selected"))
                return
            end

            m:EmitServer('spawnPed', chosenPedModelKey, GetEntityHeading(CPlayer().Ped))
        end, m.spawnMenu)
    end)
end

local function isSpawnedPed(entity)
    if entity == 0 or not CPlayer.HasPermission('spawn_entities') then
        return false
    end

    if GetEntityType(entity) ~= rageE.EntityType.Ped or IsPedAPlayer(entity) or not NetworkGetEntityIsNetworked(entity) then
        return false
    end

    local netId <const> = NetworkGetNetworkIdFromEntity(entity)
    local isSpawned <const> = spawnedPeds[netId]

    if isSpawned ~= nil then
        return isSpawned
    end

    spawnedPeds[netId] = false

    m:EmitServerCb('isSpawnedPed', function(spawned)
        spawnedPeds[netId] = spawned == true
    end, netId)

    return false
end

local function watchFollowedPeds()
    if isFollowThreadRunning then
        return
    end

    isFollowThreadRunning = true

    m:ThreadNow(function()
        while next(followedPeds) do
            for netId, owner in pairs(followedPeds) do
                local ped <const> = NetworkGetEntityFromNetworkId(netId)

                if not DoesEntityExist(ped) then
                    followedPeds[netId] = nil
                    m:EmitServer('stopSpawnedPedFollow', netId)
                else
                    local currentOwner <const> = NetworkGetEntityOwner(ped)

                    if currentOwner ~= owner then
                        followedPeds[netId] = currentOwner
                        m:EmitServer('refreshSpawnedPedFollow', netId)
                    end
                end
            end

            Wait(1000)
        end

        isFollowThreadRunning = false
    end)
end

local function isFollowing(entity)
    return isSpawnedPed(entity) and followedPeds[NetworkGetNetworkIdFromEntity(entity)] ~= nil
end

local function canOrderFollow(entity)
    return IS_GTA5 and isSpawnedPed(entity)
end

local function toggleFollow(entity)
    local netId <const> = NetworkGetNetworkIdFromEntity(entity)
    local shouldFollow <const> = followedPeds[netId] == nil

    m:EmitServerCb('toggleSpawnedPedFollow', function(success)
        if not success then
            GAME.Notification(i18n("admin_ped_action_impossible"))
            return
        end

        if shouldFollow then
            followedPeds[netId] = NetworkGetEntityOwner(entity)
            watchFollowedPeds()
        else
            followedPeds[netId] = nil
        end

        GAME.Notification(shouldFollow and i18n("admin_ped_follows_you") or i18n("admin_ped_stops_following"))
    end, netId, shouldFollow)
end

local function openEmotesMenu(entity)
    local netId <const> = NetworkGetNetworkIdFromEntity(entity)
    local wasFollowing <const> = followedPeds[netId] ~= nil

    followedPeds[netId] = nil

    emotes.OpenEmotesMenuForPed(entity, function(emoteName, emoteType)
        m:EmitServer('playSpawnedPedEmote', netId, emoteName, emoteType)
    end, function()
        if not wasFollowing then
            return
        end

        if not DoesEntityExist(entity) then
            m:EmitServer('stopSpawnedPedFollow', netId)
            return
        end

        followedPeds[netId] = NetworkGetEntityOwner(entity)
        watchFollowedPeds()
        m:EmitServer('refreshSpawnedPedFollow', netId)
    end)
end

m.spawnedPedStaffActions = {
    {
        icon = 'person-standing',
        label = i18n("admin_ped_play_animation"),
        showWhen = function(ctx)
            return emotes ~= nil and isSpawnedPed(ctx.entity)
        end,
        onSelect = function(ctx)
            openEmotesMenu(ctx.entity)
        end
    },
    {
        icon = 'footprints',
        label = i18n("admin_ped_follow_me"),
        showWhen = function(ctx)
            return canOrderFollow(ctx.entity) and not isFollowing(ctx.entity)
        end,
        onSelect = function(ctx)
            toggleFollow(ctx.entity)
        end
    },
    {
        icon = 'hand',
        label = i18n("admin_ped_stop_follow_me"),
        showWhen = function(ctx)
            return isFollowing(ctx.entity)
        end,
        onSelect = function(ctx)
            toggleFollow(ctx.entity)
        end
    }
}

m:OnNet('followSpawnedPed', function(netId, targetServerId)
    if not NetworkDoesNetworkIdExist(netId) then
        return
    end

    local ped <const> = NetworkGetEntityFromNetworkId(netId)
    if not DoesEntityExist(ped) then
        return
    end

    if not targetServerId then
        ClearPedTasks(ped)
        return
    end

    local targetPlayer <const> = GetPlayerFromServerId(targetServerId)
    local targetPed <const> = targetPlayer ~= -1 and GetPlayerPed(targetPlayer) or 0

    if targetPed == 0 or not DoesEntityExist(targetPed) then
        return
    end

    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedKeepTask(ped, true)
    TaskFollowToOffsetOfEntity(ped, targetPed, 0.5, -1.5, 0.0, 2.0, -1, 1.5, true)
end)

m:OnNet('playSpawnedPedEmote', function(netId, emoteName, emoteType)
    if not emotes or not NetworkDoesNetworkIdExist(netId) then
        return
    end

    local ped <const> = NetworkGetEntityFromNetworkId(netId)
    if DoesEntityExist(ped) then
        emotes.PlayEmoteOnPed(ped, emoteName, emoteType)
    end
end)

local function searchObject(search, objectsData)
    local objects = {}
    local objectsLen = 0

    local strfind = string.find
    local strlower = string.lower

    search = strlower(search)

    for i = 1, #objectsData do
        local object = objectsData[i]

        if strfind(strlower(object), search) then
            objectsLen = objectsLen + 1
            objects[objectsLen] = object
        end
    end

    return objects
end

function m.OpenObjectPickerMenu(cb, fromMenu)
    if fromMenu then
        fromMenu:SwitchTo(m.spawnObjectMenu)
    else
        m.spawnObjectMenu:Show(true)
    end

    m.objects = {}
    m.placeObjectTool = m.PlaceObjectTool(nil)
    m.RefreshObjectMenu(cb)
end

local prepareSeq = 0
local lastSpawnedRotation = nil

function m.CreateSpawnObjectMenu()
    m.spawnObjectMenu = SEED.Classes.xMenu('admin_spawn_object_menu', i18n("layouts.words.objects"), i18n("admin_objects_list"))
    m.objectListMenu = SEED.Classes.xMenu('admin_spawn_object_list_menu', i18n("layouts.words.objects"), i18n("admin_objects_list"))

    m.spawnMenu:AddButton(i18n("layouts.words.objects")):SetRightText('➤'):SetIcon('sun'):on('buttonPress', function()
        m.OpenObjectPickerMenu(nil, m.spawnMenu)
    end)

    m.CreatePersistentPropsMenu()

    m.spawnObjectMenu:on('close', function()
        prepareSeq = prepareSeq + 1
        lastSpawnedRotation = nil
        if m.placeObjectTool and m.placeObjectTool:IsRunning() then
            m.placeObjectTool:Cancel()
        end
    end)

    m.objectListMenu:on('close', function(_, nextMenu)
        prepareSeq = prepareSeq + 1
        if nextMenu ~= m.spawnObjectMenu then
            lastSpawnedRotation = nil
        end
        if m.placeObjectTool and m.placeObjectTool:IsRunning() then
            m.placeObjectTool:Cancel()
        end
    end)
end

function m.CreateSpawnParticleMenu()
    m.spawnParticlesMenu = SEED.Classes.xMenu('admin_spawn_particle_menu', i18n("particles"), i18n("admin_play_particles"))

    m.spawnMenu:AddSubmenu(m.spawnParticlesMenu):SetIcon('sparkles')
    m.spawnParticlesMenu:on('beforeOpening', function()
        m.OpenParticlePresetsMenu(m.spawnParticlesMenu)
    end)
end

local function stopPlacingObject()
    prepareSeq = prepareSeq + 1
    if m.placeObjectTool and m.placeObjectTool:IsRunning() then
        m.placeObjectTool:Cancel()
    end
end

function m.RefreshObjectMenu(cb)
    m.spawnObjectMenu:Reset()

    m.spawnObjectMenu:AddButton(i18n("admin_persistent_props")):SetRightText('➤'):SetIcon('archive'):on('buttonPress', function()
        m.spawnObjectMenu:SwitchTo(m.persistentPropsMenu)
    end)

    local searchObjectInput = m.spawnObjectMenu:AddInput(i18n("admin_search_object"), nil, i18n("admin_object_name")):SetMaxLength(100):SetMinLength(1)
    searchObjectInput:SetIcon('search')
    searchObjectInput:on('inputChange', function(value)
        m.ShowObjectList(m.GetObjects(), cb, value)
    end)

    searchObjectInput:on('hovered', function()
        stopPlacingObject()
    end)

    local writeObjectInput = m.spawnObjectMenu:AddInput(i18n("admin_write_object"), nil, i18n("model_name")):SetMinLength(1)
    writeObjectInput:SetIcon('keyboard')
    writeObjectInput:on('inputChange', function(value)
        if not IsModelInCdimage(GetHashKey(value)) then
            GAME.Notification(i18n("admin_invalid_object"))
            writeObjectInput:SetValue(nil)
            return
        end

        m.ShowObjectList({ value }, cb)
    end)

    writeObjectInput:on('hovered', function()
        stopPlacingObject()
    end)

    m.ShowCategoriesForObjectMenu(cb)
    m.ShowAlphabetForObjectMenu(cb)

    m.spawnObjectMenu:Refresh()
end

function m.ShowObjectList(objectsData, cb, search)
    m.objectListMenu:Reset()

    local searchObjectInput = m.objectListMenu:AddInput(i18n("admin_search_object"), search, i18n("admin_object_name")):SetMaxLength(100):SetMinLength(1)
    searchObjectInput:SetIcon('search')
    searchObjectInput:on('inputChange', function(value)
        m.ShowObjectList(objectsData, cb, value)
    end)

    searchObjectInput:on('hovered', function()
        stopPlacingObject()
    end)

    local objectsList = search and searchObject(search, objectsData) or objectsData

    for i = 1, #objectsList do
        local objectModelKey = objectsList[i]
        m.objectListMenu:AddButton(objectModelKey):SetIcon('box'):on('hovered', function()
            m.PreparePlaceObjectTool(GetHashKey(objectModelKey), objectModelKey, cb)
        end)
    end

    if m.objectListMenu:IsVisible() then
        m.objectListMenu:Refresh()
    else
        m.spawnObjectMenu:SwitchTo(m.objectListMenu)
    end
end

function m.ShowCategoriesForObjectMenu(cb)
    local objectsByCategory = m.GetObjectsByCategory()

    m.spawnObjectMenu:AddSeparator(i18n("categories"))

    for i = 1, #m.ObjectCategories do
        local category = m.ObjectCategories[i]
        local categoryObjects = objectsByCategory[category.name]

        m.spawnObjectMenu:AddButton(i18n("admin_object_category_" .. category.name)):SetIcon(category.icon):SetRightText(tostring(#categoryObjects)):on('buttonPress', function()
            m.ShowObjectList(categoryObjects, cb)
        end)
    end
end

function m.ShowAlphabetForObjectMenu(cb)
    local objectsAlphabet, objectsAlphabetOrdered = m.GetObjectsAlphabet()

    m.spawnObjectMenu:AddSeparator(i18n("alphabetical_order"))

    for i = 1, #objectsAlphabetOrdered do
        local letter = objectsAlphabetOrdered[i]

        m.spawnObjectMenu:AddButton(letter):SetIcon('a-large-small'):on('buttonPress', function()
            m.ShowObjectList(objectsAlphabet[letter], cb)
        end)
    end
end

function m.PreparePlaceObjectTool(objectModel, objectModelKey, cb)
    prepareSeq = prepareSeq + 1
    local seq = prepareSeq

    if m.placeObjectTool.objectId and DoesEntityExist(m.placeObjectTool.objectId) then
        GAME.DeleteEntity(m.placeObjectTool.objectId)
        m.placeObjectTool.objectId = nil
    end

    for i = 1, #m.objects do
        local object = m.objects[i]
        GAME.DeleteEntity(object)
    end

    table.wipe(m.objects)

    GAME.RequestModel(objectModel)

    if seq ~= prepareSeq or not m.objectListMenu:IsVisible() then
        return
    end

    m.placeObjectTool:OnValidate(function(coords, rotation, needFreeze, scale)
        lastSpawnedRotation = rotation
        if not cb then
            m:EmitServer('spawnObject', objectModel, coords, rotation, needFreeze, scale)
        else
            cb(objectModel, objectModelKey)
        end

        m.PreparePlaceObjectTool(objectModel, objectModelKey, cb)
    end)

    m.placeObjectTool:OnStop(function()
        for i = 1, #m.objects do
            local object = m.objects[i]
            GAME.DeleteEntity(object)
        end

        table.wipe(m.objects)
    end)

    m.placeObjectTool:StartPlaceObject()

    local minDim, maxDim = GetModelDimensions(objectModel)
    local dim = maxDim - minDim
    local maxDimAxis = math.max(dim.x, dim.y, dim.z)

    local worldVector, normalVector = GetWorldCoordFromScreenCoord(0.5, 0.5)
    local coords = worldVector + normalVector * (6 + (maxDimAxis / 2))

    local object = GAME.SpawnObject(objectModel, coords)
    local targetMod = Modules.Get('target')
    if targetMod and targetMod.Ignore then
        targetMod.Ignore(object)
    end
    m.objects[#m.objects + 1] = object
    m.placeObjectTool:SetObject(object, nil, {
        modelName = objectModelKey,
        restoreOnCancel = false,
        hasPreviewMenu = true,
        rotation = lastSpawnedRotation,
    })
end
