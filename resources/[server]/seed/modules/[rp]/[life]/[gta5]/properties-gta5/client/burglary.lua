--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local CFG = m:CFG()

local target = Modules.Get("target")

local jobsbuilder = Modules.Get("jobsbuilder")

local illegalCore = Modules.Get("illegal-core-gta5")

local inventory = Modules.Get("inventory")

local audio = Modules.Get("audio")

local rageMenu = Modules.Get("rage-menu")

local SEARCH_ANIM_DICT <const> = "anim@gangops@facility@servers@bodysearch@"
local SEARCH_ANIM_NAME <const> = "player_search"
local INSTALL_ANIM_DICT <const> = "anim@amb@clubhouse@tutorial@bkr_tut_ig3@"
local INSTALL_ANIM_NAME <const> = "machinic_loop_mechandplayer"
local INSTALL_HIGH_ANIM_DICT <const> = "amb@prop_human_movie_bulb@base"
local INSTALL_HIGH_ANIM_NAME <const> = "base"
local INSTALL_HIGH_MIN_HEIGHT <const> = 0.5
local ALARM_STAND_DISTANCE <const> = 0.55
local ALARM_APPROACH_TIMEOUT <const> = 4000
local ALARM_STOP_DURATION <const> = 1000

local PLACEMENT_CONTROLS <const> = {
    rageE.Controls.INPUT_LOOK_LR,
    rageE.Controls.INPUT_LOOK_UD,
    rageE.Controls.INPUT_SPRINT,
    rageE.Controls.INPUT_MOVE_LR,
    rageE.Controls.INPUT_MOVE_UD,
    rageE.Controls.INPUT_MOVE_UP_ONLY,
    rageE.Controls.INPUT_MOVE_DOWN_ONLY,
    rageE.Controls.INPUT_MOVE_LEFT_ONLY,
    rageE.Controls.INPUT_MOVE_RIGHT_ONLY
}

local ALARM_PREVIEW_DISTANCE <const> = 10.0
local ALARM_MAX_PLACEMENT_DISTANCE <const> = 3.0
local ALARM_ROTATION_STEP <const> = 15.0

local searchZones = {}
local alarmObject = nil
local alarmTarget = nil
local alarmPlaying = false
local isPlacingAlarm = false

local ALARM_SOUND_ID <const> = "property:burglary:alarm"
local ALARM_SOUND_VOLUME <const> = 0.6
local ALARM_SOUND_DISTANCE <const> = 25.0

local ALARM_LIGHT_RANGE <const> = 12.0
local ALARM_LIGHT_INTENSITY <const> = 8.0
local ALARM_LIGHT_SPEED <const> = 6.0
local ALARM_LIGHT_OFFSET <const> = 0.4

local alarmLightOn = false

local function startAlarmLight()
    if alarmLightOn then
        return
    end

    if not alarmObject then
        return
    end

    alarmLightOn = true

    local lightCoords <const> = GetOffsetFromEntityInWorldCoords(alarmObject, 0.0, -ALARM_LIGHT_OFFSET, 0.0)

    m:Thread(function()
        while alarmLightOn do
            local pulse <const> = (math.sin(GetGameTimer() / 1000 * ALARM_LIGHT_SPEED) + 1.0) / 2.0
            DrawLightWithRange(lightCoords.x, lightCoords.y, lightCoords.z, 255, 0, 0, ALARM_LIGHT_RANGE, ALARM_LIGHT_INTENSITY * pulse)

            Wait(0)
        end
    end)
end

local function stopAlarmLight()
    alarmLightOn = false
end

local function startAlarmSound(coords)
    if alarmPlaying then
        return
    end

    if not coords then
        return
    end

    alarmPlaying = true

    audio.CPlayUrlPos(
        ALARM_SOUND_ID,
        ("%s/client/sounds/alarm.ogg"):format(m:GetCfxNuiPath()),
        E.SoundTypes.EFFECT,
        ALARM_SOUND_VOLUME,
        coords,
        true,
        nil,
        ALARM_SOUND_DISTANCE,
        nil,
        nil,
        nil,
        nil,
        nil,
        true
    )
end

local function stopAlarmSound()
    if not alarmPlaying then
        return
    end

    alarmPlaying = false

    audio.Destroy(ALARM_SOUND_ID)
end

local function spawnAlarmObject(property)
    if alarmObject then
        return
    end

    local alarm <const> = property.data.extra.alarm
    if not alarm then
        return
    end

    alarmObject = GAME.SpawnObject(CFG.AlarmPropModel, alarm.coords, false, false, true, true)
    SetEntityRotation(alarmObject, alarm.rot.x, alarm.rot.y, alarm.rot.z, 2, false)

    FreezeEntityPosition(alarmObject, true)
    SetEntityLights(alarmObject, true)
end

local function removeSearchZone(zone)
    for i = 1, #searchZones do
        if searchZones[i] == zone then
            table.remove(searchZones, i)
            break
        end
    end

    zone:Destroy()
end

local stopCurrentSearch = nil
local searchSpotCount = 0

local function showBurglaryMission()
    local steps <const> = { i18n("property_burglary_step_lockpick"), i18n("property_burglary_step_search"), i18n("property_burglary_step_leave") }
    local title <const> = ("##%s##\n"):format(i18n("property_burglary_contract_name"))
    local searched <const> = searchSpotCount - #searchZones

    if searched < searchSpotCount then
        GAME.MissionText(title .. i18n("property_burglary_search"), math.huge, steps, 2)
        return
    end

    GAME.MissionText(title .. i18n("property_burglary_leave"), math.huge, steps, 3)
end

local function searchSpot(zone, spotIndex, coords)
    zone:Pause()

    local ped <const> = CPlayer().Ped

    local stopForcedCrouch = nil

    local function stopSearching(resumeTarget)
        if stopForcedCrouch then
            ClearPedTasks(ped)
            stopForcedCrouch()
        end

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        inventory.SetInventoryOpenable(true)
        target.Resume("burglary")

        if resumeTarget then
            zone:Resume()
        end
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
    inventory.SetInventoryOpenable(false)
    target.Pause("burglary")

    m:Thread(function()
        GAME.TurnTo(ped, coords, { timeout = 1000 })

        if not m.currentProperty then
            stopSearching()
            return
        end

        local progressBar <const> = SEED.Classes.ProgressBar(i18n("searching_spot"), CFG.BurglarySearchDuration, { cancelable = true })
        if not progressBar then
            stopSearching(true)
            return
        end

        local freeAnimDict <const> = GAME.RequestAnimDict(SEARCH_ANIM_DICT)
        TaskPlayAnim(ped, SEARCH_ANIM_DICT, SEARCH_ANIM_NAME, 8.0, -8.0, CFG.BurglarySearchDuration, rageE.AF.LOOPING | rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
        freeAnimDict()

        stopForcedCrouch = SEED.ForcePlayerPedWalkStyle("move_ped_crouched")

        stopCurrentSearch = function()
            progressBar:Cancel()
            stopSearching()
        end

        progressBar:on("cancel", function()
            stopCurrentSearch = nil

            stopSearching(true)
        end)

        progressBar:on("done", function()
            stopCurrentSearch = nil

            stopSearching()

            if not m.currentProperty then
                return
            end

            m:TriggerServerCallback("searchBurglarySpot", function(looted)
                if type(looted) == "number" then
                    GAME.Notification(i18n(m.GetErrorLocale(looted)))
                    zone:Resume()
                    return
                end

                removeSearchZone(zone)

                if m.isBurgling then
                    showBurglaryMission()
                end

                if #looted == 0 then
                    GAME.Notification(i18n("burglary_found_nothing"))
                    return
                end

                GAME.Notification(i18n("burglary_found", table.concat(looted, ", ")))
            end, m.currentProperty.data.id, spotIndex)
        end)
    end)
end

local function createSearchZone(spotIndex, coords, propModel)
    local object <const> = GAME.SpawnObject(propModel, coords, false, false, true, true)
    FreezeEntityPosition(object, true)

    local zone = target.Entity(object, { mode = 'prompt' })

    zone:on("destroy", function()
        GAME.DeleteEntity(object)
    end)

    zone:AddOption(i18nU("search_player")):on("select", function()
        searchSpot(zone, spotIndex, coords)
    end)

    searchZones[#searchZones + 1] = zone
end

local function alignToSurface(entity, coords, normal, roll)
    local reference = vec3(0.0, 0.0, 1.0)

    if math.abs(normal.z) > 0.9 then
        local camHeading <const> = math.rad(GetGameplayCamRot(2).z)
        reference = vec3(-math.sin(camHeading), math.cos(camHeading), 0.0)
    end

    local radians <const> = math.rad(roll)
    local straightUp <const> = glm.normalize(reference - normal * glm.dot(reference, normal))
    local up <const> = glm.normalize(straightUp * math.cos(radians) + glm.cross(normal, straightUp) * math.sin(radians))
    local forward <const> = -normal
    local right <const> = glm.cross(forward, up)

    SetEntityMatrix(entity, forward.x, forward.y, forward.z, right.x, right.y, right.z, up.x, up.y, up.z, coords.x, coords.y, coords.z)
end

local function aimAtSurface(model)
    local player <const> = CPlayer()

    local rayStart <const>, rayDirection <const> = GAME.ScreenPositionToCameraRay(0.5, 0.5)
    local rayEnd <const> = rayStart + glm.normalize(rayDirection) * (ALARM_PREVIEW_DISTANCE + #(rayStart - player.Coords))

    local shapeTest <const> = StartExpensiveSynchronousShapeTestLosProbe(rayStart.x, rayStart.y, rayStart.z, rayEnd.x, rayEnd.y, rayEnd.z, 1 | 16, player.Ped, 7)
    local status <const>, hit <const>, hitCoords <const>, surfaceNormal <const> = GetShapeTestResult(shapeTest)

    if status ~= 2 or not hit or hit == 0 or #surfaceNormal <= 0.0 then
        return false, false
    end

    local distance <const> = #(hitCoords - player.Coords)
    if distance > ALARM_PREVIEW_DISTANCE then
        return false, false
    end

    local normal <const> = glm.normalize(surfaceNormal)
    local _, max <const> = GetModelDimensions(model)

    return true, distance <= ALARM_MAX_PLACEMENT_DISTANCE, hitCoords + normal * (max.y + 0.005), normal
end

local function pickAlarmSpot()
    local model <const> = joaat(CFG.AlarmPropModel)
    local freeModel <const> = GAME.RequestModel(model)
    local preview <const> = CreateObject(model, 0.0, 0.0, 0.0, false, false, false)

    FreezeEntityPosition(preview, true)
    SetEntityCollision(preview, false, false)
    SetEntityVisible(preview, false, false)

    local buttons <const> = rageMenu.InstructionalButton.New()
    buttons:Add(i18nU("place"), rageE.Controls.INPUT_ATTACK)
    buttons:Add(i18nU("rotate"), rageE.Controls.INPUT_CURSOR_SCROLL_UP)
    buttons:Add(i18nU("cancel"), { key = "Escape", pad = "b" })
    buttons:Refresh()
    buttons:Visible(true)

    local coords, normal, rot
    local roll = 0.0

    local previousViewMode <const> = GetFollowPedCamViewMode()
    SetFollowPedCamViewMode(4)

    while m.currentProperty and not CPlayer().Dead do
        buttons:Draw()
        DisableAllControlActions(0)

        for i = 1, #PLACEMENT_CONTROLS do
            EnableControlAction(0, PLACEMENT_CONTROLS[i], true)
        end

        if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_UP) then
            roll = (roll + ALARM_ROTATION_STEP) % 360.0
        elseif IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_DOWN) then
            roll = (roll - ALARM_ROTATION_STEP) % 360.0
        end

        local hasSurface <const>, isValid <const>, aimCoords <const>, aimNormal <const> = aimAtSurface(model)
        if hasSurface then
            alignToSurface(preview, aimCoords, aimNormal, roll)
        end

        SetEntityVisible(preview, hasSurface, false)
        SetEntityAlpha(preview, isValid and 180 or 80, false)
        SetEntityDrawOutlineColor(isValid and 0 or 255, isValid and 255 or 0, 0, 255)
        SetEntityDrawOutline(preview, hasSurface)

        if isValid and IsDisabledControlJustReleased(0, rageE.Controls.INPUT_ATTACK) then
            coords, normal, rot = aimCoords, aimNormal, GetEntityRotation(preview, 2)
            break
        end

        if IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            break
        end

        Wait(0)
    end

    SetFollowPedCamViewMode(previousViewMode)
    buttons:Destroy()
    SetEntityDrawOutline(preview, false)
    SetEntityDrawOutlineColor(255, 0, 255, 255)
    GAME.DeleteEntity(preview)
    freeModel()

    return coords, normal, rot
end

local function approachAlarmSpot(ped, coords, normal)
    local pedCoords <const> = GetEntityCoords(ped)
    local toPlayer = vec2(pedCoords.x - coords.x, pedCoords.y - coords.y)
    local away = vec2(normal.x, normal.y)

    if #away < 0.3 then
        away = toPlayer
    elseif #toPlayer > 0.0 and glm.dot(away, toPlayer) < 0.0 then
        away = -away
    end

    if #away > 0.0 then
        local stand <const> = vec2(coords.x, coords.y) + glm.normalize(away) * ALARM_STAND_DISTANCE

        GAME.WalkTo(ped, stand, GetHeadingFromVector_2d(-away.x, -away.y), { timeout = ALARM_APPROACH_TIMEOUT, radius = 0.15, slide = 0.1 })
        ClearPedTasks(ped)
    end

    GAME.TurnTo(ped, coords, { timeout = 1000 })
end

local function playAlarmWorkAnim(ped, coords, duration)
    local isHigh <const> = coords.z - GetEntityCoords(ped).z > INSTALL_HIGH_MIN_HEIGHT
    local animDict <const> = isHigh and INSTALL_HIGH_ANIM_DICT or INSTALL_ANIM_DICT
    local animName <const> = isHigh and INSTALL_HIGH_ANIM_NAME or INSTALL_ANIM_NAME

    local freeAnimDict <const> = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(ped, animDict, animName, 8.0, -8.0, duration or CFG.AlarmInstallDuration, rageE.AF.LOOPING | rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
    freeAnimDict()
end

local function installAlarm(coords, normal, rot)
    local ped <const> = CPlayer().Ped

    approachAlarmSpot(ped, coords, normal)

    local progressBar <const> = m.currentProperty and SEED.Classes.ProgressBar(i18n("installing_alarm"), CFG.AlarmInstallDuration, { cancelable = true })
    if not progressBar then
        m:EmitServer("cancelAlarmPlacement")
        return
    end

    playAlarmWorkAnim(ped, coords)

    progressBar:on("cancel", function()
        ClearPedTasks(ped)
        m:EmitServer("cancelAlarmPlacement")
    end)

    progressBar:on("done", function()
        ClearPedTasks(ped)

        if not m.currentProperty then
            m:EmitServer("cancelAlarmPlacement")
            return
        end

        m:TriggerServerCallback("installPropertyAlarm", function(errorCode)
            if errorCode then
                GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                return
            end

            GAME.Notification(i18n("alarm_installed"))
        end, m.currentProperty.data.id, coords, rot)
    end)
end

local function removeAlarmTarget()
    if not alarmTarget then
        return
    end

    alarmTarget:Destroy()
    alarmTarget = nil
end

local function createAlarmTarget()
    if alarmTarget or not alarmObject then
        return
    end

    local zone <const> = target.Entity(alarmObject, { mode = 'both', distance = ALARM_MAX_PLACEMENT_DISTANCE })
    alarmTarget = zone

    zone:AddOption(i18nU("stop_alarm")):ShowWhen(function()
        return alarmPlaying and m.currentProperty and m.currentProperty.insidePermission >= m.PropertyPlayerPermission.OWNER
    end):on("select", function()
        zone:Pause()

        local ped <const> = CPlayer().Ped
        local coords <const> = GetEntityCoords(alarmObject)
        local normal <const> = -GetEntityForwardVector(alarmObject)

        approachAlarmSpot(ped, coords, normal)

        local progressBar <const> = m.currentProperty and SEED.Classes.ProgressBar(i18n("stopping_alarm"), ALARM_STOP_DURATION, { cancelable = true })
        if not progressBar then
            zone:Resume()
            return
        end

        playAlarmWorkAnim(ped, coords, ALARM_STOP_DURATION)

        progressBar:on("cancel", function()
            ClearPedTasks(ped)
            zone:Resume()
        end)

        progressBar:on("done", function()
            ClearPedTasks(ped)
            zone:Resume()

            if not m.currentProperty then
                return
            end

            m:TriggerServerCallback("stopPropertyAlarm", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                    return
                end

                GAME.Notification(i18n("alarm_stopped"))
            end, m.currentProperty.data.id)
        end)
    end)

    zone:AddOption(i18nU("remove_alarm")):ShowWhen(function()
        return jobsbuilder.Schema("security"):IsActive()
    end):on("select", function()
        zone:Pause()

        local ped <const> = CPlayer().Ped
        local coords <const> = GetEntityCoords(alarmObject)
        local normal <const> = -GetEntityForwardVector(alarmObject)

        approachAlarmSpot(ped, coords, normal)

        local progressBar <const> = m.currentProperty and SEED.Classes.ProgressBar(i18n("removing_alarm"), CFG.AlarmInstallDuration, { cancelable = true })
        if not progressBar then
            zone:Resume()
            return
        end

        playAlarmWorkAnim(ped, coords)

        progressBar:on("cancel", function()
            ClearPedTasks(ped)
            zone:Resume()
        end)

        progressBar:on("done", function()
            ClearPedTasks(ped)

            if not m.currentProperty then
                return
            end

            m:TriggerServerCallback("removePropertyAlarm", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                    zone:Resume()
                    return
                end

                GAME.Notification(i18n("alarm_removed"))
            end, m.currentProperty.data.id)
        end)
    end)
end

m:OnNet("startAlarmPlacement", function()
    if isPlacingAlarm then
        return
    end

    isPlacingAlarm = true
    inventory.CloseInventory()

    local coords <const>, normal <const>, rot <const> = pickAlarmSpot()

    if coords then
        installAlarm(coords, normal, rot)
    else
        m:EmitServer("cancelAlarmPlacement")
    end

    isPlacingAlarm = false
end)

function m.StartPropertyLockpick(propertyId, menu, onStarted, entrance)
    m:TriggerServerCallback("canBurgleProperty", function(errorCode)
        if errorCode then
            GAME.Notification(i18n(m.GetErrorLocale(errorCode)))

            if onStarted then
                onStarted(false)
            end

            return
        end

        if menu then
            menu:Show(false, true)
        end

        if onStarted then
            onStarted(true)
        end

        illegalCore.OpenLockpickMinigame(CFG.BurglaryLockpick, function(success)
            if not success then
                m:EmitServer("failedBurglaryLockpick")
                return
            end

            m:TriggerServerCallback("enterProperty", function(enterErrorCode, propertyData, insidePermission)
                if enterErrorCode then
                    if type(enterErrorCode) == "number" then
                        GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                    end

                    return
                end

                m.isBurgling = true
                m.EnterProperty(propertyData, insidePermission, 1, true)

                local searchSpots <const> = m.currentProperty.interiorCfg.extra.searchSpots
                if not searchSpots then
                    searchSpotCount = 0

                    showBurglaryMission()
                    GAME.Notification(i18n("nothing_to_search"))
                    return
                end

                m:TriggerServerCallback("getBurglarySpotsProps", function(props)
                    for i = 1, #props do
                        createSearchZone(i, searchSpots[i], props[i])
                    end

                    searchSpotCount = #props

                    if m.isBurgling then
                        showBurglaryMission()
                    end
                end, propertyId)
            end, propertyId, { burglary = true })
        end, nil, entrance)
    end, propertyId)
end

function m.LockpickProperty(propertyId)
    local property = m.GetLocalProperty(propertyId)
    local entrance <const> = property and property.coords and property.coords.xyz
    local started = promise.new()

    if not property or property.type ~= m.PropertyType.BUILDING then
        m.StartPropertyLockpick(propertyId, nil, function(ok)
            started:resolve(ok)
        end, entrance)

        return Citizen.Await(started)
    end

    m:TriggerServerCallback("requestChildProperties", function(errorCode, childProperties)
        if errorCode then
            GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
            started:resolve(false)

            return
        end

        local burglable = {}

        for i = 1, #childProperties do
            if m.HasSearchSpots(childProperties[i].interiorId) then
                burglable[#burglable + 1] = childProperties[i]
            end
        end

        childProperties = burglable

        table.sort(childProperties, function(a, b)
            return a.rpId < b.rpId
        end)

        local menu = SEED.Classes.xMenu("property_building_lockpick", i18nU("building"), i18nU("apartments"), true, true)
        menu:SetSearchable(true, i18n("search_property"))
        local chosen = false

        for i = 1, #childProperties do
            local childProperty <const> = childProperties[i]

            menu:AddButton(childProperty.rpId):SetIcon("house"):on("buttonPress", function()
                chosen = true

                m.StartPropertyLockpick(childProperty.id, menu, function(ok)
                    if ok then
                        started:resolve(true)
                    else
                        chosen = false
                    end
                end, entrance)
            end)
        end

        if #childProperties == 0 then
            menu:AddButton(i18n("property_no_apartment")):SetIcon("house")
        end

        menu:on("close", function()
            if not chosen then
                started:resolve(false)
            end
        end)

        menu:Show(true)
    end, propertyId)

    return Citizen.Await(started)
end

m:On("propertyEntered", function(currentProperty)
    if currentProperty.data.extra.hasAlarm then
        local ringing <const> = currentProperty.data.extra.alarmRinging
            or currentProperty.insidePermission == m.PropertyPlayerPermission.BURGLAR

        spawnAlarmObject(currentProperty)
        createAlarmTarget()

        if ringing then
            startAlarmSound(currentProperty.data.extra.alarm.coords)
            startAlarmLight()
        end
    end
end)

m:On("propertyLeft", function()
    if m.isBurgling then
        GAME.ClearMissionText()
    end

    m.isBurgling = false

    if stopCurrentSearch then
        stopCurrentSearch()

        stopCurrentSearch = nil
    end

    for i = 1, #searchZones do
        searchZones[i]:Destroy()
    end
    table.wipe(searchZones)

    removeAlarmTarget()
    stopAlarmSound()
    stopAlarmLight()

    if alarmObject then
        GAME.DeleteEntity(alarmObject)
        alarmObject = nil
    end
end)

m:OnNet("propertyAlarmRinging", function(ringing)
    if not m.currentProperty or not alarmObject then
        return
    end

    if ringing then
        startAlarmSound(m.currentProperty.data.extra.alarm.coords)
        startAlarmLight()
    else
        stopAlarmSound()
        stopAlarmLight()
    end
end)

m:OnNet("propertyAlarmInstalled", function(alarm)
    if not m.currentProperty then
        return
    end

    m.currentProperty.data.extra.hasAlarm = true
    m.currentProperty.data.extra.alarm = alarm
    spawnAlarmObject(m.currentProperty)
    createAlarmTarget()
end)

m:OnNet("propertyAlarmRemoved", function()
    if not m.currentProperty then
        return
    end

    m.currentProperty.data.extra.hasAlarm = false
    m.currentProperty.data.extra.alarm = nil

    removeAlarmTarget()
    stopAlarmSound()
    stopAlarmLight()

    if alarmObject then
        GAME.DeleteEntity(alarmObject)
        alarmObject = nil
    end
end)

m:OnNet("propertyAlarmTriggered", function(coords)
    local blip = GAME.RegisterBlip(coords, true)
        :SetRadius(CFG.AlarmBlipRadius)
        :SetColour(1)
        :SetAlpha(80)
        :Init()

    SEED.SetTimeout(CFG.AlarmBlipDuration, function()
        blip:Remove()
    end)

    GAME.ChoiceNotification(
        i18nU("property"),
        i18n("property_alarm_triggered"),
        i18n("property_alarm_triggered_desc"),
        "CHAR_PROPERTY_ARMS_TRAFFICKING",
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )
end)

m:OnNet("notifyPoliceBurglary", function(coords)
    local policeSchema = jobsbuilder.Schema("police")
    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.BURGLARIES) then
        return
    end

    local blip = GAME.RegisterBlip(coords)
    blip:SetSprite(161)
    blip:SetColour(1)
    blip:Pulse()
    blip:Init()

    SEED.SetTimeout(CFG.AlarmBlipDuration, function()
        blip:Remove()
    end)

    GAME.ChoiceNotification(
        i18n("property_burglary_police_title"),
        GAME.GetStreetLabelAtCoord(coords),
        i18n("property_burglary_police_desc"),
        "DIA_POLICE",
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )
    PlaySoundFrontend(-1, "Start_Squelch", "CB_RADIO_SFX")
end)
