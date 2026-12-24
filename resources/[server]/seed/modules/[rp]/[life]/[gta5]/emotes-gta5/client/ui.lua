--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm("emotes-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local weapons = Modules.Get("weapons")

m.UiReceivers = {}

m.UiRequests = {}

m.isMenuOpen = false
local catalogSent = false

function m.IsCatalogSent()
    return catalogSent
end

local function ensureCatalogSent()
    if catalogSent or not ui.vueUi then
        return
    end

    catalogSent = true
    m.SendToUi("emotes_setCatalog", m.SerializeCatalog())
end

function m.SendToUi(action, data)
    if not ui.vueUi then
        return
    end

    local message = {
        action = action,
        data = data
    }

    ui.vueUi:SendMessage(message)
end

local function getWalkTitle(clipset)
    if not clipset then
        return nil
    end

    for key, value in pairs(CFG.Walks) do
        if value[1] == clipset then
            return key
        end
    end

    return nil
end

local function getExpressionTitle()
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey("facial_idle_anim")
    local animation = kvpKey and GetResourceKvpString(kvpKey)

    if not animation then
        return nil
    end

    for key, value in pairs(CFG.Expressions) do
        if value[2] == animation then
            return key
        end
    end

    return nil
end

local function serializeMenuState()
    local walkClipset, runClipset, sprintClipset, crouchClipset = m.GetWalkClipsets()
    local stopButton = GetControlInstructionalButton(2, GAME.GetControlHashBinding("cancel_emote"), true)

    return {
        favourites = m.GetFavouriteEmotes(),
        wheel = m.GetWheelEmotes(),
        presets = m.GetActivePresetEmotes(),
        idle = m.GetIdleEmote(),
        expression = getExpressionTitle(),
        gaits = {
            walk = getWalkTitle(walkClipset),
            run = getWalkTitle(runClipset),
            sprint = getWalkTitle(sprintClipset),
            crouch = getWalkTitle(crouchClipset)
        },
        weapons = m.GetWeaponStyleState(),
        unlockedStyles = m.GetUnlockedWeaponStyles(),
        unions = {
            balance = CPlayer.AccountGetShopTokens(),
            name = SEED.GetLocalizedShopTokenName()
        },
        stopKey = GAME.TranslateControlInstructionalButton(stopButton)
    }
end

function m.RefreshUiState()
    if not catalogSent and not m.isMenuOpen then
        return
    end

    m.SendToUi("emotes_setState", serializeMenuState())
end

local TUTORIAL_KVP_KEY <const> = "emotes_menu_tutorial"

local function showTutorialOnce()
    if GetResourceKvpInt(TUTORIAL_KVP_KEY) == 1 then
        return
    end

    m.SendToUi("emotes_tutorial")
end

function m.UiReceivers.emotes_tutorialSeen()
    SetResourceKvpInt(TUTORIAL_KVP_KEY, 1)
end

local isBlockingControls = false

local function blockControlsWhileOpen()
    if isBlockingControls then
        return
    end

    isBlockingControls = true

    m:Thread(function()
        while m.isMenuOpen do
            DisableAllControlActions(0)
            GAME.DisableAllAddonControlActions()

            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            EnableControlAction(0, rageE.Controls.INPUT_MOVE_LR, true)
            EnableControlAction(0, rageE.Controls.INPUT_MOVE_UD, true)

            Wait(0)
        end

        isBlockingControls = false
    end)
end

local function sendMenuVisible()
    local interfaceData = {
        action = "setInterfaceData",
        interfaceId = "emotes",
        data = {
            visible = m.isMenuOpen
        }
    }

    ui.vueUi:SendMessage(interfaceData)
end

local function sendPlayingEmote()
    local animation = m.GetCurrentAnimation()

    m.SendToUi("emotes_setPlaying", animation?.id)
end

local function openMenu()
    m.isMenuOpen = true
    ensureCatalogSent()
    m.RefreshUiState()

    ui.SetHudHiddenBy("emotes", true)
    ui.vueUi:Focus(true, true, "emotes")

    sendMenuVisible()
    sendPlayingEmote()
    showTutorialOnce()
    blockControlsWhileOpen()
end

function m.SetVisibleCategories(categories)
    m.SendToUi("emotes_setCategories", categories)
end

function m.ResetVisibleCategories()
    m.SendToUi("emotes_setCategories", nil)
end

local menuPed = nil

local function releaseMenuPed()
    if not menuPed then
        return
    end

    if m.GetEmotePedOverride() == menuPed then
        m.OverrideEmotePed(nil)
        m.ResetVisibleCategories()
    end

    menuPed = nil
end

local pauseMenu = Modules.Get("pausemenu")

local function stopWeaponStylePreview()
    if weapons and weapons.StopWeaponStylePreview then
        weapons.StopWeaponStylePreview()
    end
end

local function closeMenu()
    m.isMenuOpen = false
local catalogSent = false

function m.IsCatalogSent()
    return catalogSent
end

local function ensureCatalogSent()
    if catalogSent or not ui.vueUi then
        return
    end

    catalogSent = true
    m.SendToUi("emotes_setCatalog", m.SerializeCatalog())
end

    stopWeaponStylePreview()

    ui.SetHudHiddenBy("emotes", false)
    ui.vueUi:Unfocus("emotes")

    pauseMenu.SwallowEscape()

    releaseMenuPed()
    sendMenuVisible()

    if m.ReleaseLazyEmoteConfigs then
        m.ReleaseLazyEmoteConfigs()
    end
end

function m.ToggleUI(toggled)
    if not ui.vueUi then
        return
    end

    if toggled then
        openMenu()
    else
        closeMenu()
    end
end

local PED_MENU_CATEGORIES <const> = {
    "dances",
    "emotes",
    "poses"
}

local PED_CHECK_INTERVAL <const> = 250

function m.OpenEmotesMenuForPed(ped, playHandler, onClosed)
    if not DoesEntityExist(ped) or not ui.vueUi then
        return false
    end

    m.OverrideEmotePed(ped, playHandler)

    menuPed = ped

    m.SetVisibleCategories(PED_MENU_CATEGORIES)
    m.ToggleUI(true)

    m:Thread(function()
        while m.isMenuOpen and menuPed == ped and DoesEntityExist(ped) do
            Wait(PED_CHECK_INTERVAL)
        end

        if menuPed == ped then
            m.ToggleUI(false)
        end

        if onClosed then
            onClosed()
        end
    end)

    return true
end

function m.UiReceivers.emotes_stop()
    stopWeaponStylePreview()
    m.CancelEmote()
end

function m.UiReceivers.emotes_idle(data)
    m.ToggleIdleEmote(data.id)
end

function m.UiReceivers.emotes_preset(data)
    m.ToggleEmotePreset(data.id)
end

function m.UiReceivers.emotes_gait(data)
    m.StartWalk(data.id, data.gait)
end

function m.UiReceivers.emotes_gaitReset(data)
    m.ResetGait(data.gait)
end

function m.UiReceivers.emotes_expressionReset()
    m.StopEmoteExpression()
    m.RefreshUiState()

    GAME.Notification(i18n("emotes_expression_reset"))
end

function m.UiReceivers.emotes_place(data)
    if m.StartEmotePlacement(data.id) then
        m.ToggleUI(false)
    end
end

function m.UiReceivers.emotes_hideUI()
    m.ToggleUI(false)
end

ui:On("ready", function()
    catalogSent = false

    ui.vueUi:on("message", function(data, cb)
        local request = m.UiRequests[data.action]

        if request then
            request(data, cb)
            return
        end

        local receiver = m.UiReceivers[data.action]

        if not receiver then
            return
        end

        receiver(data)

        cb({})
    end)
end)

m:On("currentAnimationChanged", function()
    if m.isMenuOpen then
        sendPlayingEmote()
    end
end)

GAME.RegisterControl("emotes_menu", i18n("animations_menu"), "k"):on('pressed', function()
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    m.ToggleUI(true)
end)

function m.OpenMenu()
    if m.isMenuOpen or SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    m.ToggleUI(true)
end

SEED.On("gm:data:updated", function(target)
    if (target ~= "character" and target ~= "accountExtra:updated") or not m.isMenuOpen then
        return
    end

    m.RefreshUiState()
end)

if DEV then
    SEED.AddCommand("emotestuto", function()
        DeleteResourceKvp(TUTORIAL_KVP_KEY)

        GAME.Notification(i18n("emotes_tutorial_reset"))
    end, nil, { everyone = true })
end
