--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    function SEED.Notification(msg, flash, saveToBrief, hudColorIndex)
        if saveToBrief == nil then
            saveToBrief = true
        end

        if flash == nil then
            flash = false
        end

        msg = SEED.TryTranslateFromServer(msg)

        AddTextEntry("GAME:Notification", msg)
        BeginTextCommandThefeedPost("GAME:Notification")

        if hudColorIndex then
            ThefeedNextPostBackgroundColor(hudColorIndex)
        end

        EndTextCommandThefeedPostTicker(flash, saveToBrief)
    end

    function SEED.GetVehicleModelBrandTextureDict(vehicleModel)
        local makeTxt = SEED.GetMakeNameFromVehicleModel(vehicleModel, false, false)

        if makeTxt == "LCC" or makeTxt == "Grotti_2" or makeTxt == "PROGEN" or makeTxt == "RUNE" then
            return "MPCarHud2"
        end

        if makeTxt == "VYSSER" then
            return "MPCarHUD3"
        end

        if makeTxt == "MAXWELL" then
            return "MPCarHUD4"
        end

        return "MPCarHUD"
    end

    function SEED.GetVehicleModelBrandTextureName(vehicleModel)
        return SEED.GetMakeNameFromVehicleModel(vehicleModel, false, false) or ""
    end
elseif IS_RDR3 then
    function SEED.Notification(msg)
        local optionsView = DataView.ArrayBuffer(56)
            :SetInt32(0, -2)
            :SetInt64(8, 0)
            :SetInt64(16, 0)
            :SetInt32(24, 0)

        msg = SEED.TryTranslateFromServer(msg)

        local msgVarString = VarString(10, "LITERAL_STRING", msg)

        local msgView = DataView.ArrayBuffer(8 * 2)
            :SetInt64(8, msgVarString)

        UiFeedPostFeedTicker(optionsView:Buffer(), msgView:Buffer(), true)
    end
end

function SEED.AdvancedNotification(sender, subject, msg, textureDict, iconType, flash, saveToBrief, hudColorIndex)
    if saveToBrief == nil then
        saveToBrief = true
    end

    if flash == nil then
        flash = false
    end

    AddTextEntry("GAME:AdvancedNotification", SEED.TryTranslateFromServer(msg))
    BeginTextCommandThefeedPost("GAME:AdvancedNotification")

    if hudColorIndex then
        ThefeedNextPostBackgroundColor(hudColorIndex)
    end

    local notificationId = EndTextCommandThefeedPostMessagetext(textureDict, textureDict, false, iconType, SEED.TryTranslateFromServer(sender), SEED.TryTranslateFromServer(subject))
    EndTextCommandThefeedPostTicker(flash, saveToBrief)
    return notificationId
end

if IS_GTA5 then
    local NOTIFICATION_TTL <const> = 10 * 1000

    local PAD_HOLD_MS <const> = 500
    local ACCEPT_PAD_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_RIGHT
    local DECLINE_PAD_CONTROL <const> = rageE.Controls.INPUT_FRONTEND_LEFT

    local function requestLinks(acceptLabel)
        return {
            { id = "accept", key = "O", pad = SEED.GetControlPadButton(ACCEPT_PAD_CONTROL), label = acceptLabel or i18n("accept"), variant = "accept" },
            { id = "decline", key = "P", pad = SEED.GetControlPadButton(DECLINE_PAD_CONTROL), label = i18n("decline"), variant = "ignore" }
        }
    end

    local pendingChoices <const> = {}

    local padHold = nil
    local padHoldSpent = false
    local schemeKeyboard = nil

    local threadActive = false

    local function isNotificationDuplicated(title, subject, msg)
        local matchesCount = 0

        for i = 1, #pendingChoices do
            local choice <const> = pendingChoices[i]
            if choice.title == title and choice.subject == subject and choice.msg == msg then
                matchesCount = matchesCount + 1
            end
        end

        return matchesCount
    end

    local function removeNotification(choiceIndex, accepted)
        local choice <const> = pendingChoices[choiceIndex]
        if not choice then
            return
        end

        local ui <const> = accepted ~= nil and Modules.Get("ui")

        if ui then
            ui.SendHud({ action = "hud_notificationResolve", id = choice.notificationId, accepted = accepted })
        else
            SEED.RemoveNotification(choice.notificationId)
        end

        table.remove(pendingChoices, choiceIndex)
    end

    local function capturePause()
        DisableControlAction(2, 199, true)

        local pauseMenu = Modules.Get('pausemenu')
        if pauseMenu then
            pauseMenu.CaptureMenuKeys()
        end
    end

    local function acceptNewest()
        local choiceIdx <const> = #pendingChoices
        if choiceIdx == 0 then
            return
        end

        local choice <const> = pendingChoices[choiceIdx]
        PlaySoundFrontend(-1, "Click", "DLC_HEIST_HACKING_SNAKE_SOUNDS", false)
        removeNotification(choiceIdx, true)
        choice.onAccept()
    end

    local function declineNewest()
        local choiceIdx <const> = #pendingChoices
        if choiceIdx == 0 then
            return
        end

        local choice <const> = pendingChoices[choiceIdx]
        PlaySoundFrontend(-1, "Click_Fail", "WEB_NAVIGATION_SOUNDS_PHONE", false)
        removeNotification(choiceIdx, false)

        if choice.onDecline then
            choice.onDecline(false)
        end
    end

    local function sendHud(message)
        local ui <const> = Modules.Get("ui")

        if ui then
            ui.SendHud(message)
        end
    end

    local function syncInputScheme()
        local keyboard <const> = IsUsingKeyboard(0)

        if keyboard ~= schemeKeyboard then
            schemeKeyboard = keyboard
            sendHud({ action = "hud_setInputScheme", gamepad = not keyboard })
        end
    end

    local function isPadHolding(control)
        return not IsUsingKeyboard(0) and not IsPauseMenuActive() and not SEED.IsAnyFrameFocused() and
            (IsControlPressed(2, control) or IsDisabledControlPressed(2, control))
    end

    local function sendPadHold(notificationId, accept)
        sendHud({ action = "hud_notificationHold", id = notificationId, accepted = accept, duration = PAD_HOLD_MS })
    end

    local function stopPadHold()
        if padHold then
            sendPadHold(padHold.notificationId, nil)
            padHold = nil
        end
    end

    local function updatePadHold()
        local accept = nil

        if isPadHolding(ACCEPT_PAD_CONTROL) then
            accept = true
        elseif isPadHolding(DECLINE_PAD_CONTROL) then
            accept = false
        end

        if accept == nil then
            stopPadHold()
            padHoldSpent = false
            return
        end

        if padHoldSpent then
            return
        end

        local newest <const> = pendingChoices[#pendingChoices]

        if padHold and padHold.notificationId ~= newest.notificationId then
            stopPadHold()
            padHoldSpent = true
            return
        end

        if not padHold or padHold.accept ~= accept then
            padHold = { accept = accept, notificationId = newest.notificationId, since = GetGameTimer() }
            sendPadHold(newest.notificationId, accept)
            return
        end

        if GetGameTimer() - padHold.since >= PAD_HOLD_MS then
            padHold = nil
            padHoldSpent = true

            if accept then
                acceptNewest()
            else
                declineNewest()
            end
        end
    end

    local function ensureThread()
        if threadActive then
            return
        end

        threadActive = true

        SEED.ThreadNow(function()
            local pausePressed = 0
            local checkPauseNextFrame = false

            while threadActive do
                local pendingChoicesLen <const> = #pendingChoices

                if pendingChoicesLen ~= 0 then
                    checkPauseNextFrame = true

                    local declineControlHash = GTA5.GetControlHashBinding('decline_notif')
                    if GetControlInstructionalButton(2, declineControlHash, true) == 't_P' then
                        if IsControlPressed(2, 199) or IsDisabledControlPressed(2, 199) then
                            pausePressed = 1
                        end
                    end

                    local gameTimer <const> = GetGameTimer()

                    for i = #pendingChoices, 1, -1 do
                        local choice <const> = pendingChoices[i]
                        if gameTimer > (choice.createdAt + choice.ttl) then
                            removeNotification(i)

                            if choice.onDecline then
                                choice.onDecline(true)
                            end
                        end
                    end

                    syncInputScheme()

                    if #pendingChoices ~= 0 then
                        updatePadHold()
                    else
                        stopPadHold()
                    end
                else
                    padHold = nil
                    schemeKeyboard = nil

                    if checkPauseNextFrame then
                        checkPauseNextFrame = false

                        local declineControlHash = GTA5.GetControlHashBinding('decline_notif')
                        if GetControlInstructionalButton(2, declineControlHash, true) == 't_P' then
                            if IsControlPressed(2, 199) or IsDisabledControlPressed(2, 199) then
                                pausePressed = 1
                            end
                        end
                    end
                end

                if pausePressed ~= 0 then
                    capturePause()

                    if pausePressed == 1 and IsDisabledControlReleased(2, 199) then
                        pausePressed = 2
                    elseif pausePressed == 2 then
                        pausePressed = 0
                    end
                end

                if pendingChoicesLen == 0 and pausePressed == 0 then
                    threadActive = false
                    break
                end

                Wait(0)
            end
        end)
    end

    function SEED.ChoiceNotification(title, subject, msg, icon, hudColorIndex, onAccept, onDecline, acceptLabel, whileDead, ttl)
        if not onAccept then
            IO.Error("onAccept undefined")
            return
        end

        local displayedTitle = title or i18n("request")
        local duplicationCount <const> = isNotificationDuplicated(title, subject, msg)
        if duplicationCount > 0 then
            displayedTitle = displayedTitle .. (" (#%i)"):format(duplicationCount + 1)
        end

        ttl = ttl or NOTIFICATION_TTL

        local notificationId <const> = SEED.AdvancedNotification(displayedTitle, subject, msg, icon, nil, nil, nil, hudColorIndex, true, ttl, requestLinks(acceptLabel))

        pendingChoices[#pendingChoices + 1] = {
            notificationId = notificationId,
            createdAt = GetGameTimer(),
            ttl = ttl,
            onAccept = onAccept,
            onDecline = onDecline,
            whileDead = whileDead,
            title = title,
            subject = subject,
            msg = msg
        }

        ensureThread()
    end

    SEED.Thread(function()
        SEED.RegisterControl("accept_notif", i18n("notif_choice_accept_control"), "o", { group = E.AddonControlGroups.HUD }):on('pressed', function()
            local newest <const> = pendingChoices[#pendingChoices]

            if newest and CPlayer().Dead and not newest.whileDead then
                return
            end

            acceptNewest()
        end, { dead = true })

        SEED.RegisterControl("decline_notif", i18n("notif_choice_decline_control"), "p", { group = E.AddonControlGroups.HUD }):on('pressed', function()
            local newest <const> = pendingChoices[#pendingChoices]

            if not newest or CPlayer().Dead and not newest.whileDead then
                return
            end

            local declineControlHash = GTA5.GetControlHashBinding('decline_notif')
            if GetControlInstructionalButton(2, declineControlHash, true) == 't_P' then
                capturePause()
            end

            declineNewest()
        end, { dead = true })
    end)
end

function SEED.RemoveNotification(id)
    ThefeedRemoveItem(id)
end

function SEED.PlayUiSound(sound)
    local ui <const> = Modules.Get("ui")

    if ui then
        ui.SendHud({ action = "playUiSound", sound = sound })
    end
end

if IS_GTA5 then
    local HELP_TEXT_GONE_MS <const> = 250
    local lastHelpText, lastHelpTextAt = nil, 0

    local function playHelpTextSound(msg)
        local now <const> = GetGameTimer()
        local isNew <const> = msg ~= lastHelpText or now - lastHelpTextAt > HELP_TEXT_GONE_MS
        lastHelpText, lastHelpTextAt = msg, now

        if isNew then
            SEED.PlayUiSound("notify")
        end
    end

    function SEED.HelpText(msg, duration, beep)
        AddTextEntry("GAME:HelpText", msg)

        if duration == nil then
            playHelpTextSound(msg)
            BeginTextCommandDisplayHelp("GAME:HelpText")
            EndTextCommandDisplayHelp(0, false, false, -1)
        else
            if beep == nil or beep then
                playHelpTextSound(msg)
            end
            BeginTextCommandDisplayHelp("GAME:HelpText")
            EndTextCommandDisplayHelp(0, false, false, duration)
        end
    end
elseif IS_RDR3 then
    function SEED.HelpText(msg, duration)
        local optionsView = DataView.ArrayBuffer(56)
            :SetInt32(0, duration or -1)
            :SetInt64(8, 0)
            :SetInt64(16, 0)
            :SetInt32(24, 0)

        local msgVarString = VarString(10, "LITERAL_STRING", msg)

        local msgView = DataView.ArrayBuffer(8 * 2)
            :SetInt64(8, msgVarString)

        return UiFeedPostHelpText(optionsView:Buffer(), msgView:Buffer(), true)
    end
end

if IS_RDR3 then

    function SEED.LocationNotification(location, msg, duration)
        local optionsView = DataView.ArrayBuffer(56)
            :SetInt32(0, duration or -2)
            :SetInt64(8, 0)
            :SetInt64(16, 0)
            :SetInt32(24, 0)

        local locationVarString = VarString(10, "LITERAL_STRING", location)
        local msgVarString = VarString(10, "LITERAL_STRING", msg)

        local msgView = DataView.ArrayBuffer(8 * 3)
            :SetInt64(8, locationVarString)
            :SetInt64(16, msgVarString)

        UiFeedPostLocationShard(optionsView:Buffer(), msgView:Buffer(), true, true)
    end

    function SEED.MissionName(msg, duration)
        local optionsView = DataView.ArrayBuffer(56)
            :SetInt32(0, duration or -2)
            :SetInt64(8, 0)
            :SetInt64(16, 0)
            :SetInt32(24, 0)

        local msgVarString = VarString(10, "LITERAL_STRING", msg)

        local msgView = DataView.ArrayBuffer(8 * 2)
            :SetInt64(8, msgVarString)

        UiFeedPostMissionName(optionsView:Buffer(), msgView:Buffer(), false)
    end
end

function SEED.FloatingHelpText(msg, coords)
    AddTextEntry("GAME:FloatingHelpText", msg)
    SetFloatingHelpTextWorldPosition(1, coords.x, coords.y, coords.z)
    SetFloatingHelpTextStyle(1, 1, 2, -1, 3, 0)
    BeginTextCommandDisplayHelp("GAME:FloatingHelpText")
    EndTextCommandDisplayHelp(2, false, false, -1)
end

if IS_GTA5 then
    function SEED.MissionText(msg, duration)
        SEED.ClearMissionText()

        AddTextEntry("GAME:MissionText", msg)
        BeginTextCommandPrint("GAME:MissionText")
        EndTextCommandPrint(duration or 0, true)
    end

    function SEED.ClearMissionText()
        ClearPrints()
    end
elseif IS_RDR3 then
    function SEED.MissionText(msg, duration)
        SEED.ClearMissionText()

        local optionsView = DataView.ArrayBuffer(56)
            :SetInt32(0, duration or -1)
            :SetInt64(8, 0)
            :SetInt64(16, 0)
            :SetInt32(24, 0)

        local msgVarString = VarString(10, "LITERAL_STRING", msg)

        local msgView = DataView.ArrayBuffer(8 * 2)
            :SetInt64(8, msgVarString)

        UiFeedPostObjective(optionsView:Buffer(), msgView:Buffer(), true)
    end

    function SEED.ClearMissionText()
        UiFeedClearChannel(3, true, true)
    end
end

if IS_GTA5 then
    function SEED.LoadingPrompt(loadingText, spinnerType)
        if BusyspinnerIsOn() then
            BusyspinnerOff()
        end

        local spinnerText = ""

        if loadingText then
            AddTextEntry("GAME:LoadingPrompt", loadingText)
            spinnerText = "GAME:LoadingPrompt"
        end

        BeginTextCommandBusyspinnerOn(spinnerText)
        EndTextCommandBusyspinnerOn(spinnerType)
    end
elseif IS_RDR3 then
    function SEED.LoadingPrompt(loadingText)
        if BusyspinnerIsOn() then
            BusyspinnerOff()
        end

        local spinnerVarString = ""

        if loadingText then
            spinnerVarString = VarString(10, "LITERAL_STRING", loadingText)
        end

        BusyspinnerSetText(spinnerVarString)
    end
end

function SEED.LoadingPromptHide()
    if BusyspinnerIsOn() then
        BusyspinnerOff()
    end
end

function SEED.GetScreenResolution()
    if IS_RDR3 then
        return vec2(1920, 1080)
    end

    return vec2(GetActiveScreenResolution())
end

function SEED.PxToVp(coords)
    return coords / SEED.GetScreenResolution()
end

function SEED.PxToVpX(x)
    return x / SEED.GetScreenResolution().x
end

function SEED.PxToVpY(y)
    return y / SEED.GetScreenResolution().y
end

function SEED.VpToPx(coords)
    return coords * SEED.GetScreenResolution()
end

function SEED.VpToPxX(x)
    return x * SEED.GetScreenResolution().x
end

function SEED.VpToPxY(y)
    return y * SEED.GetScreenResolution().y
end

function SEED.GetMinimapCoordsAndSize()
    local aspectRatio = GetAspectRatio(false)
    local resolution = SEED.GetScreenResolution()

    local scaleX = 1 / resolution.x
    local scaleY = 1 / resolution.y

    local minimapX, minimapY, minimapWidth, minimapHeight = nil, nil, nil, nil

    SetScriptGfxAlign(string.byte('L'), string.byte('B'))

    if IsBigmapActive() then
        minimapX, minimapY = GetScriptGfxPosition(0.0, 0.0)
        minimapWidth = scaleX * (resolution.x / (2.52 * aspectRatio))
        minimapHeight = scaleY * (resolution.y / (2.3374))
    else
        minimapX, minimapY = GetScriptGfxPosition(0.0, 0.0)
        minimapWidth = scaleX * (resolution.x / (4 * aspectRatio))
        minimapHeight = scaleY * (resolution.y / (5.674))
    end

    ResetScriptGfxAlign()

    return vec2(minimapX, 1.0 - minimapY), vec2(minimapWidth, minimapHeight)
end

if IS_GTA5 then
    local string_sub = string.sub
    local string_byte = string.byte
    local addSubstring = AddTextComponentSubstringPlayerName

    local MAX_CHUNK_BYTES = 99

    function SEED.AddTextComponentSubstrings(str)
        local len = #str
        if len <= MAX_CHUNK_BYTES then
            addSubstring(str)
            return
        end

        local startPos = 1
        while startPos <= len do
            local endPos = startPos + MAX_CHUNK_BYTES - 1
            if endPos >= len then
                addSubstring(string_sub(str, startPos))
                return
            end

            local nextByte = string_byte(str, endPos + 1)
            while nextByte and nextByte >= 0x80 and nextByte <= 0xBF and endPos > startPos do
                endPos = endPos - 1
                nextByte = string_byte(str, endPos + 1)
            end

            addSubstring(string_sub(str, startPos, endPos))
            startPos = endPos + 1
        end
    end

    function SEED.DrawText(text, coords, size, font, color, centre, shadow, outline)
        size = size or 1.0
        font = font or 0
        color = color or { 255, 255, 255, 255 }

        SetTextScale(size, size)
        SetTextFont(font)
        SetTextColour(color[1], color[2], color[3], color[4])

        if shadow == nil or shadow then
            SetTextDropshadow(0, 0, 0, 0, 255)
            SetTextDropShadow()
        end

        if outline == nil or outline then
            SetTextOutline()
        end

        if centre then
            SetTextCentre(true)
        end

        if DoesTextLabelExist(text) then
            BeginTextCommandDisplayText(text)
        else
            BeginTextCommandDisplayText("CELL_EMAIL_BCON")
            SEED.AddTextComponentSubstrings(text)
        end

        EndTextCommandDisplayText(coords.x, coords.y)
    end

    local function _getWorldReadabilityScale()
        return math.max(1.0, 2000 / math.max(SEED.GetScreenResolution().y, 1))
    end

    function SEED.DrawText3D(text, coords, size, font, color, centre, noRelativeSize, offsetX, offsetY)
        size = size or 1.0
        font = font or 0
        color = color or { 255, 255, 255, 255 }
        offsetX = offsetX or 0.0
        offsetY = offsetY or 0.0
        if centre == nil then
            centre = true
        end

        local scale = nil

        if noRelativeSize then
            scale = size
        else
            local camCoords = GetFinalRenderedCamCoord()
            local distance = #(coords - camCoords)
            scale = (size / distance) * 2
        end

        local fov = (1 / GetFinalRenderedCamFov()) * 100
        scale = scale * fov * _getWorldReadabilityScale()

        SetTextScale(0.0 * scale, 0.55 * scale)
        SetTextFont(font)
        SetTextColour(color[1], color[2], color[3], color[4])
        SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextDropShadow()
        SetTextOutline()

        if centre then
            SetTextCentre(true)
        end

        SetDrawOrigin(coords.x, coords.y, coords.z, 0)
        BeginTextCommandDisplayText("CELL_EMAIL_BCON")
        SEED.AddTextComponentSubstrings(text)
        EndTextCommandDisplayText(offsetX * scale, offsetY * scale)
        ClearDrawOrigin()
    end

    function SEED.GetTextWidth(text, scale, font)
        BeginTextCommandGetWidth("CELL_EMAIL_BCON")
        SetTextScale(scale, scale)
        SetTextFont(font)
        SEED.AddTextComponentSubstrings(text)
        return EndTextCommandGetWidth(true)
    end

    local lerp = Utils.Math.Lerp
    local screenResolution = SEED.GetScreenResolution()
    local aspect = screenResolution.x / screenResolution.y

    local WHITE = { r = 255, g = 255, b = 255 }
    local BLACK = { r = 0, g = 0, b = 0 }

    local function _stepTransition(transition, shown, fadeIn, fadeOut, frameTime)
        frameTime = frameTime or GetFrameTime()

        if shown then
            return math.min(transition + (frameTime / fadeIn), 1.0)
        end

        return math.max(transition - (frameTime / fadeOut), 0.0)
    end

    RegisterFontFile("BarlowCondensed-SemiBoldItalic")
    RegisterFontFile("BarlowCondensed-SemiBold")

    local function px(pixels)
        return pixels / 1080
    end

    local function ms(milliseconds)
        return milliseconds / 1000
    end

    local cfg = {
        cursorSize = px(6),
        cursorMaxDistance = 5.0,
        cursorFadeDistance = 2.5,
        cursorShadowSize = 5.0,
        cursorShadowAlpha = 0.25,
        focusCone = { radius = 0.35, minAngle = math.rad(4.2) },
        cursorCone = { radius = 0.525, minAngle = math.rad(6.3) },
        focusSwitchAngle = math.rad(1.0),
        promptFadeIn = ms(225),
        promptFadeOut = ms(150),
        hintFadeIn = ms(300),
        hintFadeOut = ms(250),
        promptPressIn = ms(300),
        promptPressOut = ms(150),
        promptPressHold = ms(200),
        keyRadius = px(2),
        promptFont = 4,
        promptKeyFont = 4,
        promptKeySize = px(27),
        promptKeyScale = 0.418,
        promptKeyPadding = px(4),
        promptGlyphScale = 4 / 3,
        promptLabelScale = 0.352,
        promptGap = px(3),
        promptTextOffset = 0.78,
        promptShadowAlpha = 0.75,
        promptShadow = px(1.5),
        promptKeyShadowAlpha = 0.4,
        promptKeyShadow = px(1),
        promptSightMargin = 0.4,
        labelScale = 0.52,
        labelShadowAlpha = 0.35,
        labelShadowLayers = 9,
        labelShadowWidth = 2.1,
        labelShadowHeight = 3.4,
        labelCharWidth = 0.4,
        promptRefDistance = 3.0,
        promptMaxScale = 0.5,
        promptSlide = px(13),
        promptNoteScale = 0.75,
        promptNoteOffset = 0.75,
        promptNoteDuration = ms(3000),
        promptNoteFadeIn = ms(150),
        promptNoteFadeOut = ms(400),
        promptNoteColor = { r = 255, g = 70, b = 70 },
        keyColor = { r = 9, g = 9, b = 9, a = 255 }
    }

    local function _drawRoundedRect(x, y, size, colour, a)
        local ry = cfg.keyRadius
        local rx = math.min(ry * (screenResolution.y / screenResolution.x), size.x / 2)
        local cornerX = (size.x - rx) / 2
        local cornerY = (size.y - ry) / 2
        local r, g, b = colour.r, colour.g, colour.b

        DrawRect(x, y, size.x - (rx * 2), size.y, r, g, b, a)
        DrawRect(x - cornerX, y, rx, size.y - (ry * 2), r, g, b, a)
        DrawRect(x + cornerX, y, rx, size.y - (ry * 2), r, g, b, a)

        DrawSpriteUv('prompt_ui', 'key', x - cornerX, y - cornerY, rx, ry, 0.0, 0.0, 0.5, 0.5, 0.0, r, g, b, a)
        DrawSpriteUv('prompt_ui', 'key', x + cornerX, y - cornerY, rx, ry, 0.5, 0.0, 1.0, 0.5, 0.0, r, g, b, a)
        DrawSpriteUv('prompt_ui', 'key', x - cornerX, y + cornerY, rx, ry, 0.0, 0.5, 0.5, 1.0, 0.0, r, g, b, a)
        DrawSpriteUv('prompt_ui', 'key', x + cornerX, y + cornerY, rx, ry, 0.5, 0.5, 1.0, 1.0, 0.0, r, g, b, a)
    end

    local function _getAimFacing(coords)
        local toPoint = coords - GetFinalRenderedCamCoord()
        local distance = #toPoint
        local facing = 1.0

        if distance > 0.0 then
            facing = Utils.Math.DotProduct(toPoint, Utils.Math.RotationToDirection(GetFinalRenderedCamRot(2))) / distance
        end

        return facing, distance
    end

    local function _isInCone(facing, distance, cone)
        return facing >= math.cos(math.max(cone.minAngle, math.atan(cone.radius, distance)))
    end

    local cursorTransition, cursorDistance = 0.0, 0.0

    local function _drawCursor()
        local height = cfg.cursorSize
        local width = height / aspect

        local fade = (cfg.cursorMaxDistance - cursorDistance) / (cfg.cursorMaxDistance - cfg.cursorFadeDistance)
        local alpha = Utils.Math.SmoothStep(cursorTransition) * math.min(math.max(fade, 0.0), 1.0)

        SetScriptGfxDrawOrder(rageE.ScriptGfxDrawOrder.AFTER_FADE)

        DrawSprite("prompt_ui", "circle", 0.5, 0.5, width * cfg.cursorShadowSize, height * cfg.cursorShadowSize, 0.0, 0, 0, 0, math.floor(255 * cfg.cursorShadowAlpha * alpha))
        DrawSprite("prompt_ui", "key", 0.5, 0.5, width, height, 0.0, 255, 255, 255, math.floor(255 * alpha))

        SetScriptGfxDrawOrder(rageE.ScriptGfxDrawOrder.AFTER_HUD)
    end

    local cursorRequest = nil
    local cursorTicking = false

    local function _tickCursor()
        while true do
            local request <const> = cursorRequest

            if request then
                cursorDistance = request
            end

            cursorRequest = nil
            cursorTransition = _stepTransition(cursorTransition, request ~= nil, cfg.promptFadeIn, cfg.promptFadeOut)

            if cursorTransition <= 0.0 then
                break
            end

            _drawCursor()

            Wait(0)
        end

        cursorTicking = false
    end

    function SEED.ShowAimCursorThisFrame(distance)
        cursorRequest = math.min(cursorRequest or math.huge, distance)

        if not cursorTicking then
            cursorTicking = true

            SEED.Thread(_tickCursor)
        end
    end

    local GLYPHS <const> = 'input_prompt'

    CreateThread(function()
        SEED.RequestStreamedTextureDict('prompt_ui')
        SEED.RequestStreamedTextureDict(GLYPHS)
    end)

    local function _drawHint(height, alpha)
        local width = height * (screenResolution.y / screenResolution.x)
        local theme = SEED.GetTheme()

        DrawSprite('prompt_ui', 'circle', 0.0, 0.0, width * 0.8, height * 0.8, 0.0, theme['primary-r'], theme['primary-g'], theme['primary-b'], math.floor(200 * alpha))
        DrawSprite('prompt_ui', 'circleborder', 0.0, 0.0, width, height, 0.0, 255, 255, 255, math.floor(230 * alpha))
    end

    local function _getPromptScale(coords, scale)
        local distance = #(coords - GetFinalRenderedCamCoord())

        return (scale or 1.0) * math.min(cfg.promptRefDistance / distance, cfg.promptMaxScale) * _getWorldReadabilityScale()
    end

    local UPPER_ACCENTS = {
        ["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["ç"] = "Ç", ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë",
        ["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["ö"] = "Ö", ["ù"] = "Ù", ["û"] = "Û", ["ü"] = "Ü"
    }

    local function _toUpper(text)
        return (text:upper():gsub("\195[\128-\191]", UPPER_ACCENTS))
    end

    local function _drawPromptText(text, x, y, scale, font, colour, alpha, centre)
        SetTextScale(scale, scale)
        SetTextFont(font)
        SetTextColour(colour.r, colour.g, colour.b, alpha)
        SetTextWrap(-1.0, 2.0)
        SetTextCentre(centre)

        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(x, y - (GetRenderedCharacterHeight(scale, font) * cfg.promptTextOffset))
        SetTextWrap(0.0, 1.0)
    end

    local KEY_GLYPHS <const> = {
        shiftleft = 'shift_icon', shiftright = 'shift_icon',
        leftctrl = 'ctrl', rightctrl = 'ctrl',
        altleft = 'alt', altright = 'alt',
        space = 'space_icon', tab = 'tab_icon', backspace = 'backspace_icon', capslock = 'capslock_icon',
        arrowup = 'arrow_up', arrowdown = 'arrow_down', arrowleft = 'arrow_left', arrowright = 'arrow_right',
        pageup = 'page_up', pagedown = 'page_down', scrolllock = 'scroll_lock', pause = 'pause_break',
        numpadadd = 'numpad_plus', numpadenter = 'numpad_enter',
        metaleft = 'win', metaright = 'win'
    }

    local PLAIN_KEY_GLYPHS <const> = { escape = true, enter = true, delete = true, insert = true, home = true, ['end'] = true, numlock = true, printscreen = true }

    local MOUSE_GLYPHS <const> = {
        ['MouseClick.LeftClick'] = 'mouse_left',
        ['MouseClick.RightClick'] = 'mouse_right',
        ['MouseClick.MiddleClick'] = 'mouse_scroll',
        ['WheelMouseMove.Up'] = 'mouse_scroll',
        ['MouseMove.LeftRight'] = 'mouse_move'
    }

    local PAD_GLYPHS <const> = {
        xbox = {
            a = 'xbox_button_a', b = 'xbox_button_b', x = 'xbox_button_x', y = 'xbox_button_y',
            lb = 'xbox_lb', rb = 'xbox_rb', lt = 'xbox_lt', rt = 'xbox_rt', ls = 'xbox_ls', rs = 'xbox_rs',
            start = 'xbox_button_menu', select = 'xbox_button_view'
        },
        playstation = {
            a = 'playstation_button_cross', b = 'playstation_button_circle', x = 'playstation_button_square', y = 'playstation_button_triangle',
            lb = 'playstation_trigger_l1', rb = 'playstation_trigger_r1', lt = 'playstation_trigger_l2', rt = 'playstation_trigger_r2',
            ls = 'playstation_button_l3', rs = 'playstation_button_r3',
            start = 'playstation5_button_options', select = 'playstation5_button_create'
        }
    }

    local padFlavor = 'xbox'

    function SEED.SetPadFlavor(flavor)
        padFlavor = PAD_GLYPHS[flavor] and flavor or 'xbox'
    end

    local keyGlyphs = {}

    local function _getKeyGlyph(bind)
        local glyph = keyGlyphs[bind]

        if glyph == nil then
            local id <const> = bind:lower():gsub('[^a-z0-9]', '')
            local functionKey <const> = tonumber(id:match('^f(%d+)$'))

            if KEY_GLYPHS[id] then
                glyph = 'keyboard_' .. KEY_GLYPHS[id]
            elseif PLAIN_KEY_GLYPHS[id] or id:match('^[a-z0-9]$') or (functionKey and functionKey >= 1 and functionKey <= 12) then
                glyph = 'keyboard_' .. id
            else
                glyph = false
            end

            keyGlyphs[bind] = glyph
        end

        return glyph or nil
    end

    local function _controlButton(prompt)
        local key <const> = prompt.key

        if key then
            return GetControlInstructionalButton(2, key:GetHashBinding(), true)
        end

        return GetControlInstructionalButton(0, prompt.control)
    end

    local function _controlPadButton(prompt)
        local key <const> = prompt.key

        if key then
            return SEED.GetControlPadButton(key:GetHashBinding(), 2)
        end

        return SEED.GetControlPadButton(prompt.control)
    end

    local function _getGlyph(prompt)
        if not HasStreamedTextureDictLoaded(GLYPHS) then
            return nil
        end

        if IsUsingKeyboard(0) then
            local bind <const> = SEED.TranslateControlInstructionalButton(_controlButton(prompt))

            return MOUSE_GLYPHS[bind] or _getKeyGlyph(bind)
        end

        local button <const> = _controlPadButton(prompt)

        return button and (PAD_GLYPHS[padFlavor][button] or (padFlavor .. '_' .. button)) or nil
    end

    local function _getNoteAlpha(prompt)
        local now <const> = GetGameTimer() / 1000
        local left <const> = prompt.noteUntil - now

        if left <= 0.0 then
            prompt.note = nil
            return nil
        end

        return Utils.Math.SmoothStep(math.min((now - prompt.noteFrom) / cfg.promptNoteFadeIn, left / cfg.promptNoteFadeOut))
    end

    local function _drawPrompt(prompt)
        local coords = prompt.drawCoords

        if not GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z) then
            return
        end

        local promptScale = _getPromptScale(coords, prompt.scale)
        local keyHeight = cfg.promptKeySize * promptScale

        local hintAlpha = (1.0 - Utils.Math.SmoothStep(prompt.transition * 2.0)) * Utils.Math.SmoothStep(prompt.presence)
        local shown = Utils.Math.SmoothStep((prompt.transition * 2.0) - 1.0)

        SetDrawOrigin(coords.x, coords.y, coords.z, 0)

        if hintAlpha > 0.0 then
            _drawHint(keyHeight, hintAlpha)
        end

        if shown > 0.0 then
            local keyAlpha = math.floor(255 * shown)
            local labelAlpha = math.floor(255 * shown * shown)

            local glyph <const> = _getGlyph(prompt)
            local key = not glyph and SEED.TranslateControlInstructionalButton(_controlButton(prompt)) or nil
            local keyScale = cfg.promptKeyScale * promptScale
            local keyWidth = glyph and (keyHeight / aspect) or math.max(keyHeight / aspect, SEED.GetTextWidth(key, keyScale, cfg.promptKeyFont) + (cfg.promptKeyPadding * promptScale))
            local pressed = lerp(1.0, 0.9, prompt.pressed)

            local labelScale = cfg.promptLabelScale * promptScale
            local labelX = (keyWidth / 2) + ((cfg.promptGap - ((1.0 - shown) * cfg.promptSlide)) * promptScale)
            local shadowX = cfg.promptShadow / aspect
            local shadowY = cfg.promptShadow

            if glyph then
                local glyphHeight = keyHeight * cfg.promptGlyphScale * pressed

                DrawSprite(GLYPHS, glyph, 0.0, 0.0, glyphHeight / aspect, glyphHeight, 0.0, 255, 255, 255, keyAlpha)
            else
                local keySize <const> = vec2(keyWidth, keyHeight) * pressed

                _drawRoundedRect(cfg.promptKeyShadow / aspect, cfg.promptKeyShadow, keySize, BLACK, math.floor(keyAlpha * cfg.promptKeyShadowAlpha))
                _drawRoundedRect(0.0, 0.0, keySize, WHITE, keyAlpha)
                _drawPromptText(key, 0.0, 0.0, keyScale * pressed, cfg.promptKeyFont, cfg.keyColor, keyAlpha, true)
            end

            _drawPromptText(prompt.label, labelX + shadowX, shadowY, labelScale, cfg.promptFont, BLACK, math.floor(labelAlpha * cfg.promptShadowAlpha), false)
            _drawPromptText(prompt.label, labelX, 0.0, labelScale, cfg.promptFont, WHITE, labelAlpha, false)

            local noteAlpha <const> = prompt.note and _getNoteAlpha(prompt)

            if noteAlpha then
                local noteScale <const> = labelScale * cfg.promptNoteScale
                local noteY <const> = GetRenderedCharacterHeight(labelScale, cfg.promptFont) * cfg.promptNoteOffset
                local alpha <const> = math.floor(labelAlpha * noteAlpha)

                _drawPromptText(prompt.note, labelX + shadowX, noteY + shadowY, noteScale, cfg.promptFont, BLACK, math.floor(alpha * cfg.promptShadowAlpha), false)
                _drawPromptText(prompt.note, labelX, noteY, noteScale, cfg.promptFont, cfg.promptNoteColor, alpha, false)
            end
        end

        ClearDrawOrigin()
    end

    function SEED.DrawLabel3D(text, coords, scale)
        if not GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z) then
            return
        end

        local labelScale = cfg.labelScale * _getPromptScale(coords, scale)
        local height = GetRenderedCharacterHeight(labelScale, cfg.promptFont)

        local width = math.max(SEED.GetTextWidth(text, labelScale, cfg.promptFont), (utf8.len(text) or #text) * height * cfg.labelCharWidth / aspect)

        SetDrawOrigin(coords.x, coords.y, coords.z, 0)

        local layers = cfg.labelShadowLayers
        local layerAlpha = math.floor(255 * (1.0 - (1.0 - cfg.labelShadowAlpha) ^ (1.0 / layers)))

        for i = 1, layers do
            local grow = 0.3 + 0.7 * i / layers

            DrawSprite('prompt_ui', 'circle', 0.0, 0.0, math.min(width * cfg.labelShadowWidth, 0.9) * grow, height * cfg.labelShadowHeight * grow, 0.0, 0, 0, 0, layerAlpha)
        end

        _drawPromptText(text, cfg.promptShadow / aspect, cfg.promptShadow, labelScale, cfg.promptFont, BLACK, math.floor(255 * cfg.promptShadowAlpha), true)
        _drawPromptText(text, 0.0, 0.0, labelScale, cfg.promptFont, WHITE, 255, true)

        ClearDrawOrigin()
    end

    local Prompt3D = {}
    Prompt3D.__index = Prompt3D

    local prompts, promptsLen = {}, 0
    local focusedPrompt = nil
    local aimRequired = false

    local listened = {}

    local function _listenTo(id)
        local key <const> = SEED.GetControl(id)

        if not listened[id] then
            listened[id] = true

            key:on('released', function()
                local prompt <const> = focusedPrompt

                if prompt and prompt.focused and prompt.control == id and prompt.onInteract then
                    prompt.onInteract(prompt)
                end
            end)
        end

        return key
    end

    function Prompt3D:SetControl(control)
        self.control = control
        self.key = type(control) == 'string' and _listenTo(control) or nil
    end

    function Prompt3D:Remove()
        self.removed = true
    end

    function Prompt3D:SetText(text)
        if text == self.text then
            return
        end

        self.text = text
        self.label = _toUpper(text)
    end

    function Prompt3D:ShowNote(text, duration)
        local now <const> = GetGameTimer() / 1000

        self.note = _toUpper(text)
        self.noteFrom = now
        self.noteUntil = now + (duration and ms(duration) or cfg.promptNoteDuration)
    end

    local function _isPromptEnabled(prompt, distance)
        local enabled = prompt.enabled

        if type(enabled) == "function" then
            return enabled(prompt, distance)
        end

        return enabled
    end

    local SEE_THROUGH_MATERIALS <const> = {
        [rageE.MaterialHashes.Default] = true,
        [rageE.MaterialHashes.Leaves] = true,
        [rageE.MaterialHashes.GlassBulletproof] = true
    }

    local SEE_THROUGH_RANGE <const> = 3.0
    local SEE_THROUGH_STEP <const> = 0.02
    local SEE_THROUGH_LAYERS <const> = 16

    local function _isPedInSight(entity)
        local playerPed = CPlayer().Ped
        local from = GetPedBoneCoords(playerPed, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
        local to = GetPedBoneCoords(entity, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
        local step = norm(to - from) * SEE_THROUGH_STEP
        local start = from

        for _ = 0, SEE_THROUGH_LAYERS do
            local _, hit, hitCoords, _, material = GetShapeTestResultIncludingMaterial(StartExpensiveSynchronousShapeTestLosProbe(start.x, start.y, start.z, to.x, to.y, to.z, rageE.TraceFlags.IntersectWorld, playerPed, rageE.TraceOptionFlags.OptionDefault))

            if not hit then
                return true
            end

            if not SEE_THROUGH_MATERIALS[material & 0xFFFFFFFF] or #(hitCoords - from) > SEE_THROUGH_RANGE then
                return false
            end

            start = hitCoords + step
        end

        return false
    end

    local function _isInSight(prompt, coords, ignore)
        local entity = prompt.entity

        if entity and IsEntityAPed(entity) then
            return _isPedInSight(entity)
        end

        local from = GetFinalRenderedCamCoord()
        local flags = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectVehicles | rageE.TraceFlags.IntersectObjects
        local _, hit, hitCoords = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, coords.x, coords.y, coords.z, flags, entity or ignore or 0, rageE.TraceOptionFlags.OptionDefault))

        return not hit or #(hitCoords - coords) <= cfg.promptSightMargin
    end

    local SIGHT_TTL <const> = 0.15

    local function _isInSightCached(prompt, coords, ignore, now)
        local at = prompt.sightAt

        if at and now - at < SIGHT_TTL then
            return prompt.sightOk
        end

        local ok = _isInSight(prompt, coords, ignore)

        prompt.sightAt, prompt.sightOk = now, ok

        return ok
    end

    local function _getPromptCoords(prompt)
        local entity = prompt.entity

        if not entity then
            return prompt.coords
        end

        if not DoesEntityExist(entity) then
            return nil
        end

        local offset = prompt.offset

        if not prompt.bone then
            return GetOffsetFromEntityInWorldCoords(entity, offset.x, offset.y, offset.z)
        end

        if prompt.boneEntity ~= entity then
            prompt.boneEntity = entity
            prompt.boneIndex = type(prompt.bone) == 'string' and GetEntityBoneIndexByName(entity, prompt.bone) or prompt.bone
        end

        if prompt.boneIndex == -1 then
            return nil
        end

        local bone <const> = GetWorldPositionOfEntityBone(entity, prompt.boneIndex)
        local fromEntity <const> = GetOffsetFromEntityGivenWorldCoords(entity, bone.x, bone.y, bone.z) + offset

        return GetOffsetFromEntityInWorldCoords(entity, fromEntity.x, fromEntity.y, fromEntity.z)
    end

    local function _tickPrompts()
        while true do
            local player = CPlayer()
            local now = GetGameTimer() / 1000
            local hidden = player.Dead or IsPauseMenuActive() or SEED.IsScreenFadedOut()
            local best, bestFacing = nil, 0.0
            local focusedFacing = nil
            local onScreen, onScreenCount = nil, 0
            local driverPrompt, driverCount = nil, 0
            local cursorAimed, cursorAimDistance = false, 0.0
            local active = false

            screenResolution = SEED.GetScreenResolution()
            aspect = screenResolution.x / screenResolution.y

            for i = 1, promptsLen do
                local prompt = prompts[i]

                local coords = _getPromptCoords(prompt)

                if not coords then
                    prompt.shown, prompt.reachable = false, false

                    goto continue
                end
                local distance = prompt.flat and #(player.Coords.xy - coords.xy) or #(player.Coords - coords)
                local driving = prompt.driverDistance ~= nil and player.IsDriver
                local range, hintRange = prompt.distance, prompt.hintDistance

                if driving and prompt.driverDistance > range then
                    hintRange = hintRange * prompt.driverDistance / range
                    range = prompt.driverDistance
                end

                prompt.range = range

                local shown = not hidden and not prompt.removed and distance <= hintRange and _isPromptEnabled(prompt, distance) and _isInSightCached(prompt, coords, driving and player.Vehicle or nil, now)

                prompt.drawCoords = coords
                prompt.shown = shown
                prompt.reachable = shown and distance <= range

                local facing, camDistance = nil, nil

                if shown then
                    facing, camDistance = _getAimFacing(coords)

                    if _isInCone(facing, camDistance, cfg.focusCone) and facing > bestFacing then
                        best, bestFacing = prompt, facing
                    end
                end

                if prompt.reachable then
                    if driving then
                        driverPrompt, driverCount = prompt, driverCount + 1
                    elseif GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z) then
                        onScreen, onScreenCount = prompt, onScreenCount + 1
                    end

                    if _isInCone(facing, camDistance, cfg.focusCone) then
                        if prompt == focusedPrompt then
                            focusedFacing = facing
                        end
                    end

                    if _isInCone(facing, camDistance, cfg.cursorCone) and distance <= cfg.cursorMaxDistance and (not cursorAimed or distance < cursorAimDistance) then
                        cursorAimed, cursorAimDistance = true, distance
                    end
                end

                :: continue ::
            end

            if onScreenCount == 1 and player.OnFoot and not aimRequired then
                if not onScreen.requireAim then
                    best = onScreen
                end
            elseif driverCount == 1 and onScreenCount == 0 and not aimRequired and not driverPrompt.requireAim then
                best = driverPrompt
            end

            aimRequired = false

            if focusedFacing and best ~= focusedPrompt and math.acos(math.min(focusedFacing, 1.0)) - math.acos(math.min(bestFacing, 1.0)) < cfg.focusSwitchAngle then
                best = focusedPrompt
            end

            if best and not best.reachable then
                best = nil
            end

            focusedPrompt = best

            local keptLen = 0
            local frameTime <const> = GetFrameTime()

            for i = 1, promptsLen do
                local prompt = prompts[i]
                local focused = prompt == focusedPrompt

                prompt.focused = focused

                if focused or prompt.shown or prompt.transition > 0.0 or prompt.presence > 0.0 or prompt.pressed > 0.0 then
                    prompt.transition = _stepTransition(prompt.transition, focused, cfg.promptFadeIn, cfg.promptFadeOut, frameTime)
                    prompt.presence = _stepTransition(prompt.presence, prompt.shown, cfg.hintFadeIn, cfg.hintFadeOut, frameTime)

                    local key <const> = prompt.key

                    if focused and (key and key:IsPressed() or (not key and IsControlPressed(0, prompt.control))) then
                        prompt.pressedUntil = now + cfg.promptPressHold
                    end

                    prompt.pressed = _stepTransition(prompt.pressed, now < prompt.pressedUntil, cfg.promptPressIn, cfg.promptPressOut, frameTime)
                end

                if prompt.presence > 0.0 or prompt.transition > 0.0 then
                    active = true

                    _drawPrompt(prompt)
                end

                if focused and prompt.onInteract and not prompt.key and IsControlJustReleased(0, prompt.control) then
                    prompt.onInteract(prompt)
                end

                if not prompt.removed or prompt.transition > 0.0 or prompt.presence > 0.0 then
                    keptLen += 1

                    prompts[keptLen] = prompt
                end
            end

            for i = keptLen + 1, promptsLen do
                prompts[i] = nil
            end

            promptsLen = keptLen

            if cursorAimed then
                active = true

                SEED.ShowAimCursorThisFrame(cursorAimDistance)
            end

            if promptsLen == 0 then
                return
            end

            Wait(active and 0 or 100)
        end
    end

    function SEED.RequirePromptAimThisFrame()
        aimRequired = true
    end

    function SEED.HasFocusedPrompt()
        return focusedPrompt ~= nil
    end

    function SEED.AddPrompt3D(options)
        local prompt = setmetatable({
            coords = options.coords,
            entity = options.entity,
            bone = options.bone,
            offset = options.offset or vec3(0.0, 0.0, 0.0),
            distance = options.distance,
            hintDistance = options.hintDistance or (options.distance * 2.5),
            flat = options.flat == true,
            driverDistance = options.driverDistance,
            range = options.distance,
            scale = options.scale or 1.0,
            requireAim = options.requireAim == true,
            enabled = options.enabled == nil and true or options.enabled,
            onInteract = options.onInteract,
            focused = false,
            reachable = false,
            transition = 0.0,
            presence = 0.0,
            pressed = 0.0,
            pressedUntil = 0
        }, Prompt3D)

        prompt:SetControl(options.control or 'context_primary')
        prompt:SetText(options.text)

        promptsLen += 1
        prompts[promptsLen] = prompt

        if promptsLen == 1 then
            SEED.Thread(_tickPrompts)
        end

        return prompt
    end

elseif IS_RDR3 then
    function SEED.DrawText(text, coords, size, font, color, centre)
        size = size or 1.0
        font = font or 0
        color = color or { 255, 255, 255, 255 }

        SetTextScale(size, size)
        SetTextFontForCurrentCommand(font)
        SetTextColor(color[1], color[2], color[3], color[4])

        if centre then
            SetTextCentre(true)
        end

        local varStr = CreateVarString(10, 'LITERAL_STRING', text)
        BgDisplayText(varStr, coords.x, coords.y)
    end

    function SEED.DrawLabel3D(text, coords, scale)
        SEED.DrawText3D(text, coords, 0.6 * (scale or 1.0), 0, { 255, 255, 255, 255 })
    end

    function SEED.DrawText3D(text, coords, size, font, color, centre, noRelativeSize)
        size = size or 1.0
        font = font or 0
        color = color or { 255, 255, 255, 255 }

        local camCoords = GetFinalRenderedCamCoord()

        local scale = nil

        if noRelativeSize then
            scale = size
        else
            local distance = #(coords - camCoords)
            scale = (size / distance) * 2
        end

        local fov = (1 / GetGameplayCamFov()) * 100
        scale = scale * fov

        SetTextScale(0.0 * scale, 0.55 * scale)
        SetTextFontForCurrentCommand(font)
        SetTextColor(color[1], color[2], color[3], color[4])

        if centre then
            SetTextCentre(true)
        end

        SetDrawOrigin(coords.x, coords.y, coords.z, 0)
        local varStr = CreateVarString(10, 'LITERAL_STRING', text)
        BgDisplayText(varStr, 0.0, 0.0)
        ClearDrawOrigin()
    end
end

function SEED.DrawSprite3D(coords, txd, txn, texWidth, texHeight, size, color)
    local resolution = SEED.GetScreenResolution()
    local camCoords = GetFinalRenderedCamCoord()
    local distance = #(coords - camCoords)

    size = size or 1.0

    local scale = (size / distance) * 2
    local fov = (1 / GetGameplayCamFov()) * 100
    scale = scale * fov

    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    if not color then
        DrawSprite(txd, txn, 0.0, 0.0, (texWidth / resolution.x) * scale, (texHeight / resolution.y) * scale, 0.0, 255, 255, 255, 255)
    else
        DrawSprite(txd, txn, 0.0, 0.0, (texWidth / resolution.x) * scale, (texHeight / resolution.y) * scale, 0.0, color[1], color[2], color[3], color[4])
    end
    ClearDrawOrigin()
end

function SEED.StartParticleFx(assetName, effectName, looped, target, offset, rot, scale, boneIndex)
    SEED.RequestNamedPtfxAsset(assetName)
    UseParticleFxAsset(assetName)

    local ptfx = nil

    offset = offset or vec3(0)
    rot = rot or vec3(0)

    if looped then
        if type(target) == 'number' then
            if boneIndex then
                ptfx = StartParticleFxLoopedOnEntityBone(effectName, target, offset.x, offset.y, offset.z, rot.x, rot.y, rot.z, boneIndex, scale or 1.0, false, false, false)
            else
                ptfx = StartParticleFxLoopedOnEntity(effectName, target, offset.x, offset.y, offset.z, rot.x, rot.y, rot.z, scale or 1.0, false, false, false)
            end
        else
            ptfx = StartParticleFxLoopedAtCoord(effectName, target.x, target.y, target.z, rot.x, rot.y, rot.z, scale or 1.0, false, false, false, false)
        end
    else
        if type(target) == 'number' then
            if boneIndex then
                StartParticleFxNonLoopedOnPedBone(effectName, target, offset.x, offset.y, offset.z, rot.x, rot.y, rot.z, boneIndex, scale or 1.0, false, false, false)
            else
                StartParticleFxNonLoopedOnEntity(effectName, target, offset.x, offset.y, offset.z, rot.x, rot.y, rot.z, scale or 1.0, false, false, false)
            end
        else
            ptfx = StartParticleFxNonLoopedAtCoord(effectName, target.x, target.y, target.z, rot.x, rot.y, rot.z, scale or 1.0, false, false, false)
        end
    end

    RemoveNamedPtfxAsset(assetName)

    return ptfx
end

if IS_GTA5 then
    function SEED.ClearScreen()
        ClearCloudHat()
        HideHudAndRadarThisFrame()
    end
elseif IS_RDR3 then
    function SEED.ClearScreen()
        HideHudAndRadarThisFrame()
    end
end
