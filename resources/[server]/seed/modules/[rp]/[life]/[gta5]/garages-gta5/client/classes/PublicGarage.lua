--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local vehicleMod = Modules.Get('vehicle')

m.currentGarage = nil

local PublicGarage = m.PublicGarage

function PublicGarage.New(baseNode, npc, type, onlyHelicopter, isCayo, vehiclePreviewCoords, parkingZone, outCoords, blip)
    local self = PublicGarage:Adopt(baseNode)
    self.npc = npc
    self.type = type
    self.onlyHelicopter = onlyHelicopter
    self.isCayo = isCayo
    self.vehiclePreviewCoords = vehiclePreviewCoords
    self.parkingZone = parkingZone or {}
    self.outCoords = outCoords or {}
    self.blip = blip

    self:Spawn()

    return self
end

function PublicGarage:GetGarageData()
    return {
        id = self.id,
        type = self.type,
        onlyHelicopter = self.onlyHelicopter,
        isCayo = self.isCayo,
        outCoords = self.outCoords,
        vehiclePreviewCoords = self.vehiclePreviewCoords
    }
end

local isStoringVehicle = false

local function leaveVehicleThenStore(player, vehicle, onReady)
    isStoringVehicle = true

    SEED.Thread(function()
        TaskLeaveVehicle(player.Ped, vehicle, 0)

        while true do
            local status = GetScriptTaskStatus(player.Ped, `SCRIPT_TASK_LEAVE_VEHICLE`, false)
            if status ~= 0 and status ~= 1 then
                break
            end
            Wait(100)
        end

        Wait(500)
        isStoringVehicle = false
        onReady(vehicle)
    end)
end

local function storeDrivenVehicle(garageId, onReady)
    local player = CPlayer()

    if not player.InVehicle then
        GAME.Notification(i18n('not_in_vehicle'))
        return
    end

    local vehicle = player.Vehicle
    local state = Entity(vehicle).state

    if GetEntitySpeed(vehicle) >= 10.0 then
        return
    end

    if isStoringVehicle then
        return
    end

    if state.identifier and (CPlayer.OwnsVehicle(state.identifier) or CPlayer.IsCharacterInSociety(state.societyId)) then
        leaveVehicleThenStore(player, vehicle, onReady)
        return
    end

    isStoringVehicle = true

    m:EmitServerCb('canStoreVehicle', function(errorCode)
        isStoringVehicle = false

        if errorCode then
            if errorCode == 0x1 then
                GAME.Notification(i18n('vehicle_not_owned'))
            elseif errorCode == 0x2 then
                GAME.Notification(i18n('vehicle_not_allowed_garage'))
            end

            return
        end

        leaveVehicleThenStore(player, vehicle, onReady)
    end, garageId, NetworkGetNetworkIdFromEntity(vehicle))
end

function PublicGarage:SpawnPutZone()
    return vehicleMod.CreateParkingZone(self.parkingZone, i18nU('store_vehicle'), function()
        storeDrivenVehicle(self.id, function(vehicle)
            m:EmitServer('putVehicle', self.id, NetworkGetNetworkIdFromEntity(vehicle), vehicleMod.GetVehicleDamagesSyncedProps(vehicle))
        end)
    end, 'context_secondary')
end

function PublicGarage:Spawn()
    self.npc.interactions = {
        {
            label = i18n('valet'),
            onSelect = function()
                if CPlayer().InVehicle then
                    GAME.Notification(i18n('exit_vehicle_to_open_garage'))
                    return
                end

                m:EmitServerCb("enterGarage", function(allowed, reason)
                    if not allowed then
                        if reason == 0x1 then
                            GAME.Notification(i18n('exit_vehicle_to_open_garage'))
                        end

                        return
                    end

                    m.currentGarage = self:GetGarageData()
                    m.SetGarageDisplay(true)
                end, self.id)
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, 'WORLD_HUMAN_CLIPBOARD', -1, false)
    end)

    self.putZone = self:SpawnPutZone()
end

function PublicGarage:Destroy()
    PublicGarage.Super.Destroy(self)

    if self.putZone then
        self.putZone:Destroy()
        self.putZone = nil
    end
end

function PublicGarage.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicGarage.New(
        baseNode,
        npc,
        clData.type,
        clData.onlyHelicopter,
        clData.isCayo,
        clData.vehiclePreviewCoords,
        clData.parkingZone,
        clData.outCoords,
        blip
    )
end
