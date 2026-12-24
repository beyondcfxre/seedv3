--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local inventory = Modules.Get('inventory')

local DEFAULT_PED_MODEL_NAME <const> = 'mp_m_freemode_01'
local DEFAULT_BONE <const> = rageE.PedBoneTag.PH_R_Hand
local ROT_ORDER <const> = rageE.EulerRotOrder.YXZ
local ANIM_FLAGS <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.LOOPING

local PED_DISTANCE <const> = 2.0
local CAMERA_DISTANCE <const> = 0.9
local CAMERA_PITCH <const> = -10.0
local BONE_HOVER_RADIUS <const> = 0.03
local BONE_MARKER_SCALE <const> = 0.01
local BONE_TEXT_COLOR <const> = { 255, 255, 255, 255 }
local ARM_DELAY_MS <const> = 400

local INPUT_ATTACK <const> = 24
local INPUT_VALIDATE <const> = 191
local INPUT_CANCEL <const> = 194

local AXES <const> = { 'x', 'y', 'z' }

local session = nil

local handMenu = nil

local lastPedModelName = DEFAULT_PED_MODEL_NAME
local lastAnim = nil

local NO_ANIM <const> = { dict = '', clip = '' }

local boneNames = nil

local function getBoneName(boneTag)
    if not boneNames then
        boneNames = {}

        for name, tag in pairs(rageE.PedBoneTag) do
            boneNames[tag] = name
        end
    end

    return boneNames[boneTag] or tostring(boneTag)
end

local function round(value)
    return math.floor(value * 10000 + 0.5) / 10000
end

local function getStartPlacement(item)
    local tuned = item.handPlacement

    if tuned then
        return {
            offset = vec3(tuned.offset.x, tuned.offset.y, tuned.offset.z),
            rotation = vec3(tuned.rotation.x, tuned.rotation.y, tuned.rotation.z),
            boneTag = tuned.boneTag,
            tuned = true
        }
    end

    local cfg = inventory:CFG()
    local configured = cfg.HandPlacement[item.name or '']

    return {
        offset = configured and configured.offset or cfg.HandOffset,
        rotation = configured and configured.rotation or cfg.HandRotation,
        boneTag = configured and configured.boneTag or DEFAULT_BONE,
        tuned = false
    }
end

local function getPropModel(item)
    if session.model then
        return IsModelInCdimage(session.model) and session.model or inventory.GetDefaultItemModel()
    end

    local configured = inventory:CFG().HandPlacement[item.name or '']
    local model = configured and configured.model or item.objectModel or inventory.GetItemObjectModel(item.name or '')

    if model and IsModelInCdimage(model) then
        return model
    end

    return inventory.GetDefaultItemModel()
end

local function attachObject()
    local offset, rotation = session.offset, session.rotation

    AttachEntityToEntity(session.object, session.ped, GetPedBoneIndex(session.ped, session.boneTag), offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, false, false, false, false, ROT_ORDER, true)
end

local function commit()
    local current = session
    local placement = nil

    if current.tuned then
        placement = {
            offset = { x = round(current.offset.x), y = round(current.offset.y), z = round(current.offset.z) },
            rotation = { x = round(current.rotation.x), y = round(current.rotation.y), z = round(current.rotation.z) },
            boneTag = current.boneTag,
            rotOrder = ROT_ORDER
        }
    end

    current.onApply(placement)
end

local function refreshAnimFreeze()
    local current = session
    current.freezeGeneration = current.freezeGeneration + 1

    if not (current.animPaused or current.animHeld) or current.anim.dict == '' then
        return
    end

    local generation = current.freezeGeneration
    local ped, anim = current.ped, current.anim
    local time = GetEntityAnimCurrentTime(ped, anim.dict, anim.clip)

    m:Thread(function()
        while session == current and current.freezeGeneration == generation and DoesEntityExist(ped) do
            SetEntityAnimCurrentTime(ped, anim.dict, anim.clip, time)
            Wait(0)
        end
    end)
end

local function playAnim()
    local anim = session.anim

    if anim.dict == '' then
        ClearPedTasks(session.ped)
        refreshAnimFreeze()
        return true
    end

    if not DoesAnimDictExist(anim.dict) then
        return false
    end

    local freeAnimDict = GAME.RequestAnimDict(anim.dict)
    TaskPlayAnim(session.ped, anim.dict, anim.clip, 8.0, -8.0, -1, ANIM_FLAGS, 0.0, false, false, false)
    freeAnimDict()

    refreshAnimFreeze()

    return true
end

local function deleteEntities()
    if session.object then
        GAME.DeleteEntity(session.object)
        session.object = nil
    end

    if session.ped then
        GAME.DeleteEntity(session.ped)
        session.ped = nil
    end
end

local function spawnEntities(pedModel)
    local playerPed = CPlayer().Ped
    local coords = GetEntityCoords(playerPed) + GetEntityForwardVector(playerPed) * PED_DISTANCE - vec3(0.0, 0.0, 1.0)
    local heading = (GetEntityHeading(playerPed) + 180.0) % 360.0

    local ped = GAME.SpawnPed(pedModel, coords, heading, false, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)

    local object = GAME.SpawnObject(getPropModel(session.item), coords, false, false, true, true)
    FreezeEntityPosition(object, true)

    session.ped = ped
    session.object = object

    attachObject()
    playAnim()
end

local function closeSession()
    if not session then
        return
    end

    local closing = session
    session = nil

    lastPedModelName = closing.pedModelName

    if closing.keepAnim then
        lastAnim = { dict = closing.anim.dict, clip = closing.anim.clip }
    end

    closing.freezeGeneration = closing.freezeGeneration + 1

    if closing.object then
        GAME.DeleteEntity(closing.object)
    end

    if closing.ped then
        GAME.DeleteEntity(closing.ped)
    end
end

local function startFreeCamera(controls, onTick, onExit)
    local freeCam = SEED.Classes.FreeCamera()

    freeCam:SetSpeed(0.08)
    freeCam:SetSpeedSettings(0.04, 0.2, 0.005)

    for i = 1, #controls do
        freeCam:EnableControl(0, controls[i][1], controls[i][2])
    end

    freeCam:on('enter', function()
        local hand = GetPedBoneCoords(session.ped, session.boneTag, 0.0, 0.0, 0.0)
        local heading = GetEntityHeading(session.ped)

        local coords = hand + GetEntityForwardVector(session.ped) * CAMERA_DISTANCE + vec3(0.0, 0.0, 0.1)
        local rotation = vec3(CAMERA_PITCH, 0.0, (heading + 180.0) % 360.0)

        freeCam:SetCoords(coords)
        freeCam:SetRotation(rotation)
        freeCam:SetTargetCoords(coords)
        freeCam:SetTargetRotation(rotation)
    end)

    local armedAt <const> = GetGameTimer() + ARM_DELAY_MS

    freeCam:on('tick', function()
        if GetGameTimer() >= armedAt then
            onTick(freeCam)
        end
    end)

    freeCam:on('exit', function()
        freeCam:removeAllListeners()
        onExit()
    end)

    freeCam:SetActive(true)
end

local function endMode(ending)
    if session ~= ending then
        return
    end

    session.mode = nil
    session.animHeld = false
    refreshAnimFreeze()

    if handMenu then
        handMenu:Show(true)
    end
end

local function startBoneSelect()
    local current = session
    local hoveredTag, hoveredName = nil, nil

    current.mode = 'bone'
    current.animHeld = true
    refreshAnimFreeze()
    handMenu:Show(false, true)

    SetEntityAlpha(current.ped, 100, false)

    startFreeCamera({
        { INPUT_ATTACK, i18n("items_admin_hand_bone_pick") },
        { INPUT_CANCEL, i18n("items_admin_hand_done") }
    }, function(freeCam)
        if not DoesEntityExist(current.ped) then
            freeCam:SetActive(false)
            return
        end

        local screenRes = GAME.GetScreenResolution()
        local closest = BONE_HOVER_RADIUS

        hoveredTag, hoveredName = nil, nil

        for name, tag in pairs(rageE.PedBoneTag) do
            local boneCoords = GetPedBoneCoords(current.ped, tag, 0.0, 0.0, 0.0)
            local onScreen, screenX, screenY = GetScreenCoordFromWorldCoord(boneCoords.x, boneCoords.y, boneCoords.z)

            if onScreen then
                local distance = math.sqrt(((screenX - 0.5) * screenRes.x / screenRes.y) ^ 2 + (screenY - 0.5) ^ 2)

                if distance < closest then
                    closest = distance
                    hoveredTag, hoveredName = tag, name
                end
            end

            DrawGlowSphere(boneCoords.x, boneCoords.y, boneCoords.z, BONE_MARKER_SCALE, tag == current.boneTag and 255 or 0, 0, tag == current.boneTag and 0 or 255, 0.5, false, true)
        end

        if hoveredTag then
            GAME.DrawText3D(hoveredName, GetPedBoneCoords(current.ped, hoveredTag, 0.0, 0.0, 0.0), 0.5, 1, BONE_TEXT_COLOR, false, false)

            if IsDisabledControlJustReleased(0, INPUT_ATTACK) and hoveredTag ~= current.boneTag then
                local offset, rotation = SEED.GetEntityTransformRelativeToBone(current.object, current.ped, GetPedBoneIndex(current.ped, hoveredTag))

                current.boneTag, current.offset, current.rotation = hoveredTag, offset, rotation
                current.tuned = true
                attachObject()
                commit()

                GAME.Notification(i18n("items_admin_hand_bone_changed", hoveredName))
            end
        end

        if IsDisabledControlJustReleased(0, INPUT_CANCEL) then
            freeCam:SetActive(false)
        end
    end, function()
        if DoesEntityExist(current.ped) then
            ResetEntityAlpha(current.ped)
        end

        endMode(current)
    end)
end

local function startGizmo()
    local current = session
    local previousOffset, previousRotation = current.offset, current.rotation

    if not DoesEntityExist(current.object) or not DoesEntityExist(current.ped) then
        return
    end

    current.mode = 'gizmo'
    current.animHeld = true
    refreshAnimFreeze()
    handMenu:Show(false, true)

    DetachEntity(current.object, false, false)

    local stopGizmo = GAME.StartGizmo(current.object, function(rt, fw, up, at)
        SetEntityMatrix(current.object, fw.x, fw.y, fw.z, rt.x, rt.y, rt.z, up.x, up.y, up.z, at.x, at.y, at.z)
    end)

    startFreeCamera({
        { INPUT_VALIDATE, i18n("validate") },
        { INPUT_CANCEL, i18n("cancel") }
    }, function(freeCam)
        if not DoesEntityExist(current.object) or not DoesEntityExist(current.ped) then
            freeCam:SetActive(false)
            return
        end

        if IsDisabledControlJustReleased(0, INPUT_VALIDATE) then
            current.offset, current.rotation = SEED.GetEntityTransformRelativeToBone(current.object, current.ped, GetPedBoneIndex(current.ped, current.boneTag))
            current.tuned = true
            commit()
            freeCam:SetActive(false)
        elseif IsDisabledControlJustReleased(0, INPUT_CANCEL) then
            current.offset, current.rotation = previousOffset, previousRotation
            freeCam:SetActive(false)
        end
    end, function()
        stopGizmo()

        if session == current and DoesEntityExist(current.object) and DoesEntityExist(current.ped) then
            attachObject()
        end

        endMode(current)
    end)
end

local function changePedModel(modelName)
    local model = GetHashKey(modelName)

    if modelName == '' or not IsModelInCdimage(model) or not IsModelAPed(model) then
        GAME.Notification(i18n("items_admin_hand_ped_invalid"))
        return false
    end

    deleteEntities()
    session.pedModelName = modelName
    spawnEntities(model)

    return true
end

local function finishPlacement()
    closeSession()

    GAME.Notification(i18n("items_admin_hand_applied"))
    handMenu:Show(false)
end

local function resetPlacement()
    local current = session
    local default = current.defaultPlacement or getStartPlacement({ name = current.item.name or '' })

    current.offset, current.rotation, current.boneTag = default.offset, default.rotation, default.boneTag
    current.tuned = current.defaultPlacement ~= nil
    attachObject()
    commit()
end

local function refreshMenu()
    local current = session

    handMenu:Reset(true)

    handMenu:AddSeparator(current.item.label or current.item.name)

    local pedInput = handMenu:AddInput(i18n("items_admin_hand_ped_model"), current.pedModelName, DEFAULT_PED_MODEL_NAME, i18n("items_admin_hand_ped_model_desc")):SetIcon('user')
    pedInput:on('inputChange', function(value)
        if not changePedModel(value) then
            pedInput:SetValue(current.pedModelName)
        end

    end)

    handMenu:AddButton(i18n("items_admin_hand_bone"), i18n("items_admin_hand_bone_desc"))
        :SetIcon('bone')
        :SetRightText(getBoneName(current.boneTag))
        :on('buttonPress', startBoneSelect)

    handMenu:AddButton(i18n("items_admin_hand_gizmo"), i18n("items_admin_hand_gizmo_desc"))
        :SetIcon('move-3d')
        :on('buttonPress', startGizmo)

    for _, field in ipairs({ 'offset', 'rotation' }) do
        for _, axis in ipairs(AXES) do
            local label = ('%s %s'):format(i18n(field == 'offset' and "items_admin_hand_offset" or "items_admin_hand_rotation"), axis:upper())
            local input = handMenu:AddInput(label, ('%.3f'):format(current[field][axis]), nil, nil):SetIcon('hash')

            input:on('inputChange', function(value)
                local number = tonumber(value)

                if not number then
                    input:SetValue(('%.3f'):format(current[field][axis]))
                    return
                end

                local vector = current[field]

                current[field] = vec3(axis == 'x' and number or vector.x, axis == 'y' and number or vector.y, axis == 'z' and number or vector.z)
                current.tuned = true
                attachObject()
                commit()
            end)
        end
    end

    handMenu:AddSeparator(i18n("animation"))

    local dictInput = handMenu:AddInput(i18n("items_admin_hand_anim_dict"), current.anim.dict, nil, i18n("items_admin_hand_anim_desc")):SetIcon('type')
    dictInput:on('inputChange', function(value)
        current.anim.dict = value
    end)

    local clipInput = handMenu:AddInput(i18n("items_admin_hand_anim_clip"), current.anim.clip, nil, i18n("items_admin_hand_anim_desc")):SetIcon('type')
    clipInput:on('inputChange', function(value)
        current.anim.clip = value
    end)

    handMenu:AddButton(i18n("items_admin_hand_anim_play")):SetIcon('play'):on('buttonPress', function()
        current.animPaused = false

        if not playAnim() then
            GAME.Notification(i18n("items_admin_hand_anim_invalid"))
        end

        refreshMenu()
    end)

    handMenu:AddCheckbox(i18n("items_admin_hand_anim_pause"), current.animPaused):SetIcon('pause'):on('checkboxChange', function(checked)
        current.animPaused = checked
        refreshAnimFreeze()
    end)

    handMenu:AddSeparator(i18n("items_admin_hand_placement"))

    handMenu:AddButton(i18n("items_admin_hand_reset"), i18n("items_admin_hand_reset_desc")):SetIcon('rotate-ccw'):on('buttonPress', function()
        resetPlacement()
        refreshMenu()
    end)

    handMenu:SetActionButton({ label = i18n("items_admin_hand_done"), icon = 'check' }):on('buttonPress', finishPlacement)

    handMenu:Refresh()
end

function m.OpenHandPlacer(parentMenu, item, onApply, options)
    closeSession()

    local start = options and { offset = options.start.offset, rotation = options.start.rotation, boneTag = options.start.boneTag, tuned = true } or getStartPlacement(item)
    local anim = options and options.anim or lastAnim or NO_ANIM

    session = {
        item = item,
        onApply = onApply,
        boneTag = start.boneTag,
        offset = start.offset,
        rotation = start.rotation,
        tuned = start.tuned,
        model = options and options.model,
        defaultPlacement = options and { offset = start.offset, rotation = start.rotation, boneTag = start.boneTag },
        keepAnim = options == nil,
        pedModelName = lastPedModelName,
        anim = { dict = anim.dict, clip = anim.clip },
        animPaused = false,
        animHeld = false,
        freezeGeneration = 0
    }

    spawnEntities(GetHashKey(lastPedModelName))

    if not handMenu then
        handMenu = SEED.Classes.xMenu('admin_items_hand_placement', i18n("items_admin_hand_placement"), i18n("available_options"))

        handMenu:on('beforeOpening', function()
            if session then
                refreshMenu()
            end
        end)

        handMenu:on('close', function()
            if session and not session.mode then
                closeSession()
            end
        end)
    end

    parentMenu:SwitchTo(handMenu)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        closeSession()
    end
end)
