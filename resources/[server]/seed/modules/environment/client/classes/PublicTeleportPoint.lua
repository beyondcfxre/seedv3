--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local ENTER_EXIT_LABELS <const> = { i18n("enter"), i18n("exit") }

local PublicTeleportPoint = m.PublicTeleportPoint

function PublicTeleportPoint.New(baseNode, name, entryCoords, exitCoords, withVehicles, onewayIdx)
    local self = PublicTeleportPoint:Adopt(baseNode)
    self.name = name
    self.entryCoords = entryCoords
    self.exitCoords = exitCoords
    self.withVehicles = withVehicles
    self.onewayIdx = onewayIdx

    self:Spawn()

    return self
end

function PublicTeleportPoint:Spawn()
    local points = { self.entryCoords, self.exitCoords }
    self.zones = {}

    for i = 1, #ENTER_EXIT_LABELS do
        if self.onewayIdx and i ~= self.onewayIdx then
            goto continue
        end

        local zone = target.Circle({ coords = points[i].xyz, radius = 1.5 }, {
            mode = 'prompt',
            promptOffset = vec3(0.0, 0.0, 0.0)
        })

        zone:AddOption(ENTER_EXIT_LABELS[i]):on('select', function()
            local destinationPointIdx = i == 1 and 2 or 1
            local destinationPoint = points[destinationPointIdx]

            local vehPassengers = {}

            if CPlayer().InVehicle and CPlayer().IsDriver then
                local playerVeh = CPlayer().Vehicle

                if GetVehicleNumberOfPassengers(playerVeh) > 0 then
                    for j = 0, GetVehicleMaxNumberOfPassengers(playerVeh) do
                        local passengerPed = GetPedInVehicleSeat(playerVeh, j)

                        if passengerPed > 0 and IsPedAPlayer(passengerPed) then
                            local passengerId = NetworkGetPlayerIndexFromPed(passengerPed)
                            local passengerServerId = GetPlayerServerId(passengerId)

                            vehPassengers[#vehPassengers + 1] = passengerServerId
                        end
                    end
                end
            end

            local p = promise.new()
            m:TriggerServerCallback("teleport", function(err)
                p:resolve(err)
            end, self.id, i, destinationPointIdx, vehPassengers)

            local err = Citizen.Await(p)
            if err then
                local errorLabel = m.Errors[err]

                if errorLabel then
                    GAME.Notification(errorLabel)
                end

                return
            end

            DoScreenFadeOut(400)
            Wait(400)

            GAME.Teleport(CPlayer().Ped, destinationPoint.xyz, {
                noOffset = true,
                withVehicle = self.withVehicles,
                heading = destinationPoint.w or nil
            })

            DoScreenFadeIn(600)
        end)

        self.zones[#self.zones + 1] = zone

        :: continue ::
    end
end

function PublicTeleportPoint:Destroy()
    PublicTeleportPoint.Super.Destroy(self)

    if self.zones then
        for i = 1, #self.zones do
            self.zones[i]:Destroy()
        end
        self.zones = nil
    end
end

function PublicTeleportPoint.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local entryCoords = clData.entryCoords and vector3(clData.entryCoords.x, clData.entryCoords.y, clData.entryCoords.z) or nil
    local exitCoords = clData.exitCoords and vector3(clData.exitCoords.x, clData.exitCoords.y, clData.exitCoords.z) or nil
    return PublicTeleportPoint.New(baseNode, clData.name, entryCoords, exitCoords, clData.withVehicles, clData.onewayIdx)
end

m.PublicTeleportPoint = PublicTeleportPoint