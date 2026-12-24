--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local OUTSIDE_COLOUR <const> = 33
local INSIDE_COLOUR <const> = 43

local event = m.GetEventFactory(m.AutoEventType.KOTH)

local checkpointHandle

local isEventActive, isInKothZone = false, false

local scoreboard = {}

local STEPS <const> = {
    i18n("illegal_events_koth_step_enter"),
    i18n("illegal_events_koth_step_hold"),
}

local function setupKothZone(centerCoords, radius)
    m.SetObjectiveBlip(centerCoords, 674, OUTSIDE_COLOUR, i18n("illegal_events_koth_zone"), true)

    local pulseBlip <const> = GAME.RegisterBlip(centerCoords)
        :SetSprite(161)
        :SetName(i18n("illegal_events_koth_zone"))
        :SetColour(OUTSIDE_COLOUR)
        :SetScale(1.5)
        :Pulse()
        :Init()

    checkpointHandle = CreateCheckpoint(47, centerCoords.x, centerCoords.y, centerCoords.z, centerCoords.x, centerCoords.y, centerCoords.z, radius, 255, 222, 130, 120, 0)

    m.SetMissionBlip(2, pulseBlip)

    m:Thread(function()
        while isEventActive do
            local dst <const> = #(CPlayer().Coords - centerCoords)
            if not isInKothZone and dst <= (radius / 2) then
                event:EmitServer("setInZone", true)
                isInKothZone = true
                m.SetMissionText(i18n("illegal_events_koth_stay"), true, STEPS, 2)
                m.GetMissionBlip(1):SetColour(INSIDE_COLOUR)
                m.GetMissionBlip(2):SetColour(INSIDE_COLOUR)
            elseif isInKothZone and dst > radius / 2 then
                event:EmitServer("setInZone", false)
                isInKothZone = false
                m.SetMissionText(i18n("illegal_events_koth_return"), true, STEPS, 2)
                m.GetMissionBlip(1):SetColour(OUTSIDE_COLOUR)
                m.GetMissionBlip(2):SetColour(OUTSIDE_COLOUR)
            end
            Wait(0)
        end
    end)
end

local RANK_TONES <const> = { 'gold', 'silver', 'bronze' }
local MAX_ROWS <const> = 4
local FIRST_ROW_POSITION <const> = 14.0
local ROW_SPACING <const> = 10.0

local function createScoreboardThread()
    local bars = {}
    for i = 1, MAX_ROWS do
        bars[i] = GAME.TextTimerBar("", "")
    end

    m:Thread(function()
        while isEventActive do
            local rows <const> = math.min(#scoreboard, MAX_ROWS)

            for i = 1, rows do
                local entry <const> = scoreboard[i]
                local bar <const> = bars[i]

                bar:Label(("#%d %s"):format(entry.rank, entry.label or "N/A"))
                bar:Caption(("%i pts"):format(entry.score))
                bar:Color(RANK_TONES[entry.rank] or 'default')
                bar:Draw(FIRST_ROW_POSITION + (rows - i) * ROW_SPACING)
            end

            Wait(0)
        end
    end)
end

event:on("started", function()
    isEventActive = true
    scoreboard = {}
    local data <const> = event:GetCurrentEventData()
    m.SetMissionText(i18n("illegal_events_koth_enter"), false, STEPS, 1)
    createScoreboardThread()
    setupKothZone(data.center, data.radius)
end)

event:on("stopped", function()
    isEventActive = false
    DeleteCheckpoint(checkpointHandle)
end)

event:OnClient("updateScoreboard", function(newScoreboard)
    scoreboard = newScoreboard
end)
