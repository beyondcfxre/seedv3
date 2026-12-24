--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("dance-gta5")
local state = m.State

local FRONTEND_CONTROL <const> = 2
local MOVE_KEYS <const> = "~INPUT_MOVE_UP_ONLY~ ~INPUT_MOVE_LEFT_ONLY~ ~INPUT_MOVE_DOWN_ONLY~ ~INPUT_MOVE_RIGHT_ONLY~"

local context <const> = GAME.GetControl('context_primary')

local function remapScriptControls(text)
    return (text:gsub("~(INPUT_SCRIPT_[%w_]+)~", function(name)
        return "~" .. m.ScriptControlName(name) .. "~"
    end))
end

local function buildHelpText(kind, keyboard)
    if kind == "minimised" then
        return remapScriptControls(i18n("dance_help_minimised"))
    end

    local stopKey = keyboard and "~INPUT_cancel_emote~" or "~INPUT_context_primary~"
    local text = i18n("dance_help", i18n(m.Styles[state.danceStyle].label), i18n(m.Actions[state.actionIndex].label), stopKey)

    return (remapScriptControls(text):gsub("~INPUTGROUP_MOVE~", MOVE_KEYS))
end

function m.ReleaseHelp()
    state.help.kind, state.help.usingKeyboard = nil, nil
end

local function danceHelpTriggered(kind)
    local help = state.help
    local keyboard = IsUsingKeyboard(FRONTEND_CONTROL)
    local helpWasUp <const> = help.kind ~= nil

    help.kind, help.usingKeyboard = kind, keyboard

    SEED.HelpText(buildHelpText(kind, keyboard))

    if DEV and state.test then
        return state.test.pressed.stopDancing == true
    end

    local pressed <const> = context:JustPressed()

    return not keyboard and helpWasUp and pressed
end

function m.PlayerInputStopDancing(forceHelp)
    if not (state.haveStartedDance or forceHelp) then
        return false
    end

    return danceHelpTriggered(state.showMinimisedHelp and "minimised" or "controls")
end

function m.MaintainMinimisingControlsHelp()
    if m.ScriptJustPressed(rageE.Controls.INPUT_SCRIPT_PAD_LEFT) then
        state.showMinimisedHelp = not state.showMinimisedHelp
        state.showControls = not state.showMinimisedHelp
    end
end
