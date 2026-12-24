--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("armories-gta5")

local TARGET_MODEL <const> = `gr_prop_gr_target_04a`
local SESSION_DURATION <const> = 1000 * 60
local COUNTDOWN_DURATION <const> = 1000 * 5
local ABANDON_DISTANCE <const> = 15.0

local isTraining = false
local targetsHit = 0
local currentTargetEntity

local function startTraining(range)
    isTraining = true
    targetsHit = 0

    m:Thread(function()
        PlaySound(-1, "5s_To_Event_Start_Countdown", "GTAO_FM_Events_Soundset")

        local startAt <const> = GetGameTimer() + COUNTDOWN_DURATION
        while GetGameTimer() < startAt do
            GAME.MissionText(i18n("armories_training_starts_in", math.floor((startAt - GetGameTimer()) / 1000)))
            Wait(0)
        end

        local stopAt <const> = GetGameTimer() + SESSION_DURATION

        m:Thread(function()
            while isTraining do
                local randomPosition <const> = range.possibleTargets[math.random(#range.possibleTargets)]
                currentTargetEntity = GAME.SpawnObject(TARGET_MODEL, randomPosition, false)
                FreezeEntityPosition(currentTargetEntity, false)
                SetEntityDynamic(currentTargetEntity, true)

                while isTraining and currentTargetEntity do
                    if #(GetEntityCoords(currentTargetEntity) - randomPosition) > 0.5 then
                        DeleteObject(currentTargetEntity)
                        currentTargetEntity = nil
                        targetsHit = targetsHit + 1
                        PlaySound(-1, "Kill_List_Counter", "GTAO_FM_Events_Soundset")
                    end

                    Wait(0)
                end
            end

            if currentTargetEntity then
                DeleteObject(currentTargetEntity)
                currentTargetEntity = nil
            end
        end)

        while isTraining do
            if GetGameTimer() >= stopAt then
                isTraining = false
                GAME.Notification(i18n("armories_training_over"))
                break
            end

            if #(CPlayer().Coords - range.npc.coords.xyz) > ABANDON_DISTANCE then
                isTraining = false
                GAME.Notification(i18n("armories_training_abandoned"))
                break
            end

            local remainingSeconds = math.floor((stopAt - GetGameTimer()) / 1000)
            GAME.MissionText(i18n("armories_training_progress", targetsHit, remainingSeconds <= 10 and "~r~" or "~y~", remainingSeconds))

            Wait(0)
        end

        GAME.Notification(i18n("armories_training_total", targetsHit))
        range.npc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
        PlaySound(-1, "Event_Message_Purple", "GTAO_FM_Events_Soundset")
    end)
end

function m.OpenTrainingMenu(range)
    if #range.possibleTargets == 0 then
        GAME.Notification(i18n("armories_training_no_targets"))
        return
    end

    range.npc:OpenFocusedMenu(i18n("training_range"), function(menu)
        menu:AddButton(i18n("armories_training_start"), i18n("armories_training_start_desc")):SetIcon("play"):on("buttonPress", function()
            if isTraining then
                range.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                GAME.Notification(i18n("armories_training_already"))
                return
            end

            startTraining(range)
            GAME.Notification(i18n("armories_training_started"))
            menu:Show(false)
        end)
    end, nil, true)
end