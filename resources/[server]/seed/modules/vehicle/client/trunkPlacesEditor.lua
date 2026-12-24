--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then return end

local m = iAm('vehicle')
local CFG = m:CFG()

local adminMod = Modules.Get('admin')

local rageMenu = Modules.Get('rage-menu')

local glm = require('glm')

local PREVIEW_PED_MODEL <const> = `mp_m_freemode_01`
local PREVIEW_PED_ALPHA <const> = 200
local PREVIEW_PED_DIMMED_ALPHA <const> = 90
local MAX_VEHICLE_DISTANCE <const> = 15.0

local GIZMO_VALIDATE_CONTROL <const> = 191
local GIZMO_CANCEL_CONTROL <const> = 194

local TRUNK_DOOR_INDEX <const> = 5

local ANIM_LAST_FRAME_PHASE <const> = 0.99

local editorMenu = nil

local refreshEditorMenu
local closeEditor

local editor = {
    vehicle = nil,
    model = nil,
    places = {},
    currentPlace = 1,
    previewPeds = {},
    gizmoRunning = false,
    trunkDoorOpen = true,
    trunkDoorWasOpen = false,
    previewKind = 'entry'
}

local function canOpenTrunkDoor(vehicle)
    return DoesEntityExist(vehicle) and GetIsDoorValid(vehicle, TRUNK_DOOR_INDEX)
end

local function isTrunkDoorOpen(vehicle)
    return GetVehicleDoorAngleRatio(vehicle, TRUNK_DOOR_INDEX) > 0.0
end

local function normalizeMat(mat)
    mat[3] = glm.normalize(mat[3])
    mat[1] = glm.normalize(glm.cross(mat[2], mat[3]))
    mat[2] = glm.cross(mat[3], mat[1])
end

local function asinSafe(sine)
    if sine <= -1.0 then
        return -0.5 * glm.pi
    end

    if sine >= 1.0 then
        return 0.5 * glm.pi
    end

    return glm.asin(sine)
end

local function isNearZero(number, tolerance)
    return glm.abs(number) < tolerance
end

local function toEulersYXZ(mat)
    local SMALL_FLOAT <const> = 1e-6

    normalizeMat(mat)

    if ((isNearZero(mat[2].x, SMALL_FLOAT) and isNearZero(mat[2].y, SMALL_FLOAT)) or
            (isNearZero(mat[1].z, SMALL_FLOAT) and isNearZero(mat[3].z, SMALL_FLOAT)) or
            (glm.abs(mat[2].z) > (1.0 - SMALL_FLOAT))) then
        return vec3(asinSafe(mat[2].z), glm.atan2(mat[3].x, mat[1].x), 0)
    end

    return vec3(
        asinSafe(mat[2].z),
        glm.atan2(-mat[1].z, mat[3].z),
        glm.atan2(-mat[2].x, mat[2].y)
    )
end

local function mat34toMat44(ma)
    return mat4x4(vec4(ma[1].xyz, 0), vec4(ma[2].xyz, 0), vec4(ma[3].xyz, 0), vec4(ma[4].xyz, 1))
end

local function getEntityWorldMatrix(entity)
    local forward, right, up, at = GetEntityMatrix(entity)
    return mat4x3(right.xyz, forward.xyz, up.xyz, at.xyz)
end

local function getRelativeTransform(parent, entity)
    local parentInverse = glm.inverse(mat34toMat44(getEntityWorldMatrix(parent)))
    local relative = mat4x3(parentInverse * mat34toMat44(getEntityWorldMatrix(entity)))

    local rotation = toEulersYXZ(mat3x3(relative[1], relative[2], relative[3]))

    return relative[4], glm.degrees(rotation)
end

local function getDefaultPlace()
    return {
        anim = CFG.DefaultTrunkPlace.anim,
        offset = CFG.DefaultTrunkPlace.offset,
        rotation = CFG.DefaultTrunkPlace.rotation,
        hideWhenClosed = CFG.DefaultTrunkPlace.hideWhenClosed,
        keepTrunkOpen = CFG.DefaultTrunkPlace.keepTrunkOpen == true
    }
end

local function clonePlaces(places)
    local cloned = {}

    for i = 1, #places do
        cloned[i] = {
            anim = places[i].anim,
            offset = places[i].offset,
            rotation = places[i].rotation,
            hideWhenClosed = places[i].hideWhenClosed,
            keepTrunkOpen = places[i].keepTrunkOpen
        }
    end

    return cloned
end

local function getCurrentPlace()
    return editor.places[editor.currentPlace]
end

local function getPlaceAnim(place, kind)
    return m.GetTrunkPlaceAnim(place, kind or editor.previewKind)
end

local function attachPreviewPed(ped, place)
    AttachEntityToEntity(
        ped, editor.vehicle, -1,
        place.offset.x, place.offset.y, place.offset.z,
        place.rotation.x, place.rotation.y, place.rotation.z,
        false, false, false, false, rageE.EulerRotOrder.YXZ, true
    )
end

local function playPreviewAnim(ped, place, fromStart)
    local anim = getPlaceAnim(place)

    if not anim or not DoesAnimDictExist(anim.dict) then
        GAME.Notification(i18n("vehicle_trunk_editor_anim_not_found", anim and anim.dict or i18n("unknown_f")))
        return
    end

    local freeAnimDict = GAME.RequestAnimDict(anim.dict)

    ClearPedTasksImmediately(ped)
    TaskPlayAnim(ped, anim.dict, anim.name, 8.0, -8.0, -1, rageE.AF.HOLD_LAST_FRAME, 0.0, false, false, false)

    if not fromStart then
        SetEntityAnimCurrentTime(ped, anim.dict, anim.name, ANIM_LAST_FRAME_PHASE)
    end

    freeAnimDict()
end

local function deletePreviewPeds()
    for placeIndex, ped in pairs(editor.previewPeds) do
        GAME.DeleteEntity(ped)
        editor.previewPeds[placeIndex] = nil
    end
end

local function updatePreviewPedsVisibility()
    local vehicle = editor.vehicle
    local trunkClosed = vehicle ~= nil and canOpenTrunkDoor(vehicle)
        and GetVehicleDoorAngleRatio(vehicle, TRUNK_DOOR_INDEX) < m.TRUNK_HIDE_DOOR_RATIO

    for placeIndex, ped in pairs(editor.previewPeds) do
        local beingPlaced = editor.gizmoRunning and placeIndex == editor.currentPlace

        if DoesEntityExist(ped) and not beingPlaced then
            local place = editor.places[placeIndex]
            local hidden = trunkClosed and place and place.hideWhenClosed and not place.keepTrunkOpen
            SetEntityVisible(ped, not hidden, false)
        end
    end
end

local function updatePreviewPedsHighlight()
    for placeIndex, ped in pairs(editor.previewPeds) do
        if DoesEntityExist(ped) then
            SetEntityAlpha(ped, placeIndex == editor.currentPlace and PREVIEW_PED_ALPHA or PREVIEW_PED_DIMMED_ALPHA, false)
        end
    end
end

local function applyPlaceToPreviewPed(ped, place, fromStart)
    playPreviewAnim(ped, place, fromStart)
    attachPreviewPed(ped, place)
end

local function spawnPreviewPed(placeIndex)
    local vehicle = editor.vehicle

    if not vehicle or not DoesEntityExist(vehicle) then
        return nil
    end

    local ped = GAME.SpawnPed(PREVIEW_PED_MODEL, GetEntityCoords(vehicle), GetEntityHeading(vehicle), false, true)

    if not ped then
        return nil
    end

    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityCollision(ped, false, false)
    SetEntityAlpha(ped, PREVIEW_PED_ALPHA, false)

    applyPlaceToPreviewPed(ped, editor.places[placeIndex])
    editor.previewPeds[placeIndex] = ped

    return ped
end

local function spawnPreviewPeds()
    deletePreviewPeds()

    for placeIndex = 1, #editor.places do
        spawnPreviewPed(placeIndex)
    end

    updatePreviewPedsHighlight()
    updatePreviewPedsVisibility()
end

local function refreshPreviewPed(placeIndex, fromStart)
    local ped = editor.previewPeds[placeIndex]

    if not ped or not DoesEntityExist(ped) then
        editor.previewPeds[placeIndex] = nil

        if spawnPreviewPed(placeIndex) then
            updatePreviewPedsHighlight()
        end

        return
    end

    applyPlaceToPreviewPed(ped, editor.places[placeIndex], fromStart)
end

local function startPreviewAnimWatcher()
    m:Thread(function()
        while editor.vehicle do
            for placeIndex, ped in pairs(editor.previewPeds) do
                if DoesEntityExist(ped) then
                    local anim = getPlaceAnim(editor.places[placeIndex])

                    if anim and DoesAnimDictExist(anim.dict) and not IsEntityPlayingAnim(ped, anim.dict, anim.name, 3) then
                        applyPlaceToPreviewPed(ped, editor.places[placeIndex])
                    end
                end
            end

            Wait(500)
        end
    end)
end

local function ensureVehicleControl(vehicle)
    if NetworkHasControlOfEntity(vehicle) then
        return true
    end

    NetworkRequestControlOfEntity(vehicle)

    return false
end

local function setTrunkDoor(vehicle, open)
    if not canOpenTrunkDoor(vehicle) or not ensureVehicleControl(vehicle) then
        return false
    end

    if open then
        SetVehicleDoorOpen(vehicle, TRUNK_DOOR_INDEX, false, false)
    else
        SetVehicleDoorShut(vehicle, TRUNK_DOOR_INDEX, false)
    end

    return true
end

local function applyTrunkDoorState()
    local vehicle = editor.vehicle

    if not vehicle or not canOpenTrunkDoor(vehicle) or isTrunkDoorOpen(vehicle) == editor.trunkDoorOpen then
        return
    end

    setTrunkDoor(vehicle, editor.trunkDoorOpen)
end

local function restoreTrunkDoor()
    local vehicle = editor.vehicle

    if not vehicle then
        return
    end

    setTrunkDoor(vehicle, editor.trunkDoorWasOpen)
end

local function startTrunkDoorWatcher()
    m:Thread(function()
        while editor.vehicle do
            applyTrunkDoorState()
            updatePreviewPedsVisibility()

            Wait(500)
        end
    end)
end

local function startGizmo()
    local place = getCurrentPlace()
    local ped = editor.previewPeds[editor.currentPlace]

    if not place or not ped or not DoesEntityExist(ped) then
        GAME.Notification(i18n("vehicle_trunk_editor_no_place"))
        return
    end

    editor.gizmoRunning = true
    editorMenu:Show(false, true)

    local previousOffset, previousRotation = place.offset, place.rotation

    DetachEntity(ped, true, false)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, true, false)

    local stopGizmo = GAME.StartGizmo(ped, function(rt, fw, up, at)
        SetEntityMatrix(ped, fw.x, fw.y, fw.z, rt.x, rt.y, rt.z, up.x, up.y, up.z, at.x, at.y, at.z)
    end)

    local instructional = rageMenu.InstructionalButton.New()
    instructional:Add(i18n("validate"), GIZMO_VALIDATE_CONTROL)
    instructional:Add(i18n("cancel"), GIZMO_CANCEL_CONTROL)
    instructional:Refresh()
    instructional:Visible(true)

    m:Thread(function()
        while editor.gizmoRunning do
            Wait(0)

            if not DoesEntityExist(editor.vehicle) or not DoesEntityExist(ped) then
                editor.gizmoRunning = false
                break
            end

            instructional:Draw()

            if IsControlJustReleased(0, GIZMO_VALIDATE_CONTROL) then
                local offset, rotation = getRelativeTransform(editor.vehicle, ped)
                place.offset = offset
                place.rotation = rotation
                editor.gizmoRunning = false
            elseif IsControlJustReleased(0, GIZMO_CANCEL_CONTROL) then
                place.offset = previousOffset
                place.rotation = previousRotation
                editor.gizmoRunning = false
            end
        end

        stopGizmo()
        instructional:Destroy()

        if DoesEntityExist(ped) then
            FreezeEntityPosition(ped, false)
        end

        if not editor.vehicle or not DoesEntityExist(editor.vehicle) then
            closeEditor()
            return
        end

        refreshPreviewPed(editor.currentPlace)
        updatePreviewPedsVisibility()
        refreshEditorMenu()
        editorMenu:Show(true)
    end)
end

local function getAnimLabels()
    local labels = {}

    for i = 1, #CFG.TrunkAnimations do
        labels[i] = ('%d/%d'):format(i, #CFG.TrunkAnimations)
    end

    return labels
end

local function getAnimDescription(place)
    local entry = getPlaceAnim(place, 'entry')
    local exit = getPlaceAnim(place, 'exit')

    return i18n("vehicle_trunk_editor_anim_description", entry and entry.dict or '?', exit and exit.dict or '?')
end

local function getPlaceIndexLabels(maxIndex)
    local labels = {}

    for i = 1, maxIndex do
        labels[i] = tostring(i)
    end

    return labels
end

closeEditor = function()
    editor.gizmoRunning = false
    restoreTrunkDoor()
    deletePreviewPeds()

    editor.vehicle = nil
    editor.model = nil
    editor.places = {}
    editor.currentPlace = 1
    editor.trunkDoorOpen = true
    editor.trunkDoorWasOpen = false
    editor.previewKind = 'entry'
end

local function saveEditor(places)
    m:EmitServerCb('admin:saveTrunkPlaces', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(CFG.Errors[errorCode] or CFG.Errors[0x1]))
            return
        end

        GAME.Notification(i18n("vehicle_trunk_editor_saved"))
        editorMenu:Show(false, true)
    end, editor.model, places and m.SerializeTrunkPlaces(places) or nil)
end

refreshEditorMenu = function()
    editorMenu:Reset(true)

    if not editor.vehicle or not DoesEntityExist(editor.vehicle) then
        editorMenu:AddButton(i18n("vehicle_trunk_editor_no_vehicle")):SetIcon('car')
        editorMenu:Refresh()
        return
    end

    local placesCount = #editor.places
    local place = getCurrentPlace()

    editorMenu:AddSeparator(SEED.GetDisplayNameFromVehicleModel(editor.model, true) or i18n("vehicle"))

    local placesCountList = editorMenu:AddList(i18n("vehicle_trunk_editor_places_count"), getPlaceIndexLabels(CFG.MaxTrunkPlaces), i18n("vehicle_trunk_editor_places_count_desc"), placesCount)
    placesCountList:SetIcon('users')
    placesCountList:on('listChange', function(listIndex)
        if listIndex == placesCount then
            return
        end

        if listIndex > placesCount then
            for i = placesCount + 1, listIndex do
                editor.places[i] = getDefaultPlace()
            end
        else
            for i = placesCount, listIndex + 1, -1 do
                editor.places[i] = nil
            end
        end

        editor.currentPlace = math.min(editor.currentPlace, #editor.places)
        spawnPreviewPeds()
        refreshEditorMenu()
    end)

    if placesCount > 1 then
        local currentPlaceList = editorMenu:AddList(i18n("vehicle_trunk_editor_current_place"), getPlaceIndexLabels(placesCount), nil, editor.currentPlace)
        currentPlaceList:SetIcon('crosshair')
        currentPlaceList:on('listChange', function(listIndex)
            editor.currentPlace = listIndex
            updatePreviewPedsHighlight()
            refreshEditorMenu()
        end)
    end

    local animIndex = place.anim

    if type(animIndex) ~= 'number' then
        animIndex = CFG.DefaultTrunkPlace.anim
    end

    local animList = editorMenu:AddList(i18n("animation"), getAnimLabels(), getAnimDescription(place), animIndex)
    animList:SetIcon('person-standing')
    animList:on('listChange', function(listIndex)
        place.anim = listIndex
        animList:SetDescription(getAnimDescription(place))
        refreshPreviewPed(editor.currentPlace, true)
    end)

    local previewKindList = editorMenu:AddList(
        i18n("vehicle_trunk_editor_clip"),
        { i18n("entry"), i18n("layouts.words.exit") },
        i18n("vehicle_trunk_editor_clip_desc"),
        editor.previewKind == 'exit' and 2 or 1
    )
    previewKindList:SetIcon('play')
    previewKindList:on('listChange', function(listIndex)
        editor.previewKind = listIndex == 2 and 'exit' or 'entry'
        refreshPreviewPed(editor.currentPlace, true)
    end)
    previewKindList:on('buttonPress', function()
        refreshPreviewPed(editor.currentPlace, true)
    end)

    local hideCheckbox = editorMenu:AddCheckbox(
        i18n("vehicle_trunk_editor_hide_closed"),
        place.hideWhenClosed,
        i18n("vehicle_trunk_editor_hide_closed_desc")
    )
    hideCheckbox:SetIcon('eye-off')
    hideCheckbox:on('checkboxChange', function(checked)
        place.hideWhenClosed = checked
        updatePreviewPedsVisibility()
    end)

    local keepOpenCheckbox = editorMenu:AddCheckbox(
        i18n("vehicle_trunk_editor_keep_open"),
        place.keepTrunkOpen,
        i18n("vehicle_trunk_editor_keep_open_desc")
    )
    keepOpenCheckbox:SetIcon('lock-open')
    keepOpenCheckbox:on('checkboxChange', function(checked)
        place.keepTrunkOpen = checked
        updatePreviewPedsVisibility()
    end)

    local trunkDoorCheckbox = editorMenu:AddCheckbox(
        i18n("vehicle_trunk_editor_door_open"),
        editor.trunkDoorOpen,
        i18n("vehicle_trunk_editor_door_open_desc")
    )
    trunkDoorCheckbox:SetIcon('car')
    trunkDoorCheckbox:on('checkboxChange', function(checked)
        editor.trunkDoorOpen = checked
        applyTrunkDoorState()
        updatePreviewPedsVisibility()
    end)

    local positionBtn = editorMenu:AddButton(i18n("vehicle_trunk_editor_position"), i18n("vehicle_trunk_editor_position_desc"))
    positionBtn:SetIcon('move-3d')
    positionBtn:SetRightText(Utils.Math.CoordsToReadableString(Utils.Math.RoundVector(place.offset, 2)))
    positionBtn:on('buttonPress', function()
        startGizmo()
    end)

    local resetBtn = editorMenu:AddButton(i18n("vehicle_trunk_editor_reset"), i18n("vehicle_trunk_editor_reset_desc"))
    resetBtn:SetIcon('rotate-ccw')
    resetBtn:on('buttonPress', function()
        editor.places[editor.currentPlace] = getDefaultPlace()
        refreshPreviewPed(editor.currentPlace)
        refreshEditorMenu()
    end)

    if m.IsTrunkPlacesConfigured(editor.model) then
        local deleteBtn = editorMenu:AddButton(i18n("vehicle_trunk_editor_delete"), i18n("vehicle_trunk_editor_delete_desc"))
        deleteBtn:SetIcon('trash-2')
        deleteBtn:on('buttonPress', function()
            saveEditor(nil)
        end)
    end

    editorMenu:SetActionButton({ label = i18n("save"), icon = 'save' }):on('buttonPress', function()
        saveEditor(editor.places)
    end)

    editorMenu:Refresh()
end

local function getTargetVehicle()
    local playerPed = CPlayer().Ped
    local currentVehicle = GetVehiclePedIsIn(playerPed, false)

    if currentVehicle ~= 0 then
        return currentVehicle
    end

    local closestVehicle, distance = GAME.GetClosestVehicle(GetEntityCoords(playerPed))

    if closestVehicle == -1 or distance < 0.0 or distance > MAX_VEHICLE_DISTANCE then
        return nil
    end

    return closestVehicle
end

local function openEditor()
    local vehicle = getTargetVehicle()

    if not vehicle or not DoesEntityExist(vehicle) then
        GAME.Notification(i18n("vehicle_trunk_editor_no_vehicle_nearby"))
        return false
    end

    if not canOpenTrunkDoor(vehicle) then
        GAME.Notification(i18n("vehicle_trunk_editor_no_trunk"))
    end

    editor.vehicle = vehicle
    editor.model = GetEntityModel(vehicle)
    editor.places = m.IsTrunkPlacesConfigured(editor.model)
        and clonePlaces(m.GetTrunkPlaces(editor.model))
        or { getDefaultPlace() }
    editor.currentPlace = 1

    editor.trunkDoorWasOpen = isTrunkDoorOpen(vehicle)
    editor.trunkDoorOpen = true

    applyTrunkDoorState()
    spawnPreviewPeds()
    startPreviewAnimWatcher()
    startTrunkDoorWatcher()

    return true
end

adminMod:OnStarted(function()
    if not m.adminVehiclesMenu then
        return
    end

    editorMenu = SEED.Classes.xMenu('admin_vehicle_trunk_places', i18n("vehicle_trunk_editor_title"), i18n("vehicle_trunk_editor_subtitle"))

    editorMenu:on('beforeOpening', function()
        refreshEditorMenu()
    end)

    editorMenu:on('close', function()
        if editor.gizmoRunning then
            return
        end

        closeEditor()
    end)

    m.adminVehiclesMenu:AddButton(i18n("vehicle_trunk_editor_title"), i18n("vehicle_trunk_editor_button_desc"))
        :SetRightText('➤')
        :SetIcon('car-taxi-front')
        :on('buttonPress', function()
            if not CPlayer.HasPermission('manage_trunk_places') then
                GAME.Notification(i18n("no_permission"))
                return
            end

            if not openEditor() then
                return
            end

            m.adminVehiclesMenu:SwitchTo(editorMenu)
        end)
end)
