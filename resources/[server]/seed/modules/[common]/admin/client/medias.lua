--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local audio = Modules.Get('audio')

local soundsPlaying = {}
local pendingVideo = nil
local videoDoneCallback = nil

local function openInputBox(min, max, placeholder, cb)
    local inputBox = SEED.Classes.InputBox(placeholder, {
        type = 'number',
        minCharacters = min,
        maxCharacters = max,
        placeholder = placeholder
    })

    inputBox:on('confirmed', function(result)
        inputBox:Close()

        if not result then
            cb(true, nil)
            return
        end

        cb(false, result)
    end)
end

function m.CreateMediaManagementMenu(parentMenu)
    if not m.adminMediaMenu then
        m.adminMediaMenu = SEED.Classes.xMenu('admin_media_management_menu', i18n("admin_play_media"), i18n("admin_play_media"))
    end

    parentMenu:AddButton(i18n("admin_play_video")):SetRightText("➤"):on('buttonPress', function()
        if not CPlayer.HasPermission('play_video') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenMediaMenu(m.MediaType.VIDEO, parentMenu)
    end):SetIcon('clapperboard')

    parentMenu:AddButton(i18n("admin_play_audio")):SetRightText("➤"):on('buttonPress', function()
        if not CPlayer.HasPermission('play_video') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenMediaMenu(m.MediaType.AUDIO, parentMenu)
    end):SetIcon('music')
end

function m.OpenMediaMenu(mediaType, parentMenu)
    local menu = m.adminMediaMenu
    menu:Reset()

    local mediaLink = nil

    local targetType = nil
    local targetInfos = nil

    local placementType = nil

    local mediaLinkInput = menu:AddInput(i18n("admin_media_link"), nil, i18n("admin_youtube_link")):SetIcon('link')
    mediaLinkInput:on('inputChange', function(value)
        if not Utils.IsValidYoutubeUrl(value) then
            GAME.Notification(i18n("admin_media_link_invalid"))
            mediaLinkInput:SetValue(mediaLink)
            return
        end

        mediaLink = value
    end)

    local targetTypeButton = menu:AddList(i18n("target"), { i18n("player"), i18n("zone"), i18n("everyone")}):SetIcon('crosshair')
    targetTypeButton:on('listChange', function(listIndex)
        targetType = listIndex

        if listIndex == m.TargetType.SERVER then
            targetInfos = -1
        else
            targetInfos = nil
        end
    end)

    targetTypeButton:on('buttonPress', function()
        if not targetType or targetType == m.TargetType.PLAYER then
            targetType = m.TargetType.PLAYER

            openInputBox(1, 5, i18n("player_id"), function(err, result)
                if err then
                    return
                end

                targetInfos = result
            end)
        elseif targetType == m.TargetType.ZONE then
            openInputBox(1, 4, i18n("area_radius"), function(err, result)
                if err then
                    return
                end

                targetInfos = result
            end)
        elseif targetType == m.TargetType.SERVER then
            targetInfos = -1
        end
    end)

    if mediaType == m.MediaType.VIDEO then
        local isFullScreenButton = menu:AddCheckbox(i18n("fullscreen"), false):SetIcon('maximize')
        isFullScreenButton:on('checkboxChange', function(checked)
            placementType = checked and 1 or 2
        end)
    end

    menu:SetActionButton({ label = i18n("validate") }):on('buttonPress', function()
        if not mediaLink or not targetInfos or not targetType then
            GAME.Notification(i18n("admin_fill_all_fields"))
            return
        end

        if not placementType and mediaType == m.MediaType.VIDEO then
            placementType = m.PlacementType.TOP_RIGHT
        end

        m:EmitServerCb('tryPlayMedia', function(errorCode)
            if errorCode then
                local err = m.Errors[errorCode]
                if err then
                    GAME.Notification(err)
                end

                return
            end

            menu:Show(false, true)
            GAME.Notification(i18n("admin_media_played"))
        end, mediaType, mediaLink, targetType, targetInfos, placementType)
    end)

    parentMenu:SwitchTo(menu)
end

function m.StartMedia(mediaType, mediaLink, placementType, onVideoDone, allowSkip, volume)
    if not mediaLink then
        IO.Error("Media link is missing")
        return
    end

    if mediaType == m.MediaType.VIDEO then
        if not m.videosFrame then
            pendingVideo = { mediaLink = mediaLink, placementType = placementType, onVideoDone = onVideoDone, allowSkip = allowSkip, volume = volume }
            return
        end

        videoDoneCallback = onVideoDone

        if not m.videosFrame.visible then
            m.videosFrame:Show()
            m.videosFrame:Top()
        end

        if allowSkip then
            m.videosFrame:Focus(true, false)
        end

        m.videosFrame:SendMessage({
            action = 'setVideo',
            videoLink = mediaLink,
            placementType = placementType,
            allowSkip = allowSkip == true,
            volume = volume or 1.0,
        })
    elseif mediaType == m.MediaType.AUDIO then
        local sound = audio.PlaySound(nil, mediaLink, E.SoundTypes.EFFECT, nil, { volume = 0.5 })
        soundsPlaying[sound.id] = sound

        sound:once('destroyed', function()
            soundsPlaying[sound.id] = nil
        end)
    end
end

function m.PlayVideo(mediaLink, placementType, onVideoDone, allowSkip, volume)
    m.StartMedia(m.MediaType.VIDEO, mediaLink, placementType, onVideoDone, allowSkip, volume)
end

function m.StopMedia(mediaType)
    if mediaType == m.MediaType.VIDEO then
        m.videosFrame:SendMessage({ action = 'stopVideo' })
    elseif mediaType == m.MediaType.AUDIO then
        for _, sound in pairs(soundsPlaying) do
            sound:Destroy()
        end

        table.wipe(soundsPlaying)
    end
end

m:OnNet('playMedia', function(mediaType, link, placementType)
    m.StartMedia(mediaType, link, placementType)
end)

m:OnNet('stopMedia', function(mediaType)
    m.StopMedia(mediaType)
end)

SEED.On('nui:ready', function()
    local videosFrame = SEED.AddFrame('admin-videos-frame', ('%s/videos-ui/index.html'):format(m:GetCfxNuiPath()), false)

    videosFrame:on('message', function(data, cb)
        if data.action == 'videoDone' then
            videosFrame:Hide()
            videosFrame:Unfocus()

            local onVideoDone = videoDoneCallback
            videoDoneCallback = nil
            if onVideoDone then
                onVideoDone(data.forceClosed == true)
            end
        end

        cb({})
    end)

    m.videosFrame = videosFrame

    if pendingVideo then
        local video = pendingVideo
        pendingVideo = nil
        m.StartMedia(m.MediaType.VIDEO, video.mediaLink, video.placementType, video.onVideoDone, video.allowSkip, video.volume)
    end
end)
