--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local CFG = m:CFG()

local adminMod = Modules.Get("admin")

local mainMenu = SEED.Classes.xMenu("illegal_events_admin", i18n("illegal_events"), i18n("illegal_events_admin_subtitle"))
local eventMenu = SEED.Classes.xMenu("event", i18n("event"), i18n("illegal_events_admin_event_subtitle"))

local function runCommand(command, ...)
    ExecuteCommand(command:format(...))
    eventMenu:Show(false, true)
end

local function fillEventMenu(eventIndex, eventCfg, eventState)
    eventMenu:Reset()
    eventMenu:AddSeparator(eventCfg.label)

    eventMenu:AddButton(i18n("start")):SetIcon("play"):SetLocked(eventState ~= nil):on("buttonPress", function()
        runCommand("startevent %d", eventIndex)
    end)

    eventMenu:AddButton(i18n("stop")):SetIcon("circle-stop"):SetLocked(not (eventState and eventState.isRunning)):on("buttonPress", function()
        runCommand("stopevent %d", eventState.id)
    end)
end

local function fillMainMenu(eventStates)
    mainMenu:Reset()

    for eventIndex, eventCfg in ipairs(CFG.Events) do
        local eventState = eventStates[eventCfg.type]

        mainMenu:AddButton(eventCfg.label):SetIcon("calendar"):SetRightText(eventState and ("#%u ➤"):format(eventState.id) or "➤"):on("buttonPress", function()
            fillEventMenu(eventIndex, eventCfg, eventState)
            mainMenu:SwitchTo(eventMenu)
        end)
    end
end

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n("illegal_events")):SetRightText("➤"):SetIcon("calendar"):on("buttonPress", function()
        m:EmitServerCb("admin:getEventStates", function(eventStates)
            fillMainMenu(eventStates)
            adminMod.adminServerManagementMenu:SwitchTo(mainMenu)
        end)
    end)
end)
