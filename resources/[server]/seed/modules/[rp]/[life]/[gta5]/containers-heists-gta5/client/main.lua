--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')
local CFG = m:CFG()

local jobsbuilder = Modules.Get('jobsbuilder')

m.containersZones = {}

local containerAlertsBlips = {}

m:OnNet('addPoliceAlert', function(containerId, coords)
    if not CFG.EnablePoliceAlert then
        return
    end

    local policeSchema = jobsbuilder.Schema('police')
    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.CONTAINER_HEISTS) then
        return
    end

    local blip = GAME.RegisterBlip(coords)
    blip:SetSprite(161)
    blip:SetColour(47)
    blip:Pulse()
    blip:Init()
    containerAlertsBlips[containerId] = blip

    local streetHash = GAME.GetStreetNameAtCoord(coords)
    local streetName = GAME.GetStreetNameFromHashKey(streetHash)

    GAME.ChoiceNotification(
        i18n('container_heist'),
        streetName or '',
        i18n('containers_heists_police_alert'),
        'DIA_POLICE',
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
            m:EmitServer('acceptPoliceAlert', containerId)
        end
    )

    PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX', false)
end)

m:OnNet('removePoliceAlert', function(containerId)
    local blip = containerAlertsBlips[containerId]
    if not blip then
        return
    end

    blip:Remove()
    containerAlertsBlips[containerId] = nil
end)