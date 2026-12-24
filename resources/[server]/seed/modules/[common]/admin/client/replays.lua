--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local ui = Modules.Get('ui')

local REASON_LABELS <const> = {
    death = i18n("death"),
    report = i18n("report")
}

local function waitForVueUi()
    while not ui.IsReady() or not ui.vueUi do
        Wait(0)
    end
end

m:OnNet('storeReplay', function(key)
    waitForVueUi()
    ui.vueUi:SendMessage({ action = 'gameView_storeReplay', key = key })
end)

m:OnNet('uploadReplay', function(key, url)
    waitForVueUi()
    ui.vueUi:SendMessage({ action = 'gameView_uploadReplay', key = key, url = url })
end)

CreateThread(function()
    waitForVueUi()

    ui.vueUi:on('message', function(data, cb)
        local action = data?.action

        if action == 'gameView_replayStored' then
            if not data.ok then
                m:EmitServer('replayStoreFailed', data.key)
            end
        elseif action == 'gameView_replayUploaded' then
            m:EmitServer('replayUploaded', data.key, data.ok == true, data.url, data.missing == true)
        else
            return
        end

        cb({})
    end)
end)

local replaysMenu = nil
local menuTargetServerId = nil

local uploadedReplays = {}

local function refreshReplaysMenu()
    local menu = replaysMenu
    local targetServerId = menuTargetServerId
    if not menu or not targetServerId then
        return
    end

    m:EmitServerCb('getPlayerReplays', function(err, playerReplays)
        if err then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if menuTargetServerId ~= targetServerId then
            return
        end

        menu:Reset(true)

        local uploaded = uploadedReplays[targetServerId] or {}
        for i = #uploaded, 1, -1 do
            local replay = uploaded[i]
            menu:AddButton(replay.label, i18n("admin_replay_sent_copy"))
                :SetIcon('link')
                :SetRightText(i18n("admin_copy_url"))
                :on('buttonPress', function()
                    SEED.CopyToClipboard(replay.url)
                    GAME.Notification(i18n("admin_replay_url_copied"))
                end)
        end

        for i = 1, #playerReplays do
            local replay = playerReplays[i]
            local description = i18n("admin_replay_upload_desc", REASON_LABELS[replay.reason] or replay.reason)
            local button = menu:AddButton(replay.label, description)
                :SetIcon(replay.reason == 'death' and 'skull' or 'mail')
                :SetRightText(replay.uploading and i18n("uploading") or '➤')

            button:on('buttonPress', function()
                if replay.uploading then
                    GAME.Notification(i18n("admin_replay_already_uploading"))
                    return
                end

                m:EmitServerCb('uploadPlayerReplay', function(uploadErr)
                    if uploadErr == 'uploading' then
                        GAME.Notification(i18n("admin_replay_already_uploading"))
                    elseif uploadErr == 'not_found' then
                        GAME.Notification(i18n("admin_replay_gone"))
                    elseif uploadErr then
                        GAME.Notification(i18n("admin_replay_upload_failed"))
                    else
                        GAME.Notification(i18n("admin_replay_uploading"))
                    end

                    refreshReplaysMenu()
                end, targetServerId, replay.key)
            end)
        end

        if #playerReplays == 0 and #uploaded == 0 then
            menu:AddButton(i18n("admin_no_replay"), i18n("admin_no_replay_desc")):SetIcon('video-off')
        end

        menu:Refresh()
    end, targetServerId)
end

function m.OpenPlayerReplaysMenu(parentMenu, targetServerId)
    if not CPlayer.HasPermission('view_player_replays') then
        GAME.Notification(i18nU('no_access_functionality'))
        return
    end

    if not replaysMenu then
        replaysMenu = SEED.Classes.xMenu('admin_player_replays_menu', i18n("replays"), i18n("admin_replays_desc"))
    end

    menuTargetServerId = targetServerId
    replaysMenu:Reset()
    parentMenu:SwitchTo(replaysMenu)
    refreshReplaysMenu()
end

local function refreshIfShown(targetServerId)
    if replaysMenu and menuTargetServerId == targetServerId and replaysMenu:IsVisible() then
        refreshReplaysMenu()
    end
end

m:OnNet('playerReplayUploaded', function(targetServerId, key, label, url)
    local uploaded = uploadedReplays[targetServerId]
    if not uploaded then
        uploaded = {}
        uploadedReplays[targetServerId] = uploaded
    end

    uploaded[#uploaded + 1] = { key = key, label = label, url = url }

    GAME.Notification(i18n("admin_replay_sent", targetServerId))
    refreshIfShown(targetServerId)
end)

m:OnNet('playerReplayUploadFailed', function(targetServerId, key, missing)
    if missing then
        GAME.Notification(i18n("admin_replay_unavailable", targetServerId))
    else
        GAME.Notification(i18n("admin_replay_send_failed", targetServerId))
    end

    refreshIfShown(targetServerId)
end)
