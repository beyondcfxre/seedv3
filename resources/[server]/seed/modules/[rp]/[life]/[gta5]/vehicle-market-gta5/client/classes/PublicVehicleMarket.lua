--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')
local CFG = m:CFG()

local vehicleMod = Modules.Get('vehicle')

local PublicVehicleMarket = m.PublicVehicleMarket

function PublicVehicleMarket.New(data)
    local self = PublicVehicleMarket:NewInstance()

    self.id = data.id
    self.type = data.type
    self.coords = data.coords
    self.loadRadius = data.loadRadius

    self.vehicles = {}

    self.blip = nil
    self.putZone = nil

    return self
end

function PublicVehicleMarket:Init()
    local blipConfig = self.type == m.MARKET_TYPES.BOAT and CFG.BoatBlip or CFG.Blip

    local blip = GAME.RegisterBlip(self.coords)
    blip:SetSprite(blipConfig.sprite)
    blip:SetName(blipConfig.name)
    blip:SetColour(blipConfig.colour)
    blip:Init()

    self.blip = blip
end

function PublicVehicleMarket:Destroy()
    self:Unload()

    if self.blip then
        self.blip:Destroy()
        self.blip = nil
    end
end

function PublicVehicleMarket:IsLoaded()
    return self.slots ~= nil
end

function PublicVehicleMarket:Load(data)
    if self:IsLoaded() then
        return
    end

    self.parkingZone = data.parkingZone
    self.slots = data.slots
    self.pricePerDay = data.pricePerDay
    self.maxDays = data.maxDays
    self.maxPrice = data.maxPrice

    self:SpawnPresence()

    for i = 1, #data.listings do
        self:AddVehicle(data.listings[i])
    end
end

function PublicVehicleMarket:Reload(data)
    if not self:IsLoaded() then
        return
    end

    self:Unload()
    self:Load(data)
end

function PublicVehicleMarket:Unload()
    for slot in pairs(self.vehicles) do
        self:RemoveVehicle(slot)
    end

    self:RemovePresence()

    self.parkingZone = nil
    self.slots = nil
    self.pricePerDay = nil
    self.maxDays = nil
    self.maxPrice = nil
end

function PublicVehicleMarket:SpawnPresence()
    self.putZone = vehicleMod.CreateParkingZone(self.parkingZone, i18nU('vehicle_market_sell_title'), function()
        m.OpenSellMenu(self)
    end, 'context_secondary')
end

function PublicVehicleMarket:RemovePresence()
    if self.putZone then
        self.putZone:Destroy()
        self.putZone = nil
    end
end

function PublicVehicleMarket:AddVehicle(data)
    self:RemoveVehicle(data.slot)

    local coords = self.slots and self.slots[data.slot]
    if not coords then
        return
    end

    local ownedVehicle = data.props and data.props.plate and CPlayer.GetCharacterOwnedVehicleByPlate(data.props.plate)
    if ownedVehicle then
        data.id = ownedVehicle.id
    end

    local listedVehicle = m.ListedVehicle(self, data, coords)
    if not listedVehicle:Spawn() then
        return
    end

    self.vehicles[data.slot] = listedVehicle
end

function PublicVehicleMarket:RemoveVehicle(slot)
    local listedVehicle = self.vehicles[slot]
    if not listedVehicle then
        return
    end

    listedVehicle:Destroy()
    self.vehicles[slot] = nil
end

m.PublicVehicleMarket = PublicVehicleMarket