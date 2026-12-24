--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("admin")

m.spectateFrame = nil
local currentActionType = 'PLAYER_MENU'

local function ensureSpectateFrame()
    if m.spectateFrame then
        return
    end

    m.spectateFrame = SEED.AddFrame('spectate-ui-frame', ('%s/spectate-ui/index.html'):format(m:GetCfxNuiPath()), false)
    m.spectateFrame:on('message', function(data, cb)
        if data.action == 'selectPassenger' then
            m.SetSpectateUIDisplay(false)

            if currentActionType == 'PLAYER_MENU' then
                m.OpenPlayerAdminMenu(data.passengerServerId, true)
            elseif currentActionType == 'SPECTATE' then
                m:EmitServer('spectatePlayer', data.passengerServerId)
            end
        elseif data.action == "hideUI" then
            m.SetSpectateUIDisplay(false)
        end

        cb({})
    end)
end

function m.GetSeatsPassengersUiData(vehicle)
    local seatsData = {}
    local vehModel = GetEntityModel(vehicle)

    for seatIndex = -1, GetVehicleModelNumberOfSeats(vehModel) - 2 do
        local pedInSeat = not IsVehicleSeatFree(vehicle, seatIndex) and GetPedInVehicleSeat(vehicle, seatIndex) or 0

        if pedInSeat > 0 and IsPedAPlayer(pedInSeat) then
            local playerInSeat = NetworkGetPlayerIndexFromPed(pedInSeat)
            local playerServerIdInSeat = GetPlayerServerId(playerInSeat)

            seatsData[#seatsData + 1] = {
                seatIndex = seatIndex,
                passengerServerId = playerServerIdInSeat,
                passengerName = GetPlayerName(playerInSeat)
            }
        end
    end

    return seatsData
end

function m.SetSpectateUIDisplay(state, vehicle, actionType)
    if not state then
        if m.spectateFrame then
            m.spectateFrame:Hide()
            m.spectateFrame:Unfocus()

            m.spectateFrame:SendMessage({
                action = "showPassengers",
                state = false
            })
        end

        return
    end

    ensureSpectateFrame()
    currentActionType = actionType

    local seatsData = m.GetSeatsPassengersUiData(vehicle)
    m.spectateFrame:Show()
    m.spectateFrame:Focus(true, false)

    m.spectateFrame:SendMessage({
        action = "showPassengers",
        state = state,
        seats = seatsData
    })
end
