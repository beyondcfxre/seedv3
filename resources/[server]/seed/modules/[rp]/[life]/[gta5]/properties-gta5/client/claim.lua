--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local illegalEvents = Modules.Get("illegal-events-gta5")

local audio = Modules.Get('audio')

local ui = Modules.Get('ui')

local underAttackBlip = nil
local underAttackPulseBlip = nil
local underAttackProgressBar = nil
local noAttackersAt = 0

local function removeAttackCoords()
    if illegalEvents then
        illegalEvents.HideEventsUI(false)
    end

    if underAttackPulseBlip then
        if underAttackBlip then
            underAttackBlip:Remove()
        end

        underAttackPulseBlip:Remove()

        local _, routeCoords = GetGpsWaypointRouteEnd()
        if #(routeCoords - underAttackPulseBlip.Coords) <= 5.0 then
            ClearGpsPlayerWaypoint()
        end

        underAttackBlip = nil
        underAttackPulseBlip = nil
    end
end

local function showAttackInfos(coords, timeLeft, isAttacker)
    if illegalEvents then
        illegalEvents.HideEventsUI(true)
    end

    local missionTextMessage = isAttacker and i18n("property_attack_defend_position") or i18n("property_attack_eliminate_attackers")
    local maxDistanceFromDoor = CFG.AttackMaxDistanceFromDoor

    if not timeLeft then
        timeLeft = CFG.AttackDuration
    end

    SetNewWaypoint(coords.x, coords.y)

    if isAttacker then
        underAttackBlip = GAME.RegisterBlip(coords)
            :SetSprite(m.PropertyTypeBlips[m.PropertyType.LAB])
            :SetColour(CFG.AttackBlipColour)
            :SetName(m.PropertyTypeLabels[m.PropertyType.LAB])
            :Init()
    end

    underAttackPulseBlip = GAME.RegisterBlip(coords)
        :SetSprite(161)
        :SetColour(CFG.AttackBlipColour)
        :SetName(CFG.AttackBlipName)
        :SetScale(1.5)
        :Pulse()
        :Init()

    local getGameTimer = GetGameTimer
    local endTimer = getGameTimer() + (timeLeft * 1000)
    local remainingSeconds = endTimer - getGameTimer()
    local timeBar = GAME.TextTimerBar(i18n("timeleft"), Utils.FormatTimeToTimer(remainingSeconds))

    underAttackProgressBar = GAME.ProgressTimerBar(i18n("progress"), 'info')

    m:Thread(function()
        while underAttackPulseBlip do
            local noAttackers = GetGameTimer() - noAttackersAt < (CFG.AttackersCheckDelay * 1.1)
            GAME.MissionText(noAttackers and i18n('property_attack_no_attackers') or missionTextMessage)

            remainingSeconds = endTimer - getGameTimer()
            timeBar:Caption(Utils.FormatTimeToTimer(remainingSeconds))
            timeBar:Draw(14.0)

            underAttackProgressBar:Draw(28.0)

            DrawSphere(coords.x, coords.y, coords.z, maxDistanceFromDoor + 0.0, 200, 0, 0, 0.3)

            Wait(0)
        end
    end)
end

m:OnNet("propertyIsUnderAttack", function(coords, timeLeft, isAttacker)
    local message = isAttacker and i18n("property_attack_crew_attacking") or i18n("property_attack_lab_attacked")
    ui.ShowSplash(i18n("property_attack_title"), message, 5000)
    showAttackInfos(coords, timeLeft, isAttacker)
end)

m:OnNet("propertyAttackProgress", function(progress)
    if not underAttackProgressBar then
        return
    end

    underAttackProgressBar:Percentage(progress)
end)

m:OnNet("propertyAttackNoAttackers", function()
    noAttackersAt = GetGameTimer()
end)

m:OnNet("attackFailed", function()
    ui.ShowSplash(i18n("property_attack_failed_title"), i18n("property_attack_failed_desc"), 5000)
    removeAttackCoords()
end)

m:OnNet("defenseSucceed", function()
    ui.ShowSplash(i18n("property_defense_succeed_title"), i18n("property_defense_succeed_desc"), 5000)
    removeAttackCoords()
end)

m:OnNet("attackSucceed", function()
    ui.ShowSplash(i18n("property_attack_succeed_title"), i18n("property_attack_succeed_desc"), 5000)
    removeAttackCoords()
end)

m:OnNet("defenseFailed", function()
    ui.ShowSplash(i18n("property_defense_failed_title"), i18n("property_defense_failed_desc"), 5000)
    removeAttackCoords()
end)