--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('atm-robbery-gta5')
local CFG = m:CFG()

local banking = Modules.Get('banking-gta5')

local ui = Modules.Get('ui')

local jobsbuilder = Modules.Get('jobsbuilder')

local MAX_VEH_KM_PER_HOUR_TO_SYNC <const> = 15.0
local MAX_ATM_DISTANCE_FROM_PLAYER_TO_SYNC <const> = 5.0

m.currentAtmObject = nil
m.currentDrillObject = nil

m:On('drillingDone', function(success)
    if success and m.currentAtmObject and DoesEntityExist(m.currentAtmObject) then
        PlaySoundFromEntity(-1, 'Beep_Green', m.currentAtmObject, 'DLC_HEIST_HACKING_SNAKE_SOUNDS', false, 0)
    end

    m.currentAtmObject = nil
    m.currentDrillObject = nil

    m:EmitServer('atmRobbingDone', success)

    m.DestroyCam()

    local playerPed = CPlayer().Ped

    ClearPedTasks(playerPed)
    FreezeEntityPosition(playerPed, false)
    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
end)

SEED.On('playerDied', function()
    m.CloseDrillScaleform()
end)

m:OnNet('reset', function()
    m.CloseDrillScaleform()
    m.StopAtmBrokenParticles()
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `atm_drill` then return end

    local drillObjectHandle = netAttachedEntity.handle
    if netAttachedEntity.toPlayerServerId == CPlayer().ServerID then
        m.currentDrillObject = drillObjectHandle
    end

    m.StartDrillParticles(drillObjectHandle)
    m.StartDrillSound(drillObjectHandle)

    GAME.TrackEntityDeletion(drillObjectHandle, function()
        m.StopSoundIdFromObject(drillObjectHandle)
    end)
end)

do
    local atmAlertsBlips = {}

    m:OnNet('addPoliceAlert', function(atmUniqueId, coords)
        if not CFG.EnablePoliceAlert then
            return
        end

        local policeSchema = jobsbuilder.Schema('police')
        if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.ATMS) then
            return
        end

        local blip = GAME.RegisterBlip(coords)
        blip:SetSprite(161)
        blip:SetColour(47)
        blip:Pulse()
        blip:Init()
        atmAlertsBlips[atmUniqueId] = blip

        local streetHash = GAME.GetStreetNameAtCoord(coords)
        local streetName = GAME.GetStreetNameFromHashKey(streetHash)

        GAME.ChoiceNotification(
            i18n("atm_robbery_alert_title"),
            streetName,
            i18n("atm_robbery_alert_message"),
            'DIA_POLICE',
            nil,
            function()
                SetNewWaypoint(coords.x, coords.y)
                m:EmitServer('acceptPoliceAlert', atmUniqueId)
            end
        )

        PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX')
    end)

    m:OnNet('removePoliceAlert', function(atmUniqueId)
        local blip = atmAlertsBlips[atmUniqueId]
        if not blip then
            return
        end

        blip:Remove()
        atmAlertsBlips[atmUniqueId] = nil
    end)
end

m:OnStart(function()
    local cachedBrokenAtms = {}
    local atmUniqueIds = {}
    local atmObjectsByUniqueId = {}

    while true do
        Wait(5000)

        local playerVehicle = CPlayer().Vehicle
        if playerVehicle ~= 0 and (GetEntitySpeed(playerVehicle) * 3.6) > MAX_VEH_KM_PER_HOUR_TO_SYNC then
            goto continue
        end

        local playerCoords = CPlayer().Coords
        local objects = GAME.GetObjects()

        table.wipe(atmUniqueIds)
        table.wipe(atmObjectsByUniqueId)

        for i = 1, #objects do
            local object = objects[i]

            if not m.IsObjectAnAtm(object) then
                goto skip
            end

            local atmCoords = GetEntityCoords(object)
            local atmDistanceFromPlayer = #(atmCoords - playerCoords)
            if atmDistanceFromPlayer > MAX_ATM_DISTANCE_FROM_PLAYER_TO_SYNC then
                goto skip
            end

            local atmUniqueId = Utils.CoordsToUniqueId(atmCoords.x, atmCoords.y, atmCoords.z)
            if cachedBrokenAtms[atmUniqueId] then
                goto skip
            end

            atmUniqueIds[#atmUniqueIds + 1] = atmUniqueId
            atmObjectsByUniqueId[atmUniqueId] = object
            ::skip::
        end

        if #atmUniqueIds > 0 then
            local p = promise.new()

            m:TriggerServerCallback('getUnusableAtms', function(unusableAtms)
                if not unusableAtms then
                    p:resolve()
                    return
                end

                for i = 1, #unusableAtms do
                    local unusableAtm = unusableAtms[i]
                    local atmUniqueId = unusableAtm[1]

                    cachedBrokenAtms[atmUniqueId] = true

                    m.StartAtmBrokenParticle(atmObjectsByUniqueId[atmUniqueId], CFG.AtmUnavailableDuration - unusableAtm[2], function()
                        cachedBrokenAtms[atmUniqueId] = nil
                    end)
                end

                p:resolve()
            end, atmUniqueIds)

            Citizen.Await(p)
        end

        ::continue::
    end
end)
