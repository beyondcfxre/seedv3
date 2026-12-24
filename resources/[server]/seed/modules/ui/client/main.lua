--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ui')

m.frame = nil

m.frameCurrentPage = nil
m.pendingMessages = {}
m.ready = false

local padFeedRun = 0

local function sameValues(a, b)
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end

    return true
end

local function feedPad(run)
    local first = true
    local onPad, buttons, axes, triggers

    while padFeedRun == run do
        local nowOnPad, nowButtons, nowAxes, nowTriggers = GTA5.ReadPadForUi()

        if first or nowOnPad ~= onPad or nowButtons ~= buttons or not sameValues(nowAxes, axes) or not sameValues(nowTriggers, triggers) then
            onPad, buttons, axes, triggers = nowOnPad, nowButtons, nowAxes, nowTriggers
            m.vueUi:SendMessage({ action = 'pad_gameState', first = first, onPad = onPad, buttons = buttons, axes = axes, triggers = triggers })
            first = false
        end

        Wait(0)
    end
end

local function loadVueFrame()
    local vueFrame = SEED.AddFrame("vue-ui", ("%s/vue-ui/dist/index.html"):format(m:GetCfxNuiPath()), true)
    m.vueUi = vueFrame

    vueFrame:on('message', function(data, cb)
        if data.action == 'pad_feed' then
            padFeedRun = padFeedRun + 1

            if data.on and IS_GTA5 then
                local run = padFeedRun

                CreateThread(function()
                    feedPad(run)
                end)
            end

            cb({})
        elseif data.action == 'rotatePreviewCam' then
            GAME.RotateEntityCameraBy(tonumber(data.delta) or 0.0)
            cb({})
        elseif data.action == 'pitchPreviewCam' then
            GAME.PitchEntityCameraBy(tonumber(data.delta) or 0.0)
            cb({})
        elseif data.action == 'zoomPreviewCam' then
            GAME.ZoomEntityCameraBy(tonumber(data.steps) or 0)
            cb({})
        elseif data.action == 'gizmo_getScaleWarningSeen' then
            cb({ seen = GetResourceKvpInt('seed_gizmo_scale_collision_warned') == 1 })
        elseif data.action == 'gizmo_markScaleWarningSeen' then
            SetResourceKvpInt('seed_gizmo_scale_collision_warned', 1)
            cb({ ok = true })
        end
    end)
end

local gameViewCaptureEnabled = true

SEED.AddCommand('gameviewcapture', function(_, args)
    if not m.vueUi then
        GAME.Notification(i18n("ui_gameviewcapture_not_ready"))
        return
    end

    local requestedState = args[1]
    if requestedState == 'on' then
        gameViewCaptureEnabled = true
    elseif requestedState == 'off' then
        gameViewCaptureEnabled = false
    else
        gameViewCaptureEnabled = not gameViewCaptureEnabled
    end

    m.vueUi:SendMessage({
        action = 'gameView_setCaptureEnabled',
        enabled = gameViewCaptureEnabled
    })
end, {
    help = i18n('ui_gameviewcapture_help'),
    params = {
        { name = i18n('ui_gameviewcapture_param_state'), help = i18n('ui_gameviewcapture_param_state_help'), optional = true }
    }
}, { permission = 'dev' })

if DEV then
    local brightnessPanelShown = false
    local brightnessPanelRun = 0

    local function sendGameFrames(run)
        local frames, worst, startedAt = 0, 0.0, GetGameTimer()

        while run == brightnessPanelRun do
            Wait(0)
            frames = frames + 1
            worst = math.max(worst, GetFrameTime())

            local now = GetGameTimer()
            if now - startedAt >= 1000 then
                m.vueUi:SendMessage({
                    action = 'ui_brightnessPanelGameFrames',
                    frames = frames,
                    ms = now - startedAt,
                    worstMs = worst * 1000
                })
                frames, worst, startedAt = 0, 0.0, now
            end
        end
    end

    SEED.AddCommand('brightness', function(_, args)
        if not m.vueUi then
            GAME.Notification("~r~L'interface n'est pas encore prête.")
            return
        end

        local requestedState = args[1]
        if requestedState == 'on' or requestedState == 'off' then
            local enabled = requestedState == 'on'
            m.vueUi:SendMessage({ action = 'ui_setGameViewBrightnessEnabled', enabled = enabled })
            GAME.Notification(('Mesure de la luminosité %s~s~.'):format(enabled and '~g~activée' or '~r~coupée'))
            return
        end

        brightnessPanelShown = not brightnessPanelShown
        brightnessPanelRun = brightnessPanelRun + 1
        m.vueUi:SendMessage({ action = 'ui_setBrightnessPanelShown', shown = brightnessPanelShown })

        if brightnessPanelShown then
            local run = brightnessPanelRun
            CreateThread(function()
                sendGameFrames(run)
            end)
        end
    end, {
        help = 'Affiche ou masque la luminosité de la vue de jeu',
        params = {
            { name = 'état', help = 'on / off : active ou coupe la mesure, pour comparer les fps (absent : le panneau)', optional = true }
        }
    }, { everyone = true })

    SEED.AddCommand('glassgate', function(_, args)
        if not m.vueUi then
            GAME.Notification("~r~L'interface n'est pas encore prête.")
            return
        end

        local enabled = args[1] ~= 'off'
        m.vueUi:SendMessage({ action = 'ui_setGlassGate', enabled = enabled })
        GAME.Notification(('Verre : ne dessine que si la vue de jeu bouge %s~s~.'):format(enabled and '~g~activé' or '~r~coupé'))
    end, {
        help = 'Active ou coupe le saut des images identiques du verre, pour comparer les fps',
        params = {
            { name = 'état', help = 'on / off (défaut : on)', optional = true }
        }
    }, { everyone = true })

    SEED.AddCommand('glassstride', function(_, args)
        if not m.vueUi then
            GAME.Notification("~r~L'interface n'est pas encore prête.")
            return
        end

        local stride = math.max(1, math.floor(tonumber(args[1]) or 2))
        m.vueUi:SendMessage({ action = 'ui_setGlassStride', stride = stride })
        GAME.Notification(('Verre : une image sur %d sous ~108 fps.'):format(stride))
    end, {
        help = 'Fixe combien de ticks changés le verre saute sous ~108 fps (1 = aucun saut)',
        params = {
            { name = 'n', help = '1, 2, 3… (défaut : 2)', optional = true }
        }
    }, { everyone = true })
end

m:OnStart(function()
    while not SEED.Frames.Ready do
        Wait(0)
    end

    if m.requireMinimapScaleform then
        while not m.minimapScaleform do
            Wait(0)
        end
    end

    local frame = SEED.AddFrame("main", ("%s/ui/dist/index.html"):format(m:GetCfxNuiPath()), true)

    m.frame = frame

    frame:on('load', function()
        Wait(1000)

        m:EmitSync('loading')
        m.SendMessage('setInfos', { infos = {
            workingFivem = true,
            serverId = SERVER_ID
        } })

        m.ready = true
        loadVueFrame()
        m:Emit('ready')

        for i = 1, #m.pendingMessages do
            frame:SendMessage(m.pendingMessages[i])
        end

        table.wipe(m.pendingMessages)
    end)

    frame:on('message', function(data, cb)
        if data.action == 'setCurrentPage' then
            m.SetCurrentPage(data.page, true)
            cb({})
        end
    end)
end)

m:On('ready', function()
    m.vueUi:on('message', function(data, cb)
        if data.action ~= 'gameView_captureState' then
            return
        end

        gameViewCaptureEnabled = data.ok and data.enabled or false
        if data.ok then
            GAME.Notification(i18n(gameViewCaptureEnabled and 'ui_gameviewcapture_enabled' or 'ui_gameviewcapture_disabled'))
        else
            GAME.Notification(i18n('ui_gameviewcapture_failed', data.error or i18n('unknown_error')))
        end

        cb({})
    end)
end)
