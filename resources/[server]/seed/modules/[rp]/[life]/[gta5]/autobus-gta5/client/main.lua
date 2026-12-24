--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('autobus-gta5')
local CFG = m:CFG()

local paymentGateway = Modules.Get("payment-gateway-gta5")

local worldEditorMod = Modules.Get("world-editor")

local eco = Modules.Get('economy')

local ERRORS <const> = {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_money_for_operation'
}

local busStationMenu = SEED.Classes.xMenu('bus_station_menu', 'Bus', 'Stations', true, true)

function m.CloseBusStationMenu()
    busStationMenu:Show(false)
end

function m.OpenBusStationMenu(station)
    busStationMenu:Reset(true)

    local manager = worldEditorMod.GetNodeManager('bus-stations')
    if manager then
        for _, targetStation in pairs(manager:GetAllNodes()) do
            if targetStation.id ~= station.id and targetStation.coords then
                local distance = #(targetStation.coords - station.coords)
                local btnText

                if distance < 1000 then
                    btnText = ('%s (%um)'):format(targetStation.stationName, math.ceil(distance))
                else
                    btnText = ('%s (%.2fkm)'):format(targetStation.stationName, distance / 1000)
                end

                busStationMenu:AddButton(btnText):SetIcon('bus'):on('buttonPress', function()
                    local ticketPrice = eco.SA(CFG.TicketPrice, eco.AT.LIFE_COSTS)
                    paymentGateway.OpenPaymentMenu(ticketPrice, true, busStationMenu, function(paymentMethod)
                        if not paymentMethod then
                            return
                        end

                        local p = promise.new()
                        m:TriggerServerCallback("teleport", function(err)
                            p:resolve(err)
                        end, station.id, targetStation.id, paymentMethod)

                        local err = Citizen.Await(p)
                        if err then
                            local errorLabel = ERRORS[err]

                            if errorLabel then
                                GAME.Notification(i18nU(errorLabel))
                            end

                            return
                        end

                        busStationMenu:Show(false)

                        SEED.DoScreenFadeOut(1000)
                        Wait(1000)

                        GAME.Teleport(CPlayer().Ped, targetStation.coords, { noOffset = true })

                        local travelTime = distance * (CFG.TravelTimePerKiloMeters / 1000)
                        SEED.Classes.ProgressBar('Trajet de bus ...', travelTime)
                        Wait(travelTime)

                        SEED.DoScreenFadeIn(2000)
                        Wait(2000)
                    end)
                end)
            end
        end
    end

    busStationMenu:Show(true)
end
