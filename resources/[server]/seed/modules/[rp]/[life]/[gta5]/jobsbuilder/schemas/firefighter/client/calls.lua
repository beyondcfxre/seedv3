--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('firefighter')

local CFG = s:Get('cfg')

local ALARM_TRIGGER_RADIUS <const> = 90.0

local govTerritories = Modules.Get('gov-territories')

local audio = Modules.Get('audio')

local ALARM_LIGHT <const> = {
    color = { r = 255, g = 20, b = 20 },
    rotationSpeed = 200.0,
    tilt = -0.1,
    distance = 45.0,
    brightness = 45.0,
    radius = 2.0,
    falloff = 10.0,
    sweepRadius = 2.5,
    glowRange = 22.0,
    glowIntensity = 30.0
}

s.waitingCalls = {}

local alarmRunning = false

local function runStationAlarm()
    if alarmRunning then
        return
    end

    local stations = m.JobFirefighter.CollectAlarmStations()
    if #stations == 0 then
        return
    end

    alarmRunning = true

    m:Thread(function()
        local alarmCfg = CFG.Alarm
        local light = ALARM_LIGHT
        local soundUrl = m:GetCfxNuiPath('schemas/firefighter/sounds/barracks-alarm.ogg')

        local sounds = {}
        for i = 1, #stations do
            sounds[i] = audio.PlaySound(nil, soundUrl, E.SoundTypes.EFFECT, stations[i], {
                volume = 0.6,
                distance = 60.0,
                spatial = true,
                loop = true,
            })
        end

        local alarmEndsAt = GetGameTimer() + alarmCfg.duration
        while GetGameTimer() < alarmEndsAt do
            local now = GetGameTimer()
            local playerCoords = CPlayer().Coords

            local angle = math.rad((now * light.rotationSpeed / 1000.0) % 360.0)
            local dirX, dirY = math.cos(angle), math.sin(angle)
            local pulse = 0.75 + 0.25 * math.abs(math.sin(now / 140.0))

            for i = 1, #stations do
                local pos = stations[i]
                if #(playerCoords - pos) <= ALARM_TRIGGER_RADIUS then
                    DrawSpotLight(
                        pos.x, pos.y, pos.z,
                        dirX, dirY, light.tilt,
                        light.color.r, light.color.g, light.color.b,
                        light.distance, light.brightness * pulse, 0.0,
                        light.radius, light.falloff
                    )

                    DrawLightWithRange(
                        pos.x + dirX * light.sweepRadius,
                        pos.y + dirY * light.sweepRadius,
                        pos.z,
                        light.color.r, light.color.g, light.color.b,
                        light.glowRange, light.glowIntensity * pulse
                    )
                end
            end

            Wait(0)
        end

        for i = 1, #sounds do
            if sounds[i] then
                sounds[i]:Destroy()
            end
        end

        alarmRunning = false
    end)
end

local activeBlip = nil
local activeBlipFireEventId = nil

local function clearBlip()
    if activeBlip then
        activeBlip:Destroy()
        activeBlip = nil
        activeBlipFireEventId = nil
    end
end

function s.SetFireRoute(call)
    clearBlip()
    activeBlipFireEventId = call.fireEventId
    activeBlip = GAME.RegisterBlip(call.coords)
        :SetName(call.label)
        :SetSprite(436)
        :SetScale(1.0)
        :SetColour(1)
        :SetRoute(true)
        :SetRouteColour(1)
        :Pulse()
        :Init()
end

local function removeWaitingCall(fireEventId)
    if activeBlipFireEventId == fireEventId then
        clearBlip()
    end

    for i = 1, #s.waitingCalls do
        if s.waitingCalls[i].fireEventId == fireEventId then
            table.remove(s.waitingCalls, i)
            if s.callMenu and s.callMenu:IsVisible() then
                s.OpenCallMenu(s.lastJob)
            end
            return
        end
    end
end

m:OnNet('firefighter:updateCalls', function(calls)
    table.wipe(s.waitingCalls)
    for i = 1, #calls do
        calls[i].territory = govTerritories.GetGovTerritoryFromCoords(calls[i].coords)
        s.waitingCalls[i] = calls[i]
    end
end)

m:OnNet('firefighter:newCall', function(call)
    call.territory = govTerritories.GetGovTerritoryFromCoords(call.coords)
    s.waitingCalls[#s.waitingCalls + 1] = call

    runStationAlarm()

    if not s.IsCallActivated() then
        return
    end

    GAME.AdvancedNotification(i18n('firefighters'), i18nU('message'), i18n('firefighter_new_fire', call.label), 'CHAR_CALL911', 1)
    if s.callMenu and s.callMenu:IsVisible() then
        s.OpenCallMenu(s.lastJob)
    end
end)

m:OnNet('firefighter:callEnded', function(fireEventId)
    removeWaitingCall(fireEventId)
end)
