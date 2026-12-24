--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('photomatons-gta5')
local CFG = m:CFG()

local DEBUG_SEAT <const> = false

local worldEditorMod = Modules.Get('world-editor')

local screenshot = Modules.Get('screenshot')

local ui = Modules.Get('ui')

local items = Modules.Get('items')

local rageMenu = Modules.Get('rage-menu')

local pauseMenu = Modules.Get('pausemenu')

local emotes <const> = Modules.Get('emotes-gta5')

local TAKE_CONTROL <const> = 24
local LEAVE_CONTROL <const> = 202
local LOOK_LR_CONTROL <const> = 1
local LOOK_UD_CONTROL <const> = 2
local NEXT_EXPRESSION_CONTROLS <const> = { 14 , 175  }
local PREV_EXPRESSION_CONTROLS <const> = { 15 , 174  }
local GAZE_LOOK_FLAGS <const> = 2 | 2048 | 8192 | 32768
local GAZE_LOOK_PRIORITY <const> = 3
local GAZE_REFRESH_MS <const> = 100
local GAZE_LOOK_MS <const> = 400
local GIZMO_COPY_CONTROL <const> = 191
local PHOTO_TIMEOUT_MS <const> = 15000
local SIT_BLEND <const> = 4.0
local SIT_BLEND_MS <const> = 300
local HUD_HIDE_MS <const> = 100
local PHOTO_UPLOAD_URL <const> = 'https://fmapi.net/api/image'
local PHOTO_UPLOAD_TOKEN <const> = 'kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH'

local isBusy = false

local expressionIndex = 1

local gaze = { x = 0.0, y = 0.0 }

local function offsetFromBooth(booth, offset)
    local heading <const> = math.rad(booth.w)
    local forward <const> = vec3(-math.sin(heading), math.cos(heading), 0.0)
    local right <const> = vec3(forward.y, -forward.x, 0.0)

    return booth.xyz + right * offset.x + forward * offset.y + vec3(0.0, 0.0, offset.z)
end

m.OffsetFromBooth = offsetFromBooth

local function offsetToBooth(booth, coords, heading)
    local boothHeading <const> = math.rad(booth.w)
    local forward <const> = vec3(-math.sin(boothHeading), math.cos(boothHeading), 0.0)
    local right <const> = vec3(forward.y, -forward.x, 0.0)
    local delta <const> = coords - booth.xyz

    return vec4(
        delta.x * right.x + delta.y * right.y,
        delta.x * forward.x + delta.y * forward.y,
        delta.z,
        (heading - booth.w) % 360.0
    )
end

local function setUiVisible(visible)
    DisplayRadar(visible)
    DisplayHud(visible)
    ui.ChangeHudVisibility(visible)
end

local function getSeat(booth)
    return offsetFromBooth(booth, CFG.SitOffset), booth.w + CFG.SitOffset.w
end

local function placeOnSeat(ped, seat, heading)
    SetEntityCoordsNoOffset(ped, seat.x, seat.y, seat.z, false, false, false)
    SetEntityRotation(ped, CFG.SitTilt, 0.0, heading, rageE.EulerRotOrder.YXZ, false)
    FreezeEntityPosition(ped, true)
end

local function mustLeaveBooth()
    local player <const> = CPlayer()

    return player.Dead or IsPedRagdoll(player.Ped) or (items ~= nil and items.IsPlayerCuffed())
end

local function getFacialDict(ped)
    return IsPedMale(ped) and CFG.FacialDicts.male or CFG.FacialDicts.female
end

local function getExpression()
    expressionIndex = math.min(expressionIndex, #CFG.Expressions)

    return CFG.Expressions[expressionIndex]
end

local function stepExpression(step)
    expressionIndex = (expressionIndex - 1 + step) % #CFG.Expressions + 1
end

local function getExpressionHint()
    return i18n('photomatons_expression', i18n(getExpression().label))
end

local function freezeFace(ped)
    PlayFacialAnim(ped, getExpression().clip, getFacialDict(ped))
end

local function clampUnit(value)
    return math.max(-1.0, math.min(1.0, value))
end

local function readGaze()
    local lr <const> = GetDisabledControlNormal(0, LOOK_LR_CONTROL)
    local ud <const> = GetDisabledControlNormal(0, LOOK_UD_CONTROL)

    if IsUsingKeyboard(0) then
        local sensitivity <const> = CFG.Gaze.sensitivity

        gaze.x = clampUnit(gaze.x + lr * sensitivity)
        gaze.y = clampUnit(gaze.y - ud * sensitivity)
    else
        gaze.x, gaze.y = lr, -ud
    end
end

local function lookAtGaze(ped, cam)
    local range <const> = CFG.Gaze.range
    local lens <const> = GetCamCoord(cam)
    local facing <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0) - lens
    local right <const> = Utils.Math.NormalizeVector(vec3(facing.y, -facing.x, 0.0))
    local rise <const> = gaze.y * (gaze.y > 0.0 and range.up or range.down)
    local target <const> = lens + right * (gaze.x * range.x) + vec3(0.0, 0.0, rise)

    TaskLookAtCoord(ped, target.x, target.y, target.z, GAZE_LOOK_MS, GAZE_LOOK_FLAGS, GAZE_LOOK_PRIORITY)
end

local function sitInBooth(booth)
    local ped <const> = CPlayer().Ped
    local sit <const> = CFG.SitAnim
    local seat, heading = getSeat(booth)

    local origin <const> = GetEntityCoords(ped)
    local originHeading <const> = GetEntityHeading(ped)

    if emotes then
        emotes.CancelEmote()
    end

    ClearPedTasksImmediately(ped)
    placeOnSeat(ped, seat, heading)

    local freeFacialDict <const> = GAME.RequestAnimDict(getFacialDict(ped))
    local freeAnimDict <const> = GAME.RequestAnimDict(sit.dict)

    TaskPlayAnim(
        ped, sit.dict, sit.anim, SIT_BLEND, -SIT_BLEND, -1,
        rageE.AF.HOLD_LAST_FRAME, 1.0 , false, false, false
    )

    freeAnimDict()

    screenshot.HoldPedStill(ped, true)
    freezeFace(ped)

    return function()
        ClearPedTasks(ped)
        TaskClearLookAt(ped)

        SetEntityCoordsNoOffset(ped, origin.x, origin.y, origin.z, false, false, false)
        SetEntityRotation(ped, 0.0, 0.0, originHeading, rageE.EulerRotOrder.YXZ, false)
        FreezeEntityPosition(ped, false)

        screenshot.HoldPedStill(ped, false)
        freeFacialDict()

        if emotes then
            emotes.RestoreExpression()
        end
    end
end

local function getSubject()
    local ped <const> = CPlayer().Ped

    local leftShoulder <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_L_Clavicle, 0.0, 0.0, 0.0)
    local rightShoulder <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_R_Clavicle, 0.0, 0.0, 0.0)
    local shoulders <const> = rightShoulder - leftShoulder

    local right

    if #(shoulders) > 0.0 then
        right = Utils.Math.NormalizeVector(vec3(shoulders.x, shoulders.y, 0.0))
    else
        local forward <const> = GetEntityForwardVector(ped)
        right = vec3(forward.y, -forward.x, 0.0)
    end

    local headCoords <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
    local subject <const> = vec3(
        (leftShoulder.x + rightShoulder.x) * 0.5,
        (leftShoulder.y + rightShoulder.y) * 0.5,
        headCoords.z + CFG.Camera.headOffset
    )

    return subject, right
end

local function aimCam(cam, booth)
    local camera <const> = CFG.Camera
    local subject, right = getSubject()

    local footprint <const> = offsetFromBooth(booth, vec3(camera.offset.x, camera.offset.y, 0.0))
    local camCoords <const> = vec3(footprint.x, footprint.y, subject.z + camera.offset.z - camera.framing.y)
    local facing <const> = subject + right * camera.framing.x - camCoords

    local heading <const> = math.deg(math.atan(-facing.x, facing.y)) + camera.yaw

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamFov(cam, camera.fov)
    SetCamRot(cam, camera.pitch, 0.0, heading, rageE.EulerRotOrder.YXZ)
end

local function createCam(booth)
    local cam <const> = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    aimCam(cam, booth)

    return cam
end

local function shoot()
    local photoUrl = nil
    local done = false

    screenshot.RequestScreenshotUpload(PHOTO_UPLOAD_URL, 'image', {
        encoding = 'jpg',
        quality = 0.9,
        width = CFG.PhotoSize.width,
        height = CFG.PhotoSize.height,
        autoCapture = {
            sizeMultiplier = CFG.CaptureHeight,
            aspectRatio = CFG.PhotoSize.width / CFG.PhotoSize.height
        },
        headers = { Authorization = PHOTO_UPLOAD_TOKEN }
    }, function(url, _, isStartEvent)
        if isStartEvent then
            screenshot.Flash(CFG.Flash)
            return
        end

        photoUrl = url
        done = true
    end)

    local timeout <const> = GetGameTimer() + PHOTO_TIMEOUT_MS
    while not done and GetGameTimer() < timeout do
        Wait(0)
    end

    return photoUrl
end

local function editSeat(booth)
    local sit <const> = CFG.SitAnim
    local seat, heading = getSeat(booth)

    local ped <const> = GAME.ClonePed(CPlayer().Ped, false, false, true)

    placeOnSeat(ped, seat, heading)
    SetEntityInvincible(ped, true)
    SetEntityCollision(ped, false, false)
    SetBlockingOfNonTemporaryEvents(ped, true)
    screenshot.HoldPedStill(ped, true)

    local freeAnimDict <const> = GAME.RequestAnimDict(sit.dict)

    TaskPlayAnim(
        ped, sit.dict, sit.anim, SIT_BLEND, -SIT_BLEND, -1,
        rageE.AF.HOLD_LAST_FRAME, 1.0, false, false, false
    )

    freeAnimDict()

    local stopGizmo <const> = GAME.StartGizmo(ped, function(rt, fw, up, at)
        SetEntityMatrix(ped, fw.x, fw.y, fw.z, rt.x, rt.y, rt.z, up.x, up.y, up.z, at.x, at.y, at.z)
    end)

    local buttons <const> = rageMenu.InstructionalButton.New()

    buttons:Add(i18n('photomatons_copy_offset'), GIZMO_COPY_CONTROL)
    buttons:Add(i18n('layouts.words.finish'), LEAVE_CONTROL)
    buttons:Refresh()
    buttons:Visible(true)

    local editing = true

    while editing do
        buttons:Draw()

        if IsControlJustReleased(0, GIZMO_COPY_CONTROL) then
            local offset <const> = offsetToBooth(booth, GetEntityCoords(ped), GetEntityHeading(ped))
            local asConfig <const> = ('vec4(%.3f, %.3f, %.3f, %.3f)'):format(offset.x, offset.y, offset.z, offset.w)

            SEED.CopyToClipboard(asConfig)
            IO.Info(('[photomatons-gta5] CFG.SitOffset = %s'):format(asConfig))
            GAME.Notification(('~g~%s~s~ : %s'):format(i18n('layouts.words.copied'), asConfig))
        elseif IsControlJustReleased(0, LEAVE_CONTROL) then
            editing = false
        end

        Wait(0)
    end

    stopGizmo()
    buttons:Destroy()
    GAME.DeleteEntity(ped)

    isBusy = false
end

local function getUpdatedMessage(documents)
    if type(documents) ~= 'table' or #documents == 0 then
        return i18n('photomatons_no_documents_updated')
    end

    local documentsCfg <const> = GlobalCFG.Documents
    local labels <const> = {}

    for i = 1, #documents do
        for j = 1, #documentsCfg do
            if documentsCfg[j].name == documents[i] then
                labels[#labels + 1] = documentsCfg[j].label
                break
            end
        end
    end

    return i18n('photomatons_documents_updated', table.concat(labels, ', '))
end

function m.UsePhotomaton(photomaton)
    if isBusy or not CPlayer().OnFoot then
        return
    end

    isBusy = true

    local booth <const> = photomaton.coords
    local zone <const> = photomaton.zone

    zone:PauseHelp()

    if DEBUG_SEAT then
        editSeat(booth)
        zone:ResumeHelp()
        return
    end

    local entered <const> = promise.new()

    m:EmitServerCb('enterBooth', function(errorMessage)
        entered:resolve(errorMessage or false)
    end, photomaton.id)

    local enterError <const> = Citizen.Await(entered)

    if enterError then
        GAME.Notification(enterError)

        if photomaton.zone then
            photomaton.zone:ResumeHelp()
        end

        isBusy = false
        return
    end

    local standUp <const> = sitInBooth(booth)

    local boothCam <const> = createCam(booth)

    SetCamActive(boothCam, true)
    RenderScriptCams(true, false, 0, true, false)

    local isSeated, isShooting, isLeaving = false, false, false
    local wantsPhoto, wantsLeave = false, false

    local buttons <const> = rageMenu.InstructionalButton.New()

    buttons:Add(i18n('photomatons_take_photo'), TAKE_CONTROL)

    local expressionButton <const> = buttons:Add(getExpressionHint(), { mouse = 'wheel' })

    buttons:Add(i18n('photomatons_gaze'), { mouse = 'move' })
    buttons:Add(i18n('exit'), LEAVE_CONTROL)
    buttons:Refresh()
    buttons:Visible(true)

    gaze.x, gaze.y = 0.0, 0.0

    m:ThreadNow(function()
        local gazeRefreshAt = 0

        while isBusy do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            pauseMenu.CaptureMenuKeys()

            local ped <const> = CPlayer().Ped

            freezeFace(ped)

            if not isSeated then
                aimCam(boothCam, booth)
            end

            if isSeated and not isShooting then
                buttons:Draw()

                local step = 0

                for i = 1, #NEXT_EXPRESSION_CONTROLS do
                    if IsDisabledControlJustPressed(0, NEXT_EXPRESSION_CONTROLS[i]) then
                        step = 1
                    elseif IsDisabledControlJustPressed(0, PREV_EXPRESSION_CONTROLS[i]) then
                        step = -1
                    end
                end

                if step ~= 0 then
                    stepExpression(step)
                    buttons:SetButtonName(expressionButton, getExpressionHint())
                end

                readGaze()

                if IsDisabledControlJustReleased(0, TAKE_CONTROL) then
                    wantsPhoto = true
                elseif IsDisabledControlJustReleased(0, LEAVE_CONTROL) then
                    wantsLeave = true
                end
            end

            if isSeated and not isLeaving and GetGameTimer() >= gazeRefreshAt then
                gazeRefreshAt = GetGameTimer() + GAZE_REFRESH_MS
                lookAtGaze(ped, boothCam)
            end

            Wait(0)
        end
    end)

    Wait(SIT_BLEND_MS)

    isSeated = true

    local photoUrl = nil

    while not wantsLeave do
        if mustLeaveBooth() then
            break
        end

        if wantsPhoto then
            wantsPhoto, isShooting = false, true

            setUiVisible(false)
            Wait(HUD_HIDE_MS)

            photoUrl = shoot()
            setUiVisible(true)

            wantsLeave = true
        end

        Wait(0)
    end

    isLeaving = true

    RenderScriptCams(false, false, 0, true, false)
    GAME.DestroyCam(boothCam)

    buttons:Destroy()

    m:EmitServer('leaveBooth')
    standUp()

    if photomaton.zone then
        photomaton.zone:ResumeHelp()
    end

    isBusy = false

    if not isShooting then
        return
    end

    if not photoUrl then
        GAME.Notification(i18n('photomatons_photo_failed'))
        return
    end

    m:EmitServerCb('updatePhoto', function(errorMessage, documents)
        GAME.Notification(errorMessage or getUpdatedMessage(documents))
    end, photomaton.id, photoUrl)
end

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'PropModel', 'SpawnProps', 'InteractionOffset', 'InteractionDistance') then
        worldEditorMod.RebuildNodes('photomatons')
    end
end)
