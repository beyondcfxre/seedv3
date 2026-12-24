--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Vehicle = {}
local __instance = {
    __index = Vehicle,
    __type = 'Vehicle',
}

SEED.VehiclesByPlate = SEED.VehiclesByPlate or {}

function Vehicle.New(handle, data)
    local self = setmetatable(Entity.New(handle, 2), __instance)

    self.handle = handle
    self.netId = NetworkGetNetworkIdFromEntity(handle)
    self.plate = GetVehicleNumberPlateText(handle) or ''
    self.keys = {}
    self.data = data or {}

    self.ownerId = self.data.ownerId
    self.ownerType = self.data.ownerType

    if self.plate ~= '' then
        SEED.VehiclesByPlate[self.plate] = self
    end

    SEED.Entities.Vehicles[handle] = self

    return self
end

setmetatable(Vehicle, {
    __index = Entity,
    __call = function(_, ...)
        return Vehicle.New(...)
    end,
})

function Vehicle:GetPlate()
    return self.plate
end

function Vehicle:GetEngineHealth()
    return GetVehicleEngineHealth(self.handle)
end

function Vehicle:GetBodyHealth()
    return GetVehicleBodyHealth(self.handle)
end

function Vehicle:IsDestroyed()
    return IsEntityDead(self.handle) or GetVehicleEngineHealth(self.handle) <= -100.0
end

function Vehicle:GetClass()
    return GetVehicleClass(self.handle)
end

function Vehicle:GetProperties()
    if GetVehicleProperties then
        return GetVehicleProperties(self.handle) or {}
    end

    return {}
end

function Vehicle:SetProperties(properties)
    if SetVehicleProperties then
        SetVehicleProperties(self.handle, properties)
    end
end

function Vehicle:GiveKeys(playerId)
    self.keys[tostring(playerId)] = self.keys[tostring(playerId)] or {
        playerId = playerId,
        givenAt = os.time(),
    }
end

function Vehicle:RemoveKeys(playerId)
    self.keys[tostring(playerId)] = nil
end

function Vehicle:HasKeys(playerId)
    return self.keys[tostring(playerId)] ~= nil
end

function Vehicle:IsDrivenBy(playerId)
    local ped = GetPlayerPed(playerId)

    if ped == 0 then
        return false
    end

    return GetVehiclePedIsIn(ped, false) == self.handle
end

function Vehicle:GetOccupants()
    local occupants = {}

    if not GetPedInVehicleSeat then
        return occupants
    end

    for seat = -1, GetVehicleMaxNumberOfPassengers(self.handle) - 1 do
        local ped = GetPedInVehicleSeat(self.handle, seat)

        if ped ~= 0 then
            local player = NetworkGetEntityOwner(ped)
            if player and player ~= 0 then
                occupants[#occupants + 1] = player
            end
        end
    end

    return occupants
end

function Vehicle:Delete()
    if self.plate ~= '' then
        SEED.VehiclesByPlate[self.plate] = nil
    end

    SEED.Entities.Vehicles[self.handle] = nil
    Entity.Delete(self)
end

function Vehicle.FromPlate(plate)
    return plate and SEED.VehiclesByPlate[plate] or nil
end

SEED.Classes.Vehicle = Vehicle
