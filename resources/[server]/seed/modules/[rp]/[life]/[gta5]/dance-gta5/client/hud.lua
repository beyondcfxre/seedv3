--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local PLAYER_CONTROL <const> = 0
local METER_LERP_SPEED <const> = 6.0

local function call(method, ...)
    BeginScaleformMovieMethod(state.display.scaleform, method)

    for _, arg in ipairs({ ... }) do
        if type(arg) == "boolean" then
            ScaleformMovieMethodAddParamBool(arg)
        elseif math.type(arg) == "integer" then
            ScaleformMovieMethodAddParamInt(arg)
        else
            ScaleformMovieMethodAddParamFloat(arg)
        end
    end

    EndScaleformMovieMethod()
end

local function setMeter(value, allowRedMeter)
    call("SET_METER_IS_RED", allowRedMeter ~= false and value <= 0.25)
    call("SET_METER", value + 0.0)
end

function m.HudLoaded()
    if state.display.scaleform == 0 then
        state.display.scaleform = RequestScaleformMovie("DANCER")
    end

    return HasScaleformMovieLoaded(state.display.scaleform)
end

function m.GetMeterValueForLevel(level, signal)
    if level == m.Level.ONE or signal == 0.0 then
        return 0.0
    end

    if signal == 1.0 then
        return 1.0
    end

    local min, max = m.GetMinIntensityForLevel(level), m.GetMaxIntensityForLevel(level)

    return Utils.Math.LimitWithinRange((signal - min) / (max - min), 0.0, 1.0)
end

function m.ResetHud()
    state.display.meter = 0.0
    state.display.intensity = 0

    if state.display.scaleform ~= 0 and HasScaleformMovieLoaded(state.display.scaleform) then
        setMeter(0.0)
        call("SET_LEVEL", 0)
    end
end

function m.ShowHud()
    m.HudLoaded()
    state.display.usingKeyboard = nil
    m.ResetHud()
end

function m.HideHud()
    if state.display.scaleform ~= 0 then
        SetScaleformMovieAsNoLongerNeeded(state.display.scaleform)
        state.display.scaleform = 0
    end
end

function m.HudMusicBeat()
    call("MUSIC_BEAT")
end

function m.HudPlayerBeat(hit)
    call("PLAYER_BEAT", hit)
end

function m.HudPulseIcon()
    call("PULSE_ICON")
end

function m.SetHoldIcon(hold)
    call("SET_IS_LT_CONTROL", hold)
end

function m.FlashInput()
    call("FLASH_ICON")
end

local function interpDegrees(a, b, alpha)
    if math.abs(b - a) > 180 then
        if b > a then
            a = a + 360
        else
            b = b + 360
        end
    end

    local value = Utils.Math.Lerp(a, b, alpha)

    if value >= 0 and value <= 360 then
        return value
    end

    return math.fmod(value, 360)
end

function m.UpdateHud()
    local display = state.display
    local level = m.ConvertIntensitySignalToLevel(state.trueIntensity, false)

    if level ~= display.intensity then
        display.intensity = level
        call("SET_LEVEL", level)
    end

    local target = m.GetMeterValueForLevel(level, state.trueIntensity)

    display.meter = interpDegrees(360 * display.meter, 360 * target, METER_LERP_SPEED * GetFrameTime()) / 360.0
    setMeter(display.meter, state.allowRedMeter)

    local keyboard = IsUsingKeyboard(PLAYER_CONTROL)

    if keyboard ~= display.usingKeyboard then
        display.usingKeyboard = keyboard
        call("SET_IS_MOUSE_CONTROL", keyboard)
    end

    if not IsPauseMenuActive() then
        DrawScaleformMovieFullscreen(display.scaleform, 255, 255, 255, 0, 0)
    end
end

function m.MaintainMinimalDanceUi()
    if state.audio.beatThisFrame then
        m.HudMusicBeat()
    end

    m.UpdateHud()
end
