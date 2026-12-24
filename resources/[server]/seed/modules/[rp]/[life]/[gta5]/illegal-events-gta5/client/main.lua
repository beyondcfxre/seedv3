--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local ui = Modules.Get("ui")

m.currentAutoEventFactory = nil

m.NOTIFICATION_DURATION = 15 * 1000
m.currentAutoEventId = nil
m.hideUI = false

m:OnNet("notify", function(message)
    SEED.Notification(message, nil, nil, nil, nil, m.NOTIFICATION_DURATION)
    SEED.PlayUiSound("notify")
end)

m:OnNet("setCurrentEvent", function(eventType, autoEventId, data)
    local eventFactory = m.GetEventFactory(eventType)
    if not eventFactory then
        return
    end

    m.currentAutoEventFactory = eventFactory
    m.currentAutoEventId = autoEventId
    PlaySoundFrontend(-1, "Event_Start_Text", "GTAO_FM_Events_Soundset")
    ui.ShowSplash(i18n("event"), ("~y~%s"):format(eventFactory.label), 5000)
    
    m.eventEndsAt = GetGameTimer() + eventFactory.duration

    eventFactory:SetCurrentEvent(autoEventId, data)
    eventFactory:emitSync("started")
end)

m:OnNet("clearCurrentEvent", function()
    local eventFactory = m.currentAutoEventFactory
    if eventFactory then
        eventFactory:emitSync("stopped")
    end

    m.currentAutoEventFactory = nil
    m.currentAutoEventId = nil

    m.SetMissionText(nil)
    m.ClearAllMissionBlips()
    m.ClearAllMissionZones()
end)