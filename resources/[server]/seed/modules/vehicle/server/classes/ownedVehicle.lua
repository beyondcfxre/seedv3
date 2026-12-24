--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

-- luacheck: ignore 211
local OwnedVehicle = {}
OwnedVehicle.__index = OwnedVehicle

local ORIGIN <const> = {
    VEHICLE_DEALER = 1,
    IG_SHOP = 2,
    GIVE = 3,
    LUCKY_WHEEL = 4,
}

function OwnedVehicle.New(data)
    local self = setmetatable({}, OwnedVehicle)

    self.id = data.id
    self.ownerCharacterId = data.ownerCharacterId
    self.ownerSocietyId = data.ownerSocietyId
    self.model = data.model
    self.plate = data.plate or data.props and data.props.plate or ''
    self.name = data.name
    self.props = data.props or {}
    self.props.plate = self.props.plate or self.plate
    self.trunk = data.trunk or { items = {} }
    self.glovebox = data.glovebox or { items = {} }
    self.damages = data.damages or {}
    self.keys = data.keys or {}
    self.mileage = data.mileage or 0.0
    self.fuel = data.fuel or 100.0
    self.purchaseOrigin = data.purchaseOrigin or ORIGIN.VEHICLE_DEALER
    self.price = data.price or 0
    self.stored = data.stored ~= false
    self.locked = data.locked == true
    self.startTimeRepair = data.startTimeRepair
    self.lastDamagesSync = data.lastDamagesSync
    self.createdAt = data.createdAt
    self.updatedAt = data.updatedAt
    self.extra = data.extra or {}

    return self
end

function OwnedVehicle:GetId()
    return self.id
end

function OwnedVehicle:IsOwnedByCharacter(characterId)
    return characterId ~= nil and self.ownerCharacterId == characterId
end

function OwnedVehicle:IsOwnedBySociety(societyId)
    return societyId ~= nil and self.ownerSocietyId == societyId
end

function OwnedVehicle:HasKey(characterId)
    if not characterId then
        return false
    end

    if self:IsOwnedByCharacter(characterId) then
        return true
    end

    return self.keys[characterId] ~= nil
end

function OwnedVehicle:AddKey(characterId, givenBy)
    if not characterId then
        return
    end

    self.keys[characterId] = { givenAt = os.time(), givenBy = givenBy }
end

function OwnedVehicle:RemoveKey(characterId)
    if characterId then
        self.keys[characterId] = nil
    end
end

function OwnedVehicle:GetLockId()
    return (self.extra and self.extra.lockId) or self.id
end

function OwnedVehicle:GetDisplayName()
    return self.name or self.model
end

local function lightProps(props, plate, fuel)
    local light = {}

    for key, value in pairs(type(props) == 'table' and props or {}) do
        if key ~= 'deformation' and key ~= 'windowsIntact' and key ~= 'tyresBurst' and key ~= 'meta' then
            light[key] = value
        end
    end

    light.plate = plate
    light.fuelLevel = light.fuelLevel or fuel

    return light
end

OwnedVehicle.LightProps = lightProps

function OwnedVehicle:GetSummary()
    return {
        id = self.id,
        model = self.model,
        name = self:GetDisplayName(),
        plate = self.plate,
        props = lightProps(self.props, self.plate, self.fuel),
        purchaseOrigin = self.purchaseOrigin,
        startTimeRepair = self.startTimeRepair,
        stored = self.stored,
    }
end

function OwnedVehicle:ToDocument()
    return {
        id = self.id,
        ownerCharacterId = self.ownerCharacterId,
        ownerSocietyId = self.ownerSocietyId,
        model = self.model,
        plate = self.plate,
        name = self.name,
        props = self.props,
        trunk = self.trunk,
        glovebox = self.glovebox,
        damages = self.damages,
        keys = self.keys,
        mileage = self.mileage,
        fuel = self.fuel,
        purchaseOrigin = self.purchaseOrigin,
        price = self.price,
        stored = self.stored,
        locked = self.locked,
        startTimeRepair = self.startTimeRepair,
        lastDamagesSync = self.lastDamagesSync,
        createdAt = self.createdAt,
        updatedAt = self.updatedAt,
        extra = self.extra,
    }
end

function OwnedVehicle.ApplySummary(summary, document)
    summary = summary or { id = document.id }

    summary.model = document.model
    summary.name = document.name or (summary.name or document.model)
    summary.plate = document.plate
    summary.props = lightProps(document.props, document.plate, document.fuel)
    summary.purchaseOrigin = document.purchaseOrigin
    summary.startTimeRepair = document.startTimeRepair
    summary.stored = document.stored

    return summary
end

function OwnedVehicle.IsDocumentValid(document)
    return type(document) == 'table'
        and type(document.id) == 'string'
        and type(document.model) == 'string'
        and document.model ~= ''
end

m.OwnedVehiclePurchaseOrigin = ORIGIN
m.ServerOwnedVehicle = OwnedVehicle
