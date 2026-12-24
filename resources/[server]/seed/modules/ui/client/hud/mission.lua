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

local MISSION_TEXT_TIMEOUT <const> = 250
local missionText, missionStepsKey, missionTextExpiresAt = nil, nil, nil

function SEED.MissionText(msg, duration, steps, currentStep, endsAt, progress)
    missionTextExpiresAt = GetGameTimer() + (duration or MISSION_TEXT_TIMEOUT)

    local progressKey <const> = progress and (progress.total and ("%d/%d"):format(progress.current, progress.total) or progress.endsAt) or ""
    local stepsKey <const> = ("%s#%d#%s#%s"):format(steps and table.concat(steps, "\n") or "", currentStep or 1, endsAt or "", progressKey)

    if msg ~= missionText or stepsKey ~= missionStepsKey then
        missionText, missionStepsKey = msg, stepsKey

        local richSteps

        if steps then
            richSteps = {}

            for i = 1, #steps do
                richSteps[i] = m.ReplaceControlTokens(steps[i])
            end
        end

        local timeLeft <const> = endsAt and math.max(0, endsAt - GetGameTimer())
        local progressData = nil

        if progress and progress.total then
            progressData = { current = progress.current, total = progress.total, items = progress.items }
        elseif progress then
            progressData = { duration = progress.endsAt - progress.startedAt, timeLeft = math.max(0, progress.endsAt - GetGameTimer()) }
        end

        m.SendHud({ action = "hud_setMission", mission = { objective = m.ReplaceControlTokens(msg), steps = richSteps, currentStep = currentStep, timeLeft = timeLeft, progress = progressData } })
    end
end

function SEED.ClearMissionText()
    if not missionText then
        return
    end

    missionText, missionStepsKey, missionTextExpiresAt = nil, nil, nil

    m.SendHud({ action = "hud_setMission" })
end

function m.UpdateMissionText()
    if missionText and GetGameTimer() >= missionTextExpiresAt then
        SEED.ClearMissionText()
    end
end

if DEV then
    local devMissionShown = false

    SEED.AddCommand("mission", function(_, args)
        devMissionShown = #args > 0 or not devMissionShown

        if not devMissionShown then
            GAME.ClearMissionText()
            return
        end

        GAME.MissionText(#args > 0 and table.concat(args, " ")
            or "Allez à **Paleto Bay** et montez dans une ##Ambulance##.\nFaites monter des patients en appuyant sur [key:G]", 10 * 60000)
    end, {
        help = "Affiche une mission dans le HUD, sans argument la bascule.",
        params = {
            { name = "objectif", help = "Objectif de la mission", optional = true, spaced = true }
        }
    }, { everyone = true })
end
