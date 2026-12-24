--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-doctors-gta5")

local jobsbuilder = Modules.Get("jobsbuilder")

local function getBodyNearDoctor(doctorCoords)
    local bodyPlayerId, bodyDistance = SEED.GetClosestPlayer(doctorCoords, nil, function(playerId)
        return IsPlayerDead(playerId)
    end)

    if bodyPlayerId == -1 or bodyDistance > 5.0 then
        return nil
    end

    return bodyPlayerId
end

local function playCprScene(medicPed, cprPumpDuration)
    local cpr = jobsbuilder.Schema("ambulance").Cpr

    local medicNetId = NetworkGetNetworkIdFromEntity(medicPed)
    SetNetworkIdCanMigrate(medicNetId, false)
    SetBlockingOfNonTemporaryEvents(medicPed, true)
    SetEntityInvincible(medicPed, true)
    SetPedCanBeTargetted(medicPed, false)
    SetPedCanRagdoll(medicPed, false)

    local patientPed = PlayerPedId()
    local freeDicts = cpr.RequestDicts()
    local origin = cpr.GetSceneOrigin(patientPed)

    cpr.HoldIntro(patientPed, origin)
    cpr.WalkToStart(medicPed, origin)
    cpr.Run({ rescuer = medicPed, patient = patientPed }, origin, cprPumpDuration)

    freeDicts()
    ClearPedTasksImmediately(patientPed)
    TaskWanderStandard(medicPed, 10.0, 10)
    SetNetworkIdCanMigrate(medicNetId, true)
end

AddStateBagChangeHandler("illegalDoctorCpr", nil, function(bagName, _, value)
    if not value or value.patientServerId ~= GetPlayerServerId(PlayerId()) then
        return
    end

    local medicPed = GetEntityFromStateBagName(bagName)
    local timeout = GetGameTimer() + 5000

    while medicPed == 0 and GetGameTimer() < timeout do
        Wait(0)
        medicPed = GetEntityFromStateBagName(bagName)
    end

    if medicPed == 0 then
        m:EmitServer("cprDone")

        return
    end

    local controlTimeout = GetGameTimer() + 20000
    while NetworkGetEntityOwner(medicPed) ~= PlayerId() and GetGameTimer() < controlTimeout do
        Wait(0)
    end

    playCprScene(medicPed, value.cprPumpDuration)

    m:EmitServer("cprDone")
end)

function m.OpenDoctorMenu(doctor)
    local menu = SEED.Classes.xMenu("illegal_doctor", i18n("illegal_doctor"), i18n("illegal_doctor_subtitle"), true, true)

    local playerPed = PlayerPedId()
    local isFullHealth = GetEntityHealth(playerPed) >= GetEntityMaxHealth(playerPed)

    menu:AddButton(i18n("illegal_doctor_heal"))
        :SetIcon("syringe")
        :SetRightText(SEED.LocalizeCurrency(doctor.healPrice, "black_cash", true))
        :SetDescription(isFullHealth and i18n(m.ErrorsMessage[m.ERRORS.ALREADY_FULL_HEALTH]) or nil)
        :SetLocked(isFullHealth)
        :on("buttonPress", function()
            m:EmitServerCb("heal", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.ErrorsMessage[errorCode]))
                    return
                end

                GAME.Notification(i18n("illegal_doctor_healed"))
                menu:Show(false)
            end, doctor.id)
        end)

    local bodyPlayerId = getBodyNearDoctor(doctor.npc.coords)

    local reviveButton = menu:AddButton(i18n("illegal_doctor_revive"))
    reviveButton:SetIcon("heart-pulse")
    reviveButton:SetRightText(SEED.LocalizeCurrency(doctor.revivePrice, "black_cash", true))

    if not bodyPlayerId then
        reviveButton:SetDescription(i18n(m.ErrorsMessage[m.ERRORS.NO_BODY_NEARBY]))
        reviveButton:SetLocked(true)
    elseif GetEntityAttachedTo(GetPlayerPed(bodyPlayerId)) ~= 0 then
        reviveButton:SetDescription(i18n(m.ErrorsMessage[m.ERRORS.BODY_CARRIED]))
        reviveButton:SetLocked(true)
    else
        reviveButton:on("buttonPress", function()
            m:EmitServerCb("revive", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.ErrorsMessage[errorCode]))
                    return
                end

                menu:Show(false)
            end, doctor.id, GetPlayerServerId(bodyPlayerId))
        end)
    end

    menu:on("close", function()
        doctor.npc:SetFocused(false)
    end)

    doctor.npc:SetFocused(true)
    menu:Show(true)
end
