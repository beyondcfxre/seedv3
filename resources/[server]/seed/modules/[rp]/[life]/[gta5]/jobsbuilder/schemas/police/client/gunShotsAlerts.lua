--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')
local CFG = s:Get('cfg')

local governmentSchema = m.Schema('government')

local VALID_WEAPONS_GROUPS <const> = {
    [`GROUP_HEAVY`] = true,
    [`GROUP_PISTOL`] = true,
    [`GROUP_MG`] = true,
    [`GROUP_RIFLE`] = true,
    [`GROUP_SHOTGUN`] = true,
    [`GROUP_SMG`] = true,
    [`GROUP_SNIPER`] = true
}

local GUNSHOT_ALERT_COOLDOWN <const> = 30 * 1000
local lastGunShot = 0

local function startGunShotsDetection()
    m:Thread(function()
        while true do
            Wait(0)

            local currentTimer = GetGameTimer()

            if (currentTimer - lastGunShot) > GUNSHOT_ALERT_COOLDOWN then
                local isInWhitelistedSchema = s:IsActive() or governmentSchema:IsActive()

                if not isInWhitelistedSchema then
                    local playerPed = CPlayer().Ped

                    if VALID_WEAPONS_GROUPS[GetWeapontypeGroup(CPlayer().Weapon)] and
                        not CPlayer.GetFlag(E.PlayerFlags.AllowViolentActions) and
                        IsPedShooting(playerPed) and
                        not IsPedCurrentWeaponSilenced(playerPed)
                    then
                        lastGunShot = currentTimer
                        m:EmitServer('police:gunShotAlert')
                    end
                end
            end
        end
    end)
end

local function createAlertPulseBlip(coords)
    local pulseBlip = GAME.RegisterBlip(coords)
    pulseBlip:SetSprite(161)
    pulseBlip:SetColour(CFG.GunShotAlertBlipColour)
    pulseBlip:Pulse()
    pulseBlip:Init()

    SEED.SetTimeout(CFG.GunShotAlertDuration, function()
        pulseBlip:Remove()
    end)
end

m:OnNet('police:sendGunShotAlert', function(alertCoords)
    if s.IsNotificationDeactivated(s.NotificationsTypes.GUN_SHOTS) then
        return
    end

    createAlertPulseBlip(alertCoords)

    local streetHash <const> = GAME.GetStreetNameAtCoord(alertCoords)
    local streetName <const> = GAME.GetStreetNameFromHashKey(streetHash)

    GAME.ChoiceNotification(
        i18n('police_gunshot_alert_title'),
        streetName,
        i18n('police_gunshot_alert_message'),
        'DIA_POLICE',
        nil,
        function()
            SetNewWaypoint(alertCoords.x, alertCoords.y)
        end
    )
    PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX')
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    startGunShotsDetection()
end)
