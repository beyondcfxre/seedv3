--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

local PHASES <const> = {
    {
        name = "cpr_intro",
        rescuer = "mini@cpr@char_a@cpr_def",
        patient = "mini@cpr@char_b@cpr_def",
        flag = rageE.AF.HOLD_LAST_FRAME
    },
    {
        name = "cpr_pumpchest",
        rescuer = "mini@cpr@char_a@cpr_str",
        patient = "mini@cpr@char_b@cpr_str",
        flag = rageE.AF.LOOPING
    },
    {
        name = "cpr_success",
        rescuer = "mini@cpr@char_a@cpr_str",
        patient = "mini@cpr@char_b@cpr_str",
        flag = rageE.AF.HOLD_LAST_FRAME,
        duration = 26000
    }
}

local INTRO <const> = PHASES[1]

local pumpEnded = false

local Cpr = {}

function Cpr.RequestDicts()
    local frees = {}

    for i = 1, #PHASES do
        frees[#frees + 1] = GAME.RequestAnimDict(PHASES[i].rescuer)
        frees[#frees + 1] = GAME.RequestAnimDict(PHASES[i].patient)
    end

    return function()
        for i = 1, #frees do
            frees[i]()
        end
    end
end

function Cpr.GetSceneOrigin(patientPed)
    local coords = GetEntityCoords(patientPed)
    local foundGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
    local startRot = GetAnimInitialOffsetRotation(INTRO.patient, INTRO.name, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2)
    local heading = GetEntityHeading(patientPed) - startRot.z
    local startPos = GetAnimInitialOffsetPosition(INTRO.patient, INTRO.name, 0.0, 0.0, 0.0, 0.0, 0.0, heading, 0.0, 2)

    return vector4(coords.x - startPos.x, coords.y - startPos.y, foundGround and groundZ or coords.z - 1.0, heading)
end

local function play(ped, role, phase, origin, extraFlags)
    TaskPlayAnimAdvanced(ped, phase[role], phase.name, origin.x, origin.y, origin.z, 0.0, 0.0, origin.w, 8.0, 8.0, -1,
        phase.flag | rageE.AF.OVERRIDE_PHYSICS | (extraFlags or 0), 0.0, 0, 0)
end

function Cpr.IsPlayingIntro(ped, role)
    return IsEntityPlayingAnim(ped, INTRO[role], INTRO.name, 3)
end

function Cpr.WalkToStart(ped, origin)
    local pos = GetAnimInitialOffsetPosition(INTRO.rescuer, INTRO.name, origin.x, origin.y, origin.z, 0.0, 0.0, origin.w, 0.0, 2)
    local rot = GetAnimInitialOffsetRotation(INTRO.rescuer, INTRO.name, origin.x, origin.y, origin.z, 0.0, 0.0, origin.w, 0.0, 2)
    local timeout = GetGameTimer() + 15000

    TaskGoStraightToCoord(ped, pos.x, pos.y, pos.z, 1.0, 15000, rot.z, 0.0)
    Wait(0)

    while GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and GetGameTimer() < timeout do
        Wait(0)
    end
end

function Cpr.HoldIntro(patientPed, origin)
    local timeout = GetGameTimer() + 1000

    while not Cpr.IsPlayingIntro(patientPed, "patient") and GetGameTimer() < timeout do
        play(patientPed, "patient", INTRO, origin, rageE.AF.FORCE_START)

        Wait(0)
    end

    SetEntityAnimSpeed(patientPed, INTRO.patient, INTRO.name, 0.0)
end

function Cpr.EndPump()
    pumpEnded = true
end

function Cpr.Run(peds, origin, pumpDuration, onPumpStart, onPumpEnd)
    local running = true

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, true)

    m:Thread(function()
        while running do
            GAME.DisableAllAddonControlActions()

            Wait(0)
        end
    end)

    for i = 1, #PHASES do
        local phase = PHASES[i]

        for role, ped in pairs(peds) do
            play(ped, role, phase, origin)
        end

        if phase.flag & rageE.AF.LOOPING ~= 0 then
            pumpEnded = false

            if onPumpStart then
                onPumpStart()
            end

            local pumpEnd = GetGameTimer() + pumpDuration
            local rescuer = peds.rescuer

            Wait(0)

            while not pumpEnded and GetGameTimer() < pumpEnd and not (rescuer and not IsEntityPlayingAnim(rescuer, phase.rescuer, phase.name, 3)) do
                Wait(0)
            end

            if onPumpEnd then
                onPumpEnd()
            end
        else
            Wait(phase.duration or math.floor(math.max(GetAnimDuration(phase.rescuer, phase.name), GetAnimDuration(phase.patient, phase.name)) * 1000))
        end
    end

    running = false

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
end

s.Cpr = Cpr
