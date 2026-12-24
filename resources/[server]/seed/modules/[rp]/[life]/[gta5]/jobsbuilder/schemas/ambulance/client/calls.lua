--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

local govTerritories = Modules.Get('gov-territories')

s.waitingCalls = {}

local blipRoute, activeCall

local function clearRoute()
    if blipRoute then
        blipRoute:Destroy()
        blipRoute = nil
    end
end

local function updateRoute(coords)
    clearRoute()
    blipRoute = GAME.RegisterBlip(coords)
        :SetName(i18n('medical_call_blip_name'))
        :SetSprite(280)
        :SetScale(1.0)
        :SetColour(35)
        :SetRoute(true)
        :SetRouteColour(1)
        :Pulse()
        :Init()
end

local function monitorDistance(call)
    activeCall = call
    m:Thread(function()
        local player = CPlayer()
        local coords = call.coords

        local distance
        while activeCall == call do
            distance = #(player.Coords - coords)

            if distance < 10.0 then
                break
            end
            Wait(1000)
        end

        if activeCall == call then
            activeCall = nil
            clearRoute()
        end
    end)
end

function s.HasActiveRoute()
    return activeCall ~= nil
end

function s.CancelRoute()
    activeCall = nil
    clearRoute()
end

local function removeWaitingCall(phoneNumber)
    for i = 1, #s.waitingCalls do
        local waitingCall = s.waitingCalls[i]

        if waitingCall.phoneNumber == phoneNumber then
            table.remove(s.waitingCalls, i)

            if s.callMenu:IsVisible() then
                s.OpenCallMenu(s.lastJob, s.callMenu.index)
            end

            return waitingCall
        end
    end

    return false
end

m:OnNet('ambulance:updateCalls', function(calls)
    table.wipe(s.waitingCalls)

    for i = 1, #calls do
        calls[i].territory = govTerritories.GetGovTerritoryFromCoords(calls[i].coords)
        s.waitingCalls[i] = calls[i]
    end
end)

m:OnNet("ambulance:newCall", function(phoneNumber, coords, emitTime)
    local call = {
        phoneNumber = phoneNumber,
        coords = coords,
        emitTime = emitTime,
        territory = govTerritories.GetGovTerritoryFromCoords(coords)
    }

    s.waitingCalls[#s.waitingCalls + 1] = call

    if not s.IsCallActivated() or not s.IsCallInSelectedTerritory(call) then return end

    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU("new_call", phoneNumber), 'CHAR_CALL911', 1)
    if s.callMenu:IsVisible() then
        s.OpenCallMenu(s.lastJob, s.callMenu.index)
    end
end)

m:OnNet('ambulance:yourCallTaken', function()
    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), i18nU("took_call"), 'CHAR_CALL911', 1)
end)

m:OnNet('ambulance:callTaken', function(phoneNumber, from)
    local waitingCall = removeWaitingCall(phoneNumber)

    if not s.IsCallActivated() then return end

    local message = nil
    if from.id == CPlayer().ServerID then
        message = i18nU("you_took_call_job", phoneNumber)
        updateRoute(waitingCall.coords)
        monitorDistance(waitingCall)
    else
        if waitingCall and not s.IsCallInSelectedTerritory(waitingCall) then return end

        message = i18nU("took_call_job", from.name, phoneNumber)
        if s.callMenu:IsVisible() then
            s.OpenCallMenu(s.lastJob, s.callMenu.index)
        end
    end

    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), message, 'CHAR_CALL911', 1)
end)

m:OnNet("ambulance:callRejected", function(phoneNumber, from)
    local message = nil
    local removed = removeWaitingCall(phoneNumber)

    if not from or not removed or not s.IsCallActivated() then return end

    if from.id == CPlayer().ServerID then
        message = i18nU("you_refused_call_job", phoneNumber)
    else
        if not s.IsCallInSelectedTerritory(removed) then return end

        message = i18nU("refused_call_job", from.name, phoneNumber)
        if s.callMenu:IsVisible() then
            s.OpenCallMenu(s.lastJob, s.callMenu.index)
        end
    end

    GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), message, 'CHAR_CALL911', 1)
end)