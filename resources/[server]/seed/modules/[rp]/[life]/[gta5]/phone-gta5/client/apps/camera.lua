--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local ui <const> = Modules.Get('ui')
local player <const> = CPlayer()

local HUD_OWNER <const> = 'phone-camera'
local PHOTO_HUD_OWNER <const> = 'phone-camera-photo'

local FULLSCREEN_KEYS <const> = {
    'TakePhoto', 'FlipCamera', 'ToggleFlash', 'LeftMode', 'RightMode', 'RollLeft', 'RollRight', 'LevelCamera', 'FreezeCamera',
    'PreviousPose', 'NextPose', 'PreviousExpression', 'NextExpression', 'Focus', 'ExitFullscreen'
}

local FULLSCREEN_CONTROL <const> = 'phone_camera_fullscreen'

local LOOKS_KVP <const> = 'phone_cameraLooks'
local MAX_LOOKS <const> = 12

local TIPS_KVP <const> = 'phone_cameraTipsSeen'

local TYPE_METADATA <const> = { selfies = 'selfie', screenshots = 'screenshot', imports = 'import' }

local cameraOpen = false
local selfie = false
local videoToggled = false
local landscape = false
local fullscreen = false

local POSE_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.UPPERBODY
local POSE_BLEND <const> = 4.0

local POSE_MOVE_THRESHOLD <const> = 0.25
local POSE_MOVE_DELAY <const> = 150

local WALK_CONTROLS <const> = { rageE.Controls.INPUT_MOVE_LR, rageE.Controls.INPUT_MOVE_UD }
local DRIVE_CONTROLS <const> = {
    rageE.Controls.INPUT_VEH_MOVE_LR,
    rageE.Controls.INPUT_VEH_ACCELERATE,
    rageE.Controls.INPUT_VEH_BRAKE,
    rageE.Controls.INPUT_VEH_HANDBRAKE,
}

local SELFIE_KEYS <const> = { PreviousPose = true, NextPose = true, PreviousExpression = true, NextExpression = true }

local heldSelfieKeys = {}

local poseIndex = 0

local poseToken = 0

local poseClip = nil

local showCameraTips

local function emotes()
    return Modules.Get('emotes-gta5', true)
end

local function selfiePose()
    return poseIndex ~= 0 and emotes().GetSelfiePoses()[poseIndex] or nil
end

local function poseSeat()
    if player.IsEnteringVehicle or player.IsExitingVehicle then
        return nil
    end

    if not player.InVehicle then
        return 'foot'
    end

    return player.IsDriver and 'driver' or 'passenger'
end

local function isMovingOff(seat)
    local controls <const> = (seat == 'foot' and WALK_CONTROLS) or (seat == 'driver' and DRIVE_CONTROLS) or nil

    if not controls or next(heldSelfieKeys) then
        return false
    end

    for i = 1, #controls do
        if math.abs(GetDisabledControlNormal(0, controls[i])) > POSE_MOVE_THRESHOLD then
            return true
        end
    end

    return false
end

local function playPoseClip(ped, clip)
    TaskPlayAnim(ped, clip.dict, clip.anim, POSE_BLEND, -POSE_BLEND, -1, POSE_FLAGS, 0.0, false, false, false)
end

local playSelfiePose

local function watchSelfiePose(token, seat)
    m:Thread(function()
        local replayAt = GetGameTimer() + 500
        local movingSince = nil

        while token == poseToken and poseClip do
            local now <const> = GetGameTimer()

            movingSince = isMovingOff(seat) and (movingSince or now) or nil

            if not seat or poseSeat() ~= seat or (movingSince and now - movingSince >= POSE_MOVE_DELAY) then
                poseIndex = 0
                playSelfiePose()
                showCameraTips()
                return
            end

            local ped <const> = PlayerPedId()

            if now >= replayAt and not IsEntityPlayingAnim(ped, poseClip.dict, poseClip.anim, 3) then
                replayAt = now + 500
                playPoseClip(ped, poseClip)
            end

            Wait(0)
        end
    end)
end

playSelfiePose = function()
    poseToken = poseToken + 1

    local token <const> = poseToken
    local pose <const> = selfiePose()
    local seat <const> = poseSeat()
    local ped <const> = PlayerPedId()
    local previous <const> = poseClip

    if not pose then
        poseClip = nil

        if previous then
            StopAnimTask(ped, previous.dict, previous.anim, POSE_BLEND)
            previous.free()
        end

        return
    end

    local free <const> = SEED.RequestAnimDict(pose.dict)

    if token ~= poseToken then
        return free()
    end

    poseClip = { dict = pose.dict, anim = pose.anim, free = free }
    playPoseClip(ped, poseClip)

    if previous and previous.dict ~= pose.dict then
        previous.free()
    end

    watchSelfiePose(token, seat)
end

local function resetSelfiePose()
    if poseIndex ~= 0 then
        poseIndex = 0
        playSelfiePose()
    end
end

local expressionIndex = 0

local function selfieExpressionName()
    return expressionIndex ~= 0 and emotes().GetSortedExpressions()[expressionIndex] or nil
end

local function stepSelfieExpression(direction)
    local names <const> = emotes().GetSortedExpressions()

    expressionIndex = (expressionIndex + direction) % (#names + 1)

    if expressionIndex == 0 then
        emotes().RestoreExpression()
    else
        emotes().SetExpressionOnPed(PlayerPedId(), names[expressionIndex])
    end
end

local function resetSelfieExpression()
    if expressionIndex ~= 0 then
        expressionIndex = 0
        emotes().RestoreExpression()
    end
end

local function toServerFilter(filter)
    if filter.album == 'recents' then
        filter.album = nil
    elseif filter.album == 'favourites' then
        filter.album = nil
        filter.favourites = true
    end

    if filter.type == 'videos' then
        filter = { showPhotos = false, showVideos = true }
    end

    if filter.type then
        filter.album = nil

        if TYPE_METADATA[filter.type] then
            filter.type = TYPE_METADATA[filter.type]
        else
            filter.type = nil
            filter.duplicates = true
        end
    end

    if not filter.showPhotos and not filter.showVideos then
        filter.showPhotos = true
        filter.showVideos = true
    end

    return filter
end

local function getUploadApi(uploadType)
    local method, name = m.upload.Get(uploadType)

    if not method then
        IO.Warn(('phone: no upload method for %s (%s)'):format(tostring(uploadType), tostring(name)))
        return ("No upload method found for '%s' using '%s'."):format(tostring(uploadType), tostring(name))
    end

    if method.sendPlayer and not method.player then
        method.player = { identifier = m.impl.GetIdentifier(), name = GetPlayerName(PlayerId()) }
    end

    if method.url:find('PRESIGNED_URL', 1, true) then
        local presignedUrl = m.AwaitCallback('camera:getPresignedUrl', uploadType)

        if not presignedUrl then
            IO.Warn(('phone: no presigned url for %s'):format(tostring(uploadType)))
            return ("Failed to get presigned url for '%s'."):format(tostring(uploadType))
        end

        method.presignedUrl = presignedUrl
    end

    return method
end

local function addTip(tips, path, key, key2, ...)
    if type(key) == 'number' then
        tips[#tips + 1] = { label = i18n(path, ...), control = key }
        return
    end

    local id <const>, id2 <const> = m.GetKeyControlId(key), key2 and m.GetKeyControlId(key2)

    if not id or (key2 and not id2) then
        return
    end

    tips[#tips + 1] = { label = i18n(path, ...), control = id2 and { id, id2 } or id }
end

local function addShiftTip(tips, path, key, key2, ...)
    local id <const>, id2 <const> = m.GetKeyControlId(key), m.GetKeyControlId(key2)

    if id and id2 then
        tips[#tips + 1] = {
            label = i18n(path, ...),
            control = { keys = {
                { control = rageE.Controls.INPUT_SPRINT },
                id,
                { id = id2, sep = '/' }
            } }
        }
    end
end

local function getCameraTips()
    local tips = {}

    addTip(tips, 'phone_backend_camera_hint_take_photo', 'TakePhoto')
    addTip(tips, 'phone_backend_camera_hint_roll', 'RollLeft', 'RollRight')
    addTip(tips, 'phone_backend_camera_hint_level', 'LevelCamera')
    addTip(tips, 'phone_backend_camera_hint_change_mode', 'LeftMode', 'RightMode')
    addTip(tips, 'phone_backend_camera_hint_flip_camera', 'FlipCamera')
    addTip(tips, 'phone_backend_camera_hint_toggle_flash', 'ToggleFlash')

    if m:CFG().Camera.Freeze.Enabled then
        addTip(tips, 'phone_backend_camera_hint_freeze', 'FreezeCamera')
    end

    if selfie and poseSeat() then
        addTip(tips, 'phone_backend_camera_hint_pose', 'PreviousPose', 'NextPose',
            ('%s (%d/%d)'):format(selfiePose()?.name or i18n('phone_backend_camera_pose_normal'), poseIndex,
                #emotes().GetSelfiePoses()))
    end

    if selfie then
        addShiftTip(tips, 'phone_backend_camera_hint_expression', 'PreviousExpression', 'NextExpression',
            ('%s (%d/%d)'):format(selfieExpressionName() or i18n('phone_backend_camera_expression_usual'), expressionIndex,
                #emotes().GetSortedExpressions()))
    end

    addTip(tips, 'phone_backend_camera_hint_toggle_cursor', 'Focus')

    if fullscreen then
        local exitId <const> = m.GetKeyControlId('ExitFullscreen')

        tips[#tips + 1] = {
            label = i18n('phone_backend_camera_hint_exit_fullscreen'),
            control = exitId and { exitId, FULLSCREEN_CONTROL } or FULLSCREEN_CONTROL,
            onClick = function()
                m.UI.Send('camera:usedCommand', 'exitFullscreen')
            end
        }
    else
        tips[#tips + 1] = {
            label = i18n('fullscreen'),
            control = FULLSCREEN_CONTROL,
            onClick = function()
                m.UI.Send('camera:usedCommand', 'toggleFullscreen')
            end
        }
    end

    return tips
end

showCameraTips = function()
    if IsUsingKeyboard(0) then
        m.impl.DisplayCameraButtons(getCameraTips())
    else
        m.impl.StopDisplayingCameraButtons()
    end
end

local padWatch = 0

local function watchPad()
    padWatch = padWatch + 1
    local token <const> = padWatch

    m:Thread(function()
        local usingKeyboard = IsUsingKeyboard(0)
        local wasSeat = poseSeat()

        while cameraOpen and token == padWatch do
            local keyboard <const> = IsUsingKeyboard(0)
            local seat <const> = poseSeat()

            if not keyboard and m.phoneState.open and not IsNuiFocused() then
                m.UI.Focus(m:CFG().KeepInput)
            end

            if keyboard ~= usingKeyboard or seat ~= wasSeat then
                usingKeyboard, wasSeat = keyboard, seat
                showCameraTips()
            end

            Wait(250)
        end
    end)
end

m:On('keyPressed', function(key)
    if SELFIE_KEYS[key] then
        heldSelfieKeys[key] = true
    end

    if not (cameraOpen and selfie) then
        return
    end

    if key == 'PreviousExpression' or key == 'NextExpression' then
        stepSelfieExpression(key == 'PreviousExpression' and -1 or 1)
        showCameraTips()
    elseif (key == 'PreviousPose' or key == 'NextPose') and poseSeat() then
        poseIndex = (poseIndex + (key == 'PreviousPose' and -1 or 1)) % (#emotes().GetSelfiePoses() + 1)
        showCameraTips()
        m:ThreadNow(playSelfiePose)
    end
end)

m:On('keyReleased', function(key)
    heldSelfieKeys[key] = nil
end)

local FULLSCREEN_HUD_KEPT <const> = { [ui.HudComponent.HELP_CONTROLS] = true }

local function setFullscreen(enabled)
    if fullscreen == enabled then
        return
    end

    fullscreen = enabled
    ui.SetHudHiddenBy(HUD_OWNER, enabled, FULLSCREEN_HUD_KEPT)

    if enabled then
        ui.ChangeHudComponentVisibility(ui.HudComponent.HELP_CONTROLS, true)
        m.UI.Send('camera:showTips', GetResourceKvpInt(TIPS_KVP) == 0)

        m:Thread(function()
            while fullscreen do
                GAME.DisableAllAddonControlActions()

                for i = 1, #FULLSCREEN_KEYS do
                    local id <const> = m.GetKeyControlId(FULLSCREEN_KEYS[i])

                    if id then
                        GAME.EnableAddonControlAction(id)
                    end
                end

                GAME.EnableAddonControlAction(FULLSCREEN_CONTROL)

                Wait(0)
            end
        end)
    end

    if cameraOpen then
        showCameraTips()
    end
end

local function sanitizeLooks(looks)
    local clean <const> = {}

    if type(looks) ~= 'table' then
        return clean
    end

    for i = 1, math.min(#looks, MAX_LOOKS) do
        local look <const> = looks[i]

        if type(look) == 'table' and type(look.name) == 'string' and type(look.code) == 'string'
            and #look.code <= 32 and look.code:match('^[%w%-_]+$') then
            clean[#clean + 1] = { name = look.name:sub(1, 32), code = look.code }
        end
    end

    return clean
end

local function formatImages(images)
    local formatted = {}

    for i = 1, #(images or {}) do
        local image = images[i]

        formatted[i] = {
            id = image.id,
            src = image.link,
            isVideo = image.is_video,
            type = image.metadata,
            favourite = image.is_favourite,
            timestamp = image.timestamp,
            size = image.size or 0,
        }
    end

    return formatted
end

m.UI.On('Camera', function(data, cb)
    if not m.phoneState.number or type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'open' then
        cb('ok')
        local opening <const> = not cameraOpen
        cameraOpen = true
        showCameraTips()

        if IsUsingKeyboard(0) then
            m.UI.Unfocus()
        end

        if opening then
            watchPad()
        end

        m.impl.EnableWalkableCam()
    elseif action == 'canImport' then
        m.TriggerCallback('camera:canImport', cb)
    elseif action == 'saveToGallery' then
        m.TriggerCallback('camera:saveToGallery', cb, data.link, data.size, data.isVideo, data.type, data.shouldLog)
    elseif action == 'updateImage' then
        m.TriggerCallback('camera:updateImage', cb, data.id, data.src, data.size)
    elseif action == 'deleteFromGallery' then
        m.TriggerCallback('camera:deleteFromGallery', cb, type(data.ids) == 'table' and data.ids or { data.ids })
    elseif action == 'getLastImage' then
        m.TriggerCallback('camera:getLastImage', cb)
    elseif action == 'getImages' then
        local filter = toServerFilter(type(data.filter) == 'table' and data.filter or {})
        cb(formatImages(m.AwaitCallback('camera:getImages', filter, data.page or 0)))
    elseif action == 'getAlbums' then
        m.TriggerCallback('camera:getHomePageData', cb)
    elseif action == 'createAlbum' then
        m.TriggerCallback('camera:createAlbum', cb, data.title)
    elseif action == 'renameAlbum' then
        m.TriggerCallback('camera:renameAlbum', cb, data.id, data.title)
    elseif action == 'addToAlbum' then
        m.TriggerCallback('camera:addToAlbum', cb, data.album, data.ids)
    elseif action == 'removeFromAlbum' then
        m.TriggerCallback('camera:removeFromAlbum', cb, data.album, data.ids)
    elseif action == 'deleteAlbum' then
        m.TriggerCallback('camera:deleteAlbum', cb, data.id)
    elseif action == 'removeMemberFromAlbum' then
        m.TriggerCallback('camera:removeMemberFromAlbum', cb, data.number, data.album)
    elseif action == 'leaveSharedAlbum' then
        m.TriggerCallback('camera:leaveSharedAlbum', cb, data.id)
    elseif action == 'getAlbumMembers' then
        m.TriggerCallback('camera:getAlbumMembers', cb, data.id)
    elseif action == 'toggleFavourites' then
        m.TriggerCallback('camera:toggleFavourites', cb, data.favourite, data.ids)
    elseif action == 'toggleVideo' then
        if videoToggled == data.toggled then
            return cb('ok')
        end

        videoToggled = data.toggled
        cameraOpen = true
        cb('ok')
        m.UI.Send('camera:toggleMicrophone', m.bridge.IsTalking())

        m.impl.EnableWalkableCam(selfie)
    elseif action == 'getLooks' then
        local saved <const> = GetResourceKvpString(LOOKS_KVP)

        cb(sanitizeLooks(saved and json.decode(saved)))
    elseif action == 'saveLooks' then
        SetResourceKvp(LOOKS_KVP, json.encode(sanitizeLooks(data.looks)))
        cb('ok')
    elseif action == 'setAperture' then
        m.impl.SetCameraAperture(tonumber(data.aperture) or 8.0)
        cb('ok')
    elseif action == 'toggleFullscreen' then
        setFullscreen(data.toggled == true)
        cb('ok')
    elseif action == 'tipsSeen' then
        SetResourceKvpInt(TIPS_KVP, 1)
        cb('ok')
    elseif action == 'setFocusPoint' then
        m.impl.SetCameraFocusPoint(tonumber(data.x) or 0.5, tonumber(data.y) or 0.5)
        cb('ok')
    elseif action == 'releaseCursor' then
        m.UI.Unfocus()
        cb('ok')
    elseif action == 'toggleHud' then
        ui.SetHudHiddenBy(PHOTO_HUD_OWNER, not data.toggled)

        if not data.toggled then
            ui.CutMinimapFade()
        end

        if data.toggled and fullscreen then
            ui.SetHudHiddenBy(HUD_OWNER, true, FULLSCREEN_HUD_KEPT)
            ui.ChangeHudComponentVisibility(ui.HudComponent.HELP_CONTROLS, true)
        end

        Wait(100)
        cb(true)
    elseif action == 'getUploadApi' then
        cb(getUploadApi(data.uploadType) or false)
    elseif action == 'toggleLandscape' then
        landscape = data.toggled == true
        m.impl.SetCameraLandscape(landscape)
        cb('ok')
    elseif action == 'flipCamera' then
        local value = data.value == true

        if selfie == value then
            return cb('ok')
        end

        selfie = value

        if m.impl.IsWalkingCamEnabled() then
            m.impl.ToggleSelfieCam(selfie)
        end

        if not selfie then
            resetSelfiePose()
            resetSelfieExpression()
        end

        if cameraOpen then
            showCameraTips()
        end

        cb('ok')
    elseif action == 'setQuickZoom' then
        if m.impl.IsWalkingCamEnabled() then
            m.impl.SetCameraZoom(data.value)
        end

        cb(true)
    elseif action == 'setRecordingPeerId' or action == 'endedRecording' then
        cb('ok')
    elseif action == 'close' then
        cameraOpen = false
        videoToggled = false
        selfie = false
        resetSelfiePose()
        resetSelfieExpression()
        setFullscreen(false)
        m.impl.StopDisplayingCameraButtons()
        m.impl.DisableWalkableCam()

        if landscape then
            landscape = false
            m.impl.SetCameraLandscape(false)
        end

        cb('ok')
    end
end)

m.UI.On('isExternalImageAllowed', function(data, cb)
    cb(m.media.IsMediaLinkAllowed(type(data) == 'table' and data.url))
end)

function m.impl.IsCameraOpen()
    return cameraOpen
end

function m.impl.IsCameraFullscreen()
    return fullscreen
end

function m.impl.SaveToGallery(link)
    assert(type(link) == 'string', 'Expected string for link, got ' .. type(link))
    m.UI.Send('saveMedia', link)
end

m:OnNet('phone:photos:addMemberToAlbum', function(albumId, phoneNumber)
    m.UI.Send('photos:addMemberToAlbum', { albumId = albumId, phoneNumber = phoneNumber })
end)

m:OnNet('phone:photos:removeMemberFromAlbum', function(albumId, phoneNumber)
    m.UI.Send('photos:removeMemberFromAlbum', { albumId = albumId, phoneNumber = phoneNumber })
end)

m:OnNet('phone:photos:addSharedAlbum', function(album)
    m.UI.Send('photos:addSharedAlbum', album)
end)

m:OnNet('phone:photos:updateAlbum', function(album)
    m.UI.Send('photos:updateAlbum', album)
end)

GAME.RegisterControl(FULLSCREEN_CONTROL, i18n('fullscreen'), { 'MOUSE_BUTTON', 'MOUSE_RIGHT' }):on('pressed', function()
        if cameraOpen and not IsNuiFocused() then
            m.UI.Send('camera:usedCommand', 'toggleFullscreen')
        end
    end)
