local m <const> = iAm("orbis-event-gta5")

local CFG <const> = m:CFG()

local ui <const> = Modules.Get("ui")

local admin = Modules.Get("admin")

local target = Modules.Get("target")

local isEventIntroPlaying = false
local isOrbisHudHidden = false
local isInEasterEggRoom = false

local eventState = nil
local overlayFrame = nil
local isHoldingOrbis = false
local freeHoldAnimDict = nil

local HOLD_ANIM_DICT <const> = "anim@male_bskball_hold"
local HOLD_ANIM_CLIP <const> = "bskball_hold_clip"
local HOLD_ANIM_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY

local DIVE_CAM_MS <const> = 2000
local DIVE_IMAGE_LEAD_MS <const> = 400
local CITATION_FADE_OUT_MS <const> = 500

local function stopHoldingOrbis(restoreHud)
    if not isHoldingOrbis then
        return
    end

    m:EmitServer("closeOrbisCitation")
    isHoldingOrbis = false

    if restoreHud then
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
        DisplayRadar(true)
    end

    m.StopOrbisDiveCamera()
    StopAnimTask(CPlayer().Ped, HOLD_ANIM_DICT, HOLD_ANIM_CLIP, 1.0)

    if freeHoldAnimDict then
        freeHoldAnimDict()
        freeHoldAnimDict = nil
    end

    m:EmitServer("setOrbisPropVisible", false)
end

local function setEasterEggHudVisible(isVisible)
    isInEasterEggRoom = not isVisible

    if isVisible then
        m.StopEasterEggTv()
        m.SetGlitchEffectsEnabled(true)
    end

    ui.vueUi:SendMessage({
        action = "setInterfaceData",
        interfaceId = "orbisEvent",
        name = "Orbis Event",
        data = {
            visible = isVisible and eventState ~= nil and not isEventIntroPlaying and not isOrbisHudHidden,
        },
    })
end

local function showEasterEggHudAfterFade()
    CreateThread(function()
        local timeoutAt = GetGameTimer() + 10000
        while not IsScreenFadingOut() and not IsScreenFadedOut() and GetGameTimer() < timeoutAt do
            Wait(0)
        end

        while not IsScreenFadedIn() and GetGameTimer() < timeoutAt do
            Wait(0)
        end

        setEasterEggHudVisible(true)
    end)
end

local function startHoldingOrbis()
    local playerPed = CPlayer().Ped

    if not freeHoldAnimDict then
        freeHoldAnimDict = GAME.RequestAnimDict(HOLD_ANIM_DICT)
    end

    if not IsEntityPlayingAnim(playerPed, HOLD_ANIM_DICT, HOLD_ANIM_CLIP, 3) then
        TaskPlayAnim(playerPed, HOLD_ANIM_DICT, HOLD_ANIM_CLIP, 8.0, -8.0, -1, HOLD_ANIM_FLAGS, 0.0, false, false, false)
    end

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

    isHoldingOrbis = true

    CreateThread(function()
        while isHoldingOrbis do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            Wait(0)
        end
    end)
end

local function closeCitationOverlay()
    if overlayFrame and overlayFrame.hasFocus then
        overlayFrame:Unfocus()
    end

    local frame = overlayFrame
    CreateThread(function()
        Wait(CITATION_FADE_OUT_MS)

        if frame and frame == overlayFrame and frame.visible and not isHoldingOrbis then
            frame:Hide()
        end
    end)
end

local function ensureOverlayFrame()
    if overlayFrame then
        return true
    end

    if not SEED.Frames.Ready then
        return false
    end

    overlayFrame = SEED.AddFrame("orbis-event-overlay", ("%s/ui/index.html"):format(m:GetCfxNuiPath()), true)
    overlayFrame:Top()

    overlayFrame:on("message", function(data, cb)
        if not data then
            cb({})
            return
        end

        if data.action == "easterEggZoneClicked" then
            stopHoldingOrbis(false)
            closeCitationOverlay()

            m:TriggerServerCallback("teleportToEasterEgg", function(canTeleport)
                if not canTeleport then
                    m.SetGlitchEffectsEnabled(true)
                else
                    SEED.SetTimeout(300, function()
                        m.PlayGlitchTimecycle(true)
                    end)

                    setEasterEggHudVisible(false)
                    SetFollowPedCamViewMode(4)
                    SetGameplayCamRelativeHeading(-0.09189556885)
                    SetGameplayCamRelativePitch(-13.7, 1.0)
                end
            end)
        elseif data.action == "closeCitation" then
            m.SetGlitchEffectsEnabled(true)
            stopHoldingOrbis(true)
            closeCitationOverlay()
        end

        cb({})
    end)

    return true
end

local function playWakeupOverlay()
    if not ensureOverlayFrame() then
        return
    end

    local frame = overlayFrame
    if not frame then
        return
    end

    local wakeupCfg = CFG.wakeupUi or {}

    frame:Show()
    frame:Top()
    frame:SendMessage({
        action = "playWakeup",
        preBlackMs = wakeupCfg.preBlackMs,
        openSlowMs = wakeupCfg.openSlowMs,
        openSlowPercent = wakeupCfg.openSlowPercent,
        closeMs = wakeupCfg.closeMs,
        finalOpenMs = wakeupCfg.finalOpenMs,
        holdMs = wakeupCfg.holdMs,
        wakeupBlurVh = wakeupCfg.wakeupBlurVh,
    })
end

local function playVortexOverlay()
    if not ensureOverlayFrame() then
        return
    end

    local frame = overlayFrame
    if not frame then
        return
    end

    frame:Show()
    frame:Top()
    frame:SendMessage({ action = "showVortex" })
end

local function showCitationOverlay(image, citation, holdMs)
    if not ensureOverlayFrame() then
        return
    end

    local frame = overlayFrame
    if not frame then
        return
    end

    local citationCfg = CFG.citationUi or {}

    frame:Show()
    frame:Top()
    frame:Focus(true, false)
    frame:SendMessage({
        action = "showCitation",
        image = image or citationCfg.image,
        citation = citation or citationCfg.citation,
        holdMs = holdMs or citationCfg.holdMs,
        debug = CFG.debug,
    })
end

local function updateOrbisEventHud(isPauseMenuOpen, isInventoryOpen)
    local orbisNames = {}
    local isHudVisible = eventState ~= nil and not isEventIntroPlaying and not isOrbisHudHidden and not isInEasterEggRoom

    if eventState ~= nil then
        if isPauseMenuOpen == nil then
            isPauseMenuOpen = IsPauseMenuActive()
        end

        if isInventoryOpen == nil then
            isInventoryOpen = Modules.Get("inventory").IsUiVisible()
        end

        for index, orbis in ipairs(CFG.orbis) do
            orbisNames[index] = orbis.name
        end
    else
        isPauseMenuOpen = false
        isInventoryOpen = false
    end

    if isHudVisible and not ui.vueUi.visible then
        ui.vueUi:Show()
        ui.vueUi:Unfocus()
    end

    ui.vueUi:SendMessage({
        action = "setInterfaceData",
        interfaceId = "orbisEvent",
        name = "Orbis Event",
        data = {
            visible = isHudVisible,
            claimedMask = eventState or 0,
            orbisNames = orbisNames,
            paused = isPauseMenuOpen,
            inventoryOpen = isInventoryOpen,
        },
    })
end

local function playVideo(video, onFinished)
    local hasFinished = false
    local timeout = nil

    local function finish(forceClosed)
        if hasFinished then
            return
        end

        hasFinished = true

        if timeout then
            SEED.ClearTimeout(timeout)
        end

        onFinished(forceClosed)
    end

    if video.msTimeout then
        timeout = SEED.SetTimeout(video.msTimeout, function()
            finish(false)
            admin.StopMedia(admin.MediaType.VIDEO)
        end)
    end

    local videoUrl = video.url or video.file
    if videoUrl and not videoUrl:match("^https?://") then
        videoUrl = ("%s/%s"):format(m:GetCfxNuiPath(), videoUrl)
    end

    local allowSkip = CFG.debug and CPlayer.HasPermission("staff_mode")
    admin.PlayVideo(videoUrl, admin.PlacementType.FULLSCREEN, finish, allowSkip, video.volume)
end

local function playEventIntro()
    DoScreenFadeOut(0)
    m.StartEventTimecycle()

    playVideo(CFG.videos.start, function(forceClosed)
        if forceClosed then
            isEventIntroPlaying = false
            updateOrbisEventHud()
            DoScreenFadeIn(3000)
            return
        end

        CreateThread(function()
            DoScreenFadeOut(0)
            Wait(0)
            DoScreenFadeIn(5000)

            isEventIntroPlaying = false
            updateOrbisEventHud()
        end)
    end)
end

local function playEventOutro()
    m.SetGlitchEffectsEnabled(false)
    DoScreenFadeOut(0)
    Wait(0)

    playVideo(CFG.videos.stop, function()
        CreateThread(function()
            m.SetGlitchEffectsEnabled(true)
            m.StopEventTimecycle()
            m.HideMoonTexture()

            eventState = nil
            updateOrbisEventHud()
            DoScreenFadeIn(5000)
        end)
    end)
end

local function playFinalSimulation()
    m.StopGlitchTimecycles()
    m.StopEventTimecycle()
    DoScreenFadeOut(0)
    Wait(0)

    playVideo(CFG.videos.final, function()
        CreateThread(function()
            playVortexOverlay()
            Wait((CFG.vortexUi or {}).durationMs or 4000)

            m.PlayWakeUpTimecycle(10000)
            playWakeupOverlay()

            Wait(1000)
            DoScreenFadeIn(0)
        end)
    end)
end

local function showOrbisClaimAnnouncement(index)
    PlaySoundFrontend(-1, "Hack_Success", "DLC_HEIST_BIOLAB_PREP_HACKING_SOUNDS", false)

    local orbisName = CFG.orbis[index].label:gsub("^Orbis%s+", "")
    ui.vueUi:SendMessage({
        action = "setInterfaceData",
        interfaceId = "orbisEvent",
        name = "Orbis Event",
        data = {
            announcement = {
                id = GetGameTimer(),
                iconName = CFG.orbis[index].name,
                title = ("Orbe %s trouvée"):format(orbisName),
                text = "A vous de la trouver jusqu'à la fin de l'événement",
            },
        },
    })
end

local function startHudMonitor()
    if eventState == nil then
        return
    end

    local inventory <const> = Modules.Get("inventory")
    local isInventoryOpen = inventory.IsUiVisible()
    local isPauseMenuOpen = IsPauseMenuActive()
    local isVueUiVisible = ui.vueUi.visible

    updateOrbisEventHud(isPauseMenuOpen, isInventoryOpen)

    CreateThread(function()
        while eventState ~= nil do
            local inventoryOpen = inventory.IsUiVisible()
            local pauseMenuOpen = IsPauseMenuActive()
            local vueUiVisible = ui.vueUi.visible

            if pauseMenuOpen ~= isPauseMenuOpen or inventoryOpen ~= isInventoryOpen or vueUiVisible ~= isVueUiVisible then
                isPauseMenuOpen = pauseMenuOpen
                isInventoryOpen = inventoryOpen
                isVueUiVisible = vueUiVisible
                updateOrbisEventHud(isPauseMenuOpen, isInventoryOpen)
            end

            Wait(250)
        end
    end)
end

local function applyEventState(newState, showNotification)
    local previousState = eventState
    local isEventStarting = previousState == nil and newState ~= nil
    local isEventEnding = previousState ~= nil and newState == nil

    if isEventEnding then
        if showNotification then
            isEventIntroPlaying = false
            playEventOutro()
            return
        end

        m.StopGlitchTimecycles()
        m.StopEventTimecycle()
    end

    if isEventStarting and showNotification then
        isEventIntroPlaying = true
        isOrbisHudHidden = false
    end

    eventState = newState
    updateOrbisEventHud()

    if isEventStarting then
        m.RestoreMoonTexture()
        m.SetGlitchEffectsEnabled(true)
        m.StartGlitchTimecycles()
        startHudMonitor()

        if isEventIntroPlaying then
            playEventIntro()
        else
            m.StartEventTimecycle()
        end
    end

    if not showNotification or not previousState or not newState then
        return
    end

    local newlyClaimedMask = newState & ~previousState
    for index = 1, #CFG.orbis do
        if newlyClaimedMask & (1 << (index - 1)) ~= 0 then
            showOrbisClaimAnnouncement(index)
        end
    end
end

AddStateBagChangeHandler("OrbisEvent", "global", function(bagName, key, value)
    applyEventState(value, true)
end)

m:OnNet("playFinalSimulation", function()
    playFinalSimulation()
end)

m:OnNet("showOrbisCitation", function(imageUrl, description)
    local inventory = Modules.Get("inventory")
    if inventory and inventory.IsUiVisible and inventory.CloseInventory and inventory.IsUiVisible() then
        inventory.CloseInventory()
    end

    if (GetFollowPedCamViewMode() == 4) then
        SetFollowPedCamViewMode(0)
        Wait(250)
    end

    m.SetGlitchEffectsEnabled(false)
    startHoldingOrbis()

    CreateThread(function()
        Wait(150)
        m.StartOrbisDiveCamera()
    end)

    CreateThread(function()
        Wait(150 + DIVE_CAM_MS - DIVE_IMAGE_LEAD_MS)

        if isHoldingOrbis then
            showCitationOverlay(imageUrl, description)
        end
    end)
end)

m:OnStart(function()
    local easterEggRoomZone = target.Circle({ coords = vec3(378.862, 1031.317, -54.699), radius = 5.0 })
    local easterEggRoomEntryId = 0

    local easterEggReturnZone = target.Circle({ coords = vec3(373.258, 1034.694, -54.699), radius = 1.0 }, {
        helpText = 'Appuyez sur ~INPUT_context_primary~ pour quitter Augure',
    })

    easterEggRoomZone:on("entered", function()
        easterEggRoomEntryId = easterEggRoomEntryId + 1
        local entryId = easterEggRoomEntryId

        CreateThread(function()
            while entryId == easterEggRoomEntryId and easterEggRoomZone:IsIn() do
                if isInEasterEggRoom then
                    m.PrepareEasterEggTv()
                    Wait(2000)
                    m.PlayEasterEggTvVideo()
                    return
                end

                Wait(50)
            end
        end)
    end)

    GAME.GetControl('context_primary'):on('released', function()
        if not easterEggReturnZone:IsIn() then
            return
        end

        isInEasterEggRoom = false
        m.StopEasterEggTv()
        m:EmitServer("returnFromEasterEgg")
        showEasterEggHudAfterFade()
    end)

    while not ui.vueUi or not ui.vueUi.loaded do
        Wait(0)
    end

    applyEventState(GlobalState.OrbisEvent, false)
end)

m:OnStop(function()
    m.StopGlitchTimecycles()
    m.HideMoonTexture()
    stopHoldingOrbis(true)

    if overlayFrame and overlayFrame.visible then
        overlayFrame:Hide()
    end
end)

SEED.AddCommand("orbis_hud_toggle", function()
    isOrbisHudHidden = not isOrbisHudHidden
    updateOrbisEventHud()
end)

SEED.On("playerDied", function()
    if not isHoldingOrbis then
        return
    end

    m.SetGlitchEffectsEnabled(true)
    stopHoldingOrbis(true)
    closeCitationOverlay()
end)

SEED.On("nui:ready", function()
    ensureOverlayFrame()
end)
