--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')

local Validate = m.core.validate
Validate.Own()

local Context = {}
Context.__index = Context

function Context.New(fields)
    return setmetatable(fields, Context)
end

local function hasEntity(self)
    local entity = self.entity

    return entity ~= nil and entity ~= 0 and DoesEntityExist(entity)
end

function Context:GetNetId()
    if not hasEntity(self) or not NetworkGetEntityIsNetworked(self.entity) then
        return nil
    end

    return NetworkGetNetworkIdFromEntity(self.entity)
end

function Context:GetModel()
    if not hasEntity(self) then
        return nil
    end

    return GetEntityModel(self.entity)
end

function Context:GetState(key)
    if not hasEntity(self) then
        return nil
    end

    return Entity(self.entity).state[key]
end

function Context:IsSelf()
    return self.isSelf == true
end

m.Context = Context
