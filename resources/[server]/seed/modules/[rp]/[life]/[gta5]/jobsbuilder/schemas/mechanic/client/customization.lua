--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')

local lastJob = nil
local customizationZone = nil

m.currentVehicle = nil

local function openCustomization()
    m:TriggerServerCallback('mechanic:startedCustomizing', function(vehicleMonetaryValue, vehicleProps)
        if not vehicleMonetaryValue or not vehicleProps then
            GAME.Notification(i18n('cannot_customize_veh_2'))

            customizationZone = nil
            m.currentVehicle = nil

            return
        end

        m.OpenMechanicUI(lastJob.id, m.currentVehicle, vehicleProps, vehicleMonetaryValue, function()
            if m.currentVehicle then
                m:EmitServer('mechanic:stoppedCustomizing')
                m.currentVehicle = nil
            end

            customizationZone = nil
        end)
    end)
end

function s.IsCustomizing()
    return customizationZone ~= nil
end

function s.OpenCustomizationZone(job, zone)
    lastJob = job

    if customizationZone then
        return
    end

    local society = CPlayer.GetCharacterSociety(job.id)

    if not society or not society.inService then
        GAME.Notification(i18n('needs_to_be_in_duty'))
        return
    end

    if CPlayer().InVehicle then
        local playerVehicle = CPlayer().Vehicle

        if Entity(playerVehicle).state.identifier then
            m.currentVehicle = playerVehicle
            customizationZone = zone
            openCustomization()
        else
            GAME.Notification(i18n('cannot_customize_veh'))
        end
    end
end
