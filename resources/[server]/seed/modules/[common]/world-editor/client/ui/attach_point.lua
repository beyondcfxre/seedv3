--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local AttachPoint = m.AttachPoint
local Camera = m.Camera
local Editor = m.Editor
local Placement = m.Placement
local UiReceivers = Editor.UiReceivers

local ui = Modules.Get('ui')

local FACE_CAMERA_DELAY_MS <const> = 100

local providers = {}

local session = nil

function m.RegisterAttachPreview(kind, provider)
    providers[kind] = provider
end

function AttachPoint.IsActive()
    return session ~= nil
end

local function toVector(value)
    if rawtype(value) ~= 'table' or type(value.x) ~= 'number' or type(value.y) ~= 'number' or type(value.z) ~= 'number' then
        return nil
    end

    return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
end

local function placedOffset(value)
    local offset = toVector(value)

    if offset and (offset.x ~= 0.0 or offset.y ~= 0.0 or offset.z ~= 0.0) then
        return offset
    end

    return nil
end

local function toPoint(value)
    return { x = value.x, y = value.y, z = value.z }
end

local function pushGizmoState(current)
    if not ui or not ui.vueUi then
        return
    end
    if not current or not DoesEntityExist(current.preview.entity) then
        ui.vueUi:SendMessage({
            action = 'worldEditor_gizmoState',
            state = { active = false, kind = 'attachPoint' },
        })
        return
    end

    local entity = current.preview.entity
    local pos = GetEntityCoords(entity)
    local rot = GetEntityRotation(entity, rageE.EulerRotOrder.YXZ)
    local mn, mx = GetModelDimensions(GetEntityModel(entity))

    ui.vueUi:SendMessage({
        action = 'worldEditor_gizmoState',
        state = {
            active = true,
            kind = 'attachPoint',
            pos = toPoint(pos),
            rot = toPoint(rot),
            scale = { x = 1.0, y = 1.0, z = 1.0 },
            bounds = { min = toPoint(mn), max = toPoint(mx) },
            tilt = true,
            scalable = false,
        },
    })
end

local function attach(current)
    local preview = current.preview
    local offset, rotation = current.provider.ToAttach(preview, current.offset, current.rotation)

    AttachEntityToEntity(preview.entity, preview.ped, preview.boneIndex, offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, false, false, false, false, rageE.EulerRotOrder.YXZ, true)
end

function AttachPoint.BeginGizmoDrag()
    local current = session
    if not current or not DoesEntityExist(current.preview.entity) then
        return
    end
    current.dragging = true
end

function AttachPoint.ApplyGizmoTransform(pos, rot)
    local current = session
    if not current or not DoesEntityExist(current.preview.entity) then
        return
    end

    local entity = current.preview.entity
    if IsEntityAttached(entity) then
        DetachEntity(entity, false, false)
    end

    current.dragging = true

    if pos then
        SetEntityCoordsNoOffset(entity, (tonumber(pos.x) or 0.0) + 0.0, (tonumber(pos.y) or 0.0) + 0.0, (tonumber(pos.z) or 0.0) + 0.0, false, false, false)
    end
    if rot then
        SetEntityRotation(entity, (tonumber(rot.x) or 0.0) + 0.0, (tonumber(rot.y) or 0.0) + 0.0, (tonumber(rot.z) or 0.0) + 0.0, rageE.EulerRotOrder.YXZ, false)
    end
end

function AttachPoint.CommitGizmoDrag()
    local current = session
    if not current or not DoesEntityExist(current.preview.entity) then
        return
    end

    local preview = current.preview
    local offset, rotation = SEED.GetEntityTransformRelativeToBone(preview.entity, preview.ped, preview.boneIndex)

    current.dragging = false
    current.offset, current.rotation = current.provider.FromAttach(preview, offset, rotation)
    attach(current)

    ui.vueUi:SendMessage({
        action = 'worldEditor_attachPointMoved',
        token = current.token,
        offset = toPoint(current.offset),
        rotation = toPoint(current.rotation),
    })

    pushGizmoState(current)
end

local function faceCamera(current)
    local preview = current.preview
    local towardsCamera = m.EditorFreeCam:GetCoords() - GetEntityCoords(preview.ped)
    local entityOffset = GetOffsetFromEntityGivenWorldCoords(preview.ped, GetEntityCoords(preview.entity))

    if #towardsCamera.xy < 0.01 or #entityOffset.xy < 0.01 then
        return
    end

    SetEntityHeading(preview.ped, math.deg(math.atan(towardsCamera.y, towardsCamera.x) - math.atan(entityOffset.y, entityOffset.x)) % 360.0)
    pushGizmoState(current)
end

local function stopSession(notify)
    local current = session

    if not current then
        return
    end

    session = nil

    GAME.DeleteEntity(current.preview.entity)
    GAME.DeleteEntity(current.preview.ped)

    pushGizmoState(nil)

    if notify then
        ui.vueUi:SendMessage({ action = 'worldEditor_attachPointStopped', token = current.token })
    end
end

local function watchSession(current)
    local faceAt = GetGameTimer() + FACE_CAMERA_DELAY_MS

    while session == current do
        local preview = current.preview

        if not Editor.IsOpen() or not DoesEntityExist(preview.ped) or not DoesEntityExist(preview.entity) then
            stopSession(true)
            return
        end

        if faceAt and GetGameTimer() >= faceAt then
            faceAt = nil
            faceCamera(current)
        end

        Wait(100)
    end
end

UiReceivers['worldEditor_startAttachPoint'] = function(data, cb)
    local provider = type(data.kind) == 'string' and providers[data.kind]
    local model = type(data.model) == 'string' and data.model or nil

    if not Editor.IsOpen() or not provider or not model or model == '' or type(data.token) ~= 'string' then
        cb({ success = false })
        return
    end

    stopSession(true)

    local spawn = Placement.GetEditorSpawnCoords()
    local preview = provider.Spawn(model, vector3(spawn.x, spawn.y, spawn.z), spawn.w)

    if not preview then
        cb({ success = false })
        return
    end

    local current = {
        token = data.token,
        provider = provider,
        preview = preview,
        offset = placedOffset(data.offset),
        rotation = toVector(data.rotation),
        dragging = false,
    }

    session = current
    attach(current)

    Camera.MoveTo(GetEntityCoords(preview.ped), spawn.w)
    pushGizmoState(current)

    m:Thread(function()
        watchSession(current)
    end)

    cb({ success = true })
end

UiReceivers['worldEditor_updateAttachPoint'] = Editor.WithoutPermission(function(data, cb)
    local current = session

    if current and current.token == data.token and not current.dragging then
        current.offset = placedOffset(data.offset)
        current.rotation = toVector(data.rotation)
        attach(current)
        pushGizmoState(current)
    end

    cb({ success = true })
end)

UiReceivers['worldEditor_stopAttachPoint'] = Editor.WithoutPermission(function(data, cb)
    if session and session.token == data.token then
        stopSession(false)
    end

    cb({ success = true })
end)
