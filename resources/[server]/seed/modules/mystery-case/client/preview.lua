--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('mystery-case')
local CFG = m:CFG()

local previewCam = nil

local previewUid, previewHeading, previewEntityList = nil, 0.0, {}
local previewing = false
local previewingLocked = false
local nextPreviewing = nil

local function unlockPreviewing()
    previewingLocked = false

    if nextPreviewing then
        local _nextPreviewing = nextPreviewing
        nextPreviewing = nil

        local nextPreviewingType = nextPreviewing.type

        if nextPreviewingType == 1 then
            m.ExitPreview()
        elseif nextPreviewingType == 2 then
            m.EnterPreview(nextPreviewing.info)
        elseif nextPreviewingType == 3 then
            m.SetPreviewEntity(nextPreviewing.info, nextPreviewing.force)
        end
    end
end

function m.SetPreviewEntity(previewInfo, force, _ignoreLocked)
    if not _ignoreLocked and previewingLocked then
        nextPreviewing = { type = 3, info = previewInfo, force = force }
        return
    end

    if not previewing and not force then
        return
    end

    IO.Debug(('%s: set preview entity, %s'):format(m:GetName(), Utils.StringSerializer(previewInfo)))
    local previewEntityType = previewInfo.type
    local previewModel = previewInfo.modelHash
    local previewText = previewInfo.label
    local previewExtra = previewInfo.extra

    local _previewUid = previewInfo.id
    if previewUid == _previewUid then
        return
    end

    previewingLocked = true

    if #previewEntityList then
        for i = 1, #previewEntityList do
            local entity = previewEntityList[i]
            GAME.DeleteEntity(entity)
        end

        previewEntityList = {}
        previewUid = nil
    end

    previewUid, previewHeading = _previewUid, 0.0

    if previewText then
        m:Thread(function()
            while previewing and previewUid == _previewUid do
                if previewEntityType == 'weapon' and HasWeaponAssetLoaded(previewModel) or HasModelLoaded(previewModel) then
                    local min, max = GetModelDimensions(previewModel)
                    local dim = max - min
                    local isVehicle = previewEntityType == 'vehicle'
                    GAME.DrawText3D(previewText, CFG.PreviewCoords + vec3(0.0, 0.0, dim.z + (isVehicle and 0.0 or 0.5)), 2.0, 0)
                end

                Wait(0)
            end
        end)
    end

    m:Thread(function()
        while previewing and previewUid == _previewUid do
            SetEntityHeading(previewEntityList[#previewEntityList], previewHeading)
            previewHeading = previewHeading > 360 and 0.0 or previewHeading + 0.5
            Wait(15)
        end
    end)

    IO.Debug('Spawning entity model for shop', previewEntityType, previewModel, previewExtra, CFG.PreviewCoords)
    local entity = m.SpawnEntityModel(previewEntityType, previewModel, previewExtra, CFG.PreviewCoords)
    previewEntityList[#previewEntityList + 1] = entity

    local fov = m.GetCamFovByEntityType(previewEntityType)
    SetCamFov(previewCam, fov)

    PointCamAtEntity(previewCam, previewEntityList[#previewEntityList], 0.0, 0.0, 0.0, true)

    unlockPreviewing()
end

function m.EnterPreview(previewInfo)
    if previewingLocked then
        nextPreviewing = { type = 2, info = previewInfo }
        return
    end

    IO.Debug(('%s: enter preview'):format(m:GetName()))

    if not previewCam or not DoesCamExist(previewCam) then
        previewCam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)

        local camCoords = CFG.PreviewCamCoords
        SetCamCoord(previewCam, camCoords.x, camCoords.y, camCoords.z)
        SetCamRot(previewCam, 0.0, 0.0, 0.0)
    end

    if not previewing then
        previewingLocked = true

        local playerPed = CPlayer().Ped
        ForcePedMotionState(playerPed, `MOTIONSTATE_IDLE`, true, 1, true)
        FreezeEntityPosition(playerPed, true)

        IO.Debug(('%s: enter preview 2-1'):format(m:GetName()))

        local atCoords = CFG.PreviewCoords + vec3(0.0, 0.0, -0.5)
        PointCamAtCoord(previewCam, atCoords.x, atCoords.y, atCoords.z)
        SetCamFov(previewCam, 25.0)

        local focusCoords = CFG.PreviewCoords
        SetFocusPosAndVel(focusCoords.x, focusCoords.y, focusCoords.z, 0.0, 0.0, 0.0)
        SetCamActive(previewCam, true)
        RenderScriptCams(true, false, 1, false, false)

        Wait(0)
        GAME.RequestCollisionAtCoords(focusCoords)

        m.SetPreviewEntity(previewInfo, true, true)
        previewing = true

        unlockPreviewing()
    else
        IO.Debug(('%s: enter preview 2-2'):format(m:GetName()))
        m.SetPreviewEntity(previewInfo)
    end
end

function m.IsPreviewing()
    return previewing
end

function m.ExitPreview()
    if previewingLocked then
        nextPreviewing = { type = 1 }
        return
    end

    if not previewing then
        return
    end

    IO.Debug(('%s: exit preview'):format(m:GetName()))

    previewingLocked = true

    if #previewEntityList then
        for i = 1, #previewEntityList do
            local entity = previewEntityList[i]
            GAME.DeleteEntity(entity)
        end

        previewEntityList = {}
        previewUid = nil
    end

    IO.Debug(('%s: exit preview 2'):format(m:GetName()))

    if previewCam and DoesCamExist(previewCam) then
        RenderScriptCams(false, false, 1, false, false)
        SetCamActive(previewCam, false)
        ClearFocus()
    end

    FreezeEntityPosition(CPlayer().Ped, false)

    IO.Debug(('%s: exit preview 3'):format(m:GetName()))
    previewing = false

    unlockPreviewing()
end