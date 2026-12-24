--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local colours = Modules.Get("colours")

local target = Modules.Get("target")

local inventory = Modules.Get("inventory")

local jobsbuilder = Modules.Get("jobsbuilder")

local environment = Modules.Get("environment")

local ui = Modules.Get("ui")

local vehicleMod = Modules.Get("vehicle")

local worldEditorMod = Modules.Get("world-editor")

local ERRORS <const> = {
    [0x1] = "generic_error",
    [0x2] = "already_rang",
    [0x3] = "property_temporary_unavailable",
    [0x4] = "invalid_pin",
    [0x5] = "property_interior_under_construction",
    [0x6] = "invitation_expired",
    [0x7] = "cannot_enter_as_guest_if_holder",
    [0x8] = "not_enough_perms",
    [0x9] = "wait_before_doing_action_again",
    [0xA] = "property_under_construction",
    [0xB] = "needs_to_be_in_staff_mode",
    [0xC] = "garage_reached_vehicles_limit",
    [0xD] = "cant_store_vehicle",
    [0xE] = "no_lockpick",
    [0xF] = "property_not_burglable",
    [0x10] = "spot_already_searched",
    [0x11] = "too_far",
    [0x12] = "not_a_security_agent",
    [0x13] = "alarm_already_installed",
    [0x14] = "property_recently_burgled",
    [0x15] = "inventory_full",
    [0x16] = "property_roommates_limit_reached",
    [0x17] = "no_burglary_alarm",
    [0x19] = "no_alarm_installed",
    [0x1A] = "not_enough_cops"
}

function m.GetErrorLocale(errorCode)
    return ERRORS[errorCode]
end

local blips = {}
local propertyZones = {}
local stashMenu = nil
local currentStashZone = nil
local fixWeatherGeneration = 0

local function removePropertyZones()
    for i = 1, #blips do
        blips[i]:Remove()
    end
    table.wipe(blips)

    for i = 1, #propertyZones do
        propertyZones[i]:Destroy()
    end
    table.wipe(propertyZones)
end

local function openCloakroom(onClosed)
    local clothesShops = Modules.Get('clothes-shops-gta5')

    if not clothesShops or not clothesShops.OpenHomeWardrobe then
        GAME.Notification(i18n('generic_error'))

        if onClosed then
            onClosed()
        end

        return
    end

    clothesShops.OpenHomeWardrobe(onClosed)
end

local function openCurrentPropertyInventory()
    m:TriggerServerCallback("togglePropertyStashSubscriber", function(err)
        if err then
            GAME.Notification(type(err) == 'string' and i18n(err) or i18n('generic_error'))
            return
        end

        inventory.OpenInventory({
            target = {
                id = m.currentProperty.data.inventoryId,
                name = i18n('safe')
            },
            hooks = {
                ["removeTargetItem"] = function(data, cb)
                    m:EmitServer("getPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, false, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["addTargetItem"] = function(data, cb)
                    m:EmitServer("putPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, false, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["dropTargetItem"] = function(data, cb)
                    m:EmitServer("dropPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, false, data.fromSlot)
                    cb()
                end,
                ["pickupToTarget"] = function(data, cb)
                    m:EmitServer("putPropertyStashLoot", m.currentProperty.data.id, data.lootId, false, data.toSlot)
                    cb()
                end,
                ["closed"] = function()
                    m:TriggerServerCallback("togglePropertyStashSubscriber", function()
                    end, m.currentProperty.data.id, false, false)
                end
            }
        })
    end, m.currentProperty.data.id, true, false)
end

local function openCurrentPropertyPrivateInventory()
    m:TriggerServerCallback('togglePropertyStashSubscriber', function(err)
        if err then
            GAME.Notification(type(err) == 'string' and i18n(err) or i18n('generic_error'))
            return
        end

        inventory.OpenInventory({
            target = {
                id = m.currentProperty.data.privateInventoryId,
                name = i18n('safe')
            },
            hooks = {
                ["removeTargetItem"] = function(data, cb)
                    m:EmitServer("getPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, true, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["addTargetItem"] = function(data, cb)
                    m:EmitServer("putPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, true, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["dropTargetItem"] = function(data, cb)
                    m:EmitServer("dropPropertyStashItem", m.currentProperty.data.id, data.name, data.amount, data.uniqueId, true, data.fromSlot)
                    cb()
                end,
                ["pickupToTarget"] = function(data, cb)
                    m:EmitServer("putPropertyStashLoot", m.currentProperty.data.id, data.lootId, true, data.toSlot)
                    cb()
                end,
                ["closed"] = function()
                    m:TriggerServerCallback("togglePropertyStashSubscriber", function()
                    end, m.currentProperty.data.id, false, true)
                end
            }
        })
    end, m.currentProperty.data.id, true, true)
end

local function openCharacterBelongings()
    local propertyId = m.currentProperty.data.id

    m:TriggerServerCallback('toggleBelongingsSubscriber', function(err, inventoryId)
        if err then
            GAME.Notification(type(err) == 'string' and i18n(err) or i18n('generic_error'))
            return
        end

        inventory.OpenInventory({
            target = {
                id = inventoryId,
                name = i18n('belongings_safe')
            },
            noNearby = true,
            hooks = {
                ["removeTargetItem"] = function(data, cb)
                    m:EmitServer("getBelongingsItem", propertyId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["addTargetItem"] = function(data, cb)
                    m:EmitServer("putBelongingsItem", propertyId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                    cb()
                end,
                ["closed"] = function()
                    m:TriggerServerCallback("toggleBelongingsSubscriber", function()
                    end, propertyId, false)
                end
            }
        })
    end, propertyId, true)
end

function m.LoadPropertyInterior(interiorCfg)
    local ipls = interiorCfg.extra.ipls
    if ipls and #ipls > 0 then
        for i = 1, #ipls do
            local ipl = ipls[i]
            RequestIpl(ipl)
        end
    end

    local objsInfo = interiorCfg.extra.objects
    if objsInfo then
        local spawnedObjects = {}

        for i = 1, #objsInfo do
            local objInfo = objsInfo[i]
            local object = GAME.SpawnObject(objInfo.model, objInfo.coords, false, true, objInfo.noOffset, true)

            local objRot = objInfo.rot
            if objRot then
                SetEntityRotation(object, objRot.x, objRot.y, objRot.z, rageE.EulerRotOrder.YXZ)
            end

            if objInfo.lodDist and objInfo.lodDist > 0 then
                SetEntityLodDist(object, objInfo.lodDist)
            end

            FreezeEntityPosition(object, true)
            spawnedObjects[i] = object
        end

        interiorCfg.extra.spawnedObjects = spawnedObjects
    end

    if interiorCfg.extra.loader then
        local interiorLoader = m.InteriorLoaders[interiorCfg.extra.loader]
        if interiorLoader then
            interiorLoader.load(interiorCfg.extra)
        end
    end

    fixWeatherGeneration = fixWeatherGeneration + 1
    local myGeneration = fixWeatherGeneration

    if environment.snowOnGround then
        ForceSnowPass(false)
    end

    m:ThreadNow(function()
        while fixWeatherGeneration == myGeneration do
            SetWeatherTypeOvertimePersist("EXTRASUNNY", 0.0)
            Wait(0)
        end

        environment.SyncWeather()
    end)
end

function m.UnloadPropertyInterior(interiorCfg)
    fixWeatherGeneration = fixWeatherGeneration + 1

    if environment.snowOnGround then
        ForceSnowPass(true)
    end

    local ipls = interiorCfg.extra.ipls
    if ipls and #ipls > 0 then
        for i = 1, #ipls do
            local ipl = ipls[i]
            RemoveIpl(ipl)
        end
    end

    local spawnedObjects = interiorCfg.extra.spawnedObjects
    if spawnedObjects then
        for i = 1, #spawnedObjects do
            GAME.DeleteEntity(spawnedObjects[i])
        end

        table.wipe(spawnedObjects)
        interiorCfg.extra.spawnedObjects = nil
    end

    if interiorCfg.extra.loader then
        local interiorLoader = m.InteriorLoaders[interiorCfg.extra.loader]
        if interiorLoader and interiorLoader.unload then
            interiorLoader.unload(interiorCfg.extra)
        end
    end
end

local function initInsideZone(zoneId, coords, options)
    local zoneCfg <const> = m.GetZoneCfg(zoneId)
    if not zoneCfg then
        IO.Warn(('properties: no config for zone %s, it is not made'):format(tostring(zoneId)))
        return
    end

    if not coords then
        IO.Warn(('properties: zone %s has no coords, it is not made'):format(tostring(zoneId)))
        return
    end

    options = options or {}

    local zoneColour <const> = colours.GetColour(zoneCfg.colour)
    local blipCfg <const> = zoneCfg.blip
    blips[#blips + 1] = GAME.RegisterBlip(coords)
        :SetSprite(blipCfg.sprite)
        :SetName(i18n(blipCfg.name))
        :SetColour(zoneColour.blipColour)
        :SetScale(0.5)
        :Init()

    local zone = target.Circle({ coords = coords.xyz + vec3(0.0, 0.0, 0.1), radius = options.radius or 0.5 }, { mode = 'prompt', promptDriverDistance = options.vehicle and 4.0 or nil })
    zone:AddOption(i18nU(zoneCfg.interactText)):on('select', function()
        m.TriggerZoneHandler(zoneId, zone, options)
    end)

    propertyZones[#propertyZones + 1] = zone
end

local inPropertyThread = false

local function ensureInPropertyThread()
    if inPropertyThread then
        return
    end

    inPropertyThread = true

    m:ThreadNow(function()
        while inPropertyThread and m.currentProperty ~= nil do
            local vehTrying = GetVehiclePedIsTryingToEnter(CPlayer().Ped)
            if vehTrying > 0 then
                if vehTrying ~= m.lastVehTrying then
                    m.PlayerTryToEnterVehicle(vehTrying)
                end
            else
                m.lastVehTrying = 0
            end

            Wait(0)
        end
    end)
end

local HOME_TIPS <const> = {
    { image = "safe", title = "private_safe", description = "property_tip_safe_desc" },
    { image = "door_code", title = "property_tip_door_code_title", description = "property_tip_door_code_desc" },
    { image = "decoration", title = "decoration", description = "property_tip_decoration_desc" },
}
local LAB_TIPS <const> = {
    lab_plant = { image = "lab_plant", title = "watering", description = "property_tip_lab_plant_desc" },
    lab_coke = { image = "lab_coke", title = "property_tip_lab_coke_title", description = "property_tip_lab_coke_desc" },
    lab_meth = { image = "lab_meth", title = "property_tip_lab_meth_title", description = "property_tip_lab_meth_desc" },
    lab_weapon = { image = "lab_weapon", title = "delivery", description = "property_tip_lab_weapon_desc" },
}

local function getTransitionTip(property)
    local propertyType <const> = m.PropertyType
    local tip

    if property.type == propertyType.LAB then
        tip = LAB_TIPS[property.extra.interiorId]
    elseif property.type == propertyType.HOUSE or property.type == propertyType.BUILDING or property.type == propertyType.APARTMENT then
        tip = HOME_TIPS[math.random(#HOME_TIPS)]
    end

    return tip and { title = i18n(tip.title), description = i18n(tip.description), bgImg = "properties/" .. tip.image }
end

local function getDoorCoords(property)
    local coords <const> = property.extra and property.extra.coords
    if coords then
        return coords
    end

    local parent <const> = property.parentId and m.GetLocalProperty(property.parentId)

    return parent and parent.coords
end

local DRIVER_VEHICLE_VALIDITY <const> = 20000
local DRIVER_VEHICLE_WAIT <const> = 4000
local DRIVER_VEHICLE_POLL <const> = 50
local DRIVER_SEAT_WAIT <const> = 1000

local VEHICLE_FADE_DURATION <const> = 750

function m.RememberDriverVehicle(vehicleNetId)
    m.driverVehicle = vehicleNetId and { netId = vehicleNetId, expiresAt = GetGameTimer() + DRIVER_VEHICLE_VALIDITY } or nil
end

function m.BeginVehicleTransition()
    m.isVehicleFaded = true

    SEED.DoScreenFadeOut(VEHICLE_FADE_DURATION)
    Wait(VEHICLE_FADE_DURATION)
end

function m.AbortVehicleTransition()
    m.RememberDriverVehicle(nil)

    if m.isVehicleFaded then
        m.isVehicleFaded = false

        SEED.DoScreenFadeIn(VEHICLE_FADE_DURATION)
    end
end

local function awaitVehicleEntity(netId)
    local waitUntil = GetGameTimer() + DRIVER_VEHICLE_WAIT

    repeat
        if NetworkDoesNetworkIdExist(netId) then
            local entity = NetworkGetEntityFromNetworkId(netId)

            if entity ~= 0 and DoesEntityExist(entity) then
                return entity
            end
        end

        Wait(DRIVER_VEHICLE_POLL)
    until GetGameTimer() >= waitUntil

    return nil
end

local function restoreDriverSeat()
    local remembered = m.driverVehicle
    m.driverVehicle = nil

    if not remembered or GetGameTimer() > remembered.expiresAt then
        return
    end

    local vehicle = awaitVehicleEntity(remembered.netId)

    if not vehicle then
        return
    end

    local playerPed = CPlayer().Ped
    local driver = GetPedInVehicleSeat(vehicle, -1)

    if driver == playerPed or (driver ~= 0 and IsPedAPlayer(driver)) then
        return
    end

    TaskWarpPedIntoVehicle(playerPed, vehicle, -1)

    local seatUntil = GetGameTimer() + DRIVER_SEAT_WAIT

    while GetPedInVehicleSeat(vehicle, -1) ~= playerPed and GetGameTimer() < seatUntil do
        Wait(0)
    end
end

local function teleportWithVehicle(coords, heading)
    restoreDriverSeat()

    GAME.Teleport(CPlayer().Ped, coords, { withVehicle = true, heading = heading })

    if CPlayer().InVehicle then
        vehicleMod.ReportTrunkTransitArrival()
    end
end

local EXIT_STEP <const> = 1.0

function m.EnterProperty(property, insidePermission, floorId, animate, reconnectIn, loadedCb)
    m:EmitSync('enteringProperty', property)

    floorId = floorId or 1

    if animate then
        local tip <const> = getTransitionTip(property)
        local wasFaded <const> = m.isVehicleFaded

        m.isVehicleFaded = false

        SEED.DoScreenFadeOut(750, tip)
        SEED.PlaySoundFile("properties_enter.ogg", E.SoundTypes.EFFECT, 0.3)
        Wait(tip and 2750 or (wasFaded and 0 or 750))
    end

    local interiorCfg <const> = m.GetInteriorCfg(property.extra.interiorId)
    m.LoadPropertyInterior(interiorCfg)

    if loadedCb then
        loadedCb()
    end

    if animate then
        Wait(750)
    end

    local arrivalCoords <const> = m.GetInteriorEntryCoords(interiorCfg, floorId, true)

    if not reconnectIn then
        local landing = arrivalCoords.xyz

        if not CPlayer().InVehicle then
            local heading <const> = math.rad(arrivalCoords.w or 0.0)
            landing = landing + vec3(-math.sin(heading), math.cos(heading), 0.0) * EXIT_STEP
        end

        teleportWithVehicle(landing, arrivalCoords.w)
    end

    local floors = interiorCfg.extra?.floors
    local arrivalFloor = floors and floors[floorId]
    local isGarageArrival = arrivalFloor ~= nil and not arrivalFloor.doorCoords
    local exitPlaced = false

    for zoneId, zoneCoords in pairs(interiorCfg.zones) do
        if insidePermission ~= m.PropertyPlayerPermission.BURGLAR or m.CanAccessZone(zoneId, insidePermission) then
            if zoneId == m.PropertyZone.DOOR and not isGarageArrival then
                zoneCoords = arrivalCoords
                exitPlaced = true
            end

            initInsideZone(zoneId, zoneCoords)
        end
    end

    if floors then
        for i = 1, #floors do
            local floor = floors[i]

            if floor.doorCoords then
                if i == floorId then
                    if not exitPlaced then
                        initInsideZone(m.PropertyZone.DOOR, arrivalCoords)
                        exitPlaced = true
                    end
                else
                    initInsideZone(m.PropertyZone.DOOR, floor.doorCoords)
                end
            end

            local garageExit = (i == floorId and isGarageArrival) and arrivalCoords or nil

            if floor.toOutCoords then
                initInsideZone(m.PropertyZone.GARAGE_DOOR, garageExit or floor.toOutCoords, { radius = floor.exitZoneRadius, vehicle = true })
                initInsideZone(m.PropertyZone.GARAGE_ELEVATOR, floor.coords)
            else
                initInsideZone(m.PropertyZone.GARAGE_DOOR, garageExit or floor.coords, { elevator = true, radius = floor.exitZoneRadius, vehicle = true })
            end
        end
    end

    if property.vehicles then
        for i = 1, #property.vehicles do
            local propertyVeh = property.vehicles[i]
            m.LoadVehicle(propertyVeh)
        end
    end

    m.UnloadFurnitures()
    Wait(0)

    m.currentProperty = {
        data = property,
        insidePermission = insidePermission,
        floorId = floorId,
        interiorCfg = interiorCfg
    }

    m.LoadFurnitures()

    ensureInPropertyThread()

    if animate then
        SEED.DoScreenFadeIn(750)
    end

    local doorCoords <const> = getDoorCoords(property)
    local address <const> = doorCoords and GAME.GetStreetLabelAtCoord(doorCoords)

    ui.streetOverride = doorCoords and { coords = doorCoords } or nil
    ui.territoryBanner = {
        name = address ~= "" and address or i18nU('property'),
        status = m.PropertyTypeLabels[property.type] or i18nU('property'),
        neutral = true
    }

    m:Emit('propertyEntered', m.currentProperty)
end

function m.LeaveProperty(outCoords, outHeading, animate, ignoreTp)
    local currentProperty = m.currentProperty

    m.Modeler:ForceClose()

    if animate then
        local wasFaded <const> = m.isVehicleFaded

        m.isVehicleFaded = false

        SEED.DoScreenFadeOut(750)
        SEED.PlaySoundFile("properties_left.ogg", E.SoundTypes.EFFECT, 0.3)

        if not wasFaded then
            Wait(750)
        end
    end

    removePropertyZones()
    m.UnloadFurnitures()

    if currentProperty.data.vehicles then
        IO.Debug(('Leaving property with %u vehicles'):format(#currentProperty.data.vehicles))
        for i = 1, #currentProperty.data.vehicles do
            local propertyVeh = currentProperty.data.vehicles[i]
            if not propertyVeh.entityNetId and propertyVeh.streamableVehicle then
                propertyVeh.streamableVehicle:Delete()
            end
        end
    end

    local interiorCfg <const> = currentProperty.interiorCfg
    m.UnloadPropertyInterior(interiorCfg)

    inPropertyThread = false
    m.currentProperty = nil
    ui.streetOverride = nil
    ui.territoryBanner = nil

    if not ignoreTp then
        teleportWithVehicle(outCoords, outHeading)
    end

    if animate then
        SEED.DoScreenFadeIn(750)
    end

    m:Emit('propertyLeft', currentProperty)
end

function m.TriggerZoneHandler(zoneId, zone)
    local zoneCfg = m.GetZoneCfg(zoneId)
    if not zoneCfg then
        return
    end

    if zoneCfg.restrictedTo and not m.CanAccessZone(zoneId, m.currentProperty.insidePermission) then
        GAME.Notification(i18n('not_enough_perms'))
        return
    end

    local handler = m.GetZoneHandler(zoneId)

    if handler then
        handler(zone)
    end
end

m:OnNet("someoneRang", function(targetCharacterId, targetHeadshotBase64)
    if not m.currentProperty then
        return
    end

    SEED.PlaySoundFile("properties_bell.ogg", E.SoundTypes.EFFECT, CFG.PropertyDoorBellVolume)

    if targetCharacterId then
        local propertyId = m.currentProperty.data.id

        GAME.ChoiceNotification(
            i18nU('property'),
            i18n('property_doorbell_rang'),
            i18n('property_doorbell_open_question'),
            targetHeadshotBase64,
            nil,
            function()
                m:TriggerServerCallback("inviteCharacter", function(errorCode)
                    if errorCode then
                        GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                        return
                    end

                    GAME.Notification(i18n('you_invited', i18n('property_doorbell_individual')))
                end, propertyId, targetCharacterId)
            end
        )
    end
end)

local function leaveOnFoot()
    m.RememberDriverVehicle(nil)

    m:TriggerServerCallback("leaveProperty", function(enterErrorCode, outCoords, outHeading)
        if enterErrorCode then
            GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
            return
        end

        m.LeaveProperty(outCoords, outHeading, true)
    end, m.currentProperty.data.id, nil)
end

local function usePassage(passage)
    m:EmitServerCb('useLinkedPassage', function(errorCode, propertyData, insidePermission)
        if errorCode then
            if type(errorCode) == 'number' then
                GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
            end

            return
        end

        SEED.DoScreenFadeOut(750)
        SEED.PlaySoundFile("properties_enter.ogg", E.SoundTypes.EFFECT, 0.3)
        Wait(750)

        m.LeaveProperty(nil, nil, false, true)
        m.EnterProperty(propertyData, insidePermission, 1, false)

        SEED.DoScreenFadeIn(750)
    end, m.currentProperty.data.id, passage.id)
end

local function addPassageButton(menu, passage)
    local isGarage <const> = passage.type == m.PropertyType.GARAGE
    local label <const> = passage.shared and i18n('shared_garage') or passage.label

    menu:AddButton(label, i18n(isGarage and 'property_passage_garage' or 'property_passage_home')):SetIcon(isGarage and 'car' or 'house'):on('buttonPress', function()
        menu:Show(false, true)
        usePassage(passage)
    end)
end

local function openDoorMenu()
    if not m.currentProperty.data.hasPassages then
        leaveOnFoot()
        return
    end

    m:EmitServerCb('getPropertyPassages', function(passages)
        if #passages == 0 then
            leaveOnFoot()
            return
        end

        local menu <const> = SEED.Classes.xMenu("property_passage", i18nU('property'), i18n('property_passage_title'), true, true)

        menu:AddButton(i18n('property_passage_leave')):SetIcon('door-open'):on('buttonPress', function()
            menu:Show(false, true)
            leaveOnFoot()
        end)

        local sharedGaragePassages = {}
        local privateGaragePassages = {}

        for i = 1, #passages do
            local passage <const> = passages[i]

            if passage.type ~= m.PropertyType.GARAGE then
                addPassageButton(menu, passage)
            elseif passage.shared then
                sharedGaragePassages[#sharedGaragePassages + 1] = passage
            else
                privateGaragePassages[#privateGaragePassages + 1] = passage
            end
        end

        if #sharedGaragePassages + #privateGaragePassages > 0 then
            menu:AddSeparator(i18n('property_passage_section_garages'))

            for i = 1, #sharedGaragePassages do
                addPassageButton(menu, sharedGaragePassages[i])
            end

            for i = 1, #privateGaragePassages do
                addPassageButton(menu, privateGaragePassages[i])
            end
        end

        menu:Show(true)
    end, m.currentProperty.data.id)
end

m.AddZoneHandler(m.PropertyZone.DOOR, function()
    if CPlayer().InVehicle then
        GAME.Notification(i18n('property_in_vehicle'))
        return
    end

    openDoorMenu()
end)

m.AddZoneHandler(m.PropertyZone.GARAGE_DOOR, function()
    if not CPlayer().InVehicle then
        openDoorMenu()
        return
    end

    if m.isVehicleFaded then
        return
    end

    local withVehicle = nil
    local passengers

    m.RememberDriverVehicle(nil)

    if CPlayer().InVehicle then
        local veh = CPlayer().Vehicle
        if NetworkGetEntityIsNetworked(veh) then
            withVehicle = NetworkGetNetworkIdFromEntity(veh)
            m.RememberDriverVehicle(withVehicle)
            if withVehicle and GetVehicleNumberOfPassengers(veh) ~= 0 then
                passengers = m.GetPassengers(veh)
            end
        end
    end

    if withVehicle then
        m.BeginVehicleTransition()
    end

    m:TriggerServerCallback("leaveProperty", function(enterErrorCode, outCoords, outHeading)
        if enterErrorCode then
            m.AbortVehicleTransition()

            if type(enterErrorCode) == 'number' then
                GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
            end

            return
        end

        m.LeaveProperty(outCoords, outHeading, true)
    end, m.currentProperty.data.id, withVehicle, passengers)
end)

local function openStashMenu()
    if not stashMenu then
        stashMenu = SEED.Classes.xMenu('property_stash_menu', i18n('safes'), i18n('safes_list'), true, true)
        stashMenu:on('close', function()
            currentStashZone:Resume()
        end)

        stashMenu:AddButton(i18n('public_safe')):SetIcon('archive'):on('buttonPress', function()
            stashMenu:Show(false)
            openCurrentPropertyInventory()
        end)

        stashMenu:AddButton(i18n('private_safe')):SetIcon('lock'):on('buttonPress', function()
            stashMenu:Show(false)
            openCurrentPropertyPrivateInventory()
        end)

        stashMenu:AddButton(i18n('belongings_safe')):SetIcon('briefcase'):on('buttonPress', function()
            stashMenu:Show(false)
            openCharacterBelongings()
        end)
    end

    stashMenu:Show(true)
end

m.AddZoneHandler(m.PropertyZone.STASH, function(zone)
    currentStashZone = zone
    currentStashZone:Pause()
    openStashMenu()
end)

m.AddZoneHandler(m.PropertyZone.MANAGE, function()
    m.Modeler:OpenMenu()
end)

m.AddZoneHandler(m.PropertyZone.CLOTHES, function(zone)
    zone:Pause()
    openCloakroom(function()
        zone:Resume()
    end)
end)

m:OnNet('refreshPermission', function(permission)
    if m.currentProperty then
        m.currentProperty.insidePermission = permission

        if m.Modeler.IsMenuActive then
            if permission < m.PropertyPlayerPermission.ROOMMATE then
                m.Modeler:ForceClose()
                return
            end

            m.Modeler:SendRoomMates()
            m.Modeler:SendAccessCode()
        end
    end
end)

m:OnNet('refreshRoomMates', function(data)
    if m.currentProperty then
        m.currentProperty.data.roomMates = data

        if m.Modeler.IsMenuActive then
            m.Modeler:SendRoomMates()
        end
    end
end)

m:OnNet('refreshRenewedDate', function(date, daysRemaining)
    if m.currentProperty then
        m.currentProperty.data.readableExpirationDate = date
        m.currentProperty.data.expirationDaysRemaining = daysRemaining

        if m.Modeler.IsMenuActive then
            m.Modeler:SendRental()
        end
    end
end)

m:OnNet('leaveProperty', function()
    if not m.currentProperty then
        return
    end

    m.LeaveProperty(m.currentProperty.data.extra.coords, nil, false)
end)

local VEHICLE_ARRIVAL_TIMEOUT <const> = 5000
local VEHICLE_ARRIVAL_DISTANCE <const> = 15.0

m:OnNet("enterWithVehicle", function(property, insidePermission, floorId)
    if m.currentProperty then
        SEED.DoScreenFadeIn(750)
        return
    end

    m.EnterProperty(property, insidePermission, floorId, true, true, function()
        local interiorCfg <const> = m.GetInteriorCfg(property.extra.interiorId)
        local entryCoords <const> = m.GetInteriorEntryCoords(interiorCfg, floorId or 1, true).xyz
        local timeout = GetGameTimer() + VEHICLE_ARRIVAL_TIMEOUT

        while #(GetEntityCoords(CPlayer().Ped) - entryCoords) > VEHICLE_ARRIVAL_DISTANCE and GetGameTimer() < timeout do
            Wait(100)
        end
    end)
end)

m:OnNet("leaveWithVehicle", function()
    if not m.currentProperty then
        SEED.DoScreenFadeIn(750)
        return
    end

    m.LeaveProperty(nil, nil, true, true)
end)

SEED.On('playerSpawning', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    local GM_DATA = CPlayer.Get('GM')
    local markedAsDeadOnLoad = GM_DATA.character.markedAsDeadOnLoad
    if markedAsDeadOnLoad and GM_DATA.character.timeDownMs == nil then
        return
    end

    local cacheDeadline <const> = GetGameTimer() + 10000

    while not m.HasPropertiesCache() do
        if GetGameTimer() >= cacheDeadline then
            IO.Warn('properties: the properties cache never arrived, spawning without it')
            return
        end

        Wait(0)
    end

    if not m.reconnectInProperty then
        return
    end

    local reconnectInProperty = m.reconnectInProperty
    m.reconnectInProperty = nil

    local outCoords = reconnectInProperty.outCoords
    if outCoords then
        spawn.coords, spawn.heading = outCoords.xyz, outCoords.w
        return
    end

    local nodesDeadline <const> = GetGameTimer() + 15000

    while not worldEditorMod.nodesLoaded do
        if GetGameTimer() >= nodesDeadline then
            IO.Warn('properties: the world editor nodes never loaded, spawning outside the property')
            return
        end

        Wait(100)
    end

    local p = promise.new()

    m:ThreadNow(function()
        m.EnterProperty(reconnectInProperty.property, reconnectInProperty.permission, reconnectInProperty.floorId, false, true, function()
            p:resolve()
        end)
    end)

    Citizen.Await(p)
end)

m:On('propertyEntered', function()
    local interiorCfg = m.currentProperty.interiorCfg
    if not interiorCfg.linkedToInterior then
        return
    end

    while m.currentProperty do
        local playerPed = CPlayer().Ped

        if GetInteriorFromEntity(playerPed) == 0 then
            local fallbackCoords = m.GetInteriorEntryCoords(interiorCfg, m.currentProperty.floorId, false)
            GAME.Teleport(playerPed, fallbackCoords)
        end

        m:Emit('insidePropertyTick', m.currentProperty)

        Wait(0)
    end
end)
