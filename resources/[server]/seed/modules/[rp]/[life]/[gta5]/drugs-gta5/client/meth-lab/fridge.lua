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

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local isConsultingFridge = false

local trayObjects = {}

local function deleteTrayObject(trayIndex)
    local object = trayObjects[trayIndex]

    if object then
        GAME.DeleteEntity(object)
        trayObjects[trayIndex] = nil
    end
end

local function renderFridgeInfos(renderText, coords)
    if isConsultingFridge then
        return
    end

    SetDrawOrigin(coords.x, coords.y, coords.z + 1.3, 0)

    local propertyData <const> = properties.currentProperty.data

    local fridgeTraysCount <const> = Utils.Table.Length(propertyData.fridge.trays)
    local traysLimit <const> = CFG.MethFridgeTraysLimit

    local usedSlotsColour <const> = fridgeTraysCount < traysLimit and '~g~' or '~r~'
    local fridgeText <const> = ('%s%d~s~/%d\n%s'):format(usedSlotsColour, fridgeTraysCount, traysLimit, i18n('drugs_fridge_temp', propertyData.fridge.temperature))
    renderText(('%s'):format(fridgeText), 0.0, 0.0, 4, 0.6, 255, 255, 255, 255, rageMenu.Enums.ALIGNMENT_CENTER, true, true)

    ClearDrawOrigin()
end

local function addTrayToFridge()
    if not m.IsCarryingMethTray then
        return
    end

    m:TriggerServerCallback('meth:addTrayToFridge', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        GAME.Notification(i18n('drugs_tray_stored'))
    end)
end

local function openFridgeTempInput()
    local rawInterval <const> = CFG.MethFridgeTempLimitInterval or {}
    local tempInterval <const> = { min = rawInterval.min or rawInterval[1] or -10, max = rawInterval.max or rawInterval[2] or 10 }
    local inputBox <const> = SEED.Classes.InputBox(i18n('drugs_fridge_temp_input', tempInterval.min, tempInterval.max), { type = 'number', maxCharacters = 2 })

    inputBox:on('confirmed', function(result)
        inputBox:Close()

        if result < tempInterval.min or result > tempInterval.max then
            GAME.Notification(i18n('drugs_fridge_temp_range', tempInterval.min, tempInterval.max))
            return
        end

        m:TriggerServerCallback('meth:setFridgeTemperature', function(errorCode)
            if errorCode then
                GAME.Notification(m.GetErrorMessage(errorCode))
                return
            end

            GAME.Notification(i18n('drugs_fridge_temp_set', result))
        end, result)
    end)
end

local function createTrayCam(object, fridgeHeading, oldCam)
    if not oldCam then
        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    end

    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    local camCoords = GetOffsetFromEntityInWorldCoords(object, 0.0, -0.9, 0.1)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamRot(cam, 0.0, 0.0, fridgeHeading)

    if not oldCam then
        SetCamActive(cam, true)
    else
        SetCamActiveWithInterp(cam, oldCam, 150, 0, 0)
    end

    RenderScriptCams(true, false, 0, true, false)

    if oldCam then
        GAME.DestroyCam(oldCam)
    end

    return cam
end

local function getFirstUsedTraySlot(usedSlots, previousIndex, checkBackward)
    local traysLimit <const> = CFG.MethFridgeTraysLimit

    if not checkBackward then
        for i = 1, traysLimit do
            if i > previousIndex and usedSlots[tostring(i)] then
                return i
            end
        end
    else
        for i = traysLimit, 1, -1 do
            if i < previousIndex and usedSlots[tostring(i)] then
                return i
            end
        end
    end

    return nil
end

local function consultFridge(property)
    if isConsultingFridge then
        return
    end

    local propertySpotsCfg = m.GetMethLabSpots(property.interiorCfg.interiorId)
    if not propertySpotsCfg then return end

    local fridge <const> = property.data.fridge
    local trayIndex = getFirstUsedTraySlot(fridge.trays, 0, false)
    if not trayIndex then return end

    local fridgeCfg <const> = propertySpotsCfg['fridge']
    local object = trayObjects[trayIndex]
    if not object then return end

    isConsultingFridge = true

    local cam = createTrayCam(object, fridgeCfg.coords.w, nil)

    local tray = fridge.trays[tostring(trayIndex)]
    local totalTimeInFridge = m.GetTotalTimeInFridge(tray.timeInFridge)
    local averageTemp = m.GetAverageTemp(tray.timeInFridge)

    SetEntityDrawOutlineColor(61, 164, 240, 255)
    SetEntityDrawOutlineShader(1)
    SetEntityDrawOutline(object, true)

    local function switchToIndex(index)
        SetEntityDrawOutline(object, false)

        trayIndex = index
        object = trayObjects[trayIndex]
        SetEntityDrawOutline(object, true)

        local nextCam = createTrayCam(object, fridgeCfg.coords.w, cam)
        cam = nextCam

        tray = fridge.trays[tostring(trayIndex)]
        totalTimeInFridge = m.GetTotalTimeInFridge(tray.timeInFridge)
        averageTemp = m.GetAverageTemp(tray.timeInFridge)
    end

    m:ThreadNow(function()
        local leave <const> = GAME.GetControl('context_primary')

        leave:Flush()

        while isConsultingFridge do
            local pickupTrayText <const> = totalTimeInFridge > CFG.MethMinTimeToPickupTray and '\n' .. i18n('drugs_fridge_pickup_tray') or ''
            local helpText <const> = i18n('drugs_fridge_help', pickupTrayText, SEED.SecondsToLocalizedString(totalTimeInFridge / 1000), averageTemp)

            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            EnableControlAction(0, 249 , true)
            GAME.DisableAllAddonControlActions()
            GAME.EnableAddonControlAction('context_primary')

            GAME.HelpText(helpText)
            SetEntityLocallyInvisible(CPlayer().Ped)

            if IsDisabledControlJustPressed(0, 172) then
                local nextTrayIndex = getFirstUsedTraySlot(property.data.fridge.trays, trayIndex, false)
                if not nextTrayIndex then
                    nextTrayIndex = getFirstUsedTraySlot(property.data.fridge.trays, 0, false)
                end

                if nextTrayIndex then
                    switchToIndex(nextTrayIndex)
                end
            elseif IsDisabledControlJustPressed(0, 173) then
                local nextTrayIndex = getFirstUsedTraySlot(property.data.fridge.trays, trayIndex, true)
                if not nextTrayIndex then
                    nextTrayIndex = getFirstUsedTraySlot(property.data.fridge.trays, CFG.MethFridgeTraysLimit + 1, true)
                end

                if nextTrayIndex then
                    switchToIndex(nextTrayIndex)
                end
            elseif totalTimeInFridge > CFG.MethMinTimeToPickupTray and IsDisabledControlJustPressed(0, 45) then
                m:EmitServer('meth:pickupTrayFromFridge', tostring(trayIndex))
                break
            end

            Wait(0)

            if leave:JustReleased() then
                break
            end
        end

        isConsultingFridge = false

        if cam then
            RenderScriptCams(false, false, 0, true, false)
            GAME.DestroyCam(cam)
            cam = nil
        end

        DisplayRadar(true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

        SetEntityDrawOutline(object, false)
        SetEntityDrawOutlineColor(255, 0, 255, 255)
        SetEntityDrawOutlineShader(0)
    end)
end

local function createFridgeSpot(property, fridgeSpotCfg)
    local fridgeTarget = target.Box({
        coords = fridgeSpotCfg.coords.xyz,
        width = 1.8,
        length = 1.5,
        z = { 0.0, 2.5 }
    }, { distance = 1.0 })

    fridgeTarget:AddOption(i18n('drugs_fridge_set_temp'), 'thermometer')
        :on('select', function()
            Wait(100)
            openFridgeTempInput()
        end)

    fridgeTarget:AddOption(i18n('drugs_place_tray'), 'plus')
        :on('select', function()
            addTrayToFridge()
        end)
        :UnlockWhen(function()
            return m.IsCarryingMethTray, i18n('drugs_tray_required')
        end)

    fridgeTarget:AddOption(i18n('drugs_fridge_open'), 'search')
        :on('select', function()
            consultFridge(property)
        end)
        :ShowWhen(function()
            return not m.IsCarryingMethTray
        end)

    return fridgeTarget
end

local function createFridgeSingleTray(trayIndex, slotCfg)
    local object = GAME.SpawnObject(`BKR_PROP_METH_TRAY_02A`, slotCfg.coords)
    FreezeEntityPosition(object, true)

    trayObjects[trayIndex] = object
end

local function createFridgeTrays(property, fridgeSpotCfg)
    local trays = property.data.fridge.trays
    if not trays then return end

    for trayId in pairs(trays) do
        local trayIndex = tonumber(trayId)
        local traySlot = fridgeSpotCfg.traySlots[trayIndex]
        if not traySlot then return end

        createFridgeSingleTray(trayIndex, traySlot)
    end
end

local function startFridgeTick(property)
    Wait(property.data.nextFridgeCheckTimeLeft or 0)

    m:ThreadNow(function()
        while properties.currentProperty do
            local fridgeTemperatureStr <const> = tostring(property.data.fridge.temperature)

            for _, tray in pairs(property.data.fridge.trays) do
                local lastTimeInFridge <const> = tray.timeInFridge[fridgeTemperatureStr] or 0
                tray.timeInFridge[fridgeTemperatureStr] = lastTimeInFridge + m.LabsChecksInterval
            end

            Wait(m.LabsChecksInterval)
        end
    end)
end

m:OnNet('meth:cacheNewFridgeTray', function(trayId, tray)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local trayIndex = tonumber(trayId)
    local traySlotCfg = cfgSpots['fridge'].traySlots[trayIndex]
    if not traySlotCfg then return end

    currentProperty.data.fridge.trays[trayId] = { timeInFridge = tray.timeInFridge }

    createFridgeSingleTray(trayIndex, traySlotCfg)
end)

m:OnNet('meth:removeFridgeTray', function(trayId)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local trayIndex = tonumber(trayId)
    local traySlotCfg = cfgSpots['fridge'].traySlots[trayIndex]
    if not traySlotCfg then return end

    local fridge <const> = currentProperty.data.fridge
    if fridge.trays[trayId] then
        fridge.trays[trayId] = nil
    end

    deleteTrayObject(trayIndex)
end)

m:OnNet('meth:updateFridgeTemperature', function(temperature)
    local currentProperty = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    currentProperty.data.fridge.temperature = temperature
end)

m:On('meth:enteredLab', function(property)
    startFridgeTick(property)
end)

m:On('meth:leftLab', function()
    for trayIndex in pairs(trayObjects) do
        deleteTrayObject(trayIndex)
    end
end)

m.RenderMethFridgeInfos = renderFridgeInfos
m.CreateMethFridgeSpot = createFridgeSpot
m.CreateMethFridgeTrays = createFridgeTrays