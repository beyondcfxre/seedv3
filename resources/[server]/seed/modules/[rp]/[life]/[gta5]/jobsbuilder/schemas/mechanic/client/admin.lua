--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')
local CFG = s:Get('cfg')

local admin = Modules.Get('admin')

local currentVehicle, currentVehicleProps = nil, nil
local antiLockpickLevel = nil

local function updatePropsHandlerFn(propName, propValue, cb)
    if propName == "antiLockpick" then
        antiLockpickLevel = propValue
    end

    cb()
end

admin:OnStarted(function()
    admin.adminMenu:AddButton(i18n('customize_veh')):SetRightText("➤"):SetIcon('car'):on("buttonPress", function()
        if not CPlayer.HasPermission('customize_vehicles') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if not CPlayer().InVehicle then
            GAME.Notification(i18n('not_in_vehicle'))
            return
        end

        local playerVehicle = CPlayer().Vehicle

        if Entity(playerVehicle).state.identifier then
            local p = promise.new()
            m:TriggerServerCallback('mechanic:adminGetVehicleProps', function(err, vehicleProps)
                if err then
                    GAME.Notification(i18n('generic_error'))
                    p:resolve(false)
                    return
                end

                currentVehicleProps = vehicleProps
                p:resolve(true)
            end)
            local result = Citizen.Await(p)

            if not result then
                return
            end
        else
            currentVehicleProps = GAME.GetEntityProperties(playerVehicle)
        end

        currentVehicle = playerVehicle
        antiLockpickLevel = nil

        local customizationMenu = m.OpenCustomization(currentVehicle, currentVehicleProps, nil, updatePropsHandlerFn)

        customizationMenu:SetActionButton({ label = i18n('save') }):on('buttonPress', function()
            currentVehicle = m.currentVehicle

            if Entity(currentVehicle).state.identifier then
                m:TriggerServerCallback('mechanic:adminSaveVehicleProps', function(err)
                    if err then
                        GAME.Notification(i18n('generic_error'))
                        return
                    end

                    GAME.Notification(i18n('vehicle_saved'))
                    customizationMenu:Show(false)
                end, currentVehicleProps, antiLockpickLevel)
            else
                GAME.Notification(i18n('vehicle_saved'))
                customizationMenu:Show(false)
            end
        end)

        admin.OpenToNextMenu(customizationMenu, true)
    end)
end)