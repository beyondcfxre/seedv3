--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Entity = {}
local __instance = {
    __index = Entity,
    __type = 'Entity',
}

SEED.EntitiesByNetId = SEED.EntitiesByNetId or {}

function Entity.New(handle, entityType)
    local self = setmetatable({}, __instance)

    self.handle = handle
    self.entityType = entityType or (GetEntityType and GetEntityType(handle) or 0)
    self.netId = NetworkGetNetworkIdFromEntity(handle)

    if self.netId and self.netId ~= 0 then
        SEED.EntitiesByNetId[self.netId] = self
    end

    return self
end

setmetatable(Entity, {
    __call = function(_, ...)
        return Entity.New(...)
    end,
})

function Entity:GetHandle()
    return self.handle
end

function Entity:GetNetId()
    return self.netId
end

function Entity:GetType()
    return self.entityType
end

function Entity:Exists()
    return DoesEntityExist(self.handle)
end

function Entity:GetCoords()
    return GetEntityCoords(self.handle)
end

function Entity:GetHeading()
    return GetEntityHeading(self.handle)
end

function Entity:GetModel()
    return GetEntityModel(self.handle)
end

function Entity:GetMatrix()
    local forward, right, up, position = GetEntityMatrix(self.handle)

    return {
        forward = forward,
        right = right,
        up = up,
        position = position,
    }
end

function Entity:SetCoords(coords, heading)
    SetEntityCoords(self.handle, coords.x, coords.y, coords.z, false, false, false, false)

    if heading then
        SetEntityHeading(self.handle, heading)
    end
end

function Entity:SetRoutingBucket(routingBucket)
    SetEntityRoutingBucket(self.handle, routingBucket)
end

function Entity:GetRoutingBucket()
    return GetEntityRoutingBucket(self.handle)
end

function Entity:SetState(state)
    local bag = _G.Entity(self.handle).state

    for key, value in pairs(state) do
        bag[key] = value
    end
end

function Entity:Delete()
    if DoesEntityExist(self.handle) then
        DeleteEntity(self.handle)
    end

    if self.netId then
        SEED.EntitiesByNetId[self.netId] = nil
    end
end

function Entity.FromNetId(netId)
    return netId and SEED.EntitiesByNetId[netId] or nil
end

function SEED.GetEntityFromNetId(netId)
    local entity = Entity.FromNetId(netId)
    if entity and entity:Exists() then
        return entity
    end

    return nil
end

SEED.Classes.Entity = Entity
