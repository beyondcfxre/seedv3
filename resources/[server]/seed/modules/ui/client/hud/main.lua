--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local personalMenuMod = Modules.Get('personalmenu')

m.requireMinimapScaleform = IS_GTA5_G9
m.minimapScaleform = nil

m.HudComponent = {
    NOTIFICATIONS = 1,
    INPUT_HELP_TEXT = 2,
    STATUSES = 3,
    ANNOUNCEMENT = 4,
    LOADING_PROMPT = 5,
    MISSIONS = 6,
    MINIMAP = 7,
    COMPASS = 8,
    SKILLS_BAR = 9,
    XP_BAR = 10,
    HELP_CONTROLS = 11,
    STAFF = 12,
    ACHIEVEMENTS = 13,
    ITEM_FEED = 14,
    VEHICLE = 15,
    TERRITORY = 16,
    WARNINGS = 17,
    DUEL = 18
}

local hidHudComponents = {}
local savedHidHudComponents
local keptHudComponents

local HIDE_MINIMAP_AND_MISCS <const> = MATCH_PROJECT('squidgame') or MATCH_PROJECT('rp:ninja')

local OTHER_NATIVE_COMPONENTS <const> = { 5, 10, 11, 12, 15, 16, 18, 19 }
local radarHiddenForAim = false
local HUD_TICK_DELAY <const> = 200

local pendingMessages = {}

m.hudVisible = false

function m.SendHud(payload)
    if not m.vueUi then
        pendingMessages[#pendingMessages + 1] = payload
        return
    end

    m.vueUi:SendMessage(payload)
end

local heldUntilSpawned = nil

function m.HoldUntilSpawned()
    if SEED.Global.SwitchFinished or heldUntilSpawned then
        return
    end

    heldUntilSpawned = {}
end

function m.DeliverWhenSpawned(deliver)
    if heldUntilSpawned then
        heldUntilSpawned[#heldUntilSpawned + 1] = deliver
        return
    end

    deliver()
end

SEED.On("switchFinished", function()
    local held <const> = heldUntilSpawned
    heldUntilSpawned = nil

    if not held then
        return
    end

    for i = 1, #held do
        held[i]()
    end
end)

local function hasSelectedCharacter()
    return CPlayer.Get("GM").character ~= nil
end

local function isHiddenBySetting(id)
    if not personalMenuMod then
        return false
    end

    return (id == m.HudComponent.STATUSES and not personalMenuMod.characterHudVisible)
        or (id == m.HudComponent.MINIMAP and not personalMenuMod.gpsVisible)
end

function m.IsHudComponentVisible(id)
    return not hidHudComponents[id] and not isHiddenBySetting(id)
end

function m.IsMinimapLaidOut()
    if savedHidHudComponents and not (keptHudComponents and keptHudComponents[m.HudComponent.STATUSES]) then
        return not savedHidHudComponents[m.HudComponent.MINIMAP] and not isHiddenBySetting(m.HudComponent.MINIMAP)
    end

    return m.IsHudComponentVisible(m.HudComponent.MINIMAP)
end

local function setHudComponentVisibility(id, visible)
    local isStatuses = id == m.HudComponent.STATUSES

    if isStatuses and not MATCH_PROJECT('rp:ninja') and HIDE_MINIMAP_AND_MISCS then
        return
    end

    if isStatuses and visible and not hasSelectedCharacter() then
        return
    end

    if visible and isHiddenBySetting(id) then
        hidHudComponents[id] = nil
        return
    end

    m.SendHud({ action = visible and 'showHudComponent' or 'hideHudComponent', id = id })

    if visible then
        hidHudComponents[id] = nil
    else
        hidHudComponents[id] = true
    end

    if id == m.HudComponent.MINIMAP then
        m.UpdateMinimapRect()
    end
end

function m.ChangeHudComponentVisibility(id, visible)
    if savedHidHudComponents then
        savedHidHudComponents[id] = not visible or nil

        if visible and not (keptHudComponents and keptHudComponents[id]) then
            return
        end
    end

    setHudComponentVisibility(id, visible)
end

local ROLEPLAY_HUD_COMPONENTS <const> = {
    m.HudComponent.MINIMAP,
    m.HudComponent.INPUT_HELP_TEXT,
    m.HudComponent.STATUSES,
    m.HudComponent.MISSIONS,
    m.HudComponent.COMPASS,
    m.HudComponent.SKILLS_BAR,
    m.HudComponent.XP_BAR,
    m.HudComponent.VEHICLE,
    m.HudComponent.TERRITORY
}

local roleplayHudHidden

function m.ChangeRoleplayHudVisibility(visible)
    if visible == (roleplayHudHidden == nil) then
        return
    end

    local alreadyHidden = roleplayHudHidden or table.clone(hidHudComponents)

    for _, id in ipairs(ROLEPLAY_HUD_COMPONENTS) do
        if not alreadyHidden[id] then
            m.ChangeHudComponentVisibility(id, visible)
        end
    end

    roleplayHudHidden = not visible and alreadyHidden or nil
end

function m.RefreshHudComponentSetting(id)
    if not m.hudVisible or hidHudComponents[id] then
        return
    end

    m.SendHud({ action = isHiddenBySetting(id) and 'hideHudComponent' or 'showHudComponent', id = id })
end

local gameplayStarted = false
local hudHiddenBy = {}

local KEEPS_ACCOUNT_INFO <const> = { ["hud-toggle"] = true }

local function isAccountInfoHidden()
    for owner in pairs(hudHiddenBy) do
        if not KEEPS_ACCOUNT_INFO[owner] then
            return true
        end
    end

    return false
end

function m.ChangeHudVisibility(visible, keptComponents)
    if visible and (not gameplayStarted or next(hudHiddenBy) ~= nil) then
        return
    end

    m.hudVisible = visible

    if not visible then
        savedHidHudComponents = savedHidHudComponents or table.clone(hidHudComponents)
        keptHudComponents = keptComponents

        for _, id in pairs(m.HudComponent) do
            if not (keptComponents and keptComponents[id]) then
                setHudComponentVisibility(id, false)
            end
        end

        return
    end

    local saved = savedHidHudComponents or table.clone(hidHudComponents)

    setHudComponentVisibility(m.HudComponent.MINIMAP, not saved[m.HudComponent.MINIMAP])

    for _, id in pairs(m.HudComponent) do
        if id ~= m.HudComponent.MINIMAP then
            setHudComponentVisibility(id, not saved[id])
        end
    end

    savedHidHudComponents = nil
    keptHudComponents = nil

    m.ShowHeldAchievements()
end

function m.SetHudHiddenBy(owner, hidden, keptComponents)
    if hidden then
        hudHiddenBy[owner] = true
        m.ChangeHudVisibility(false, keptComponents)
        return
    end

    if not hudHiddenBy[owner] then
        return
    end

    hudHiddenBy[owner] = nil

    if SEED.IsScreenFadedOut() or SEED.IsScreenFadingOut() then
        return
    end

    m.ChangeHudVisibility(true)
end

function m.IsHudHiddenBy(owner)
    return hudHiddenBy[owner] == true
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    while not m.IsReady() do
        Wait(0)
    end

    gameplayStarted = true

    AddReplaceTexture("platform:/textures/graphics", "radarmasksm", "radarmask", "radarmasksm")
    AddReplaceTexture("platform:/textures/graphics", "radarmasklg", "radarmask", "radarmasklg")
    m.ReapplyMinimapMask()

    if not hasSelectedCharacter() then
        return
    end

    m.PushInitialStatuses()

    m.ChangeHudVisibility(true)
end)

m:Thread(function()
    m:Thread(function()
        local _minimapScaleform = RequestScaleformMovie("MINIMAP")
        SetRadarBigmapEnabled(true, false)
        Wait(0)
        SetRadarBigmapEnabled(false, false)
        Wait(0)
        m.minimapScaleform = _minimapScaleform
    end)

    local replacedDicts = {
        "radarmask",
        "blips_colored",
        "radio_colored"
    }

    local freeTexDicts = {}

    for i = 1, #replacedDicts do
        freeTexDicts[i] = GAME.RequestStreamedTextureDict(replacedDicts[i])
    end

    AddReplaceTexture("platform:/textures/graphics", "radarmasksm", "radarmask", "radarmasksm")
    AddReplaceTexture("platform:/textures/graphics", "radarmasklg", "radarmask", "radarmasklg")
    m.ReapplyMinimapMask()

    AddReplaceTexture("minimap", "blips_texturesheet_ng", "blips_colored", "minimap_blips_texturesheet_ng")

    AddReplaceTexture("hud", "gtav_radio_stations_texture_512", "radio_colored", "hud_gtav_radio_stations_texture_512")
    AddReplaceTexture("hud", "gta_radio_stations_texture02_512", "radio_colored", "hud_gta_radio_stations_texture02_512")
    AddReplaceTexture("hud", "gta_radio_stations_texture03_128", "radio_colored", "hud_gta_radio_stations_texture03_128")
    AddReplaceTexture("hud", "gta_radio_stations_texture04_128", "radio_colored", "hud_gta_radio_stations_texture04_128")
    AddReplaceTexture("hud", "gta_radio_stations_texture05_128", "radio_colored", "hud_gta_radio_stations_texture05_128")
    AddReplaceTexture("hud", "gta_radio_stations_texture06_128", "radio_colored", "hud_gta_radio_stations_texture06_128")
    AddReplaceTexture("hud", "gta_radio_stations_texture07_128", "radio_colored", "hud_gta_radio_stations_texture07_128")

    for i = 1, #freeTexDicts, 1 do
        freeTexDicts[i]()
    end
end)

m:On('ready', function()
    for i = 1, #pendingMessages do
        m.vueUi:SendMessage(pendingMessages[i])
    end

    table.wipe(pendingMessages)

    m:Thread(function()
        local nextTick = 0
        local wasFadedOut = false
        local nextInfoUpdate = 0
        local accountInfo = ''
        local sentAccountInfo = nil

        while true do
            Wait(0)

            local now = GetGameTimer()
            if now >= nextInfoUpdate then
                nextInfoUpdate = now + 1000
                local date = SEED.FormatSecondsToDate(SEED.GetSvLocalTime())
                local username = CPlayer.AccountGetUsername()
                accountInfo = username and ('%s - %s'):format(username, date) or date
            end

            local visibleAccountInfo = not isAccountInfoHidden() and accountInfo or ''
            if sentAccountInfo ~= visibleAccountInfo then
                sentAccountInfo = visibleAccountInfo
                m.SendHud({ action = 'hud_accountInfo', text = visibleAccountInfo })
            end

            local isFadedOut = SEED.IsScreenFadedOut() or SEED.IsScreenFadingOut()

            if wasFadedOut ~= isFadedOut then
                wasFadedOut = isFadedOut
                m.ChangeHudVisibility(not isFadedOut)
            end

            if m.requireMinimapScaleform and m.minimapScaleform then
                BeginScaleformMovieMethod(m.minimapScaleform, "SETUP_HEALTH_ARMOUR")
                ScaleformMovieMethodAddParamInt(3)
                EndScaleformMovieMethod()
            end

            HideHudComponentThisFrame(1)

            if m.weaponAmmoEnabled then
                HideHudComponentThisFrame(2)
            end

            HideHudComponentThisFrame(3)
            HideHudComponentThisFrame(4)
            HideHudComponentThisFrame(6)
            HideHudComponentThisFrame(7)
            HideHudComponentThisFrame(8)
            HideHudComponentThisFrame(9)
            HideHudComponentThisFrame(13)
            HideHudComponentThisFrame(17)
            HideHudComponentThisFrame(20)

            if HIDE_MINIMAP_AND_MISCS then
                HideHudAndRadarThisFrame()
            elseif not m.UpdateMinimapFade(m.IsHudComponentVisible(m.HudComponent.MINIMAP)) then
                if IsPlayerFreeAiming(PlayerId()) or IsAimCamActive() then
                    radarHiddenForAim = true
                    DisplayRadar(false)

                    for i = 1, #OTHER_NATIVE_COMPONENTS do
                        HideHudComponentThisFrame(OTHER_NATIVE_COMPONENTS[i])
                    end
                else
                    if radarHiddenForAim then
                        radarHiddenForAim = false
                        DisplayRadar(true)
                    end

                    HideHudAndRadarThisFrame()
                end
            else
                if radarHiddenForAim then
                    radarHiddenForAim = false
                    DisplayRadar(true)
                end

                if not m.IsHudComponentVisible(m.HudComponent.MINIMAP) then
                    for i = 1, #OTHER_NATIVE_COMPONENTS do
                        HideHudComponentThisFrame(OTHER_NATIVE_COMPONENTS[i])
                    end
                end
            end

            m.DrawMinimapFrame()
            m.UpdateHudWarnings()
            m.UpdateWeaponAmmo()
            m.UpdateMissionText()

            if now >= nextTick and m.hudVisible then
                nextTick = now + HUD_TICK_DELAY

                m.UpdateMinimapRect()
                m.UpdateHelpText()
                m.UpdateStatuses()
                m.UpdateOxygen()
                m.UpdateStreetInfo()
                m.UpdateVoice()
                m.UpdateTerritory()
            end
        end
    end)
end)
