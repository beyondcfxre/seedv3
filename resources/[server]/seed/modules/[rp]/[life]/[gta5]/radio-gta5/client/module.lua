--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')
local CFG = m:CFG()

local voice = Modules.Get('voice')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get("pausemenu")

local CONTROLS <const> = rageE.Controls

local WITH_CURSOR <const> = {
    CONTROLS.INPUT_LOOK_LR,
    CONTROLS.INPUT_LOOK_UD,
    CONTROLS.INPUT_MP_TEXT_CHAT_ALL,
    CONTROLS.INPUT_WEAPON_WHEEL_NEXT,
    CONTROLS.INPUT_WEAPON_WHEEL_PREV,
    CONTROLS.INPUT_SELECT_NEXT_WEAPON,
    CONTROLS.INPUT_SELECT_PREV_WEAPON,
    CONTROLS.INPUT_SELECT_WEAPON,
    CONTROLS.INPUT_ACCURATE_AIM,
    CONTROLS.INPUT_VEH_SELECT_NEXT_WEAPON,
    CONTROLS.INPUT_VEH_FLY_SELECT_NEXT_WEAPON,
    CONTROLS.INPUT_CELLPHONE_SCROLL_FORWARD,
    CONTROLS.INPUT_CELLPHONE_SCROLL_BACKWARD,
    CONTROLS.INPUT_FRONTEND_RIGHT_AXIS_Y,
    CONTROLS.INPUT_CURSOR_SCROLL_UP,
    CONTROLS.INPUT_CURSOR_SCROLL_DOWN,
    CONTROLS.INPUT_PREV_WEAPON,
    CONTROLS.INPUT_NEXT_WEAPON,
    CONTROLS.INPUT_VEH_RADIO_WHEEL,
}

local function handleControls()
    DisableControlAction(0, CONTROLS.INPUT_ATTACK, true)

    if IsNuiFocused() then
        for i = 1, #WITH_CURSOR do
            DisableControlAction(0, WITH_CURSOR[i], true)
        end
    end

    if ui.vueUi and ui.vueUi.focusOwner == 'radio' and not IsUsingKeyboard(0) then
        GAME.KeepPadForMovingOnly()
    end

    DisableControlAction(0, CONTROLS.INPUT_AIM, true)
    DisableControlAction(0, CONTROLS.INPUT_MELEE_ATTACK_LIGHT, true)
    DisableControlAction(0, CONTROLS.INPUT_ATTACK2, true)

    DisablePlayerFiring(CPlayer().ID, true)

    pauseMenu.CaptureEscape()

    if IsDisabledControlJustReleased(0, CONTROLS.INPUT_FRONTEND_PAUSE_ALTERNATE) then
        m:Emit("escape")
    end
end

local function handleAnimStops()
    local ped <const> = CPlayer().Ped
    local holding <const> = IsEntityPlayingAnim(ped, m.currentAnim.dict, m.currentAnim.anim, 1)

    if voice.IsRadioTalkAnimPlaying() then
        if holding then
            StopAnimTask(ped, m.currentAnim.dict, m.currentAnim.anim, -4.0)
        end

        return
    end

    if not voice.IsRadioTargetsActive() and not holding then
        m.StartRadioAnim()
    end
end

function m.StartRadioLoop()
    m:Thread(function()
        while m.isOpen do
            handleControls()

            if m.currentAnim then
                handleAnimStops()
            end

            Wait(0)
        end
    end)
end

local animationFlag <const> = rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY | rageE.AnimationFlags.HOLD_LAST_FRAME | rageE.AnimationFlags.HIDE_WEAPON
function m.StartRadioAnim()
    local player = CPlayer()
    local inVehicle = player.InVehicle

    local animations = CFG.Animations
    local dict = not inVehicle and animations.baseDict or animations.vehicleDict
    local anim = not inVehicle and animations.baseAnim or animations.vehicleAnim

    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(player.Ped, dict, anim, 8.0, 4.0, -1, animationFlag, 0.0, false, false, false)
    freeAnimDict()

    m.currentAnim = { dict = dict, anim = anim }
end

function m.GetRadioFavorites()
    local unparsedRadioFavorites = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(m.radioFavoritesKvp))

    if unparsedRadioFavorites then
        local favoritesList = json.decode(unparsedRadioFavorites) or {}

        for i = 1, #favoritesList do
            favoritesList[i] = tostring(favoritesList[i])
        end

        table.sort(favoritesList)

        return favoritesList
    end

    return {}
end
