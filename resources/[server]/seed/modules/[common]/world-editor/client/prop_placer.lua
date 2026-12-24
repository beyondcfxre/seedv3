--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Camera = m.Camera
local PropPlacer = m.PropPlacer

local ui = Modules.Get('ui')

local DEFAULT_PED_MODEL <const> = `mp_m_freemode_01`
local DEFAULT_OBJECT_MODEL <const> = `ba_prop_club_tonic_bottle`
local DEFAULT_OBJECT_BONE <const> = rageE.PedBoneTag.IK_L_Hand
local DEFAULT_ANIM <const> = { dict = 'mp_player_intdrink', anim = 'loop_bottle' }
local BONE_SELECT_MARKER_SCALE <const> = 0.01
local BONE_SELECT_TEXT_COLOR <const> = { 255, 255, 255, 255 }

local freeCam = m.EditorFreeCam

local boneNameByTag = {}
for boneName, boneTag in pairs(rageE.PedBoneTag) do
    boneNameByTag[boneTag] = boneName
end

local propPlacer = {
    active = false,
    pedHandle = nil,
    objectHandle = nil,
    pedModel = nil,
    objectModel = nil,
    selectedBoneTag = DEFAULT_OBJECT_BONE,
    posOffset = vec3(0.0, 0.0, 0.0),
    rotOffset = vec3(0.0, 0.0, 0.0),
    boneSelectMode = false,
    gizmoMode = false,
    dragging = false,
    gizmoGeneration = 0,
    anim = nil,
}

local function toPoint(v)
    return { x = v.x, y = v.y, z = v.z }
end

local function round3(n)
    return math.floor((n or 0.0) * 1000.0 + 0.5) / 1000.0
end

local function round2(n)
    return math.floor((n or 0.0) * 100.0 + 0.5) / 100.0
end

function PropPlacer.IsActive()
    return propPlacer.active
end

function PropPlacer.IsBoneSelectActive()
    return propPlacer.boneSelectMode
end

function PropPlacer.IsModeActive()
    return propPlacer.boneSelectMode or propPlacer.gizmoMode
end

local function getPosAndRotOffset()
    return propPlacer.posOffset or vec3(0.0, 0.0, 0.0), propPlacer.rotOffset or vec3(0.0, 0.0, 0.0)
end

local function activeBoneTag()
    return propPlacer.selectedBoneTag or DEFAULT_OBJECT_BONE
end

local function pushPropPlacerState()
    if not ui or not ui.vueUi then
        return
    end
    local posOffset, rotOffset = getPosAndRotOffset()
    local tag = activeBoneTag()
    ui.vueUi:SendMessage({
        action = 'worldEditor_propPlacerState',
        state = {
            boneTag = tag,
            boneName = boneNameByTag[tag] or ('0x%X'):format(tag),
            offset = { x = round3(posOffset.x), y = round3(posOffset.y), z = round3(posOffset.z) },
            rotation = { x = round2(rotOffset.x), y = round2(rotOffset.y), z = round2(rotOffset.z) },
            gizmoActive = propPlacer.gizmoMode,
            boneSelectActive = propPlacer.boneSelectMode,
        },
    })
end

local function pushGizmoState(active)
    if not ui or not ui.vueUi then
        return
    end
    if not active or not propPlacer.active or not propPlacer.gizmoMode or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle) then
        ui.vueUi:SendMessage({
            action = 'worldEditor_gizmoState',
            state = { active = false, kind = 'propPlacer' },
        })
        return
    end

    local entity = propPlacer.objectHandle
    local pos = GetEntityCoords(entity)
    local rot = GetEntityRotation(entity, rageE.EulerRotOrder.YXZ)
    local mn, mx = GetModelDimensions(GetEntityModel(entity))

    ui.vueUi:SendMessage({
        action = 'worldEditor_gizmoState',
        state = {
            active = true,
            kind = 'propPlacer',
            pos = toPoint(pos),
            rot = toPoint(rot),
            scale = { x = 1.0, y = 1.0, z = 1.0 },
            bounds = { min = toPoint(mn), max = toPoint(mx) },
            tilt = true,
            scalable = false,
        },
    })
end

local function reattachObject()
    if not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle)
        or not propPlacer.pedHandle or not DoesEntityExist(propPlacer.pedHandle) then
        return
    end

    local posOffset, rotOffset = getPosAndRotOffset()
    local boneIndex = GetPedBoneIndex(propPlacer.pedHandle, activeBoneTag())
    AttachEntityToEntity(
        propPlacer.objectHandle,
        propPlacer.pedHandle,
        boneIndex,
        posOffset.x, posOffset.y, posOffset.z,
        rotOffset.x, rotOffset.y, rotOffset.z,
        false, false, false, false,
        rageE.EulerRotOrder.YXZ,
        true
    )
end

local function deletePropPlacerPed()
    if not propPlacer.pedHandle then
        return
    end

    GAME.DeleteEntity(propPlacer.pedHandle)
    propPlacer.pedHandle = nil
end

local function deletePropPlacerObject()
    if not propPlacer.objectHandle then
        return
    end

    GAME.DeleteEntity(propPlacer.objectHandle)
    propPlacer.objectHandle = nil
end

local function spawnPropPlacerPed(model)
    local target = freeCam:GetTarget(3.0)
    local heading = (freeCam:GetYaw() + 180.0) % 360
    local pedHandle = GAME.SpawnPed(model or DEFAULT_PED_MODEL, target, heading, false, true)

    FreezeEntityPosition(pedHandle, true)
    SetBlockingOfNonTemporaryEvents(pedHandle, true)
    SetEntityInvincible(pedHandle, true)

    return pedHandle
end

local function spawnPropPlacerObject(model)
    local objectHandle = GAME.SpawnObject(model or DEFAULT_OBJECT_MODEL, GetEntityCoords(propPlacer.pedHandle), false, false, true, true)
    FreezeEntityPosition(objectHandle, true)
    SetEntityCollision(objectHandle, false, false)

    local posOffset, rotOffset = getPosAndRotOffset()
    AttachEntityToEntity(
        objectHandle,
        propPlacer.pedHandle,
        GetPedBoneIndex(propPlacer.pedHandle, activeBoneTag()),
        posOffset.x, posOffset.y, posOffset.z,
        rotOffset.x, rotOffset.y, rotOffset.z,
        false, false, false, false,
        rageE.EulerRotOrder.YXZ,
        true
    )

    return objectHandle
end

local function forceStopGizmo()
    if not propPlacer.gizmoMode then
        return
    end

    propPlacer.gizmoMode = false
    propPlacer.dragging = false
    propPlacer.gizmoGeneration = propPlacer.gizmoGeneration + 1
    reattachObject()
    pushGizmoState(false)
    pushPropPlacerState()
end

local function forceStopBoneSelect()
    if not propPlacer.boneSelectMode then
        return
    end

    propPlacer.boneSelectMode = false
    pushPropPlacerState()
end

local function startGizmoFollowLoop()
    propPlacer.gizmoGeneration = propPlacer.gizmoGeneration + 1
    local gen = propPlacer.gizmoGeneration

    m:Thread(function()
        local lastPos, lastRot = nil, nil
        while propPlacer.active and propPlacer.gizmoMode and propPlacer.gizmoGeneration == gen do
            local entity = propPlacer.objectHandle
            if not entity or not DoesEntityExist(entity) then
                forceStopGizmo()
                break
            end

            if not propPlacer.dragging then
                local pos = GetEntityCoords(entity)
                local rot = GetEntityRotation(entity, rageE.EulerRotOrder.YXZ)
                if not lastPos or #(pos - lastPos) > 0.001 or #(rot - lastRot) > 0.05 then
                    lastPos, lastRot = pos, rot
                    pushGizmoState(true)
                end
            else
                lastPos, lastRot = nil, nil
            end

            Wait(33)
        end
    end)
end

local function boneSelectLoop()
    local previewObjects = {}
    local lastAttachedBoneName = nil

    local function deletePreviewObjects()
        for i = 1, #previewObjects do
            GAME.DeleteEntity(previewObjects[i])
        end

        table.wipe(previewObjects)
    end

    SetEntityAlpha(propPlacer.pedHandle, 100, false)

    while propPlacer.active and propPlacer.boneSelectMode do
        local cursorX, cursorY = GetNuiCursorPosition()
        local screenRes = GAME.GetScreenResolution()
        local hoveredBoneName = nil

        for boneName, boneTag in pairs(rageE.PedBoneTag) do
            local boneCoords = GetPedBoneCoords(propPlacer.pedHandle, boneTag, 0.0, 0.0, 0.0)
            local _, screenX, screenY = GetScreenCoordFromWorldCoord(boneCoords.x, boneCoords.y, boneCoords.z)
            local diff = math.sqrt((screenX * screenRes.x - cursorX) ^ 2 + (screenY * screenRes.y - cursorY) ^ 2)
            local hovered = diff <= 12
            local r, g, b = 0, 0, 255

            if hovered then
                hoveredBoneName = boneName
                r, g, b = 0, 255, 0
            end

            DrawGlowSphere(boneCoords.x, boneCoords.y, boneCoords.z, BONE_SELECT_MARKER_SCALE, r, g, b, 0.5, false, true)
        end

        if hoveredBoneName then
            local boneTag = rageE.PedBoneTag[hoveredBoneName]
            local boneCoords = GetPedBoneCoords(propPlacer.pedHandle, boneTag, 0.0, 0.0, 0.0)

            GAME.DrawText3D(hoveredBoneName, boneCoords, 0.5, 1, BONE_SELECT_TEXT_COLOR, false, false)

            if #previewObjects == 0 then
                lastAttachedBoneName = nil
                local previewObject = spawnPropPlacerObject(propPlacer.objectModel)
                SetEntityAlpha(previewObject, 100, false)
                previewObjects[#previewObjects + 1] = previewObject
            end

            if not lastAttachedBoneName or lastAttachedBoneName ~= hoveredBoneName then
                local posOffset, rotOffset = getPosAndRotOffset()
                AttachEntityToEntity(previewObjects[1], propPlacer.pedHandle, GetPedBoneIndex(propPlacer.pedHandle, boneTag), posOffset.x, posOffset.y, posOffset.z, rotOffset.x, rotOffset.y, rotOffset.z, false, false, false, false, rageE.EulerRotOrder.YXZ, true)
                lastAttachedBoneName = hoveredBoneName
            end

            if IsDisabledControlJustReleased(0, 24) then
                GAME.Notification(i18n('world_editor_prop_placed_on_bone', hoveredBoneName))
                propPlacer.selectedBoneTag = boneTag
                reattachObject()
                pushPropPlacerState()
            end
        elseif #previewObjects > 0 then
            deletePreviewObjects()
        end

        Wait(0)
    end

    if propPlacer.pedHandle and DoesEntityExist(propPlacer.pedHandle) then
        ResetEntityAlpha(propPlacer.pedHandle)
    end

    deletePreviewObjects()
end

function PropPlacer.Start()
    if propPlacer.active then
        pushPropPlacerState()
        return true
    end

    propPlacer.active = true
    propPlacer.pedModel = DEFAULT_PED_MODEL
    propPlacer.objectModel = DEFAULT_OBJECT_MODEL
    propPlacer.selectedBoneTag = DEFAULT_OBJECT_BONE
    propPlacer.posOffset = vec3(0.0, 0.0, 0.0)
    propPlacer.rotOffset = vec3(0.0, 0.0, 0.0)
    propPlacer.pedHandle = spawnPropPlacerPed(propPlacer.pedModel)
    propPlacer.objectHandle = spawnPropPlacerObject(propPlacer.objectModel)

    propPlacer.gizmoMode = true
    pushPropPlacerState()
    pushGizmoState(true)
    startGizmoFollowLoop()

    return true
end

function PropPlacer.Stop()
    if not propPlacer.active then
        return
    end

    propPlacer.active = false

    forceStopBoneSelect()
    forceStopGizmo()

    propPlacer.anim = nil

    deletePropPlacerObject()
    deletePropPlacerPed()

    propPlacer.pedModel = nil
    propPlacer.objectModel = nil
    propPlacer.selectedBoneTag = DEFAULT_OBJECT_BONE
    propPlacer.posOffset = vec3(0.0, 0.0, 0.0)
    propPlacer.rotOffset = vec3(0.0, 0.0, 0.0)
end

function PropPlacer.SetPedModel(model)
    if not propPlacer.active or not model or model == '' or not IsModelInCdimage(model) then
        return false
    end

    local wasGizmo = propPlacer.gizmoMode
    forceStopGizmo()
    forceStopBoneSelect()

    deletePropPlacerObject()
    deletePropPlacerPed()

    propPlacer.pedModel = model
    propPlacer.selectedBoneTag = DEFAULT_OBJECT_BONE
    propPlacer.posOffset = vec3(0.0, 0.0, 0.0)
    propPlacer.rotOffset = vec3(0.0, 0.0, 0.0)

    propPlacer.pedHandle = spawnPropPlacerPed(model)
    propPlacer.objectHandle = spawnPropPlacerObject(propPlacer.objectModel)

    if wasGizmo then
        propPlacer.gizmoMode = true
        pushGizmoState(true)
        startGizmoFollowLoop()
    end
    pushPropPlacerState()

    return true
end

function PropPlacer.SetObjectModel(model)
    if not propPlacer.active or not model or model == '' or not IsModelInCdimage(model) then
        return false
    end

    local wasGizmo = propPlacer.gizmoMode
    forceStopGizmo()

    deletePropPlacerObject()
    propPlacer.objectModel = model
    propPlacer.objectHandle = spawnPropPlacerObject(model)

    if wasGizmo then
        propPlacer.gizmoMode = true
        pushGizmoState(true)
        startGizmoFollowLoop()
    end
    pushPropPlacerState()

    return true
end

function PropPlacer.ToggleBoneSelect()
    if not propPlacer.active then
        return false
    end

    if propPlacer.boneSelectMode then
        forceStopBoneSelect()
        return true
    end

    forceStopGizmo()

    propPlacer.boneSelectMode = true
    pushPropPlacerState()
    m:Thread(boneSelectLoop)

    return true
end

function PropPlacer.ToggleGizmo()
    if not propPlacer.active or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle) then
        return false
    end

    if not propPlacer.gizmoMode then
        forceStopBoneSelect()
        propPlacer.gizmoMode = true
        pushPropPlacerState()
        pushGizmoState(true)
        startGizmoFollowLoop()
    else
        forceStopGizmo()
    end

    return true
end

function PropPlacer.BeginGizmoDrag()
    if not propPlacer.active or not propPlacer.gizmoMode or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle) then
        return
    end
    propPlacer.dragging = true
end

function PropPlacer.ApplyGizmoTransform(pos, rot)
    if not propPlacer.active or not propPlacer.gizmoMode
        or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle)
        or not propPlacer.pedHandle or not DoesEntityExist(propPlacer.pedHandle) then
        return
    end

    local entity = propPlacer.objectHandle
    if IsEntityAttached(entity) then
        DetachEntity(entity, false, false)
    end
    propPlacer.dragging = true

    if pos then
        SetEntityCoordsNoOffset(entity, (tonumber(pos.x) or 0.0) + 0.0, (tonumber(pos.y) or 0.0) + 0.0, (tonumber(pos.z) or 0.0) + 0.0, false, false, false)
    end
    if rot then
        SetEntityRotation(entity, (tonumber(rot.x) or 0.0) + 0.0, (tonumber(rot.y) or 0.0) + 0.0, (tonumber(rot.z) or 0.0) + 0.0, rageE.EulerRotOrder.YXZ, false)
    end

    local boneIndex = GetPedBoneIndex(propPlacer.pedHandle, activeBoneTag())
    local relPos, relRot = SEED.GetEntityTransformRelativeToBone(entity, propPlacer.pedHandle, boneIndex)
    propPlacer.posOffset = relPos
    propPlacer.rotOffset = relRot
    pushPropPlacerState()
end

function PropPlacer.CommitGizmoDrag()
    if not propPlacer.active or not propPlacer.gizmoMode
        or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle)
        or not propPlacer.pedHandle or not DoesEntityExist(propPlacer.pedHandle) then
        return
    end

    local entity = propPlacer.objectHandle
    local boneIndex = GetPedBoneIndex(propPlacer.pedHandle, activeBoneTag())
    local relPos, relRot = SEED.GetEntityTransformRelativeToBone(entity, propPlacer.pedHandle, boneIndex)
    propPlacer.posOffset = relPos
    propPlacer.rotOffset = relRot
    propPlacer.dragging = false

    reattachObject()
    pushPropPlacerState()
    pushGizmoState(true)
end

function PropPlacer.SetRelativeTransform(offset, rotation)
    if not propPlacer.active or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle) then
        return false
    end

    if rawtype(offset) == 'table' then
        propPlacer.posOffset = vec3(
            (tonumber(offset.x) or 0.0) + 0.0,
            (tonumber(offset.y) or 0.0) + 0.0,
            (tonumber(offset.z) or 0.0) + 0.0
        )
    end

    if rawtype(rotation) == 'table' then
        propPlacer.rotOffset = vec3(
            (tonumber(rotation.x) or 0.0) + 0.0,
            (tonumber(rotation.y) or 0.0) + 0.0,
            (tonumber(rotation.z) or 0.0) + 0.0
        )
    end

    propPlacer.dragging = false
    reattachObject()
    pushPropPlacerState()
    if propPlacer.gizmoMode then
        pushGizmoState(true)
    end

    return true
end

function PropPlacer.FocusProp()
    if not propPlacer.active or not propPlacer.objectHandle or not DoesEntityExist(propPlacer.objectHandle) then
        return false
    end

    local target = GetEntityCoords(propPlacer.objectHandle)
    local yaw = freeCam:GetYaw()
    local yawRad = math.rad(yaw)
    local dist = 1.15
    local height = 0.25

    freeCam:SetCoords(target + vec3(math.sin(yawRad) * dist, -math.cos(yawRad) * dist, height))
    freeCam:SetRotation(vec3(-math.deg(math.atan(height / dist)), 0.0, yaw))

    return true
end

function PropPlacer.PlayAnim(dict, anim)
    if not propPlacer.active or not propPlacer.pedHandle then
        return false
    end

    dict = (dict ~= nil and dict ~= '') and dict or DEFAULT_ANIM.dict
    anim = (anim ~= nil and anim ~= '') and anim or DEFAULT_ANIM.anim

    if not DoesAnimDictExist(dict) then
        return false
    end

    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(propPlacer.pedHandle, dict, anim, 8.0, -8.0, -1, rageE.AF.LOOPING, 0.0, false, rageE.AIK.NONE, false)
    freeAnimDict()

    propPlacer.anim = { dict = dict, anim = anim, paused = false }

    return true
end

function PropPlacer.SetAnimPaused(paused)
    if not propPlacer.active or not propPlacer.anim then
        return false
    end

    if paused == propPlacer.anim.paused then
        return true
    end

    propPlacer.anim.paused = paused

    if paused then
        local animCurrentTime = GetEntityAnimCurrentTime(propPlacer.pedHandle, propPlacer.anim.dict, propPlacer.anim.anim)

        m:Thread(function()
            while propPlacer.active and propPlacer.anim and propPlacer.anim.paused do
                SetEntityAnimCurrentTime(propPlacer.pedHandle, propPlacer.anim.dict, propPlacer.anim.anim, animCurrentTime)
                Wait(0)
            end
        end)
    end

    return true
end

local function parsePropPlacerResult()
    local objectPos, objectRot = getPosAndRotOffset()

    return ('{\noffset = vec3(%.3f, %.3f, %.3f),\nrotation = vec3(%.3f, %.3f, %.3f),\nboneTag = 0x%X,\nrotOrder = rageE.EulerRotOrder.YXZ\n}'):format(
        objectPos.x, objectPos.y, objectPos.z,
        objectRot.x, objectRot.y, objectRot.z,
        activeBoneTag()
    )
end

function PropPlacer.CopyResult()
    if not propPlacer.active then
        return false
    end

    SEED.CopyToClipboard(parsePropPlacerResult())
    GAME.Notification(i18n('world_editor_result_copied'))

    return true
end

local function isPropPlacerResultValid(result)
    return rawtype(result) == 'table'
        and result.offset ~= nil
        and result.rotation ~= nil
        and result.boneTag ~= nil
        and result.rotOrder ~= nil
end

function PropPlacer.ImportResult(text)
    if not propPlacer.active or not propPlacer.objectHandle or not text or text == '' then
        return false
    end

    local getResult, loadErr = load(('return %s'):format(text))
    if loadErr or not getResult then
        return false
    end

    local ok, result = pcall(getResult)
    if not ok or not isPropPlacerResultValid(result) then
        return false
    end

    forceStopBoneSelect()

    propPlacer.posOffset = result.offset
    propPlacer.rotOffset = result.rotation
    propPlacer.selectedBoneTag = result.boneTag

    AttachEntityToEntity(
        propPlacer.objectHandle,
        propPlacer.pedHandle,
        GetPedBoneIndex(propPlacer.pedHandle, result.boneTag),
        result.offset.x, result.offset.y, result.offset.z,
        result.rotation.x, result.rotation.y, result.rotation.z,
        false, false, false, false,
        result.rotOrder,
        true
    )

    pushPropPlacerState()
    if propPlacer.gizmoMode then
        pushGizmoState(true)
    end

    GAME.Notification(i18n('world_editor_result_loaded'))

    return true
end
