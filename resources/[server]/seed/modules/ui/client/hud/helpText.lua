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

local HELP_TEXT_TIMEOUT <const> = 250
local helpText, helpTextId, helpTextExpiresAt = nil, nil, nil

local helpTextIID = IID.NewFactory()

local CONTEXT_TOKEN_CONTROL <const> = { INPUT_CONTEXT = "context_primary", INPUT_PICKUP = "context_primary", INPUT_DETONATE = "context_secondary" }

local function getControlTokenAtom(name)
    local contextControl <const> = CONTEXT_TOKEN_CONTROL[name]

    if contextControl then
        return m.GetControlAtoms(contextControl)[1]
    end

    local registered <const> = GAME.FindControl(name:sub(7))

    if registered then
        return m.GetControlAtoms(registered)[1]
    end

    local control = rageE.Controls[name]

    return control and m.GetControlAtoms(control)[1] or nil
end

function m.ReplaceControlTokens(text)
    return (text:gsub("~(INPUT_[%w_]+)~", function(name)
        local atom <const> = getControlTokenAtom(name)

        if not atom then
            IO.Warn(("Unknown control token ~%s~, dropped"):format(name))
            return ""
        end

        if atom.mouse then
            return ("[mouse:%s]"):format(atom.mouse)
        end

        if atom.key then
            return ("[key:%s]"):format(atom.key)
        end

        return atom.pad and ("[pad:%s]"):format(atom.pad) or ""
    end))
end

function m.UpdateHelpText()
    if helpText and GetGameTimer() >= helpTextExpiresAt then
        helpText, helpTextId, helpTextExpiresAt = nil, nil, nil

        m.SendHud({ action = "hud_setTutorial" })
    end
end

function SEED.NewHelpTextId()
    return helpTextIID:NextId()
end

---@diagnostic disable-next-line: duplicate-set-field
function SEED.HelpText(msg, duration, _beep, id)
    helpTextExpiresAt = GetGameTimer() + (duration or HELP_TEXT_TIMEOUT)

    if msg ~= helpText or id ~= helpTextId then
        helpText, helpTextId = msg, id

        local text <const> = m.ReplaceControlTokens((msg:gsub("\n", "~n~")))

        m.SendHud({ action = "hud_setTutorial", tutorial = { text = text, id = id } })
    end
end
